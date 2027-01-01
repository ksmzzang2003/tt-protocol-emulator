`timescale 1ns/1ps
`default_nettype none

// Chronos-P8: Minimal 8-Opcode Port-Mapped Protocol Core.
// [31:29] op   : 0=NOP_WAIT,1=PIN_SHIFT,2=ALU,3=MOVI,4=PORT_RD,5=PORT_WR,6=CTRL,7=HALT_TRAP
// [28:26] sub, [25:24] rd(R0..R3), [23:22] rs(R0..R3), [21] side, [20:17] sval, [16:12] delay, [11:0] imm12
module chronos_p8_lane #(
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
    reg [15:0] r_q [0:3];
    reg [15:0] osr_q, isr_q, lut16_q, last_edge_q, delta_q, nco_acc_q, nco_inc_q;
    reg [31:0] lfsr_q, poly_q, ir_q;
    reg [4:0]  dly_q, crc_wm1_q;
    reg [2:0]  rlc_cnt_q, rlc_thr_q;
    reg        crc_refl_q, line_p_q, line_s1_q, rlc_hit_q, rlc_en_q, rlc_tgt_q, flag_z_q, loop_en_q, ir_v_q;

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
    wire [2:0]  op = ir[31:29], sub = ir[28:26];
    wire [1:0]  rd = ir[25:24], rs = ir[23:22];
    wire        side_en = ir[21];
    wire [3:0]  sval = ir[20:17];
    wire [4:0]  delay = ir[16:12];
    wire [11:0] imm12 = ir[11:0];
    wire [15:0] rd_v = r_q[rd], rs_v = r_q[rs];

    wire [7:0] tx_dout;
    wire       tx_rd_en, rx_wr_en;
    chronos_fifo #(.WIDTH(8), .DEPTH(FIFO_DEPTH), .PTR_W(FIFO_PTR_W), .ALLOW_SIMUL_FULL_PUSH(0)) u_tx (
        .clk(clk), .rst_n(rst_n), .clr(lane_rst), .wr_en(host_tx_we), .din(host_tx_din),
        .rd_en(tx_rd_en), .dout(tx_dout), .full(tx_full), .empty(tx_empty), .count()
    );
    chronos_fifo #(.WIDTH(8), .DEPTH(FIFO_DEPTH), .PTR_W(FIFO_PTR_W), .ALLOW_SIMUL_FULL_PUSH(0)) u_rx (
        .clk(clk), .rst_n(rst_n), .clr(lane_rst), .wr_en(rx_wr_en), .din(rs_v[7:0]),
        .rd_en(host_rx_re), .dout(host_rx_dout), .full(rx_full), .empty(rx_empty), .count()
    );

    wire       sel_pin = pin_in[imm12[2:0]];
    wire       sel_pp  = prev_pin_q[imm12[2:0]];
    wire       shf_msb = imm12[3];
    wire       shf_bit = shf_msb ? osr_q[7] : osr_q[0];
    wire       is_in   = (op == 3'd1) && (sub[2] == 1'b1);
    wire       line_out, line_np, line_ns1, line_nhit;
    wire [2:0] line_ncnt;
    chronos_line_unit u_line (
        .lut16(lut16_q), .state_hi(line_s1_q), .prev_state(line_p_q), .in_bit(is_in ? sel_pin : shf_bit),
        .rlc_en(rlc_en_q), .rlc_target(rlc_tgt_q), .rlc_thresh(rlc_thr_q), .rlc_cnt(rlc_cnt_q), .rlc_hit(rlc_hit_q),
        .out_bit(line_out), .next_prev(line_np), .next_state_hi(line_ns1), .next_rlc_cnt(line_ncnt), .next_rlc_hit(line_nhit)
    );
    wire [31:0] crc_next;
    chronos_crc32 u_crc (
        .lfsr_in(lfsr_q), .poly(poly_q), .width_m1(crc_wm1_q), .reflect(crc_refl_q),
        .in_bit(is_in ? (sub[0] ? line_out : sel_pin) : shf_bit),
        .lfsr_out(crc_next)
    );
    wire [16:0] nco_sum = {1'b0, nco_acc_q} + {1'b0, nco_inc_q};
    wire        edge_hit = (imm12[4:3] == 2'd0) ? (!sel_pp && sel_pin) :
                           (imm12[4:3] == 2'd1) ? (sel_pp && !sel_pin) : (sel_pp != sel_pin);
    wire        wait_blk = (op == 3'd0) && (
                           (sub == 3'd1) ? !edge_hit :
                           (sub == 3'd2) ? (sel_pin != imm12[3]) :
                           (sub == 3'd3) ? ((evt_in & imm12[7:0]) == 8'd0) :
                           (sub == 3'd4) ? !nco_sum[16] : 1'b0);
    wire        pipe_ok  = !PIPE_IR || ir_v_q;
    wire        exec_now = run_en && !halted && !trapped && pipe_ok && (dly_q == 5'd0) && !wait_blk;

    assign tx_rd_en = exec_now && (op == 3'd4) && (sub == 3'd0) && !tx_empty;
    assign rx_wr_en = exec_now && (op == 3'd5) && (sub == 3'd0) && !rx_full;

    reg [15:0] alu_v, prd_v;
    always @(*) begin
        case (sub)
            3'd0: alu_v = rd_v + rs_v;
            3'd1: alu_v = rd_v - rs_v;
            3'd2: alu_v = rd_v & rs_v;
            3'd3: alu_v = rd_v | rs_v;
            3'd4: alu_v = rd_v ^ rs_v;
            3'd5: alu_v = rd_v << rs_v[3:0];
            3'd6: alu_v = rd_v >> rs_v[3:0];
            default: alu_v = rd_v - rs_v;
        endcase
        case (sub)
            3'd0: prd_v = {8'd0, tx_dout};
            3'd1: prd_v = xbar_in_data;
            3'd2: prd_v = isr_q;
            3'd3: prd_v = imm12[0] ? lfsr_q[31:16] : lfsr_q[15:0];
            3'd4: prd_v = {11'd0, line_s1_q, rlc_hit_q, rlc_cnt_q};
            3'd5: prd_v = imm12[0] ? delta_q : global_cyc;
            3'd6: prd_v = imm12[8] ? {8'd0, pin_in} : {15'd0, sel_pin};
            default: prd_v = {11'd0, xbar_in_valid, rx_full, rx_empty, tx_full, tx_empty};
        endcase
    end

    reg [7:0] raw_out, raw_oe;
    always @(*) begin
        raw_out = pin_out; raw_oe = pin_oe;
        if (exec_now && op == 3'd1) begin
            case (sub)
                3'd0: raw_out = imm12[11] ? rs_v[7:0] : imm12[7:0];
                3'd1: raw_oe  = imm12[11] ? rs_v[7:0] : imm12[7:0];
                3'd2: raw_out = (pin_out & ~(8'h01 << imm12[6:4])) | ({7'd0, shf_bit} << imm12[6:4]);
                3'd3: raw_out = (pin_out & ~(8'h01 << imm12[6:4])) | ({7'd0, line_out} << imm12[6:4]);
                default: begin end
            endcase
        end
        if (exec_now && side_en) raw_out[3:0] = sval;
    end
    wire [7:0] next_od_mask = (exec_now && op == 3'd5 && sub == 3'd6) ? rs_v[7:0] : od_mask_q;
    wire [7:0] safe_out = raw_out & ~next_od_mask;
    wire [7:0] safe_oe  = (raw_oe & ~next_od_mask) | (next_od_mask & ~raw_out);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc_q <= 8'd0; dly_q <= 5'd0; ir_q <= 32'd0; ir_v_q <= 1'b0;
            r_q[0] <= 16'd0; r_q[1] <= 16'd0; r_q[2] <= 16'd0; r_q[3] <= 16'd0;
            osr_q <= 16'd0; isr_q <= 16'd0; od_mask_q <= 8'd0; lut16_q <= 16'h000A; prev_pin_q <= 8'd0;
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
                    dly_q <= delay; pin_out <= safe_out; pin_oe <= safe_oe;
                    if (PIPE_IR) ir_v_q <= 1'b0;
                    case (op)
                        3'd0: if (sub == 3'd1) begin delta_q <= global_cyc - last_edge_q; last_edge_q <= global_cyc; end
                              else if (sub == 3'd4) nco_acc_q <= nco_sum[15:0];
                        3'd1: if (sub == 3'd2 || sub == 3'd3) begin
                                osr_q <= shf_msb ? {osr_q[14:0], 1'b0} : {1'b0, osr_q[15:1]};
                                if (sub == 3'd3) begin line_p_q <= line_np; line_s1_q <= line_ns1; rlc_cnt_q <= line_ncnt; rlc_hit_q <= line_nhit; end
                                if (imm12[0]) lfsr_q <= crc_next;
                              end else if (sub == 3'd4 || sub == 3'd5) begin
                                isr_q <= shf_msb ? {isr_q[14:0], (sub[0] ? line_out : sel_pin)} : {(sub[0] ? line_out : sel_pin), isr_q[15:1]};
                                if (sub[0]) begin line_p_q <= line_np; line_s1_q <= line_ns1; rlc_cnt_q <= line_ncnt; rlc_hit_q <= line_nhit; end
                                if (imm12[0]) lfsr_q <= crc_next;
                              end
                        3'd2: begin
                            flag_z_q <= (alu_v == 16'd0);
                            if (sub != 3'd7) r_q[rd] <= alu_v;
                        end
                        3'd3: begin
                            r_q[rd] <= (sub == 3'd0) ? {4'd0, imm12} :
                                       (sub == 3'd1) ? {imm12[7:0], rd_v[7:0]} :
                                       (sub == 3'd2) ? (rd_v + {4'd0, imm12}) : (rd_v - {4'd0, imm12});
                            flag_z_q <= (sub == 3'd0) ? (imm12 == 12'd0) : flag_z_q;
                        end
                        3'd4: begin r_q[rd] <= prd_v; if (sub == 3'd1) xbar_in_ack <= 1'b1; end
                        3'd5: case (sub)
                            3'd1: begin xbar_out_valid <= 1'b1; xbar_out_dst <= imm12[2:0]; xbar_out_data <= rs_v; end
                            3'd2: osr_q <= rs_v;
                            3'd3: if (!imm12[0]) poly_q[15:0] <= rs_v; else poly_q[31:16] <= rs_v;
                            3'd4: begin lfsr_q <= {16'd0, rs_v}; crc_wm1_q <= imm12[6:2]; crc_refl_q <= imm12[7]; end
                            3'd5: begin lut16_q <= rs_v; line_s1_q <= 1'b0; end
                            3'd6: begin od_mask_q <= rs_v[7:0]; nco_inc_q <= imm12[11] ? rs_v : nco_inc_q; end
                            default: begin evt_set <= rs_v[7:0]; evt_clr <= rs_v[15:8]; end
                        endcase
                        3'd6: if (sub == 3'd4) begin loop_en_q <= (rd_v[7:0] != 8'd0); loop_s_q <= pc_q + 8'd1; loop_e_q <= imm12[7:0]; loop_c_q <= rd_v[7:0]; end
                              else if (sub == 3'd3) r_q[rd] <= rd_v - 16'd1;
                        3'd7: begin halted <= 1'b1; if (sub[0]) begin trapped <= 1'b1; trap_code <= imm12[7:0]; pin_out <= 8'd0; pin_oe <= 8'd0; end end
                        default: begin end
                    endcase
                    if (op == 3'd6 && ((sub == 3'd0) || (sub == 3'd1 && flag_z_q) || (sub == 3'd2 && !flag_z_q) || (sub == 3'd3 && rd_v != 16'd1)))
                        pc_q <= imm12[7:0];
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
            if ($past(halted) && !$past(trapped)) assert (pc_q == $past(pc_q) && r_q[0] == $past(r_q[0]));
        end
    end
`endif
endmodule
`default_nettype wire
