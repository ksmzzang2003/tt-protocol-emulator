`timescale 1ns/1ps
`default_nettype none

// Chronos-TTA: 1-Instruction-Format Transport-Triggered Protocol Engine.
// Uniform 32-bit word layout (delay strictly in lower 16 bits for Meta-Lane synthesis):
//   [31:28] dst   : 0=NOP, 1..4=R0..R3, 5=PIN_OUT, 6=PIN_OE, 7=TX_XBAR,
//                   8=PC_BR (opt=DJNZ R3), 9=WAIT, 10=SHF_OUT, 11=SHF_IN,
//                   12=CRC_CFG, 13=LINE_CFG, 14=LOOP_NCO, 15=HALT_TRAP
//   [27:24] src   : 0=IMM11, 1..4=R0..R3, 5=R0+R1, 6=R0-R1, 7=R0^R1, 8=R0&R1,
//                   9=SH_MOVH, 10=PIN_IN, 11=RX_XBAR, 12=CRC, 13=LINE,
//                   14=TIME, 15=STAT
//   [23]    cond  : 1=guard move on flag_z_q (inverted by cinv)
//   [22]    cinv  : 1=invert guard (!flag_z_q)
//   [21]    side  : 1=apply sval[3:0] to pin_out[3:0] (before dst pin write)
//   [20:17] sval  : 4-bit side-set pin value
//   [16]    opt   : opcode modifier (byte-mode, DJNZ, MOVH, WAIT_AT, seed_hi, CRC_STEP, etc.)
//   [15:11] delay : 0..31 stall cycles after execute (zero-bubble branch hiding for delay >= 1)
//   [10:0]  imm11 : 11-bit immediate / sub-field
module chronos_tta_lane #(
    parameter bit PIPE_IR    = 1'b1,
    parameter int FIFO_DEPTH = 16,
    parameter int FIFO_PTR_W = 4
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        lane_rst,
    input  wire        run_en,
    input  wire [15:0] global_cyc,

    // Host SRAM interface (active when !run_en)
    input  wire        host_sram_we,
    input  wire        host_sram_re,
    input  wire [7:0]  host_sram_addr,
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

    // Pin interface
    input  wire [7:0]  pin_in,
    output reg  [7:0]  pin_out,
    output reg  [7:0]  pin_oe,
    output wire [7:0]  od_mask_out,

    // Status & debug
    output reg         halted,
    output reg         trapped,
    output reg  [7:0]  trap_code,
    output wire [7:0]  pc_dbg,
    output wire [7:0]  status_byte
);
    // ---- Core sequential state ----
    reg [7:0]  pc_q, fetch_pc_q, sram_pc_q;
    reg [7:0]  od_mask_q, prev_pin_q;
    reg [7:0]  floop_s_q, floop_e_q, floop_c_q;
    reg [15:0] r0_q, r1_q, r2_q, r3_q;
    reg [15:0] lut16_q, last_edge_q, delta_q, nco_acc_q, nco_inc_q;
    reg [31:0] lfsr_q, poly_q, ir_q;
    reg [4:0]  dly_q, crc_wm1_q;
    reg [2:0]  rlc_cnt_q, rlc_thr_q;
    reg        crc_refl_q, line_p_q, line_s1_q, rlc_hit_q, rlc_en_q, rlc_tgt_q;
    reg        flag_z_q, floop_en_q, ir_v_q, sram_pend_q;

    // ---- Instruction fields (pure registered decode when PIPE_IR=1) ----
    wire [31:0] sram_dout;
    wire [31:0] ir      = PIPE_IR ? ir_q : sram_dout;
    wire [3:0]  dst     = ir[31:28];
    wire [3:0]  src     = ir[27:24];
    wire        cond    = ir[23];
    wire        cinv    = ir[22];
    wire        side_en = ir[21];
    wire [3:0]  sval    = ir[20:17];
    wire        opt     = ir[16];
    wire [4:0]  delay   = ir[15:11];
    wire [10:0] imm11   = ir[10:0];

    // ---- FIFOs ----
    wire [7:0] tx_dout;
    wire       tx_rd_en, rx_wr_en;
    wire [7:0] rx_din;
    chronos_fifo #(.WIDTH(8), .DEPTH(FIFO_DEPTH), .PTR_W(FIFO_PTR_W), .ALLOW_SIMUL_FULL_PUSH(0)) u_tx (
        .clk(clk), .rst_n(rst_n), .clr(lane_rst), .wr_en(host_tx_we), .din(host_tx_din),
        .rd_en(tx_rd_en), .dout(tx_dout), .full(tx_full), .empty(tx_empty), .count()
    );
    chronos_fifo #(.WIDTH(8), .DEPTH(FIFO_DEPTH), .PTR_W(FIFO_PTR_W), .ALLOW_SIMUL_FULL_PUSH(0)) u_rx (
        .clk(clk), .rst_n(rst_n), .clr(lane_rst), .wr_en(rx_wr_en), .din(rx_din),
        .rd_en(host_rx_re), .dout(host_rx_dout), .full(rx_full), .empty(rx_empty), .count()
    );

    // ---- Source mux (16 uniform sources) ----
    wire sel_pin_lo  = pin_in[imm11[2:0]];
    wire sel_pp_lo   = prev_pin_q[imm11[2:0]];
    wire sel_shf_pin = pin_in[imm11[6:4]];

    reg [15:0] src_val;
    always @(*) begin
        case (src)
            4'd0:    src_val = {5'd0, imm11};
            4'd1:    src_val = r0_q;
            4'd2:    src_val = r1_q;
            4'd3:    src_val = r2_q;
            4'd4:    src_val = r3_q;
            4'd5:    src_val = r0_q + r1_q;
            4'd6:    src_val = r0_q - r1_q;
            4'd7:    src_val = r0_q ^ r1_q;
            4'd8:    src_val = r0_q & r1_q;
            4'd9:    src_val = opt ? {imm11[7:0], r0_q[7:0]}
                                   : (imm11[0] ? {r0_q[14:0], 1'b0} : {1'b0, r0_q[15:1]});
            4'd10:   src_val = opt ? {8'd0, pin_in} : {15'd0, sel_pin_lo};
            4'd11:   src_val = imm11[0] ? xbar_in_data : {8'd0, tx_dout};
            4'd12:   src_val = imm11[0] ? lfsr_q[31:16] : lfsr_q[15:0];
            4'd13:   src_val = {10'd0, line_p_q, line_s1_q, rlc_hit_q, rlc_cnt_q};
            4'd14:   src_val = imm11[0] ? delta_q : global_cyc;
            default: src_val = {11'd0, xbar_in_valid, rx_full, rx_empty, tx_full, tx_empty};
        endcase
    end

    // ---- 4-state universal Mealy line unit + factored single-XOR CRC32 ----
    wire       shf_out_bit = imm11[0] ? r0_q[7] : r0_q[0];
    wire       line_in     = (dst == 4'd11) ? sel_shf_pin : shf_out_bit;
    wire       line_out, line_np, line_ns1, line_nhit;
    wire [2:0] line_ncnt;
    chronos_line_unit u_line (
        .lut16(lut16_q), .state_hi(line_s1_q), .prev_state(line_p_q), .in_bit(line_in),
        .rlc_en(rlc_en_q), .rlc_target(rlc_tgt_q), .rlc_thresh(rlc_thr_q), .rlc_cnt(rlc_cnt_q), .rlc_hit(rlc_hit_q),
        .out_bit(line_out), .next_prev(line_np), .next_state_hi(line_ns1), .next_rlc_cnt(line_ncnt), .next_rlc_hit(line_nhit)
    );

    wire [15:0] cfg_val = (src == 4'd0) ? {7'd0, imm11[10:2]} : src_val;
    wire        bit_val = (src == 4'd0) ? imm11[3] : src_val[0];
    wire [15:0] nco_val = (src == 4'd0) ? {6'd0, imm11[10:1]} : src_val;

    wire crc_in_bit = (dst == 4'd12) ? cfg_val[0]
                    : (dst == 4'd11) ? (imm11[1] ? line_out : sel_shf_pin)
                    : shf_out_bit;
    wire [31:0] crc_next;
    chronos_crc32 u_crc (
        .lfsr_in(lfsr_q), .poly(poly_q), .width_m1(crc_wm1_q), .reflect(crc_refl_q),
        .in_bit(crc_in_bit), .lfsr_out(crc_next)
    );

    // ---- Wait / NCO / Guard / Execute control ----
    wire [16:0] nco_sum  = {1'b0, nco_acc_q} + {1'b0, nco_inc_q};
    // Compare deadline directly against r0_q (avoids chaining r0+/-r1 adder into subtractor -> exec_now!)
    wire [15:0] dl_diff  = global_cyc - r0_q;
    wire        edge_hit = (imm11[4:3] == 2'd0) ? (!sel_pp_lo && sel_pin_lo) :
                           (imm11[4:3] == 2'd1) ? (sel_pp_lo && !sel_pin_lo) :
                                                  (sel_pp_lo != sel_pin_lo);
    wire        wait_blk = (dst == 4'd9) && (
                               (imm11[9:8] == 2'd0) ? !edge_hit :
                               (imm11[9:8] == 2'd1) ? (sel_pin_lo != imm11[3]) :
                               (imm11[9:8] == 2'd2) ? ((evt_in & imm11[7:0]) == 8'd0) :
                               (opt ? dl_diff[15] : !nco_sum[16])
                           );
    wire        rx_blk   = (src == 4'd11) && !imm11[1] && (imm11[0] ? !xbar_in_valid : tx_empty);

    wire        pipe_ok  = !PIPE_IR || ir_v_q;
    wire        active   = run_en && !halted && !trapped && pipe_ok;
    wire        guard_ok = !cond || (cinv ? !flag_z_q : flag_z_q);
    wire        exec_now = active && (dly_q == 5'd0) && !(guard_ok && (wait_blk || rx_blk));
    wire        do_move  = exec_now && guard_ok;

    wire        br_taken    = do_move && (dst == 4'd8) && (!opt || (r3_q != 16'd1));
    wire        br_imm_fast = PIPE_IR && br_taken && (src == 4'd0);
    wire        loop_cmd    = do_move && (dst == 4'd14) && !imm11[0] && (src_val[7:0] > 8'd1);
    wire [7:0]  pc_plus1    = pc_q + 8'd1;
    wire        loop_1w_hit = PIPE_IR && loop_cmd && (imm11[8:1] == pc_plus1);
    wire        loop_2w_hit = PIPE_IR && loop_cmd && (imm11[8:1] == (pc_q + 8'd2));
    wire        halt_cmd    = do_move && (dst == 4'd15);

    // ---- SRAM fetch interface (pure direct FF load sram_dout -> ir_q when PIPE_IR=1) ----
    wire        load_ir    = !ir_v_q || exec_now;
    wire        sram_issue = run_en && !halted && !trapped && (!sram_pend_q || load_ir || br_imm_fast);
    wire [7:0]  pipe_addr  = br_imm_fast ? imm11[7:0]
                           : loop_1w_hit ? pc_plus1
                           : fetch_pc_q;
    wire [7:0]  sram_addr  = run_en ? (PIPE_IR ? pipe_addr : pc_q) : host_sram_addr;
    wire        sram_ren   = run_en ? (PIPE_IR ? sram_issue : 1'b1) : host_sram_re;

    RM_IHPSG13_1P_256x32_c2_bm_bist u_sram (
        .A_CLK(clk), .A_MEN(1'b1), .A_WEN(run_en ? 1'b0 : host_sram_we), .A_REN(sram_ren),
        .A_ADDR(sram_addr), .A_DIN(host_sram_din), .A_DLY(1'b1), .A_DOUT(sram_dout),
        .A_BM(32'hFFFF_FFFF), .A_BIST_CLK(1'b0), .A_BIST_EN(1'b0), .A_BIST_MEN(1'b0),
        .A_BIST_WEN(1'b0), .A_BIST_REN(1'b0), .A_BIST_ADDR(8'd0), .A_BIST_DIN(32'd0), .A_BIST_BM(32'd0)
    );
    assign host_sram_dout = sram_dout;
    assign od_mask_out    = od_mask_q;
    assign pc_dbg         = pc_q;
    assign status_byte    = {3'b000, rlc_hit_q, !tx_empty, !rx_empty, trapped, halted};

    // ---- FIFO / XBAR strobes ----
    assign tx_rd_en = do_move && (src == 4'd11) && !imm11[0] && !tx_empty;
    assign rx_wr_en = do_move && (dst == 4'd7) && !imm11[3] && !rx_full;
    assign rx_din   = src_val[7:0];

    // ---- Pin output & combinational next-cycle open-drain clamping ----
    reg [7:0] raw_out, raw_oe;
    wire [7:0] shf_out_mask = 8'h01 << imm11[6:4];
    wire [7:0] lo_pin_mask  = 8'h01 << imm11[2:0];
    wire       shf_drv_bit  = imm11[1] ? line_out : shf_out_bit;
    wire       shf_in_bit   = imm11[1] ? line_out : sel_shf_pin;
    // Logical pin value preserves released open-drain pins (od_mask & !pin_oe) as 1!
    wire [7:0] logical_out  = (pin_out & ~od_mask_q) | (~pin_oe & od_mask_q);
    always @(*) begin
        raw_out = logical_out;
        raw_oe  = pin_oe;
        // Side-set applies first so explicit dst pin writes (e.g. SHF_OUT MOSI) are never clobbered.
        if (do_move && side_en) raw_out[3:0] = sval;
        if (do_move && dst == 4'd5)
            raw_out = opt ? src_val[7:0] : ((raw_out & ~lo_pin_mask) | ({7'd0, bit_val} << imm11[2:0]));
        if (do_move && dst == 4'd6)
            raw_oe  = opt ? src_val[7:0] : ((raw_oe  & ~lo_pin_mask) | ({7'd0, bit_val} << imm11[2:0]));
        if (do_move && dst == 4'd10)
            raw_out = (raw_out & ~shf_out_mask) | ({7'd0, shf_drv_bit} << imm11[6:4]);
    end
    wire [7:0] next_od_mask = (do_move && dst == 4'd13 && imm11[1:0] == 2'd1) ? cfg_val[7:0] : od_mask_q;
    wire [7:0] safe_out     = raw_out & ~next_od_mask;
    wire [7:0] safe_oe      = (raw_oe & ~next_od_mask) | (next_od_mask & ~raw_out);

    // ---- Next sequential PC helper ----
    wire [7:0] seq_fetch_next = (floop_en_q && (fetch_pc_q == floop_e_q)) ? floop_s_q : (fetch_pc_q + 8'd1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc_q <= 8'd0; fetch_pc_q <= 8'd0; sram_pc_q <= 8'd0;
            dly_q <= 5'd0; ir_q <= 32'd0; ir_v_q <= 1'b0; sram_pend_q <= 1'b0;
            r0_q <= 16'd0; r1_q <= 16'd0; r2_q <= 16'd0; r3_q <= 16'd0;
            od_mask_q <= 8'd0; lut16_q <= 16'h000A; prev_pin_q <= 8'd0;
            last_edge_q <= 16'd0; delta_q <= 16'd0; nco_acc_q <= 16'd0; nco_inc_q <= 16'd0;
            lfsr_q <= 32'hFFFF_FFFF; poly_q <= 32'h04C1_1DB7; crc_wm1_q <= 5'd31; crc_refl_q <= 1'b0;
            line_p_q <= 1'b0; line_s1_q <= 1'b0; rlc_cnt_q <= 3'd0; rlc_hit_q <= 1'b0;
            rlc_en_q <= 1'b0; rlc_tgt_q <= 1'b0; rlc_thr_q <= 3'd0; flag_z_q <= 1'b0;
            floop_en_q <= 1'b0; floop_s_q <= 8'd0; floop_e_q <= 8'd0; floop_c_q <= 8'd0;
            pin_out <= 8'd0; pin_oe <= 8'd0; evt_set <= 8'd0; evt_clr <= 8'd0;
            xbar_in_ack <= 1'b0; xbar_out_valid <= 1'b0; xbar_out_dst <= 3'd0; xbar_out_data <= 16'd0;
            halted <= 1'b0; trapped <= 1'b0; trap_code <= 8'd0;
        end else if (lane_rst) begin
            pc_q <= 8'd0; fetch_pc_q <= 8'd0; sram_pc_q <= 8'd0;
            dly_q <= 5'd0; ir_q <= 32'd0; ir_v_q <= 1'b0; sram_pend_q <= 1'b0;
            od_mask_q <= 8'd0; lut16_q <= 16'h000A; prev_pin_q <= 8'd0;
            line_p_q <= 1'b0; line_s1_q <= 1'b0; rlc_cnt_q <= 3'd0; rlc_hit_q <= 1'b0;
            floop_en_q <= 1'b0; floop_c_q <= 8'd0;
            pin_out <= 8'd0; pin_oe <= 8'd0;
            evt_set <= 8'd0; evt_clr <= 8'd0; xbar_in_ack <= 1'b0; xbar_out_valid <= 1'b0;
            halted <= 1'b0; trapped <= 1'b0; trap_code <= 8'd0;
        end else begin
            evt_set <= 8'd0; evt_clr <= 8'd0; xbar_in_ack <= 1'b0; xbar_out_valid <= 1'b0;
            if (trapped) begin
                pin_out <= 8'd0; pin_oe <= 8'd0;
                ir_v_q <= 1'b0; sram_pend_q <= 1'b0;
            end else if (!run_en || halted) begin
                if (PIPE_IR) begin
                    ir_v_q      <= 1'b0;
                    sram_pend_q <= 1'b0;
                    fetch_pc_q  <= pc_q;
                end
            end else begin
                prev_pin_q <= pin_in;

                // ---- Pipeline fetch & IR refill ----
                if (PIPE_IR) begin
                    if (br_imm_fast) begin
                        ir_v_q      <= 1'b0;
                        sram_pend_q <= 1'b1;
                        sram_pc_q   <= imm11[7:0];
                        fetch_pc_q  <= imm11[7:0] + 8'd1;
                        pc_q        <= imm11[7:0];
                    end else if (br_taken) begin
                        ir_v_q      <= 1'b0;
                        sram_pend_q <= 1'b0;
                        fetch_pc_q  <= src_val[7:0];
                        pc_q        <= src_val[7:0];
                    end else if (halt_cmd) begin
                        ir_v_q      <= 1'b0;
                        sram_pend_q <= 1'b0;
                    end else if (sram_issue) begin
                        if (load_ir && sram_pend_q) begin
                            ir_q   <= sram_dout;
                            ir_v_q <= 1'b1;
                            pc_q   <= sram_pc_q;
                        end
                        sram_pend_q <= 1'b1;
                        sram_pc_q   <= pipe_addr;
                        if (loop_cmd) begin
                            floop_s_q <= pc_plus1;
                            floop_e_q <= imm11[8:1];
                            if (loop_1w_hit) begin
                                if (src_val[7:0] == 8'd2) begin
                                    floop_en_q <= 1'b0; floop_c_q <= 8'd0; fetch_pc_q <= pc_q + 8'd2;
                                end else if (src_val[7:0] == 8'd3) begin
                                    floop_en_q <= 1'b0; floop_c_q <= 8'd0; fetch_pc_q <= pc_plus1;
                                end else begin
                                    floop_en_q <= 1'b1; floop_c_q <= src_val[7:0] - 8'd3; fetch_pc_q <= pc_plus1;
                                end
                            end else if (loop_2w_hit) begin
                                if (src_val[7:0] == 8'd2) begin
                                    floop_en_q <= 1'b0; floop_c_q <= 8'd0; fetch_pc_q <= pc_plus1;
                                end else begin
                                    floop_en_q <= 1'b1; floop_c_q <= src_val[7:0] - 8'd2; fetch_pc_q <= pc_plus1;
                                end
                            end else begin
                                floop_en_q <= 1'b1;
                                floop_c_q  <= src_val[7:0] - 8'd1;
                                fetch_pc_q <= fetch_pc_q + 8'd1;
                            end
                        end else begin
                            if (floop_en_q && (fetch_pc_q == floop_e_q)) begin
                                fetch_pc_q <= floop_s_q;
                                if (floop_c_q > 8'd1) floop_c_q <= floop_c_q - 8'd1;
                                else begin floop_en_q <= 1'b0; floop_c_q <= 8'd0; end
                            end else begin
                                fetch_pc_q <= seq_fetch_next;
                            end
                        end
                    end
                end

                // ---- Execute stage ----
                if (PIPE_IR && !ir_v_q) begin
                    // Initial / branch-flush fill cycle (dly_q preserved so branch delay==1 hides bubble!)
                end else if (dly_q != 5'd0) begin
                    dly_q <= dly_q - 5'd1;
                end else if (exec_now) begin
                    if (br_imm_fast)      dly_q <= (delay >= 5'd1) ? (delay - 5'd1) : 5'd0;
                    else if (br_taken)    dly_q <= (delay >= 5'd2) ? (delay - 5'd2) : 5'd0;
                    else                  dly_q <= delay;

                    pin_out <= safe_out;
                    pin_oe  <= safe_oe;

                    if (do_move) begin
                        if (src == 4'd11 && imm11[0]) xbar_in_ack <= 1'b1;
                        case (dst)
                            4'd1: begin r0_q <= src_val; flag_z_q <= (src_val == 16'd0); end
                            4'd2: begin r1_q <= src_val; flag_z_q <= (src_val == 16'd0); end
                            4'd3: begin r2_q <= src_val; flag_z_q <= (src_val == 16'd0); end
                            4'd4: begin r3_q <= src_val; flag_z_q <= (src_val == 16'd0); end
                            4'd7: if (imm11[3]) begin
                                xbar_out_valid <= 1'b1;
                                xbar_out_dst   <= imm11[2:0];
                                xbar_out_data  <= src_val;
                            end
                            4'd8: if (opt) begin
                                r3_q     <= r3_q - 16'd1;
                                flag_z_q <= (r3_q == 16'd1);
                            end
                            4'd9: if (imm11[9:8] == 2'd0) begin
                                delta_q     <= global_cyc - last_edge_q;
                                last_edge_q <= global_cyc;
                            end else if (imm11[9:8] == 2'd3 && !opt) begin
                                nco_acc_q <= nco_sum[15:0];
                            end
                            4'd10: begin
                                r0_q <= imm11[0] ? {r0_q[14:0], 1'b0} : {1'b0, r0_q[15:1]};
                                if (imm11[1]) begin
                                    line_p_q <= line_np; line_s1_q <= line_ns1;
                                    rlc_cnt_q <= line_ncnt; rlc_hit_q <= line_nhit;
                                end
                                if (imm11[2]) lfsr_q <= crc_next;
                            end
                            4'd11: begin
                                r0_q <= imm11[0] ? {r0_q[14:0], shf_in_bit} : {shf_in_bit, r0_q[15:1]};
                                if (imm11[1]) begin
                                    line_p_q <= line_np; line_s1_q <= line_ns1;
                                    rlc_cnt_q <= line_ncnt; rlc_hit_q <= line_nhit;
                                end
                                if (imm11[2]) lfsr_q <= crc_next;
                            end
                            4'd12: case (imm11[1:0])
                                2'd0: poly_q[15:0]  <= cfg_val;
                                2'd1: poly_q[31:16] <= cfg_val;
                                2'd2: if (opt) lfsr_q[31:16] <= cfg_val; else lfsr_q <= {16'd0, cfg_val};
                                default: if (opt) lfsr_q <= crc_next;
                                         else begin crc_wm1_q <= imm11[6:2]; crc_refl_q <= imm11[7]; end
                            endcase
                            4'd13: case (imm11[1:0])
                                2'd0: begin lut16_q <= cfg_val; line_s1_q <= 1'b0; line_p_q <= opt; end
                                2'd1: od_mask_q <= cfg_val[7:0];
                                2'd2: begin
                                    rlc_thr_q <= cfg_val[2:0]; rlc_tgt_q <= cfg_val[3]; rlc_en_q <= cfg_val[4];
                                    rlc_cnt_q <= 3'd0; rlc_hit_q <= 1'b0; line_s1_q <= 1'b0;
                                end
                                default: begin evt_set <= cfg_val[7:0]; evt_clr <= cfg_val[15:8]; end
                            endcase
                            4'd14: if (!imm11[0]) begin
                                if (!PIPE_IR) begin
                                    floop_en_q <= (src_val[7:0] != 8'd0);
                                    floop_s_q  <= pc_plus1;
                                    floop_e_q  <= imm11[8:1];
                                    floop_c_q  <= src_val[7:0];
                                end
                            end else begin
                                nco_inc_q <= nco_val;
                                if (opt) nco_acc_q <= 16'd0;
                            end
                            4'd15: begin
                                halted <= 1'b1;
                                if (imm11[8]) begin
                                    trapped <= 1'b1; trap_code <= imm11[7:0];
                                    pin_out <= 8'd0; pin_oe <= 8'd0;
                                end
                            end
                            default: begin end
                        endcase
                    end

                    // Non-pipelined PC update (PIPE_IR=0 fallback)
                    if (!PIPE_IR) begin
                        if (br_taken) pc_q <= src_val[7:0];
                        else if (floop_en_q && pc_q == floop_e_q) begin
                            if (floop_c_q > 8'd1) begin pc_q <= floop_s_q; floop_c_q <= floop_c_q - 8'd1; end
                            else begin pc_q <= pc_plus1; floop_en_q <= 1'b0; floop_c_q <= 8'd0; end
                        end else pc_q <= pc_plus1;
                    end
                end
            end
        end
    end

`ifdef FORMAL
    reg f_past_v = 1'b0;
    always @(posedge clk) f_past_v <= 1'b1;
    always @(posedge clk) begin
        if (f_past_v && rst_n && $past(rst_n) && !$past(lane_rst)) begin
            // Unbounded safety #1: open-drain pins NEVER actively drive high
            assert ((od_mask_q & pin_out & pin_oe) == 8'd0);
            // Unbounded safety #2: trapped lane strictly forces all pins Hi-Z
            if ($past(trapped)) assert (pin_out == 8'd0 && pin_oe == 8'd0);
            // Unbounded safety #3: halted (non-trapped) lane stutters architectural state
            if ($past(halted) && !$past(trapped)) begin
                assert (pc_q == $past(pc_q));
                assert (r0_q == $past(r0_q) && r1_q == $past(r1_q));
                assert (r2_q == $past(r2_q) && r3_q == $past(r3_q));
                assert (pin_out == $past(pin_out) && pin_oe == $past(pin_oe));
            end
            cover (run_en && !halted && !trapped && (pc_q == 8'd2));
            cover (trapped && pin_oe == 8'd0);
        end
    end
`endif
endmodule

`default_nettype wire
