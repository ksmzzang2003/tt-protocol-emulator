`timescale 1ns/1ps
`default_nettype none

// Production Zero-Bubble Direct-SRAM Chronos v1.0 Protocol Lane.
//
// Matches `crates/chronos_golden/src/lib.rs` bit-for-bit and cycle-for-cycle:
// - Uses IHP RM_IHPSG13_1P_256x32_c2_bm_bist with A_DLY tied HIGH (1'b1).
// - Exploits SRAM A_DOUT retention when A_MEN=0 for zero-power delays & waits.
// - Every non-blocking instruction — including JMP, CALL, RET, BR_COND (taken or not),
//   and LOOP_SET wrap — executes in exactly `1 + delay` cycles (0 branch bubbles).
// - Hardware-enforced open-drain safety: (od_mask_q & pin_out & pin_oe) == 8'd0 ALWAYS.
module chronos_lane #(
    parameter int SRAM_DEPTH = 256,
    parameter int FIFO_DEPTH = 8,
    parameter int ADDR_W     = 8,
    parameter int FIFO_PTR_W = 3
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        lane_rst,
    input  wire        run_en,
    input  wire [15:0] global_cyc,

    // Host SRAM interface (active when !run_en)
    input  wire        host_sram_we,
    input  wire        host_sram_re,
    input  wire [ADDR_W-1:0] host_sram_addr,
    input  wire [31:0] host_sram_din,
    output wire [31:0] host_sram_dout,

    // Host FIFO interface
    input  wire        host_tx_we,
    input  wire [7:0]  host_tx_din,
    input  wire        host_rx_re,
    output wire [7:0]  host_rx_dout,
    output wire        tx_empty,
    output wire        tx_full,
    output wire        rx_empty,
    output wire        rx_full,

    // Crossbar & event bus
    input  wire [7:0]  evt_in,
    output reg  [7:0]  evt_set,
    output reg  [7:0]  evt_clr,
    input  wire        xbar_in_valid,
    input  wire [15:0] xbar_in_data,
    output reg         xbar_in_ack,
    output reg         xbar_out_valid,
    output reg  [2:0]  xbar_out_dst,
    output reg  [15:0] xbar_out_data,

    // Pin interface (8-bit local lane view)
    input  wire [7:0]  pin_in,
    output reg  [7:0]  pin_out,
    output reg  [7:0]  pin_oe,
    output wire [7:0]  od_mask_out,

    // Status & lockstep debug observation
    output reg         halted,
    output reg         trapped,
    output reg  [7:0]  trap_code,
    output wire [ADDR_W-1:0] pc_dbg,
    output wire [15:0] r0_dbg,
    output wire [15:0] r1_dbg,
    output wire [15:0] r2_dbg,
    output wire [15:0] r3_dbg,
    output wire [31:0] osr_dbg,
    output wire [31:0] isr_dbg,
    output wire [31:0] lfsr_dbg,
    output wire [2:0]  rlc_cnt_dbg,
    output wire        rlc_hit_dbg,
    output wire [7:0]  status_byte
);
    `include "chronos_isa_defs.svh"

    wire eff_rst_n = rst_n & ~lane_rst;

    // ---- Core sequential state ----
    reg [ADDR_W-1:0] pc_q;
    reg              ir_ready_q;
    reg [4:0]        delay_cnt_q;
    reg [15:0]       r_q [0:3];
    reg [31:0]       osr_q;
    reg [5:0]        osr_cnt_q;
    reg [31:0]       isr_q;
    reg [5:0]        isr_cnt_q;
    reg [15:0]       lut16_q;
    reg              line_prev_q;
    reg              rlc_en_q;
    reg              rlc_target_q;
    reg [2:0]        rlc_thresh_q;
    reg [2:0]        rlc_cnt_q;
    reg              rlc_hit_q;
    reg [31:0]       lfsr_q;
    reg [31:0]       crc_poly_q;
    reg [4:0]        crc_width_m1_q;
    reg              crc_reflect_q;
    reg [15:0]       deadline_q;
    reg [15:0]       edge_delta_q;
    reg [7:0]        prev_pin_in_q;
    reg [15:0]       last_edge_cyc_q;
    reg [15:0]       nco_acc_q;
    reg [15:0]       nco_inc_q;
    reg [ADDR_W-1:0] loop_start_q;
    reg [ADDR_W-1:0] loop_end_q;
    reg [15:0]       loop_cnt_q;
    reg              loop_active_q;
    reg [ADDR_W-1:0] ret_stack_q [0:3];
    reg [1:0]        sp_q;
    reg [7:0]        od_mask_q;
    reg              flag_z_q, flag_c_q, flag_n_q, flag_to_q, flag_arb_q;

    // Debug / status exports
    assign od_mask_out = od_mask_q;
    assign pc_dbg      = pc_q;
    assign r0_dbg      = r_q[0];
    assign r1_dbg      = r_q[1];
    assign r2_dbg      = r_q[2];
    assign r3_dbg      = r_q[3];
    assign osr_dbg     = osr_q;
    assign isr_dbg     = isr_q;
    assign lfsr_dbg    = lfsr_q;
    assign rlc_cnt_dbg = rlc_cnt_q;
    assign rlc_hit_dbg = rlc_hit_q;
    assign status_byte = {2'b00, flag_arb_q, flag_to_q, rx_full, !rx_empty, !tx_empty, halted};

    // ---- Helper functions ----
    function automatic [1:0] od_clamp(input logic is_od, input logic val);
        begin
            // Returns {oe, out}: when is_od==1, out is strictly 0.
            od_clamp = is_od ? {~val, 1'b0} : {1'b1, val};
        end
    endfunction

    function automatic [7:0] bitrev8(input logic [7:0] x);
        integer b;
        begin
            for (b = 0; b < 8; b = b + 1) bitrev8[b] = x[7 - b];
        end
    endfunction

    function automatic [15:0] bitrev16(input logic [15:0] x);
        integer b;
        begin
            for (b = 0; b < 16; b = b + 1) bitrev16[b] = x[15 - b];
        end
    endfunction

    // ---- TX & RX synchronous FIFOs ----
    reg        fifo_clr;
    reg        lane_tx_pop;
    reg        lane_rx_push;
    reg [7:0]  lane_rx_din;
    wire [7:0] tx_dout;
    wire [FIFO_PTR_W:0] tx_cnt_unused, rx_cnt_unused;

    chronos_fifo #(.WIDTH(8), .DEPTH(FIFO_DEPTH), .PTR_W(FIFO_PTR_W)) u_tx_fifo (
        .clk(clk), .rst_n(eff_rst_n), .clr(fifo_clr),
        .wr_en(host_tx_we), .din(host_tx_din),
        .rd_en(lane_tx_pop), .dout(tx_dout),
        .full(tx_full), .empty(tx_empty), .count(tx_cnt_unused)
    );

    chronos_fifo #(.WIDTH(8), .DEPTH(FIFO_DEPTH), .PTR_W(FIFO_PTR_W)) u_rx_fifo (
        .clk(clk), .rst_n(eff_rst_n), .clr(fifo_clr),
        .wr_en(lane_rx_push), .din(lane_rx_din),
        .rd_en(host_rx_re), .dout(host_rx_dout),
        .full(rx_full), .empty(rx_empty), .count(rx_cnt_unused)
    );

    // ---- SRAM interface (1P 256x32, A_DLY MUST be 1'b1) ----
    wire [31:0] sram_dout;
    reg         sram_men;
    reg         sram_wen;
    reg         sram_ren;
    reg  [ADDR_W-1:0] sram_addr;
    assign host_sram_dout = sram_dout;

`ifdef FORMAL
    (* anyseq *) wire [31:0] f_ir;
    assign sram_dout = f_ir;
`else
    RM_IHPSG13_1P_256x32_c2_bm_bist u_sram (
        .A_CLK(clk),
        .A_MEN(sram_men),
        .A_WEN(sram_wen),
        .A_REN(sram_ren),
        .A_ADDR(sram_addr),
        .A_DIN(host_sram_din),
        .A_DLY(1'b1),
        .A_DOUT(sram_dout),
        .A_BM(32'hFFFF_FFFF),
        .A_BIST_CLK(1'b0),
        .A_BIST_EN(1'b0),
        .A_BIST_MEN(1'b0),
        .A_BIST_WEN(1'b0),
        .A_BIST_REN(1'b0),
        .A_BIST_ADDR(8'd0),
        .A_BIST_DIN(32'd0),
        .A_BIST_BM(32'd0)
    );
`endif

    // ---- Decode current instruction word directly from SRAM A_DOUT ----
    wire [3:0] op       = sram_dout[OP_MSB:OP_LSB];
    wire [2:0] sub      = sram_dout[SUB_MSB:SUB_LSB];
    wire [2:0] rd       = sram_dout[RD_MSB:RD_LSB];
    wire [2:0] rs       = sram_dout[RS_MSB:RS_LSB];
    wire       side_en  = sram_dout[SIDE_EN_BIT];
    wire [3:0] side_val = sram_dout[SIDE_VAL_MSB:SIDE_VAL_LSB];
    wire [4:0] delay_f  = sram_dout[DELAY_MSB:DELAY_LSB];
    wire [8:0] imm9     = sram_dout[IMM9_MSB:IMM9_LSB];

    wire [15:0] status_word = {10'd0, flag_arb_q, flag_to_q, rlc_hit_q, flag_n_q, flag_c_q, flag_z_q};
    reg  [15:0] rs_val;
    reg  [15:0] rd_val;
    always @(*) begin
        case (rs)
            3'd0: rs_val = r_q[0];
            3'd1: rs_val = r_q[1];
            3'd2: rs_val = r_q[2];
            3'd3: rs_val = r_q[3];
            3'd4: rs_val = osr_q[15:0];
            3'd5: rs_val = isr_q[15:0];
            3'd6: rs_val = edge_delta_q;
            default: rs_val = status_word;
        endcase
        case (rd)
            3'd0: rd_val = r_q[0];
            3'd1: rd_val = r_q[1];
            3'd2: rd_val = r_q[2];
            3'd3: rd_val = r_q[3];
            3'd4: rd_val = osr_q[15:0];
            3'd5: rd_val = isr_q[15:0];
            3'd6: rd_val = deadline_q;
            default: rd_val = status_word;
        endcase
    end

    // ---- 16-bit ALU (separate ALU_R vs ALU_I sub-op encodings!) ----
    wire [15:0] alu_b = (op == OP_ALU_I) ? {8'd0, imm9[7:0]} : rs_val;
    reg  [16:0] alu_res;
    always @(*) begin
        if (op == OP_ALU_I) begin
            case (sub)
                SUB_ALUI_ADDI: alu_res = {1'b0, rd_val} + {1'b0, alu_b};
                SUB_ALUI_SUBI: alu_res = {1'b0, rd_val} - {1'b0, alu_b};
                SUB_ALUI_ANDI: alu_res = {1'b0, rd_val & alu_b};
                SUB_ALUI_ORI:  alu_res = {1'b0, rd_val | alu_b};
                SUB_ALUI_XORI: alu_res = {1'b0, rd_val ^ alu_b};
                default:       alu_res = {1'b0, rd_val} - {1'b0, alu_b};
            endcase
        end else begin
            case (sub)
                SUB_ALU_ADD: alu_res = {1'b0, rd_val} + {1'b0, alu_b};
                SUB_ALU_SUB: alu_res = {1'b0, rd_val} - {1'b0, alu_b};
                SUB_ALU_AND: alu_res = {1'b0, rd_val & alu_b};
                SUB_ALU_OR:  alu_res = {1'b0, rd_val | alu_b};
                SUB_ALU_XOR: alu_res = {1'b0, rd_val ^ alu_b};
                SUB_ALU_SHL: alu_res = {1'b0, rd_val << alu_b[3:0]};
                SUB_ALU_SHR: alu_res = {1'b0, rd_val >> alu_b[3:0]};
                default:     alu_res = {1'b0, rd_val} - {1'b0, alu_b};
            endcase
        end
    end

    // ---- Line-Code LUT + sticky RLC unit ----
    wire shf_msb = imm9[3];
    wire shf_out_bit = shf_msb ? osr_q[7] : osr_q[0];
    wire shf_in_bit  = pin_in[imm9[6:4]];
    wire line_in_bit = (op == OP_PIN_OP)   ? rs_val[0] :
                       (op == OP_SHIFT_IN) ? shf_in_bit : shf_out_bit;
    wire        line_out_bit;
    wire        line_next_prev;
    wire [2:0]  line_next_rlc_cnt;
    wire        line_next_rlc_hit;

    chronos_line_unit u_line (
        .lut16(lut16_q),
        .prev_state(line_prev_q),
        .in_bit(line_in_bit),
        .rlc_en(rlc_en_q),
        .rlc_target(rlc_target_q),
        .rlc_thresh(rlc_thresh_q),
        .rlc_cnt(rlc_cnt_q),
        .rlc_hit(rlc_hit_q),
        .out_bit(line_out_bit),
        .next_prev(line_next_prev),
        .next_rlc_cnt(line_next_rlc_cnt),
        .next_rlc_hit(line_next_rlc_hit)
    );

    // ---- Universal 1..32-bit GF(2) LFSR / CRC unit ----
    wire crc_in_bit = (op == OP_CRC_OP) ? (imm9[8] ? imm9[0] : rs_val[0]) :
                      (op == OP_SHIFT_IN) ? ((sub == SUB_SHF_LUT_CRC) ? line_out_bit : shf_in_bit) :
                      shf_out_bit;
    wire [31:0] crc_next;

    chronos_crc32 u_crc (
        .lfsr_in(lfsr_q),
        .poly(crc_poly_q),
        .width_m1(crc_width_m1_q),
        .in_bit(crc_in_bit),
        .lfsr_out(crc_next)
    );

    // ---- Blocking stall & next-PC combinational calculation ----
    wire wait_edge_hit;
    wire [1:0] edge_mode = imm9[4:3];
    wire edge_old = prev_pin_in_q[imm9[2:0]];
    wire edge_new = pin_in[imm9[2:0]];
    assign wait_edge_hit = (edge_mode == 2'd0) ? (!edge_old && edge_new) :
                           (edge_mode == 2'd1) ? (edge_old && !edge_new) :
                                                 (edge_old != edge_new);

    wire [16:0] nco_sum = {1'b0, nco_acc_q} + {1'b0, nco_inc_q};

    reg blocking_stall;
    always @(*) begin
        blocking_stall = 1'b0;
        case (op)
            OP_NOP_WAIT: begin
                case (sub)
                    SUB_WAIT_AT:   blocking_stall = (global_cyc != deadline_q);
                    SUB_WAIT_PIN:  blocking_stall = (pin_in[imm9[2:0]] != imm9[3]);
                    SUB_WAIT_EDGE: blocking_stall = !wait_edge_hit;
                    SUB_WAIT_EVT:  blocking_stall = ((evt_in & imm9[7:0]) == 8'd0);
                    SUB_WAIT_NCO:  blocking_stall = !nco_sum[16];
                    default:       blocking_stall = 1'b0;
                endcase
            end
            OP_FIFO_OP: begin
                case (sub)
                    SUB_FIFO_PULL: blocking_stall = (!imm9[0]) && tx_empty;
                    SUB_FIFO_PUSH: blocking_stall = (!imm9[0]) && rx_full;
                    SUB_XBAR_RECV: blocking_stall = (!imm9[0]) && !xbar_in_valid;
                    default:       blocking_stall = 1'b0;
                endcase
            end
            OP_EVT_OP: begin
                if (sub == SUB_EVT_WAIT_MASK) blocking_stall = ((evt_in & rs_val[7:0]) == 8'd0);
            end
            default: blocking_stall = 1'b0;
        endcase
    end

    // Hardware loop wrap (zero bubble!)
    wire loop_wrap = loop_active_q && (pc_q == loop_end_q) && (loop_cnt_q > 16'd1);
    wire loop_done = loop_active_q && (pc_q == loop_end_q) && (loop_cnt_q <= 16'd1);
    wire [ADDR_W-1:0] seq_pc = loop_wrap ? loop_start_q : (pc_q + 8'd1);
    wire              seq_lact = loop_done ? 1'b0 : loop_active_q;
    wire [15:0]       seq_lcnt = loop_wrap ? (loop_cnt_q - 16'd1) : (loop_done ? 16'd0 : loop_cnt_q);

    // Branch taken evaluation (comb so SRAM fetches next_pc with ZERO bubbles!)
    wire [15:0] djnz_val = rd_val - 16'd1;
    reg         br_take;
    always @(*) begin
        case (sub)
            SUB_BR_BZ:      br_take = flag_z_q;
            SUB_BR_BNZ:     br_take = !flag_z_q;
            SUB_BR_BC:      br_take = flag_c_q;
            SUB_BR_BRLC:    br_take = rlc_hit_q;
            SUB_BR_BPIN_HI: br_take = pin_in[rd];
            SUB_BR_BPIN_LO: br_take = !pin_in[rd];
            SUB_BR_BFIFO: begin
                case (rd[1:0])
                    2'd0:    br_take = !tx_empty;
                    2'd1:    br_take = !rx_full;
                    2'd2:    br_take = xbar_in_valid;
                    default: br_take = flag_arb_q;
                endcase
            end
            default:        br_take = (djnz_val != 16'd0);
        endcase
    end

    reg [ADDR_W-1:0] next_pc_c;
    reg              next_lact_c;
    reg [15:0]       next_lcnt_c;
    always @(*) begin
        next_pc_c   = seq_pc;
        next_lact_c = seq_lact;
        next_lcnt_c = seq_lcnt;
        case (op)
            OP_LOOP_SET: begin
                if (sub == SUB_LOOP_SET_IMM) begin
                    next_pc_c   = pc_q + 8'd1;
                    next_lact_c = (rd_val != 16'd0);
                    next_lcnt_c = rd_val;
                end else if (sub == SUB_LOOP_SET_CONST) begin
                    next_pc_c   = pc_q + 8'd1;
                    next_lact_c = (imm9[7:0] != 8'd0);
                    next_lcnt_c = {8'd0, imm9[7:0]};
                end else if (sub == SUB_LOOP_CANCEL) begin
                    next_lact_c = 1'b0;
                    next_lcnt_c = 16'd0;
                end
            end
            OP_JMP: begin
                case (sub)
                    SUB_JMP_ABS:  next_pc_c = imm9[ADDR_W-1:0];
                    SUB_JMP_CALL: next_pc_c = imm9[ADDR_W-1:0];
                    SUB_JMP_RET:  next_pc_c = ret_stack_q[sp_q - 2'd1];
                    default:      next_pc_c = rs_val[ADDR_W-1:0];
                endcase
            end
            OP_BR_COND: begin
                if (br_take) next_pc_c = imm9[ADDR_W-1:0];
            end
            default: begin end
        endcase
    end

    wire exec_now = run_en && !halted && ir_ready_q && (delay_cnt_q == 5'd0) && !blocking_stall;
    wire will_halt = exec_now && (op == OP_HALT_TRAP) && (sub == SUB_HALT || sub == SUB_TRAP);

    // Combinational SRAM control signals (zero bubble fetch of next_pc!)
    always @(*) begin
        if (!run_en) begin
            sram_men  = host_sram_we | host_sram_re;
            sram_wen  = host_sram_we;
            sram_ren  = host_sram_re;
            sram_addr = host_sram_addr;
        end else if (halted) begin
            sram_men  = 1'b0;
            sram_wen  = 1'b0;
            sram_ren  = 1'b0;
            sram_addr = pc_q;
        end else if (!ir_ready_q) begin
            sram_men  = 1'b1;
            sram_wen  = 1'b0;
            sram_ren  = 1'b1;
            sram_addr = 8'd0;
        end else if (exec_now && !will_halt) begin
            sram_men  = 1'b1;
            sram_wen  = 1'b0;
            sram_ren  = 1'b1;
            sram_addr = next_pc_c;
        end else begin
            // Delay stall or blocking wait: A_DOUT retains current instruction at 0 SRAM power
            sram_men  = 1'b0;
            sram_wen  = 1'b0;
            sram_ren  = 1'b0;
            sram_addr = pc_q;
        end
    end

    // ---- Parallel 4:1 SHIFT_OUT / SHIFT_IN helpers (zero 8-iter serial loop!) ----
    wire [3:0] shf_w_c = (imm9[1:0] == 2'd0) ? 4'd1 :
                         (imm9[1:0] == 2'd1) ? 4'd2 :
                         (imm9[1:0] == 2'd2) ? 4'd4 : 4'd8;
    wire [7:0] shf_pin_mask_c = (imm9[1:0] == 2'd0) ? 8'h01 :
                                (imm9[1:0] == 2'd1) ? 8'h03 :
                                (imm9[1:0] == 2'd2) ? 8'h0F : 8'hFF;
    wire [7:0] shf_out_bits_c = (imm9[1:0] == 2'd0) ? {7'd0, shf_msb ? osr_q[7] : osr_q[0]} :
                                (imm9[1:0] == 2'd1) ? {6'd0, shf_msb ? {osr_q[6], osr_q[7]} : osr_q[1:0]} :
                                (imm9[1:0] == 2'd2) ? {4'd0, shf_msb ? {osr_q[4], osr_q[5], osr_q[6], osr_q[7]} : osr_q[3:0]} :
                                                      (shf_msb ? bitrev8(osr_q[7:0]) : osr_q[7:0]);
    wire [31:0] osr_shifted_c = (imm9[1:0] == 2'd0) ? (shf_msb ? {osr_q[30:0], 1'b0} : {1'b0, osr_q[31:1]}) :
                                (imm9[1:0] == 2'd1) ? (shf_msb ? {osr_q[29:0], 2'b0} : {2'b0, osr_q[31:2]}) :
                                (imm9[1:0] == 2'd2) ? (shf_msb ? {osr_q[27:0], 4'b0} : {4'b0, osr_q[31:4]}) :
                                                      (shf_msb ? {osr_q[23:0], 8'b0} : {8'b0, osr_q[31:8]});
    wire [5:0] osr_cnt_dec_c = (osr_cnt_q > {2'b00, shf_w_c}) ? (osr_cnt_q - {2'b00, shf_w_c}) : 6'd0;

    wire [15:0] pin_dbl_c = {pin_in, pin_in} >> imm9[6:4];
    wire [7:0]  pin_rot_c = pin_dbl_c[7:0];
    wire [31:0] isr_shifted_c =
        (imm9[1:0] == 2'd0) ? (shf_msb ? {isr_q[30:0], pin_rot_c[0]} : {isr_q[31:8], pin_rot_c[0], isr_q[7:1]}) :
        (imm9[1:0] == 2'd1) ? (shf_msb ? {isr_q[29:0], pin_rot_c[0], pin_rot_c[1]} : {isr_q[31:8], pin_rot_c[1], pin_rot_c[0], isr_q[7:2]}) :
        (imm9[1:0] == 2'd2) ? (shf_msb ? {isr_q[27:0], pin_rot_c[0], pin_rot_c[1], pin_rot_c[2], pin_rot_c[3]} : {isr_q[31:8], pin_rot_c[3:0], isr_q[7:4]}) :
                              (shf_msb ? {isr_q[23:0], bitrev8(pin_rot_c)} : {isr_q[31:8], pin_rot_c});
    wire [6:0] isr_cnt_sum_c = {1'b0, isr_cnt_q} + {3'b000, shf_w_c};
    wire [5:0] isr_cnt_inc_c = (isr_cnt_sum_c > 7'd32) ? 6'd32 : isr_cnt_sum_c[5:0];

    // Combinational FIFO control signals
    always @(*) begin
        fifo_clr     = 1'b0;
        lane_tx_pop  = 1'b0;
        lane_rx_push = 1'b0;
        lane_rx_din  = isr_q[7:0];
        if (exec_now) begin
            if (op == OP_FIFO_OP) begin
                if (sub == SUB_FIFO_PULL && !tx_empty)      lane_tx_pop  = 1'b1;
                if (sub == SUB_FIFO_PULL_RD && !tx_empty)   lane_tx_pop  = 1'b1;
                if (sub == SUB_FIFO_PUSH && !rx_full)       lane_rx_push = 1'b1;
                if (sub == SUB_FIFO_PUSH_RS && !rx_full) begin
                    lane_rx_push = 1'b1;
                    lane_rx_din  = rs_val[7:0];
                end
                if (sub == SUB_FIFO_CLR) fifo_clr = 1'b1;
            end else if (op == OP_SHIFT_OUT && sub == SUB_SHF_RAW_AUTO) begin
                if ((osr_cnt_dec_c == 6'd0) && !tx_empty) lane_tx_pop = 1'b1;
            end else if (op == OP_SHIFT_IN && sub == SUB_SHF_RAW_AUTO) begin
                if ((isr_cnt_inc_c >= 6'd8) && !rx_full) begin
                    lane_rx_push = 1'b1;
                    lane_rx_din  = isr_shifted_c[7:0];
                end
            end
        end
    end

    // ---- Helper task to write 3-bit rd destination ----
    task automatic write_rd(input logic [2:0] idx, input logic [15:0] val);
        begin
            case (idx)
                3'd0: r_q[0]     <= val;
                3'd1: r_q[1]     <= val;
                3'd2: r_q[2]     <= val;
                3'd3: r_q[3]     <= val;
                3'd4: begin osr_q <= {16'd0, val}; osr_cnt_q <= 6'd16; end
                3'd5: begin isr_q <= {16'd0, val}; isr_cnt_q <= 6'd16; end
                3'd6: deadline_q <= val;
                default: begin end
            endcase
        end
    endtask

    // ---- Sequential state update ----
    integer k;
    reg [7:0]  next_out;
    reg [7:0]  next_oe;
    reg [1:0]  cl;
    reg        tbit;

    /* verilator lint_off BLKSEQ */
    always @(posedge clk) begin
        if (!eff_rst_n) begin
            pc_q            <= 8'd0;
            ir_ready_q      <= 1'b0;
            delay_cnt_q     <= 5'd0;
            for (k = 0; k < 4; k = k + 1) begin
                r_q[k]         <= 16'd0;
                ret_stack_q[k] <= 8'd0;
            end
            osr_q           <= 32'd0;
            osr_cnt_q       <= 6'd0;
            isr_q           <= 32'd0;
            isr_cnt_q       <= 6'd0;
            lut16_q         <= 16'h000A;
            line_prev_q     <= 1'b0;
            rlc_en_q        <= 1'b0;
            rlc_target_q    <= 1'b1;
            rlc_thresh_q    <= 3'd6;
            rlc_cnt_q       <= 3'd0;
            rlc_hit_q       <= 1'b0;
            lfsr_q          <= 32'hFFFF_FFFF;
            crc_poly_q      <= 32'h04C1_1DB7;
            crc_width_m1_q  <= 5'd31;
            crc_reflect_q   <= 1'b0;
            deadline_q      <= 16'd0;
            edge_delta_q    <= 16'd0;
            prev_pin_in_q   <= 8'd0;
            last_edge_cyc_q <= 16'd0;
            nco_acc_q       <= 16'd0;
            nco_inc_q       <= 16'd0;
            loop_start_q    <= 8'd0;
            loop_end_q      <= 8'd0;
            loop_cnt_q      <= 16'd0;
            loop_active_q   <= 1'b0;
            sp_q            <= 2'd0;
            od_mask_q       <= 8'd0;
            flag_z_q        <= 1'b0;
            flag_c_q        <= 1'b0;
            flag_n_q        <= 1'b0;
            flag_to_q       <= 1'b0;
            flag_arb_q      <= 1'b0;
            pin_out         <= 8'd0;
            pin_oe          <= 8'd0;
            halted          <= 1'b0;
            trapped         <= 1'b0;
            trap_code       <= 8'd0;
            evt_set         <= 8'd0;
            evt_clr         <= 8'd0;
            xbar_in_ack     <= 1'b0;
            xbar_out_valid  <= 1'b0;
            xbar_out_dst    <= 3'd0;
            xbar_out_data   <= 16'd0;
        end else begin
            prev_pin_in_q  <= pin_in;
            evt_set        <= 8'd0;
            evt_clr        <= 8'd0;
            xbar_in_ack    <= 1'b0;
            xbar_out_valid <= 1'b0;

            next_out = pin_out & ~od_mask_q;
            next_oe  = pin_oe;

            if (run_en && !halted) begin
                if (!ir_ready_q) begin
                    // Cycle 0 boot fetch completes on this edge
                    ir_ready_q <= 1'b1;
                end else if (delay_cnt_q != 5'd0) begin
                    delay_cnt_q <= delay_cnt_q - 5'd1;
                end else if (blocking_stall) begin
                    // NCO ticks continuously while waiting on WAIT_NCO
                    if (op == OP_NOP_WAIT && sub == SUB_WAIT_NCO) begin
                        nco_acc_q <= nco_sum[15:0];
                        flag_c_q  <= nco_sum[16];
                    end
                end else begin
                    // Execute instruction!
                    // Disjoint side-set drives pins [4:1] (never clobbers shift_out pin 0)
                    if (side_en) begin
                        for (k = 0; k < 4; k = k + 1) begin
                            cl = od_clamp(od_mask_q[k+1], side_val[k]);
                            next_oe[k+1]  = cl[1];
                            next_out[k+1] = cl[0];
                        end
                    end

                    delay_cnt_q <= delay_f;

                    case (op)
                        OP_NOP_WAIT: begin
                            if (sub == SUB_WAIT_DELTA) begin
                                delay_cnt_q <= (rs_val > 16'd31) ? 5'd31 : rs_val[4:0];
                            end else if (sub == SUB_WAIT_EDGE) begin
                                edge_delta_q    <= global_cyc - last_edge_cyc_q;
                                last_edge_cyc_q <= global_cyc;
                            end else if (sub == SUB_WAIT_NCO) begin
                                nco_acc_q <= nco_sum[15:0];
                                flag_c_q  <= nco_sum[16];
                            end
                        end

                        OP_PIN_OP: begin
                            case (sub)
                                SUB_PIN_SET: begin
                                    for (k = 0; k < 4; k = k + 1) begin
                                        cl = od_clamp(od_mask_q[k], imm9[8] ? rs_val[k] : imm9[k]);
                                        next_oe[k]  = cl[1];
                                        next_out[k] = cl[0];
                                    end
                                end
                                SUB_PIN_OE: begin
                                    next_oe[3:0] = imm9[8] ? rs_val[3:0] : imm9[3:0];
                                    next_out     = next_out & ~od_mask_q;
                                end
                                SUB_PIN_GET: begin
                                    write_rd(rd, imm9[8] ? {8'd0, pin_in} : {15'd0, pin_in[imm9[2:0]]});
                                end
                                SUB_PIN_SET_BIT: begin
                                    cl = od_clamp(od_mask_q[imm9[2:0]], imm9[3]);
                                    next_oe[imm9[2:0]]  = cl[1];
                                    next_out[imm9[2:0]] = cl[0];
                                end
                                SUB_PIN_OE_BIT: begin
                                    next_oe[imm9[2:0]] = imm9[3];
                                    next_out           = next_out & ~od_mask_q;
                                end
                                SUB_ARB_CHECK: begin
                                    if (!pin_oe[imm9[2:0]] && !pin_in[imm9[2:0]]) flag_arb_q <= 1'b1;
                                end
                                SUB_PIN_TOGGLE: begin
                                    next_out[3:0] = next_out[3:0] ^ (imm9[3:0] & ~od_mask_q[3:0]);
                                end
                                default: begin
                                    cl = od_clamp(od_mask_q[imm9[2:0]], line_out_bit);
                                    next_oe[imm9[2:0]]  = cl[1];
                                    next_out[imm9[2:0]] = cl[0];
                                    line_prev_q <= line_next_prev;
                                    rlc_cnt_q   <= line_next_rlc_cnt;
                                    rlc_hit_q   <= line_next_rlc_hit;
                                end
                            endcase
                        end

                        OP_SHIFT_OUT: begin
                            case (sub)
                                SUB_SHF_RAW, SUB_SHF_RAW_AUTO: begin
                                    for (k = 0; k < 8; k = k + 1) begin
                                        if (shf_pin_mask_c[k]) begin
                                            cl = od_clamp(od_mask_q[k], shf_out_bits_c[k]);
                                            next_oe[k]  = cl[1];
                                            next_out[k] = cl[0];
                                        end
                                    end
                                    if (sub == SUB_SHF_RAW_AUTO && osr_cnt_dec_c == 6'd0 && !tx_empty) begin
                                        osr_q     <= {24'd0, tx_dout};
                                        osr_cnt_q <= 6'd8;
                                    end else begin
                                        osr_q     <= osr_shifted_c;
                                        osr_cnt_q <= osr_cnt_dec_c;
                                    end
                                end
                                SUB_SHF_LUT, SUB_SHF_LUT_CRC, SUB_SHF_LUT_STUFF: begin
                                    osr_q     <= shf_msb ? {osr_q[30:0], 1'b0} : {1'b0, osr_q[31:1]};
                                    osr_cnt_q <= (osr_cnt_q > 6'd0) ? (osr_cnt_q - 6'd1) : 6'd0;
                                    cl = od_clamp(od_mask_q[imm9[6:4]], line_out_bit);
                                    next_oe[imm9[6:4]]  = cl[1];
                                    next_out[imm9[6:4]] = cl[0];
                                    line_prev_q <= line_next_prev;
                                    rlc_cnt_q   <= line_next_rlc_cnt;
                                    rlc_hit_q   <= line_next_rlc_hit;
                                    if (sub == SUB_SHF_LUT_CRC) lfsr_q <= crc_next;
                                end
                                SUB_SHF_RAW_CRC: begin
                                    osr_q     <= shf_msb ? {osr_q[30:0], 1'b0} : {1'b0, osr_q[31:1]};
                                    osr_cnt_q <= (osr_cnt_q > 6'd0) ? (osr_cnt_q - 6'd1) : 6'd0;
                                    cl = od_clamp(od_mask_q[0], shf_out_bit);
                                    next_oe[0]  = cl[1];
                                    next_out[0] = cl[0];
                                    lfsr_q <= crc_next;
                                end
                                SUB_SHF_PEEK: begin
                                    write_rd(rd, {15'd0, shf_out_bit});
                                end
                                SUB_SHF_OSR_IMM: begin
                                    osr_q     <= {24'd0, imm9[7:0]};
                                    osr_cnt_q <= 6'd8;
                                end
                                default: begin end
                            endcase
                        end

                        OP_SHIFT_IN: begin
                            case (sub)
                                SUB_SHF_RAW, SUB_SHF_RAW_AUTO: begin
                                    isr_q <= isr_shifted_c;
                                    if (sub == SUB_SHF_RAW_AUTO && isr_cnt_inc_c >= 6'd8 && !rx_full) begin
                                        isr_cnt_q <= 6'd0;
                                    end else begin
                                        isr_cnt_q <= isr_cnt_inc_c;
                                    end
                                end
                                SUB_SHF_LUT, SUB_SHF_LUT_CRC, SUB_SHF_RAW_CRC: begin
                                    tbit = (sub == SUB_SHF_RAW_CRC) ? shf_in_bit : line_out_bit;
                                    isr_q <= shf_msb ? {isr_q[30:0], tbit} : {isr_q[31:8], tbit, isr_q[7:1]};
                                    if (isr_cnt_q < 6'd32) isr_cnt_q <= isr_cnt_q + 6'd1;
                                    if (sub == SUB_SHF_LUT || sub == SUB_SHF_LUT_CRC) begin
                                        line_prev_q <= line_next_prev;
                                        rlc_cnt_q   <= line_next_rlc_cnt;
                                        rlc_hit_q   <= line_next_rlc_hit;
                                    end
                                    if (sub == SUB_SHF_RAW_CRC || sub == SUB_SHF_LUT_CRC) begin
                                        lfsr_q <= crc_next;
                                    end
                                end
                                SUB_SHF_CLR_ISR: begin
                                    isr_q     <= 32'd0;
                                    isr_cnt_q <= 6'd0;
                                end
                                SUB_SHF_GET_CNT: begin
                                    write_rd(rd, {10'd0, isr_cnt_q});
                                end
                                SUB_SHF_RLC_CLR: begin
                                    rlc_cnt_q <= 3'd0;
                                    rlc_hit_q <= 1'b0;
                                end
                                default: begin end
                            endcase
                        end

                        OP_FIFO_OP: begin
                            case (sub)
                                SUB_FIFO_PULL: if (!tx_empty) begin
                                    osr_q     <= {24'd0, tx_dout};
                                    osr_cnt_q <= 6'd8;
                                end
                                SUB_FIFO_PULL_RD: begin
                                    if (!tx_empty) begin
                                        write_rd(rd, {8'd0, tx_dout});
                                        flag_z_q <= 1'b0;
                                    end else begin
                                        flag_z_q <= 1'b1;
                                    end
                                end
                                SUB_XBAR_SEND: begin
                                    xbar_out_valid <= 1'b1;
                                    xbar_out_dst   <= imm9[2:0];
                                    xbar_out_data  <= rs_val;
                                end
                                SUB_XBAR_RECV: begin
                                    if (xbar_in_valid) begin
                                        write_rd(rd, xbar_in_data);
                                        xbar_in_ack <= 1'b1;
                                        flag_z_q    <= 1'b0;
                                    end else begin
                                        flag_z_q    <= 1'b1;
                                    end
                                end
                                SUB_FIFO_STAT: begin
                                    write_rd(rd, {11'd0, xbar_in_valid, rx_full, rx_empty, tx_full, tx_empty});
                                end
                                default: begin end
                            endcase
                        end

                        OP_ALU_R: begin
                            flag_z_q <= (alu_res[15:0] == 16'd0);
                            flag_c_q <= (sub == SUB_ALU_ADD || sub == SUB_ALU_SUB || sub == SUB_ALU_CMP) ? alu_res[16] : 1'b0;
                            flag_n_q <= alu_res[15];
                            if (sub != SUB_ALU_CMP) write_rd(rd, alu_res[15:0]);
                        end

                        OP_ALU_I: begin
                            case (sub)
                                SUB_ALUI_MOVL: begin
                                    flag_z_q <= (imm9[7:0] == 8'd0);
                                    flag_c_q <= 1'b0;
                                    flag_n_q <= 1'b0;
                                    write_rd(rd, {8'd0, imm9[7:0]});
                                end
                                SUB_ALUI_MOVH: begin
                                    flag_z_q <= ({imm9[7:0], rd_val[7:0]} == 16'd0);
                                    flag_c_q <= 1'b0;
                                    flag_n_q <= imm9[7];
                                    write_rd(rd, {imm9[7:0], rd_val[7:0]});
                                end
                                default: begin
                                    flag_z_q <= (alu_res[15:0] == 16'd0);
                                    flag_c_q <= (sub == SUB_ALUI_ADDI || sub == SUB_ALUI_SUBI || sub == SUB_ALUI_CMPI) ? alu_res[16] : 1'b0;
                                    flag_n_q <= alu_res[15];
                                    if (sub != SUB_ALUI_CMPI) write_rd(rd, alu_res[15:0]);
                                end
                            endcase
                        end

                        OP_MOV: begin
                            case (sub)
                                SUB_MOV_COPY:   write_rd(rd, rs_val);
                                SUB_MOV_BSWAP:  write_rd(rd, {rs_val[7:0], rs_val[15:8]});
                                SUB_MOV_BREV8:  write_rd(rd, {8'd0, bitrev8(rs_val[7:0])});
                                SUB_MOV_BREV16: write_rd(rd, bitrev16(rs_val));
                                SUB_MOV_LD_CYC: write_rd(rd, global_cyc);
                                SUB_MOV_LD_NCO: write_rd(rd, nco_acc_q);
                                SUB_MOV_LD_RLC: write_rd(rd, {13'd0, rlc_cnt_q});
                                default:        write_rd(rd, deadline_q);
                            endcase
                        end

                        OP_CRC_OP: begin
                            case (sub)
                                SUB_CRC_POLY_LO: crc_poly_q[15:0]  <= rs_val;
                                SUB_CRC_POLY_HI: crc_poly_q[31:16] <= rs_val;
                                SUB_CRC_SEED_LO: lfsr_q[15:0]      <= rs_val;
                                SUB_CRC_SEED_HI: lfsr_q[31:16]     <= rs_val;
                                SUB_CRC_STEP:    lfsr_q            <= crc_next;
                                SUB_CRC_RD_LO:   write_rd(rd, lfsr_q[15:0]);
                                SUB_CRC_RD_HI:   write_rd(rd, lfsr_q[31:16]);
                                default: begin
                                    crc_width_m1_q <= imm9[4:0];
                                    crc_reflect_q  <= imm9[5];
                                end
                            endcase
                        end

                        OP_CFG_LANE: begin
                            case (sub)
                                SUB_CFG_LUT: lut16_q <= imm9[8] ? rs_val : {7'd0, imm9};
                                SUB_CFG_RLC: begin
                                    rlc_thresh_q <= imm9[2:0];
                                    rlc_target_q <= imm9[3];
                                    rlc_en_q     <= imm9[4];
                                    rlc_cnt_q    <= 3'd0;
                                    rlc_hit_q    <= 1'b0;
                                end
                                SUB_CFG_OD: begin
                                    od_mask_q <= imm9[7:0];
                                    next_out  = next_out & ~imm9[7:0];
                                end
                                SUB_CFG_NCO:   nco_inc_q <= rs_val;
                                SUB_CFG_FLAGS: begin
                                    flag_to_q  <= 1'b0;
                                    flag_arb_q <= 1'b0;
                                    rlc_hit_q  <= 1'b0;
                                end
                                default: begin end
                            endcase
                        end

                        OP_LOOP_SET: begin
                            if (sub == SUB_LOOP_SET_IMM) begin
                                loop_start_q <= pc_q + 8'd1;
                                loop_end_q   <= imm9[ADDR_W-1:0];
                            end else if (sub == SUB_LOOP_SET_CONST) begin
                                loop_start_q <= pc_q + 8'd1;
                                loop_end_q   <= pc_q + 8'd1 + {5'd0, rd};
                            end else if (sub == SUB_LOOP_RD) begin
                                write_rd(rd, loop_cnt_q);
                            end
                        end

                        OP_JMP: begin
                            if (sub == SUB_JMP_CALL) begin
                                ret_stack_q[sp_q] <= pc_q + 8'd1;
                                sp_q <= sp_q + 2'd1;
                            end else if (sub == SUB_JMP_RET) begin
                                sp_q <= sp_q - 2'd1;
                            end
                        end

                        OP_BR_COND: begin
                            if (sub == SUB_BR_DJNZ) write_rd(rd, djnz_val);
                        end

                        OP_EVT_OP: begin
                            case (sub)
                                SUB_EVT_TRIG:     evt_set    <= imm9[7:0];
                                SUB_EVT_CLR:      evt_clr    <= imm9[7:0];
                                SUB_EVT_SYNC_DL:  deadline_q <= global_cyc + {7'd0, imm9};
                                SUB_EVT_ADD_DL:   deadline_q <= deadline_q + {7'd0, imm9};
                                SUB_EVT_ADD_DL_R: deadline_q <= deadline_q + rs_val;
                                SUB_EVT_RD:       write_rd(rd, {8'd0, evt_in});
                                SUB_EVT_DL_CHK:   if (global_cyc >= deadline_q) flag_to_q <= 1'b1;
                                default: begin end
                            endcase
                        end

                        OP_NCO_OP: begin
                            case (sub)
                                SUB_NCO_RESET:     nco_acc_q <= 16'd0;
                                SUB_NCO_TICK:      begin nco_acc_q <= nco_sum[15:0]; flag_c_q <= nco_sum[16]; end
                                SUB_NCO_SET_INC:   nco_inc_q <= rs_val;
                                SUB_NCO_ADD_PHASE: nco_acc_q <= nco_acc_q + rs_val;
                                default: begin end
                            endcase
                        end

                        OP_HALT_TRAP: begin
                            if (sub == SUB_HALT) begin
                                halted <= 1'b1;
                            end else if (sub == SUB_TRAP) begin
                                trapped   <= 1'b1;
                                trap_code <= imm9[7:0];
                                halted    <= 1'b1;
                            end
                        end

                        default: begin end
                    endcase

                    if (!will_halt) begin
                        pc_q          <= next_pc_c;
                        loop_active_q <= next_lact_c;
                        loop_cnt_q    <= next_lcnt_c;
                    end
                end
            end

            // Hardware-enforced final open-drain clamp (impossible to violate!)
            pin_out <= next_out & ~od_mask_q;
            pin_oe  <= next_oe;
        end
    end
    /* verilator lint_on BLKSEQ */

`ifdef FORMAL
    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        if (f_past_valid) begin
            if (!$past(eff_rst_n)) begin
                assert (pin_out == 8'd0);
                assert (pin_oe == 8'd0);
                assert (od_mask_q == 8'd0);
                assert (halted == 1'b0);
                assert (ir_ready_q == 1'b0);
                assert (pc_q == 8'd0);
            end else begin
                // Unbounded safety #1: ZERO open-drain contention across all 8 pins!
                assert ((od_mask_q & pin_out & pin_oe) == 8'd0);
                // Unbounded safety #2: Once halted, stays halted until reset!
                if ($past(halted)) assert (halted);
                // Unbounded safety #3: Zero-bubble HW loop wraps straight to loop_start_q!
                if ($past(exec_now) && $past(loop_wrap) &&
                    $past(op) != OP_LOOP_SET && $past(op) != OP_JMP &&
                    $past(op) != OP_BR_COND && $past(op) != OP_HALT_TRAP) begin
                    assert (pc_q == $past(loop_start_q));
                    assert (loop_cnt_q == $past(loop_cnt_q) - 16'd1);
                end
            end

            cover (eff_rst_n && od_mask_q != 8'd0 && pin_oe != 8'd0);
            cover (eff_rst_n && loop_active_q && loop_cnt_q > 16'd1);
            cover (eff_rst_n && halted);
        end
    end
`endif
endmodule

`default_nettype wire
