`timescale 1ns/1ps
`default_nettype none

// Tiny Tapeout Top-Level Wrapper: Chronos-5 (5L_256x32_F8)
// Process: ihp-sg13cmos5l | Slot: 8x4 tiles (1,724.16 x 710.64 um)
module tt_um_chronos (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (1=output, 0=input/hi-Z)
    input  wire       ena,      // Always 1 when powered
    input  wire       clk,      // Clock (up to 66.7 MHz TT demo board)
    input  wire       rst_n     // Active-low synchronous reset
);
    localparam int N_LANES = 5;
    localparam int ADDR_W  = 8;

    wire _unused_ena = ena;

    // Host SPI & global CSR wires
    wire                spi_cs_n, spi_sck, spi_mosi, spi_miso, host_irq_n;
    wire [N_LANES-1:0]  run_mask;
    wire [N_LANES-1:0]  lane_rst_mask;
    wire                pin_reclaim;
    wire [15:0]         global_cyc;

    wire [N_LANES-1:0]  sram_we;
    wire [N_LANES-1:0]  sram_re;
    wire [ADDR_W-1:0]   sram_addr;
    wire [31:0]         sram_din;
    wire [N_LANES*32-1:0] sram_dout_flat;

    wire [N_LANES-1:0]  tx_we;
    wire [7:0]          tx_din;
    wire [N_LANES-1:0]  rx_re;
    wire [N_LANES*8-1:0] rx_dout_flat;
    wire [N_LANES-1:0]  rx_empty;

    wire [N_LANES-1:0]  lane_halted;
    wire [N_LANES-1:0]  lane_trapped;
    wire [N_LANES*ADDR_W-1:0] lane_pc_flat;
    wire [N_LANES*8-1:0]      lane_trap_code_flat;
    wire [N_LANES*8-1:0]      lane_status_flat;

    // Crossbar & event wires
    wire [7:0]           evt_latched;
    wire [N_LANES*8-1:0] evt_set_flat;
    wire [N_LANES*8-1:0] evt_clr_flat;
    wire [N_LANES-1:0]   xbar_out_valid;
    wire [N_LANES*3-1:0] xbar_out_dst_flat;
    wire [N_LANES*16-1:0] xbar_out_data_flat;
    wire [N_LANES-1:0]   xbar_in_ack;
    wire [N_LANES-1:0]   xbar_in_valid;
    wire [N_LANES*16-1:0] xbar_in_data_flat;
    wire                 meta_valid;
    wire [1:0]           meta_port;
    wire [15:0]          meta_data;

    // Pin matrix wires
    wire [N_LANES*8-1:0] lane_pin_in_flat;
    wire [N_LANES*8-1:0] lane_pin_out_flat;
    wire [N_LANES*8-1:0] lane_pin_oe_flat;
    wire [N_LANES*8-1:0] lane_od_mask_flat;

    chronos_host_spi #(.N_LANES(N_LANES), .ADDR_W(ADDR_W)) u_host_spi (
        .clk(clk),
        .rst_n(rst_n),
        .spi_cs_n(spi_cs_n),
        .spi_sck(spi_sck),
        .spi_mosi(spi_mosi),
        .spi_miso(spi_miso),
        .host_irq_n(host_irq_n),
        .run_mask(run_mask),
        .lane_rst_mask(lane_rst_mask),
        .pin_reclaim(pin_reclaim),
        .global_cyc(global_cyc),
        .lane_halted(lane_halted),
        .lane_trapped(lane_trapped),
        .lane_rx_empty(rx_empty),
        .lane_pc_flat(lane_pc_flat),
        .lane_trap_code_flat(lane_trap_code_flat),
        .lane_status_flat(lane_status_flat),
        .sram_we(sram_we),
        .sram_re(sram_re),
        .sram_addr(sram_addr),
        .sram_din(sram_din),
        .sram_dout_flat(sram_dout_flat),
        .tx_we(tx_we),
        .tx_din(tx_din),
        .rx_re(rx_re),
        .rx_dout_flat(rx_dout_flat),
        .meta_valid(meta_valid),
        .meta_port(meta_port),
        .meta_data(meta_data)
    );

    chronos_xbar #(.N_LANES(N_LANES)) u_xbar (
        .clk(clk),
        .rst_n(rst_n),
        .evt_set_flat(evt_set_flat),
        .evt_clr_flat(evt_clr_flat),
        .evt_latched(evt_latched),
        .out_valid(xbar_out_valid),
        .out_dst_flat(xbar_out_dst_flat),
        .out_data_flat(xbar_out_data_flat),
        .in_ack(xbar_in_ack),
        .in_valid(xbar_in_valid),
        .in_data_flat(xbar_in_data_flat),
        .meta_valid(meta_valid),
        .meta_port(meta_port),
        .meta_data(meta_data)
    );

    chronos_pin_matrix #(.N_LANES(N_LANES)) u_pin_matrix (
        .clk(clk),
        .rst_n(rst_n),
        .pin_reclaim(pin_reclaim),
        .ui_in(ui_in),
        .uio_in(uio_in),
        .uo_out(uo_out),
        .uio_out(uio_out),
        .uio_oe(uio_oe),
        .spi_cs_n(spi_cs_n),
        .spi_sck(spi_sck),
        .spi_mosi(spi_mosi),
        .spi_miso(spi_miso),
        .host_irq_n(host_irq_n),
        .lane_pin_in_flat(lane_pin_in_flat),
        .lane_pin_out_flat(lane_pin_out_flat),
        .lane_pin_oe_flat(lane_pin_oe_flat),
        .lane_od_mask_flat(lane_od_mask_flat)
    );

    genvar gi;
    generate
        for (gi = 0; gi < N_LANES; gi = gi + 1) begin : g_lane
            chronos_lane #(
                .SRAM_DEPTH(256),
                .FIFO_DEPTH(16),
                .ADDR_W(ADDR_W),
                .FIFO_PTR_W(4)
            ) u_lane (
                .clk(clk),
                .rst_n(rst_n),
                .lane_rst(lane_rst_mask[gi]),
                .run_en(run_mask[gi]),
                .global_cyc(global_cyc),
                .host_sram_we(sram_we[gi]),
                .host_sram_re(sram_re[gi]),
                .host_sram_addr(sram_addr),
                .host_sram_din(sram_din),
                .host_sram_dout(sram_dout_flat[gi*32 +: 32]),
                .host_tx_we(tx_we[gi]),
                .host_tx_din(tx_din),
                .host_rx_re(rx_re[gi]),
                .host_rx_dout(rx_dout_flat[gi*8 +: 8]),
                .tx_empty(),
                .tx_full(),
                .rx_empty(rx_empty[gi]),
                .rx_full(),
                .evt_in(evt_latched),
                .evt_set(evt_set_flat[gi*8 +: 8]),
                .evt_clr(evt_clr_flat[gi*8 +: 8]),
                .xbar_in_valid(xbar_in_valid[gi]),
                .xbar_in_data(xbar_in_data_flat[gi*16 +: 16]),
                .xbar_in_ack(xbar_in_ack[gi]),
                .xbar_out_valid(xbar_out_valid[gi]),
                .xbar_out_dst(xbar_out_dst_flat[gi*3 +: 3]),
                .xbar_out_data(xbar_out_data_flat[gi*16 +: 16]),
                .pin_in(lane_pin_in_flat[gi*8 +: 8]),
                .pin_out(lane_pin_out_flat[gi*8 +: 8]),
                .pin_oe(lane_pin_oe_flat[gi*8 +: 8]),
                .od_mask_out(lane_od_mask_flat[gi*8 +: 8]),
                .halted(lane_halted[gi]),
                .trapped(lane_trapped[gi]),
                .trap_code(lane_trap_code_flat[gi*8 +: 8]),
                .pc_dbg(lane_pc_flat[gi*ADDR_W +: ADDR_W]),
                .r0_dbg(),
                .r1_dbg(),
                .r2_dbg(),
                .r3_dbg(),
                .osr_dbg(),
                .isr_dbg(),
                .lfsr_dbg(),
                .rlc_cnt_dbg(),
                .rlc_hit_dbg(),
                .status_byte(lane_status_flat[gi*8 +: 8])
            );
        end
    endgenerate
endmodule

`default_nettype wire
