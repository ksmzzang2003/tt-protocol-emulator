`timescale 1ns/1ps
`default_nettype none

module lane_trap_hiz_wrap (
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
    wire [7:0]  trap_code;
    wire [7:0]  pc_dbg;
    wire [15:0] r0_dbg, r1_dbg, r2_dbg, r3_dbg;
    wire [31:0] osr_dbg, isr_dbg, lfsr_dbg;
    wire [2:0]  rlc_cnt_dbg;
    wire        rlc_hit_dbg;
    wire [7:0]  status_byte;

    chronos_lane #(
        .SRAM_DEPTH(256),
        .FIFO_DEPTH(16),
        .ADDR_W(8),
        .FIFO_PTR_W(4)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .lane_rst(lane_rst),
        .run_en(run_en),
        .global_cyc(global_cyc),
        .host_sram_we(host_sram_we),
        .host_sram_re(host_sram_re),
        .host_sram_addr(host_sram_addr),
        .host_sram_din(host_sram_din),
        .host_sram_dout(host_sram_dout),
        .host_tx_we(host_tx_we),
        .host_tx_din(host_tx_din),
        .host_rx_re(host_rx_re),
        .host_rx_dout(host_rx_dout),
        .tx_empty(tx_empty),
        .tx_full(tx_full),
        .rx_empty(rx_empty),
        .rx_full(rx_full),
        .evt_in(evt_in),
        .evt_set(evt_set),
        .evt_clr(evt_clr),
        .xbar_in_valid(xbar_in_valid),
        .xbar_in_data(xbar_in_data),
        .xbar_in_ack(xbar_in_ack),
        .xbar_out_valid(xbar_out_valid),
        .xbar_out_dst(xbar_out_dst),
        .xbar_out_data(xbar_out_data),
        .pin_in(pin_in),
        .pin_out(pin_out),
        .pin_oe(pin_oe),
        .od_mask_out(od_mask_out),
        .halted(halted),
        .trapped(trapped),
        .trap_code(trap_code),
        .pc_dbg(pc_dbg),
        .r0_dbg(r0_dbg),
        .r1_dbg(r1_dbg),
        .r2_dbg(r2_dbg),
        .r3_dbg(r3_dbg),
        .osr_dbg(osr_dbg),
        .isr_dbg(isr_dbg),
        .lfsr_dbg(lfsr_dbg),
        .rlc_cnt_dbg(rlc_cnt_dbg),
        .rlc_hit_dbg(rlc_hit_dbg),
        .status_byte(status_byte)
    );

    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        // Open-drain non-contention ALWAYS holds on lane outputs
        assert ((od_mask_out & pin_out & pin_oe) == 8'd0);

        // Fail-safe trap disengage: trapped => hi-Z & halted!
        if (trapped) begin
            assert (halted == 1'b1);
            assert (pin_oe == 8'd0);
            assert (pin_out == 8'd0);
        end

        if (f_past_valid && rst_n && $past(rst_n) && !lane_rst && !$past(lane_rst)) begin
            // Once trapped, remains permanently trapped & hi-Z until reset
            if ($past(trapped)) begin
                assert (trapped == 1'b1);
                assert (halted  == 1'b1);
                assert (pin_oe  == 8'd0);
                assert (pin_out == 8'd0);
            end
            cover (trapped && pin_oe == 8'd0);
            cover (halted && !trapped);
        end
    end
endmodule

`default_nettype wire
