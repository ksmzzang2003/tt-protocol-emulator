`timescale 1ns/1ps
`default_nettype none

// Chronos-TTA: 1-Instruction-Format Transport-Triggered Protocol Engine.
// [31:28] dst  : 0=NOP,1..4=R0..R3,5=PIN_OUT,6=PIN_OE,7=TX_XBAR(dst=imm[2:0]),
//                8=PC/DJNZ,9=WAIT,10=SHF_OUT,11=SHF_IN,12=CRC_CFG,13=LINE_CFG,
//                14=LOOP/NCO,15=HALT_TRAP
// [27:24] src  : 0=IMM12,1..4=R0..R3,5=R0+R1,6=R0-R1,7=R0^R1,8=R0&R1,9=SH1,
//                10=PIN_IN,11=RX_XBAR,12=CRC,13=LINE(Mealy4+RLC),14=TIME,15=STAT
// [23] cond, [22] cinv, [21] side, [20:17] sval, [16:12] delay, [11:0] imm12
module chronos_tta_lane #(
    parameter bit PIPE_IR    = 1'b0,
    parameter int FIFO_DEPTH = 8,
    parameter int FIFO_PTR_W = 3
) (
    input  wire        clk, rst_n, lane_rst, run_en,
    input  wire [15:0] global_cyc,
    input  wire        host_sram_we, host_sram_re,
    input  wire [7:0]  host_sram_addr,
    input  wire [31:0] host_sram_din,
    output wire [31:0] host_sram_dout,
    input  wire        host_tx_we, host_rx_re,
    input  wire [7:0]  host_tx_din,
    output wire [7:0]  host_rx_dout,
    output wire        tx_empty, tx_full, rx_empty, rx_full,
    input  wire [7:0]  evt_in,
    output reg  [7:0]  evt_set, evt_clr,
    input  wire        xbar_in_valid,
    input  wire [15:0] xbar_in_data,
    output reg         xbar_in_ack, xbar_out_valid,
    output reg  [2:0]  xbar_out_dst,
    output reg  [15:0] xbar_out_data,
    input  wire [7:0]  pin_in,
    output reg  [7:0]  pin_out, pin_oe,
    output wire [7:0]  od_mask_out,
    output reg         halted, trapped,
    output reg  [7:0]  trap_code,
    output wire [7:0]  pc_dbg
);
    reg [7:0]  pc_q, od_mask_q, prev_pin_q, loop_s_q, loop_e_q, loop_c_q;
    reg [15:0] r0_q, r1_q, r2_q, r3_q, lut16_q, last_edge_q, delta_q, nco_acc_q, nco_inc_q;
    reg [31:0] lfsr_q, poly_q, ir_q;
    reg [4:0]  dly_q, crc_wm1_q;
    reg [2:0]  rlc_cnt_q;
    reg        crc_refl_q, line_p_q, line_s1_q, rlc_hit_q, rlc_en_q, rlc_tgt_q, flag_z_q, loop_en_q, ir_v_q;
    reg [2:0]  rlc_thr_q;
    wire [31:0] sram_dout;
    wire [7:0]  sram_addr = run_en ? pc_q : host_sram_addr;
    wire        sram_ren  = run_en ? (PIPE_IR ? (!ir_v_q || (dly_q == 5'd0 && !halted && !trapped)) : 1'b1) : host_sram_re;
    RM_IHPSG13_1P_256x32_c2_bm_bist u_sram (
        .A_CLK(clk), .A_MEN(1'b1), .A_WEN(run_en ? 1'b0 : host_sram_we), .A_REN(sram_ren),
        .A_ADDR(sram_addr), .A_DIN(host_sram_din), .A_DLY(1'b1), .A_DOUT(sram_dout),
        .A_BM(32'hFFFF_FFFF), .A_BIST_CLK(1'b0), .A_BIST_EN(1'b0), .A_BIST_MEN(1'b0),
        .A_BIST_WEN(1'b0), .A_BIST_REN(1'b0), .A_BIST_ADDR(8'd0), .A_BIST_DIN(32'd0), .A_BIST_BM(32'd0)
    );
    assign host_sram_dout = sram_dout;
    assign od_mask_out    = od_mask_q;
    assign pc_dbg         = pc_q;

    wire [31:0] ir = PIPE_IR ? ir_q : sram_dout;
    wire [3:0]  dst = ir[31:28], src = ir[27:24], sval = ir[20:17];
    wire        cond = ir[23], cinv = ir[22], side_en = ir[21];
    wire [4:0]  delay = ir[16:12];
    wire [11:0] imm12 = ir[11:0];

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

    wire        sel_pin = pin_in[imm12[2:0]];
    wire        sel_pp  = prev_pin_q[imm12[2:0]];
    wire        line_in = (dst == 4'd11) ? sel_pin : (imm12[0] ? r0_q[7] : r0_q[0]);
    wire        line_out, line_np, line_ns1, line_nhit;
    wire [2:0]  line_ncnt;
    chronos_line_unit u_line (
        .lut16(lut16_q), .state_hi(line_s1_q), .prev_state(line_p_q), .in_bit(line_in),
        .rlc_en(rlc_en_q), .rlc_target(rlc_tgt_q), .rlc_thresh(rlc_thr_q), .rlc_cnt(rlc_cnt_q), .rlc_hit(rlc_hit_q),
        .out_bit(line_out), .next_prev(line_np), .next_state_hi(line_ns1), .next_rlc_cnt(line_ncnt), .next_rlc_hit(line_nhit)
    );
    wire [31:0] crc_next;
    chronos_crc32 u_crc (
        .lfsr_in(lfsr_q), .poly(poly_q), .width_m1(crc_wm1_q), .reflect(crc_refl_q),
        .in_bit((dst == 4'd11) ? (imm12[1] ? line_out : sel_pin) : (imm12[0] ? r0_q[7] : r0_q[0])),
        .lfsr_out(crc_next)
    );
    wire [16:0] nco_sum = {1'b0, nco_acc_q} + {1'b0, nco_inc_q};
    wire        edge_hit = (imm12[4:3] == 2'd0) ? (!sel_pp && sel_pin) :
                           (imm12[4:3] == 2'd1) ? (sel_pp && !sel_pin) : (sel_pp != sel_pin);
    wire        wait_blk = (dst == 4'd9) && ((imm12[9:8] == 2'd0) ? !edge_hit :
                           (imm12[9:8] == 2'd1) ? (sel_pin != imm12[3]) :
                           (imm12[9:8] == 2'd2) ? ((evt_in & imm12[7:0]) == 8'd0) : !nco_sum[16]);
    wire        pipe_ok  = !PIPE_IR || ir_v_q;
    wire        active   = run_en && !halted && !trapped && pipe_ok;
    wire        guard_ok = !cond || (cinv ? !flag_z_q : flag_z_q);
    wire        exec_now = active && (dly_q == 5'd0) && !(guard_ok && wait_blk);
    wire        do_move  = exec_now && guard_ok;

    reg [15:0] src_val;
    always @(*) begin
        case (src)
            4'd0:  src_val = {4'd0, imm12};
            4'd1:  src_val = r0_q;
            4'd2:  src_val = r1_q;
            4'd3:  src_val = r2_q;
            4'd4:  src_val = r3_q;
            4'd5:  src_val = r0_q + r1_q;
            4'd6:  src_val = r0_q - r1_q;
            4'd7:  src_val = r0_q ^ r1_q;
            4'd8:  src_val = r0_q & r1_q;
            4'd9:  src_val = imm12[0] ? {r0_q[14:0], 1'b0} : {1'b0, r0_q[15:1]};
            4'd10: src_val = imm12[8] ? {8'd0, pin_in} : {15'd0, sel_pin};
            4'd11: src_val = imm12[0] ? xbar_in_data : {8'd0, tx_dout};
            4'd12: src_val = imm12[0] ? lfsr_q[31:16] : lfsr_q[15:0];
            4'd13: src_val = {11'd0, line_s1_q, rlc_hit_q, rlc_cnt_q};
            4'd14: src_val = imm12[0] ? delta_q : global_cyc;
            default: src_val = {11'd0, xbar_in_valid, rx_full, rx_empty, tx_full, tx_empty};
        endcase
    end

    assign tx_rd_en = do_move && (src == 4'd11) && !imm12[0] && !tx_empty;
    assign rx_wr_en = do_move && (dst == 4'd7) && (imm12[3:0] == 4'd0) && !rx_full;
    assign rx_din   = src_val[7:0];

    reg [7:0] raw_out, raw_oe;
    always @(*) begin
        raw_out = pin_out;
        raw_oe  = pin_oe;
        if (do_move && dst == 4'd5) raw_out = imm12[11] ? src_val[7:0] : ((pin_out & ~(8'h01 << imm12[2:0])) | ({7'd0, src_val[0]} << imm12[2:0]));
        if (do_move && dst == 4'd6) raw_oe  = imm12[11] ? src_val[7:0] : ((pin_oe  & ~(8'h01 << imm12[2:0])) | ({7'd0, src_val[0]} << imm12[2:0]));
        if (do_move && dst == 4'd10) raw_out = (pin_out & ~(8'h01 << imm12[6:4])) | ({7'd0, (imm12[1] ? line_out : (imm12[0] ? r0_q[7] : r0_q[0]))} << imm12[6:4]);
        if (do_move && side_en) raw_out[3:0] = sval;
    end
    wire [7:0] next_od_mask = (do_move && dst == 4'd13 && imm12[1:0] == 2'd1) ? src_val[7:0] : od_mask_q;
    wire [7:0] safe_out = raw_out & ~next_od_mask;
    wire [7:0] safe_oe  = (raw_oe & ~next_od_mask) | (next_od_mask & ~raw_out);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc_q <= 8'd0; dly_q <= 5'd0; ir_q <= 32'd0; ir_v_q <= 1'b0;
            r0_q <= 16'd0; r1_q <= 16'd0; r2_q <= 16'd0; r3_q <= 16'd0;
            od_mask_q <= 8'd0; lut16_q <= 16'h000A; prev_pin_q <= 8'd0;
            last_edge_q <= 16'd0; delta_q <= 16'd0; nco_acc_q <= 16'd0; nco_inc_q <= 16'd0;
            lfsr_q <= 32'hFFFF_FFFF; poly_q <= 32'h04C1_1DB7; crc_wm1_q <= 5'd31; crc_refl_q <= 1'b0;
            line_p_q <= 1'b0; line_s1_q <= 1'b0; rlc_cnt_q <= 3'd0; rlc_hit_q <= 1'b0;
            rlc_en_q <= 1'b0; rlc_tgt_q <= 1'b0; rlc_thr_q <= 3'd0; flag_z_q <= 1'b0;
            loop_en_q <= 1'b0; loop_s_q <= 8'd0; loop_e_q <= 8'd0; loop_c_q <= 8'd0;
            pin_out <= 8'd0; pin_oe <= 8'd0; evt_set <= 8'd0; evt_clr <= 8'd0;
            xbar_in_ack <= 1'b0; xbar_out_valid <= 1'b0; xbar_out_dst <= 3'd0; xbar_out_data <= 16'd0;
            halted <= 1'b0; trapped <= 1'b0; trap_code <= 8'd0;
        end else if (lane_rst) begin
            pc_q <= 8'd0; dly_q <= 5'd0; ir_q <= 32'd0; ir_v_q <= 1'b0;
            od_mask_q <= 8'd0; lut16_q <= 16'h000A; prev_pin_q <= 8'd0;
            line_p_q <= 1'b0; line_s1_q <= 1'b0; rlc_cnt_q <= 3'd0; rlc_hit_q <= 1'b0;
            loop_en_q <= 1'b0; pin_out <= 8'd0; pin_oe <= 8'd0;
            evt_set <= 8'd0; evt_clr <= 8'd0; xbar_in_ack <= 1'b0; xbar_out_valid <= 1'b0;
            halted <= 1'b0; trapped <= 1'b0; trap_code <= 8'd0;
        end else begin
            evt_set <= 8'd0; evt_clr <= 8'd0; xbar_in_ack <= 1'b0; xbar_out_valid <= 1'b0;
            if (trapped) begin
                pin_out <= 8'd0; pin_oe <= 8'd0;
            end else if (run_en && !halted) begin
                prev_pin_q <= pin_in;
                if (PIPE_IR && !ir_v_q) begin ir_q <= sram_dout; ir_v_q <= 1'b1; end
                else if (dly_q != 5'd0) dly_q <= dly_q - 5'd1;
                else if (exec_now) begin
                    dly_q   <= delay;
                    pin_out <= safe_out;
                    pin_oe  <= safe_oe;
                    if (PIPE_IR) ir_v_q <= 1'b0;
                    if (do_move) begin
                        if (src == 4'd11 && imm12[0]) xbar_in_ack <= 1'b1;
                        case (dst)
                            4'd1: begin r0_q <= src_val; flag_z_q <= (src_val == 16'd0); end
                            4'd2: begin r1_q <= src_val; flag_z_q <= (src_val == 16'd0); end
                            4'd3: begin r2_q <= src_val; flag_z_q <= (src_val == 16'd0); end
                            4'd4: begin r3_q <= src_val; flag_z_q <= (src_val == 16'd0); end
                            4'd7: if (imm12[3:0] != 4'd0) begin xbar_out_valid <= 1'b1; xbar_out_dst <= imm12[2:0]; xbar_out_data <= src_val; end
                            4'd9: if (imm12[9:8] == 2'd0) begin delta_q <= global_cyc - last_edge_q; last_edge_q <= global_cyc; end
                                  else if (imm12[9:8] == 2'd3) nco_acc_q <= nco_sum[15:0];
                            4'd10: begin
                                r0_q <= imm12[0] ? {r0_q[14:0], 1'b0} : {1'b0, r0_q[15:1]};
                                if (imm12[1]) begin line_p_q <= line_np; line_s1_q <= line_ns1; rlc_cnt_q <= line_ncnt; rlc_hit_q <= line_nhit; end
                                if (imm12[2]) lfsr_q <= crc_next;
                            end
                            4'd11: begin
                                r0_q <= imm12[0] ? {r0_q[14:0], (imm12[1] ? line_out : sel_pin)} : {(imm12[1] ? line_out : sel_pin), r0_q[15:1]};
                                if (imm12[1]) begin line_p_q <= line_np; line_s1_q <= line_ns1; rlc_cnt_q <= line_ncnt; rlc_hit_q <= line_nhit; end
                                if (imm12[2]) lfsr_q <= crc_next;
                            end
                            4'd12: case (imm12[1:0])
                                2'd0: poly_q[15:0] <= src_val; 2'd1: poly_q[31:16] <= src_val;
                                2'd2: lfsr_q <= {16'd0, src_val};
                                default: begin crc_wm1_q <= imm12[6:2]; crc_refl_q <= imm12[7]; end
                            endcase
                            4'd13: case (imm12[1:0])
                                2'd0: begin lut16_q <= src_val; line_s1_q <= 1'b0; end
                                2'd1: od_mask_q <= src_val[7:0];
                                2'd2: begin rlc_thr_q <= src_val[2:0]; rlc_tgt_q <= src_val[3]; rlc_en_q <= src_val[4]; rlc_cnt_q <= 3'd0; rlc_hit_q <= 1'b0; line_s1_q <= 1'b0; end
                                default: begin evt_set <= src_val[7:0]; evt_clr <= src_val[15:8]; end
                            endcase
                            4'd14: if (!imm12[0]) begin loop_en_q <= (src_val[7:0] != 8'd0); loop_s_q <= pc_q + 8'd1; loop_e_q <= imm12[8:1]; loop_c_q <= src_val[7:0]; end
                                   else nco_inc_q <= src_val;
                            4'd15: begin
                                halted <= 1'b1;
                                if (imm12[8]) begin trapped <= 1'b1; trap_code <= imm12[7:0]; pin_out <= 8'd0; pin_oe <= 8'd0; end
                            end
                            default: begin end
                        endcase
                    end
                    if (do_move && dst == 4'd8) pc_q <= src_val[7:0];
                    else if (loop_en_q && pc_q == loop_e_q) begin
                        if (loop_c_q > 8'd1) begin pc_q <= loop_s_q; loop_c_q <= loop_c_q - 8'd1; end
                        else begin pc_q <= pc_q + 8'd1; loop_en_q <= 1'b0; loop_c_q <= 8'd0; end
                    end else pc_q <= pc_q + 8'd1;
                end
            end
        end
    end
`ifdef FORMAL
    reg past_v = 1'b0;
    always @(posedge clk) past_v <= 1'b1;
    always @(posedge clk) begin
        if (past_v && rst_n && $past(rst_n) && !$past(lane_rst)) begin
            assert ((od_mask_q & pin_out & pin_oe) == 8'd0);
            if ($past(trapped)) assert (pin_out == 8'd0 && pin_oe == 8'd0);
            if ($past(halted) && !$past(trapped)) assert (pc_q == $past(pc_q) && r0_q == $past(r0_q));
        end
    end
`endif
endmodule
`default_nettype wire
