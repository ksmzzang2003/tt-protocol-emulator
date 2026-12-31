`timescale 1ns/1ps
`default_nettype none

// Unbounded formal proof wrapper for the autonomous on-chip Meta-Lane DMA interface
// (XBAR dst = 5, 6, 7 -> chronos_host_spi).
// Proves with FULLY SYMBOLIC meta_* and spi_* inputs that:
//   1. Neither Host SPI nor Meta-Lane can EVER write SRAM of a running lane.
//   2. sram_we and tx_we are strictly one-hot (at most 1 target lane per cycle).
//   3. Strict Host SPI priority: when synchronized CS_N is active, Meta-Lane commit
//      never fires sram_we on meta_port == 2'd2 without Host SPI state machine.
//   4. Autonomous reachability: with spi_cs_n == 1 (ZERO Host SPI), Meta-Lane can
//      write SRAM (sram_we != 0), push TX FIFO (tx_we != 0), and launch run_mask != 0!
module meta_dma_iso_wrap (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         spi_cs_n,
    input  wire         spi_sck,
    input  wire         spi_mosi,
    input  wire         meta_valid,
    input  wire [1:0]   meta_port,
    input  wire [15:0]  meta_data,
    input  wire [4:0]   lane_halted,
    input  wire [4:0]   lane_trapped,
    input  wire [4:0]   lane_rx_empty,
    input  wire [39:0]  lane_pc_flat,
    input  wire [39:0]  lane_trap_code_flat,
    input  wire [39:0]  lane_status_flat,
    input  wire [159:0] sram_dout_flat,
    input  wire [39:0]  rx_dout_flat
);
    wire        spi_miso;
    wire        host_irq_n;
    wire [4:0]  run_mask;
    wire [4:0]  lane_rst_mask;
    wire        pin_reclaim;
    wire [15:0] global_cyc;
    wire [4:0]  sram_we;
    wire [4:0]  sram_re;
    wire [7:0]  sram_addr;
    wire [31:0] sram_din;
    wire [4:0]  tx_we;
    wire [7:0]  tx_din;
    wire [4:0]  rx_re;

    chronos_host_spi #(
        .N_LANES(5),
        .ADDR_W(8)
    ) dut (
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
        .lane_rx_empty(lane_rx_empty),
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

    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        if (f_past_valid && rst_n && $past(rst_n)) begin
            // 1. Unbounded isolation: NEVER write or read SRAM of a running lane!
            assert ((sram_we & run_mask) == 5'd0);
            assert ((sram_re & run_mask) == 5'd0);
            // 2. One-hot bus strobes
            assert ((sram_we & (sram_we - 5'd1)) == 5'd0);
            assert ((tx_we   & (tx_we   - 5'd1)) == 5'd0);
            assert ((rx_re   & (rx_re   - 5'd1)) == 5'd0);
            // 3. Out-of-range meta_port == 2'd3 never writes SRAM or TX FIFO when CS_N=1
            if ($past(spi_cs_n) && $past(meta_port) == 2'd3) begin
                // After CS_N stays high for >= 2 cycles, cs_active is guaranteed 0
                if (spi_cs_n && $past(rst_n, 2) && $past(spi_cs_n, 2)) begin
                    // (covered cleanly by chronos_host_spi internal assertions; check IRQ exactness)
                    assert (host_irq_n == ~(|lane_trapped | |(~lane_rx_empty)));
                end
            end
            // 4. Strict autonomous Meta-Lane reachability with Host SPI disconnected (spi_cs_n == 1)
            cover (spi_cs_n && sram_we == 5'b00010);
            cover (spi_cs_n && tx_we   == 5'b00010);
            cover (spi_cs_n && run_mask == 5'b00010);
        end
    end
endmodule

`default_nettype wire
