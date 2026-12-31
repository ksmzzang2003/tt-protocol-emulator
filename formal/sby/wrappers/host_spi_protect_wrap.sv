`timescale 1ns/1ps
`default_nettype none

module host_spi_protect_wrap (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        spi_cs_n,
    input  wire        spi_sck,
    input  wire        spi_mosi,
    input  wire [4:0]  lane_halted,
    input  wire [4:0]  lane_trapped,
    input  wire [4:0]  lane_rx_empty,
    input  wire [39:0] lane_pc_flat,
    input  wire [39:0] lane_trap_code_flat,
    input  wire [39:0] lane_status_flat,
    input  wire [159:0] sram_dout_flat,
    input  wire [39:0] rx_dout_flat
);
    wire       spi_miso;
    wire       host_irq_n;
    wire [4:0] run_mask;
    wire [4:0] lane_rst_mask;
    wire       pin_reclaim;
    wire [15:0] global_cyc;
    wire [4:0] sram_we;
    wire [4:0] sram_re;
    wire [7:0] sram_addr;
    wire [31:0] sram_din;
    wire [4:0] tx_we;
    wire [7:0] tx_din;
    wire [4:0] rx_re;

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
        .meta_valid(1'b0),
        .meta_port(2'd0),
        .meta_data(16'd0)
    );

    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        if (f_past_valid && rst_n && $past(rst_n)) begin
            // Critical isolation invariant: Host SPI NEVER writes/reads SRAM of a running lane!
            assert ((sram_we & run_mask) == 5'd0);
            assert ((sram_re & run_mask) == 5'd0);
            // At most one lane SRAM write or TX FIFO write per cycle
            assert ((sram_we & (sram_we - 5'd1)) == 5'd0);
            assert ((tx_we & (tx_we - 5'd1)) == 5'd0);
            assert ((rx_re & (rx_re - 5'd1)) == 5'd0);
            // IRQ active low strictly matches (|lane_trapped || |(~lane_rx_empty))
            assert (host_irq_n == ~(|lane_trapped | |(~lane_rx_empty)));
            // Reachability covers (within 20-cycle window; SPI frame covers live in chronos_host_spi.sv)
            cover (!host_irq_n);
            cover (host_irq_n && global_cyc >= 16'd4);
            cover (!spi_cs_n && spi_sck && !host_irq_n);
        end
    end
endmodule

`default_nettype wire
