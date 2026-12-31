`timescale 1ns/1ps
`default_nettype none

module pin_reclaim_iso_wrap (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        pin_reclaim,
    input  wire [7:0]  ui_in,
    input  wire [7:0]  uio_in,
    input  wire        spi_miso,
    input  wire        host_irq_n,
    input  wire [39:0] lane_pin_out_flat,
    input  wire [39:0] lane_pin_oe_flat,
    input  wire [39:0] lane_od_mask_flat
);
    wire [7:0]  uo_out;
    wire [7:0]  uio_out;
    wire [7:0]  uio_oe;
    wire        spi_cs_n;
    wire        spi_sck;
    wire        spi_mosi;
    wire [39:0] lane_pin_in_flat;

    chronos_pin_matrix #(
        .N_LANES(5)
    ) dut (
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

    wire [7:0] eff_od = {
        lane_od_mask_flat[3*8 +: 2],
        lane_od_mask_flat[2*8 +: 2],
        lane_od_mask_flat[1*8 +: 2],
        lane_od_mask_flat[0*8 +: 2]
    };

    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        // Complete Host SPI pin isolation in autonomous 24-pin reclaim mode
        if (pin_reclaim) begin
            assert (spi_cs_n == 1'b1);
            assert (spi_sck  == 1'b0);
            assert (spi_mosi == 1'b0);
        end

        if (f_past_valid && rst_n && $past(rst_n)) begin
            // Unbounded global open-drain clamp across all 8 uio pads
            assert (($past(eff_od) & uio_out & uio_oe) == 8'd0);
            // Registered output routing checks
            if ($past(pin_reclaim)) begin
                assert (uo_out[0] == $past(lane_pin_out_flat[0*8 + 1]));
                assert (uo_out[1] == $past(lane_pin_out_flat[1*8 + 1]));
            end else begin
                assert (uo_out[0] == $past(spi_miso));
                assert (uo_out[1] == $past(host_irq_n));
            end
            cover (pin_reclaim && uo_out[0] == 1'b1);
            cover (!pin_reclaim && !spi_cs_n && uo_out[0] == 1'b1);
            cover (eff_od == 8'hFF && uio_oe != 8'd0);
        end
    end
endmodule

`default_nettype wire
