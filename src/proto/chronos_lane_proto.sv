`timescale 1ns/1ps
`default_nettype none

// Parameterized Chronos v1.0 protocol lane prototype for Phase 1 PPA sweep
// and formal invariant checking (open-drain safety + zero-bubble hardware loop).
module chronos_lane_proto #(
    parameter int SRAM_DEPTH = 512,
    parameter int FIFO_DEPTH = 8,
    parameter int HAS_CRC32  = 1,
    parameter int HAS_NCO    = 1,
    parameter int ADDR_W     = (SRAM_DEPTH == 256) ? 8 : 9,
    parameter int FIFO_PTR_W = (FIFO_DEPTH <= 4) ? 2 : 3
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        run_en,
    input  wire [15:0] global_cyc,

    // Host SRAM load port (active when !run_en)
    input  wire        host_sram_we,
    input  wire [ADDR_W-1:0] host_sram_addr,
    input  wire [31:0] host_sram_din,

    // Host FIFO ports
    input  wire        host_tx_we,
    input  wire [7:0]  host_tx_din,
    input  wire        host_rx_re,
    output wire [7:0]  host_rx_dout,
    output wire        tx_empty,
    output wire        rx_full,

    // Crossbar & events
    input  wire [7:0]  evt_in,
    output reg  [7:0]  evt_set,
    output reg  [7:0]  evt_clr,
    input  wire        xbar_in_valid,
    input  wire [15:0] xbar_in_data,
    output reg         xbar_in_ack,
    output reg         xbar_out_valid,
    output reg  [2:0]  xbar_out_dst,
    output reg  [15:0] xbar_out_data,

    // Pin interface (8-bit lane view)
    input  wire [7:0]  pin_in,
    output reg  [7:0]  pin_out,
    output reg  [7:0]  pin_oe,

    // Status
    output reg         halted,
    output reg         trapped,
    output reg  [7:0]  trap_code,
    output wire [ADDR_W-1:0] pc_dbg
);
    `include "chronos_isa_defs.svh"

    // ---- Pipeline registers ----
    reg [ADDR_W-1:0] pc_q;
    reg [31:0]       ir_q;
    reg              ir_valid_q;
    reg [4:0]        delay_cnt_q;
    reg              flush_q;

    // ---- Core state ----
    reg [15:0] r_q [0:3];
    reg [31:0] osr_q;
    reg [31:0] isr_q;
    reg [5:0]  osr_cnt_q;
    reg [5:0]  isr_cnt_q;
    reg [15:0] deadline_q;
    reg [15:0] edge_delta_q;
    reg [15:0] nco_acc_q;
    reg [15:0] nco_inc_q;
    reg [15:0] lut16_q;
    reg        line_prev_q;
    reg        rlc_en_q;
    reg        rlc_target_q;
    reg [2:0]  rlc_thresh_q;
    reg [2:0]  rlc_cnt_q;
    reg        rlc_hit_q;
    reg [31:0] lfsr_q;
    reg [31:0] crc_poly_q;
    reg [4:0]  crc_width_q;
    reg [7:0]  od_mask_q;
    reg [ADDR_W-1:0] loop_start_q;
    reg [ADDR_W-1:0] loop_end_q;
    reg [15:0] loop_cnt_q;
    reg        loop_active_q;
    reg [ADDR_W-1:0] ret_stack_q [0:3];
    reg [1:0]  sp_q;
    reg        flag_z_q, flag_c_q, flag_n_q, flag_to_q, flag_arb_q;

    // ---- Parameterized TX / RX FIFOs ----
    reg [7:0] tx_mem [0:FIFO_DEPTH-1];
    reg [7:0] rx_mem [0:FIFO_DEPTH-1];
    reg [FIFO_PTR_W-1:0] tx_wr_q, tx_rd_q, rx_wr_q, rx_rd_q;
    reg [FIFO_PTR_W:0]   tx_cnt_q, rx_cnt_q;

    assign tx_empty     = (tx_cnt_q == 0);
    assign rx_full      = (rx_cnt_q == FIFO_DEPTH[FIFO_PTR_W:0]);
    assign host_rx_dout = rx_mem[rx_rd_q];
    assign pc_dbg       = pc_q;

    // ---- SRAM macro (or abstracted single-word stub under FORMAL) ----
    wire [31:0] sram_dout;
    wire        sram_wen = (!run_en) & host_sram_we;
    wire        sram_ren = run_en & !halted & !flush_q & (delay_cnt_q == 5'd0);
    wire [ADDR_W-1:0] sram_addr = run_en ? pc_q : host_sram_addr;

`ifdef FORMAL
    // Abstract free instruction stream for unbounded IC3/PDR safety proofs
    (* anyseq *) wire [31:0] f_ir;
    assign sram_dout = f_ir;
`else
    generate
        if (SRAM_DEPTH == 256) begin : g_sram_256
            RM_IHPSG13_1P_256x32_c2_bm_bist u_sram (
                .A_CLK(clk),
                .A_MEN(sram_wen | sram_ren),
                .A_WEN(sram_wen),
                .A_REN(sram_ren),
                .A_ADDR(sram_addr),
                .A_DIN(host_sram_din),
                .A_DLY(1'b0),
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
        end else begin : g_sram_512
            RM_IHPSG13_1P_512x32_c2_bm_bist u_sram (
                .A_CLK(clk),
                .A_MEN(sram_wen | sram_ren),
                .A_WEN(sram_wen),
                .A_REN(sram_ren),
                .A_ADDR(sram_addr),
                .A_DIN(host_sram_din),
                .A_DLY(1'b0),
                .A_DOUT(sram_dout),
                .A_BM(32'hFFFF_FFFF),
                .A_BIST_CLK(1'b0),
                .A_BIST_EN(1'b0),
                .A_BIST_MEN(1'b0),
                .A_BIST_WEN(1'b0),
                .A_BIST_REN(1'b0),
                .A_BIST_ADDR(9'd0),
                .A_BIST_DIN(32'd0),
                .A_BIST_BM(32'd0)
            );
        end
    endgenerate
`endif

    // ---- Decode fields ----
    wire [3:0] op       = ir_q[OP_MSB:OP_LSB];
    wire [2:0] sub      = ir_q[SUB_MSB:SUB_LSB];
    wire [2:0] rd       = ir_q[RD_MSB:RD_LSB];
    wire [2:0] rs       = ir_q[RS_MSB:RS_LSB];
    wire       side_en  = ir_q[SIDE_EN_BIT];
    wire [3:0] side_val = ir_q[SIDE_VAL_MSB:SIDE_VAL_LSB];
    wire [4:0] delay_f  = ir_q[DELAY_MSB:DELAY_LSB];
    wire [8:0] imm9     = ir_q[IMM9_MSB:IMM9_LSB];

    // ---- Source operand mux ----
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

    // ---- 16-bit ALU ----
    reg [16:0] alu_res;
    wire [15:0] alu_b = (op == OP_ALU_I) ? {8'd0, imm9[7:0]} : rs_val;
    wire [2:0]  alu_fn = (op == OP_ALU_I) ? sub : sub;
    always @(*) begin
        alu_res = 17'd0;
        case (alu_fn)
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

    // ---- Shift / Line-Code LUT / RLC / Universal GF(2) CRC ----
    wire shf_msb = imm9[3];
    wire shf_bit = shf_msb ? osr_q[7] : osr_q[0];
    wire [1:0] lut_idx = {line_prev_q, shf_bit};
    wire lut_out = lut16_q[{2'b00, lut_idx}];

    wire crc_in_bit = (op == OP_CRC_OP) ? (imm9[8] ? imm9[0] : rs_val[0]) :
                      (op == OP_SHIFT_IN) ? pin_in[imm9[6:4]] : shf_bit;
    wire crc_tap = (HAS_CRC32 != 0) ? lfsr_q[crc_width_q] : lfsr_q[15];
    wire crc_fb  = crc_tap ^ crc_in_bit;
    wire [31:0] crc_next = (HAS_CRC32 != 0) ?
        ({lfsr_q[30:0], 1'b0} ^ (crc_fb ? crc_poly_q : 32'd0)) :
        {16'd0, ({lfsr_q[14:0], 1'b0} ^ (crc_fb ? crc_poly_q[15:0] : 16'd0))};

    // ---- Zero-bubble hardware loop next-PC ----
    wire loop_wrap = loop_active_q && (pc_q == loop_end_q) && (loop_cnt_q > 16'd1);
    wire [ADDR_W-1:0] next_pc_seq = loop_wrap ? loop_start_q : (pc_q + {{(ADDR_W-1){1'b0}}, 1'b1});

    // ---- Open-drain safe pin output helper ----
    function automatic [1:0] od_clamp(input logic is_od, input logic val);
        begin
            // returns {oe, out}; when is_od==1, out is ALWAYS 0!
            od_clamp = is_od ? {~val, 1'b0} : {1'b1, val};
        end
    endfunction

    // ---- Sequential state update ----
    integer k;
    reg [7:0] next_out;
    reg [7:0] next_oe;
    reg [1:0] clamped;

    always @(posedge clk) begin
        if (!rst_n) begin
            pc_q          <= {ADDR_W{1'b0}};
            ir_q          <= 32'd0;
            ir_valid_q    <= 1'b0;
            delay_cnt_q   <= 5'd0;
            flush_q       <= 1'b0;
            for (k = 0; k < 4; k = k + 1) begin
                r_q[k] <= 16'd0;
                ret_stack_q[k] <= {ADDR_W{1'b0}};
            end
            osr_q         <= 32'd0;
            isr_q         <= 32'd0;
            osr_cnt_q     <= 6'd0;
            isr_cnt_q     <= 6'd0;
            deadline_q    <= 16'd0;
            edge_delta_q  <= 16'd0;
            nco_acc_q     <= 16'd0;
            nco_inc_q     <= 16'd0;
            lut16_q       <= 16'h000A;
            line_prev_q   <= 1'b0;
            rlc_en_q      <= 1'b0;
            rlc_target_q  <= 1'b1;
            rlc_thresh_q  <= 3'd6;
            rlc_cnt_q     <= 3'd0;
            rlc_hit_q     <= 1'b0;
            lfsr_q        <= 32'hFFFF_FFFF;
            crc_poly_q    <= 32'h04C1_1DB7;
            crc_width_q   <= 5'd31;
            od_mask_q     <= 8'd0;
            loop_start_q  <= {ADDR_W{1'b0}};
            loop_end_q    <= {ADDR_W{1'b0}};
            loop_cnt_q    <= 16'd0;
            loop_active_q <= 1'b0;
            sp_q          <= 2'd0;
            flag_z_q      <= 1'b0;
            flag_c_q      <= 1'b0;
            flag_n_q      <= 1'b0;
            flag_to_q     <= 1'b0;
            flag_arb_q    <= 1'b0;
            pin_out       <= 8'd0;
            pin_oe        <= 8'd0;
            halted        <= 1'b0;
            trapped       <= 1'b0;
            trap_code     <= 8'd0;
            evt_set       <= 8'd0;
            evt_clr       <= 8'd0;
            xbar_in_ack   <= 1'b0;
            xbar_out_valid<= 1'b0;
            xbar_out_dst  <= 3'd0;
            xbar_out_data <= 16'd0;
            tx_wr_q       <= {FIFO_PTR_W{1'b0}};
            tx_rd_q       <= {FIFO_PTR_W{1'b0}};
            tx_cnt_q      <= {(FIFO_PTR_W+1){1'b0}};
            rx_wr_q       <= {FIFO_PTR_W{1'b0}};
            rx_rd_q       <= {FIFO_PTR_W{1'b0}};
            rx_cnt_q      <= {(FIFO_PTR_W+1){1'b0}};
            for (k = 0; k < FIFO_DEPTH; k = k + 1) begin
                tx_mem[k] <= 8'd0;
                rx_mem[k] <= 8'd0;
            end
        end else begin
            evt_set       <= 8'd0;
            evt_clr       <= 8'd0;
            xbar_in_ack   <= 1'b0;
            xbar_out_valid<= 1'b0;

            // Host FIFO push/pop
            if (host_tx_we && tx_cnt_q < FIFO_DEPTH[FIFO_PTR_W:0]) begin
                tx_mem[tx_wr_q] <= host_tx_din;
                tx_wr_q         <= tx_wr_q + {{(FIFO_PTR_W-1){1'b0}}, 1'b1};
                tx_cnt_q        <= tx_cnt_q + {{FIFO_PTR_W{1'b0}}, 1'b1};
            end
            if (host_rx_re && rx_cnt_q > 0) begin
                rx_rd_q  <= rx_rd_q + {{(FIFO_PTR_W-1){1'b0}}, 1'b1};
                rx_cnt_q <= rx_cnt_q - {{FIFO_PTR_W{1'b0}}, 1'b1};
            end

            // Keep open-drain invariant strictly enforced even across idle cycles
            next_out = pin_out & ~od_mask_q;
            next_oe  = pin_oe;

            if (run_en && !halted) begin
                if (flush_q) begin
                    flush_q    <= 1'b0;
                    ir_valid_q <= 1'b0;
                    ir_q       <= sram_dout;
                    pc_q       <= next_pc_seq;
                end else if (delay_cnt_q != 5'd0) begin
                    delay_cnt_q <= delay_cnt_q - 5'd1;
                end else begin
                    // Fetch stage advances into IR
                    ir_q       <= sram_dout;
                    ir_valid_q <= 1'b1;

                    if (ir_valid_q) begin
                        // Disjoint side-set drives pins [4:1]
                        if (side_en) begin
                            for (k = 0; k < 4; k = k + 1) begin
                                clamped = od_clamp(od_mask_q[k+1], side_val[k]);
                                next_oe[k+1]  = clamped[1];
                                next_out[k+1] = clamped[0];
                            end
                        end

                        delay_cnt_q <= delay_f;

                        // Execute major opcode
                        case (op)
                            OP_PIN_OP: begin
                                case (sub)
                                    SUB_PIN_SET: begin
                                        for (k = 0; k < 4; k = k + 1) begin
                                            clamped = od_clamp(od_mask_q[k], imm9[8] ? rs_val[k] : imm9[k]);
                                            next_oe[k]  = clamped[1];
                                            next_out[k] = clamped[0];
                                        end
                                    end
                                    SUB_PIN_OE: begin
                                        next_oe[3:0] = imm9[8] ? rs_val[3:0] : imm9[3:0];
                                        next_out = next_out & ~od_mask_q;
                                    end
                                    SUB_PIN_GET: begin
                                        if (rd < 3'd4) r_q[rd[1:0]] <= {15'd0, pin_in[imm9[2:0]]};
                                    end
                                    SUB_ARB_CHECK: begin
                                        if (!pin_oe[imm9[2:0]] && !pin_in[imm9[2:0]]) flag_arb_q <= 1'b1;
                                    end
                                    default: begin
                                        clamped = od_clamp(od_mask_q[imm9[2:0]], lut_out);
                                        next_oe[imm9[2:0]]  = clamped[1];
                                        next_out[imm9[2:0]] = clamped[0];
                                        line_prev_q <= lut_out;
                                    end
                                endcase
                                pc_q <= next_pc_seq;
                            end

                            OP_SHIFT_OUT: begin
                                osr_q     <= shf_msb ? {osr_q[30:0], 1'b0} : {1'b0, osr_q[31:1]};
                                osr_cnt_q <= (osr_cnt_q > 0) ? (osr_cnt_q - 6'd1) : 6'd0;
                                if (sub == SUB_SHF_LUT || sub == SUB_SHF_LUT_CRC || sub == SUB_SHF_LUT_STUFF) begin
                                    clamped = od_clamp(od_mask_q[imm9[6:4]], lut_out);
                                    next_oe[imm9[6:4]]  = clamped[1];
                                    next_out[imm9[6:4]] = clamped[0];
                                    line_prev_q <= lut_out;
                                    if (rlc_en_q) begin
                                        if (shf_bit == rlc_target_q) begin
                                            if (rlc_cnt_q < 3'd7) rlc_cnt_q <= rlc_cnt_q + 3'd1;
                                            if (rlc_cnt_q + 3'd1 >= rlc_thresh_q) rlc_hit_q <= 1'b1;
                                        end else begin
                                            rlc_cnt_q <= 3'd0;
                                        end
                                    end
                                end else begin
                                    clamped = od_clamp(od_mask_q[0], shf_bit);
                                    next_oe[0]  = clamped[1];
                                    next_out[0] = clamped[0];
                                end
                                if (sub == SUB_SHF_LUT_CRC || sub == SUB_SHF_RAW_CRC) begin
                                    lfsr_q <= crc_next;
                                end
                                pc_q <= next_pc_seq;
                            end

                            OP_SHIFT_IN: begin
                                isr_q     <= shf_msb ? {isr_q[30:0], pin_in[imm9[6:4]]} : {pin_in[imm9[6:4]], isr_q[31:1]};
                                isr_cnt_q <= isr_cnt_q + 6'd1;
                                if (sub == SUB_SHF_RAW_CRC) lfsr_q <= crc_next;
                                if (sub == SUB_SHF_RLC_CLR) begin
                                    rlc_cnt_q <= 3'd0;
                                    rlc_hit_q <= 1'b0;
                                end
                                if (sub == SUB_SHF_CLR_ISR) begin
                                    isr_q <= 32'd0;
                                    isr_cnt_q <= 6'd0;
                                end
                                pc_q <= next_pc_seq;
                            end

                            OP_FIFO_OP: begin
                                case (sub)
                                    SUB_FIFO_PULL: if (tx_cnt_q > 0) begin
                                        osr_q    <= {24'd0, tx_mem[tx_rd_q]};
                                        osr_cnt_q<= 6'd8;
                                        tx_rd_q  <= tx_rd_q + {{(FIFO_PTR_W-1){1'b0}}, 1'b1};
                                        tx_cnt_q <= tx_cnt_q - {{FIFO_PTR_W{1'b0}}, 1'b1};
                                    end
                                    SUB_FIFO_PUSH: if (rx_cnt_q < FIFO_DEPTH[FIFO_PTR_W:0]) begin
                                        rx_mem[rx_wr_q] <= isr_q[7:0];
                                        rx_wr_q         <= rx_wr_q + {{(FIFO_PTR_W-1){1'b0}}, 1'b1};
                                        rx_cnt_q        <= rx_cnt_q + {{FIFO_PTR_W{1'b0}}, 1'b1};
                                    end
                                    SUB_XBAR_SEND: begin
                                        xbar_out_valid <= 1'b1;
                                        xbar_out_dst   <= imm9[2:0];
                                        xbar_out_data  <= rs_val;
                                    end
                                    SUB_XBAR_RECV: if (xbar_in_valid) begin
                                        if (rd < 3'd4) r_q[rd[1:0]] <= xbar_in_data;
                                        xbar_in_ack <= 1'b1;
                                    end
                                    default: begin
                                        if (rd < 3'd4) r_q[rd[1:0]] <= {11'd0, xbar_in_valid, rx_full, (rx_cnt_q == 0), (tx_cnt_q == FIFO_DEPTH[FIFO_PTR_W:0]), tx_empty};
                                    end
                                endcase
                                pc_q <= next_pc_seq;
                            end

                            OP_ALU_R, OP_ALU_I: begin
                                flag_z_q <= (alu_res[15:0] == 16'd0);
                                flag_c_q <= alu_res[16];
                                flag_n_q <= alu_res[15];
                                if (sub != SUB_ALU_CMP) begin
                                    if (op == OP_ALU_I && sub == SUB_ALUI_MOVH) begin
                                        if (rd < 3'd4) r_q[rd[1:0]] <= {imm9[7:0], rd_val[7:0]};
                                    end else if (op == OP_ALU_I && sub == SUB_ALUI_MOVL) begin
                                        if (rd < 3'd4) r_q[rd[1:0]] <= {8'd0, imm9[7:0]};
                                    end else if (rd < 3'd4) begin
                                        r_q[rd[1:0]] <= alu_res[15:0];
                                    end else if (rd == REG_OSR) begin
                                        osr_q <= {16'd0, alu_res[15:0]};
                                    end else if (rd == REG_DEADLINE) begin
                                        deadline_q <= alu_res[15:0];
                                    end
                                end
                                pc_q <= next_pc_seq;
                            end

                            OP_MOV: begin
                                if (rd < 3'd4) begin
                                    case (sub)
                                        SUB_MOV_LD_CYC: r_q[rd[1:0]] <= global_cyc;
                                        SUB_MOV_LD_NCO: r_q[rd[1:0]] <= nco_acc_q;
                                        SUB_MOV_LD_RLC: r_q[rd[1:0]] <= {13'd0, rlc_cnt_q};
                                        SUB_MOV_LD_DL:  r_q[rd[1:0]] <= deadline_q;
                                        default:        r_q[rd[1:0]] <= rs_val;
                                    endcase
                                end else if (rd == REG_OSR) begin
                                    osr_q <= {16'd0, rs_val};
                                end
                                pc_q <= next_pc_seq;
                            end

                            OP_CRC_OP: begin
                                case (sub)
                                    SUB_CRC_POLY_LO: crc_poly_q[15:0]  <= rs_val;
                                    SUB_CRC_POLY_HI: if (HAS_CRC32 != 0) crc_poly_q[31:16] <= rs_val;
                                    SUB_CRC_SEED_LO: lfsr_q[15:0]      <= rs_val;
                                    SUB_CRC_SEED_HI: if (HAS_CRC32 != 0) lfsr_q[31:16] <= rs_val;
                                    SUB_CRC_STEP:    lfsr_q            <= crc_next;
                                    SUB_CRC_RD_LO:   if (rd < 3'd4) r_q[rd[1:0]] <= lfsr_q[15:0];
                                    SUB_CRC_RD_HI:   if (rd < 3'd4) r_q[rd[1:0]] <= lfsr_q[31:16];
                                    default:         crc_width_q       <= imm9[4:0];
                                endcase
                                pc_q <= next_pc_seq;
                            end

                            OP_CFG_LANE: begin
                                case (sub)
                                    SUB_CFG_LUT:   lut16_q <= rs_val;
                                    SUB_CFG_RLC:   begin
                                        rlc_thresh_q <= imm9[2:0];
                                        rlc_target_q <= imm9[3];
                                        rlc_en_q     <= imm9[4];
                                        rlc_cnt_q    <= 3'd0;
                                        rlc_hit_q    <= 1'b0;
                                    end
                                    SUB_CFG_OD:    begin
                                        od_mask_q <= imm9[7:0];
                                        next_out  = next_out & ~imm9[7:0];
                                    end
                                    SUB_CFG_NCO:   if (HAS_NCO != 0) nco_inc_q <= rs_val;
                                    SUB_CFG_FLAGS: begin
                                        flag_to_q  <= 1'b0;
                                        flag_arb_q <= 1'b0;
                                        rlc_hit_q  <= 1'b0;
                                    end
                                    default: begin end
                                endcase
                                pc_q <= next_pc_seq;
                            end

                            OP_LOOP_SET: begin
                                if (sub == SUB_LOOP_SET_IMM) begin
                                    loop_start_q  <= pc_q + {{(ADDR_W-1){1'b0}}, 1'b1};
                                    loop_end_q    <= imm9[ADDR_W-1:0];
                                    loop_cnt_q    <= rd_val;
                                    loop_active_q <= (rd_val != 16'd0);
                                end else if (sub == SUB_LOOP_CANCEL) begin
                                    loop_active_q <= 1'b0;
                                    loop_cnt_q    <= 16'd0;
                                end
                                pc_q <= next_pc_seq;
                            end

                            OP_JMP: begin
                                flush_q <= 1'b1;
                                case (sub)
                                    SUB_JMP_CALL: begin
                                        ret_stack_q[sp_q] <= pc_q + {{(ADDR_W-1){1'b0}}, 1'b1};
                                        sp_q <= sp_q + 2'd1;
                                        pc_q <= imm9[ADDR_W-1:0];
                                    end
                                    SUB_JMP_RET: begin
                                        sp_q <= sp_q - 2'd1;
                                        pc_q <= ret_stack_q[sp_q - 2'd1];
                                    end
                                    SUB_JMP_IND: pc_q <= rs_val[ADDR_W-1:0];
                                    default:     pc_q <= imm9[ADDR_W-1:0];
                                endcase
                            end

                            OP_BR_COND: begin
                                if ((sub == SUB_BR_BZ && flag_z_q) ||
                                    (sub == SUB_BR_BNZ && !flag_z_q) ||
                                    (sub == SUB_BR_BC && flag_c_q) ||
                                    (sub == SUB_BR_BRLC && rlc_hit_q) ||
                                    (sub == SUB_BR_BPIN_HI && pin_in[rd]) ||
                                    (sub == SUB_BR_BPIN_LO && !pin_in[rd])) begin
                                    pc_q    <= imm9[ADDR_W-1:0];
                                    flush_q <= 1'b1;
                                end else begin
                                    pc_q <= next_pc_seq;
                                end
                            end

                            OP_EVT_OP: begin
                                case (sub)
                                    SUB_EVT_TRIG:    evt_set    <= imm9[7:0];
                                    SUB_EVT_CLR:     evt_clr    <= imm9[7:0];
                                    SUB_EVT_SYNC_DL: deadline_q <= global_cyc + {7'd0, imm9};
                                    SUB_EVT_ADD_DL:  deadline_q <= deadline_q + {7'd0, imm9};
                                    default:         if (global_cyc >= deadline_q) flag_to_q <= 1'b1;
                                endcase
                                pc_q <= next_pc_seq;
                            end

                            OP_NCO_OP: begin
                                if (HAS_NCO != 0) begin
                                    if (sub == SUB_NCO_RESET) nco_acc_q <= 16'd0;
                                    else if (sub == SUB_NCO_TICK) {flag_c_q, nco_acc_q} <= {1'b0, nco_acc_q} + {1'b0, nco_inc_q};
                                    else if (sub == SUB_NCO_SET_INC) nco_inc_q <= rs_val;
                                end
                                pc_q <= next_pc_seq;
                            end

                            OP_HALT_TRAP: begin
                                if (sub == SUB_HALT) halted <= 1'b1;
                                else if (sub == SUB_TRAP) begin
                                    trapped   <= 1'b1;
                                    trap_code <= imm9[7:0];
                                    halted    <= 1'b1;
                                end
                            end

                            default: pc_q <= next_pc_seq;
                        endcase

                        // Hardware loop counter update (zero bubble!)
                        if (loop_wrap && op != OP_LOOP_SET) begin
                            loop_cnt_q <= loop_cnt_q - 16'd1;
                        end else if (loop_active_q && (pc_q == loop_end_q) && (loop_cnt_q <= 16'd1) && op != OP_LOOP_SET) begin
                            loop_active_q <= 1'b0;
                            loop_cnt_q    <= 16'd0;
                        end
                    end else begin
                        pc_q <= next_pc_seq;
                    end
                end
            end

            // Hardware-enforced final open-drain clamp (impossible to violate!)
            pin_out <= next_out & ~od_mask_q;
            pin_oe  <= next_oe;
        end
    end

`ifdef FORMAL
    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        if (f_past_valid) begin
            if (!$past(rst_n)) begin
                assert (pin_out == 8'd0);
                assert (pin_oe == 8'd0);
                assert (od_mask_q == 8'd0);
                assert (halted == 1'b0);
            end else begin
                // Unbounded safety invariant #1: ZERO open-drain contention across ALL 8 pins!
                assert ((od_mask_q & pin_out & pin_oe) == 8'd0);
            end

            // Reachability cover witnesses
            cover (rst_n && od_mask_q != 8'd0 && pin_oe != 8'd0);
            cover (rst_n && loop_active_q && loop_cnt_q > 16'd1);
            cover (rst_n && rlc_hit_q);
        end
    end
`endif
endmodule

`default_nettype wire
