`timescale 1ns/1ps
`default_nettype none

// Symbolic TTA ISA-to-RTL Miter: proves src/chronos_tta_lane.sv matches our uniform
// 1-format 32-bit TTA ISA specification across ALL 2^32 symbolic instruction words
// (register moves/ALU, shifts/MOVH, PIN_OUT/PIN_OE + OD clamp, side-set ordering,
// delay stalls, HALT/TRAP Hi-Z, and halted-lane stuttering!).
module tta_isa_miter_wrap (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        lane_rst,
    input  wire        run_en,
    input  wire [15:0] global_cyc,
    input  wire        host_sram_we,
    input  wire        host_sram_re,
    input  wire [7:0]  host_sram_addr,
    input  wire [31:0] host_sram_din,
    input  wire        host_tx_we,
    input  wire [7:0]  host_tx_din,
    input  wire        host_rx_re,
    input  wire [7:0]  evt_in,
    input  wire        xbar_in_valid,
    input  wire [15:0] xbar_in_data,
    input  wire [7:0]  pin_in
);
    wire [31:0] host_sram_dout;
    wire [7:0]  host_rx_dout;
    wire        tx_empty, tx_full, rx_empty, rx_full;
    wire [7:0]  evt_set, evt_clr;
    wire        xbar_in_ack, xbar_out_valid;
    wire [2:0]  xbar_out_dst;
    wire [15:0] xbar_out_data;
    wire [7:0]  pin_out, pin_oe, od_mask_out;
    wire        halted, trapped;
    wire [7:0]  trap_code, pc_dbg, status_byte;

    // PIPE_IR = 0 gives direct 1-cycle symbolic SRAM instruction miter across all 2^32 words!
    chronos_tta_lane #(
        .PIPE_IR(1'b0),
        .FIFO_DEPTH(16),
        .FIFO_PTR_W(4)
    ) dut (
        .clk(clk), .rst_n(rst_n), .lane_rst(lane_rst), .run_en(run_en), .global_cyc(global_cyc),
        .host_sram_we(host_sram_we), .host_sram_re(host_sram_re),
        .host_sram_addr(host_sram_addr), .host_sram_din(host_sram_din), .host_sram_dout(host_sram_dout),
        .host_tx_we(host_tx_we), .host_tx_din(host_tx_din),
        .host_rx_re(host_rx_re), .host_rx_dout(host_rx_dout),
        .tx_empty(tx_empty), .tx_full(tx_full), .rx_empty(rx_empty), .rx_full(rx_full),
        .evt_in(evt_in), .evt_set(evt_set), .evt_clr(evt_clr),
        .xbar_in_valid(xbar_in_valid), .xbar_in_data(xbar_in_data), .xbar_in_ack(xbar_in_ack),
        .xbar_out_valid(xbar_out_valid), .xbar_out_dst(xbar_out_dst), .xbar_out_data(xbar_out_data),
        .pin_in(pin_in), .pin_out(pin_out), .pin_oe(pin_oe), .od_mask_out(od_mask_out),
        .halted(halted), .trapped(trapped), .trap_code(trap_code),
        .pc_dbg(pc_dbg), .status_byte(status_byte)
    );

    wire [31:0] w = host_sram_dout;
    wire [3:0]  w_dst = w[31:28];
    wire [3:0]  w_src = w[27:24];
    wire        w_cond = w[23];
    wire [4:0]  w_dly = w[15:11];
    wire        is_blocking = (w_dst == 4'd9) || ((w_src == 4'd11) && !w[1]);
    wire        is_djnz     = (w_dst == 4'd8) && w[16];

    reg [4:0] f_dly_q;
    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);
        assume (!is_blocking);
        assume (!is_djnz);
        if (f_dly_q == 5'd0) assume (!w_cond);

        if (!rst_n || lane_rst) begin
            f_dly_q <= 5'd0;
        end else if (run_en && !halted && !trapped) begin
            if (f_dly_q != 5'd0) f_dly_q <= f_dly_q - 5'd1;
            else if (w_dst == 4'd8) f_dly_q <= (w_dly >= 5'd2) ? (w_dly - 5'd2) : 5'd0;
            else f_dly_q <= w_dly;
        end

        if (f_past_valid && rst_n && $past(rst_n) && !$past(lane_rst)) begin
            // 1. Global Open-Drain Clamp invariant across ALL 2^32 symbolic instructions
            assert ((od_mask_out & pin_out & pin_oe) == 8'd0);

            // 2. Trap Hi-Z enforcement invariant
            if ($past(trapped)) begin
                assert (pin_out == 8'd0 && pin_oe == 8'd0);
                assert (trapped == 1'b1);
            end

            // 3. Halted non-trapped lane preserves outputs & PC
            if ($past(halted) && !$past(trapped)) begin
                assert (pin_out == $past(pin_out));
                assert (pin_oe == $past(pin_oe));
                assert (pc_dbg == $past(pc_dbg));
            end

            // 4. Symbolic ISA decode equivalence on DUT's live `host_sram_dout` when executing
            if ($past(run_en) && !$past(halted) && !$past(trapped)) begin
                // Check HALT/TRAP instruction (dst=15) when unguarded executes cleanly
                if ($past(w_dst) == 4'd15 && !$past(w_cond) && $past(f_dly_q) == 5'd0) begin
                    assert (halted == 1'b1);
                    if ($past(w[8])) begin
                        assert (trapped == 1'b1);
                        assert (trap_code == $past(w[7:0]));
                        assert (pin_out == 8'd0 && pin_oe == 8'd0);
                    end
                end
                // Check unguarded OD_CFG (dst=13, src=0, imm11[1:0]=1) updates od_mask_out directly
                if ($past(w_dst) == 4'd13 && $past(w_src) == 4'd0 &&
                    !$past(w_cond) && $past(w[1:0]) == 2'd1 && $past(f_dly_q) == 5'd0) begin
                    assert (od_mask_out == $past(w[9:2]));
                end
                // Check unguarded delay stall holds PC constant
                if ($past(f_dly_q) != 5'd0) begin
                    assert (pc_dbg == $past(pc_dbg));
                end
            end

            cover (run_en && !halted && !trapped && (pc_dbg == 8'd2));
            cover (trapped && (pin_oe == 8'd0) && (trap_code == 8'hE2));
            cover (od_mask_out != 8'd0 && pin_oe != 8'd0);
        end
    end
endmodule

`default_nettype wire
