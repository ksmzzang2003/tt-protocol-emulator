`timescale 1ns/1ps
`default_nettype none

// 24-pin Tiny Tapeout Pin Crossbar + Autonomous Pin Reclaim + Global Open-Drain Clamp.
//
// Default mapping (no CSR setup needed):
//   Normal mode (pin_reclaim == 0):
//     ui_in[0..2] -> Host SPI (CS_N, SCK, MOSI)
//     uo_out[0]   -> Host SPI MISO
//     uo_out[1]   -> Host IRQ_N
//     ui_in[3..7] -> Lanes 0..4 pin_in[5..7] (shared clean inputs)
//     uo_out[2..7]-> Lane 0..4 pin_out[0] + Lane 4 pin_out[1] (dedicated TX outputs!)
//     uio[0..7]   -> Lanes 0..3 / 4..5 bidirectional IOs with HW open-drain safety
//   Autonomous reclaim mode (pin_reclaim == 1):
//     Releases ui_in[0..2] and uo_out[0..1] for full 24-pin protocol operation.
module chronos_pin_matrix #(
    parameter int N_LANES = 5
) (
    input  wire                clk,
    input  wire                rst_n,
    input  wire                pin_reclaim,

    // Tiny Tapeout physical pins
    input  wire [7:0]          ui_in,
    input  wire [7:0]          uio_in,
    output reg  [7:0]          uo_out,
    output reg  [7:0]          uio_out,
    output reg  [7:0]          uio_oe,

    // Host SPI & IRQ
    output wire                spi_cs_n,
    output wire                spi_sck,
    output wire                spi_mosi,
    input  wire                spi_miso,
    input  wire                host_irq_n,

    // Per-lane pin buses (flattened for Yosys compatibility)
    output wire [N_LANES*8-1:0] lane_pin_in_flat,
    input  wire [N_LANES*8-1:0] lane_pin_out_flat,
    input  wire [N_LANES*8-1:0] lane_pin_oe_flat,
    input  wire [N_LANES*8-1:0] lane_od_mask_flat
);
    // Input synchronizer (full 2-FF CDC-safe stages on ALL 16 protocol inputs!)
    reg [7:0] ui_sync1_q, ui_sync_q;
    reg [7:0] uio_sync1_q, uio_sync_q;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ui_sync1_q  <= 8'd0;
            ui_sync_q   <= 8'd0;
            uio_sync1_q <= 8'd0;
            uio_sync_q  <= 8'd0;
        end else begin
            ui_sync1_q  <= ui_in;
            ui_sync_q   <= ui_sync1_q;
            uio_sync1_q <= uio_in;
            uio_sync_q  <= uio_sync1_q;
        end
    end

    // Host SPI disconnected safely in reclaim mode (CS_N forced high!)
    assign spi_cs_n = pin_reclaim ? 1'b1 : ui_in[0];
    assign spi_sck  = pin_reclaim ? 1'b0 : ui_in[1];
    assign spi_mosi = pin_reclaim ? 1'b0 : ui_in[2];

    // Feed synchronized pin state with per-lane alignment:
    //   lanes 0..3 see their own bidirectional uio pair at pin_in[1:0],
    //   a dedicated interference-free input at pin_in[2] (ui_in[3..6]),
    //   shared ui_in[7] at pin_in[3], and ui_in[2:0] on pin_in[7:5] when pin_reclaim==1.
    assign lane_pin_in_flat[0*8 +: 8] = {
        pin_reclaim ? ui_sync_q[2] : ui_sync_q[7],
        pin_reclaim ? ui_sync_q[1] : ui_sync_q[4],
        pin_reclaim ? ui_sync_q[0] : uio_sync_q[3],
        uio_sync_q[2], ui_sync_q[7], ui_sync_q[3], uio_sync_q[1:0]
    };
    assign lane_pin_in_flat[1*8 +: 8] = {
        pin_reclaim ? ui_sync_q[2] : ui_sync_q[7],
        pin_reclaim ? ui_sync_q[1] : ui_sync_q[5],
        pin_reclaim ? ui_sync_q[0] : uio_sync_q[5],
        uio_sync_q[4], ui_sync_q[7], ui_sync_q[4], uio_sync_q[3:2]
    };
    assign lane_pin_in_flat[2*8 +: 8] = {
        pin_reclaim ? ui_sync_q[2] : ui_sync_q[7],
        pin_reclaim ? ui_sync_q[1] : ui_sync_q[6],
        pin_reclaim ? ui_sync_q[0] : uio_sync_q[7],
        uio_sync_q[6], ui_sync_q[7], ui_sync_q[5], uio_sync_q[5:4]
    };
    assign lane_pin_in_flat[3*8 +: 8] = {
        pin_reclaim ? ui_sync_q[2] : ui_sync_q[7],
        pin_reclaim ? ui_sync_q[1] : ui_sync_q[3],
        pin_reclaim ? ui_sync_q[0] : uio_sync_q[1],
        uio_sync_q[0], ui_sync_q[7], ui_sync_q[6], uio_sync_q[7:6]
    };
    assign lane_pin_in_flat[4*8 +: 8] = {
        pin_reclaim ? ui_sync_q[2] : uio_sync_q[5],
        pin_reclaim ? ui_sync_q[1] : uio_sync_q[6],
        pin_reclaim ? ui_sync_q[0] : uio_sync_q[4],
        uio_sync_q[2], uio_sync_q[0], ui_sync_q[7], ui_sync_q[4], ui_sync_q[3]
    };

    genvar g;

    // Unpack lane outputs/oe/od_mask cleanly
    wire [7:0] l_out [0:N_LANES-1];
    wire [7:0] l_oe  [0:N_LANES-1];
    wire [7:0] l_od  [0:N_LANES-1];
    generate
        for (g = 0; g < N_LANES; g = g + 1) begin : g_unpack
            assign l_out[g] = lane_pin_out_flat[g*8 +: 8];
            assign l_oe[g]  = lane_pin_oe_flat[g*8 +: 8];
            assign l_od[g]  = lane_od_mask_flat[g*8 +: 8];
        end
    endgenerate

    // Map lane outputs to registered physical pins with strict open-drain clamp
    // uio[0..1]: Lane 0 pin 0..1 (e.g. I2C SDA/SCL or USB D+/D- or UART TX/RX)
    // uio[2..3]: Lane 1 pin 0..1 (e.g. SPI MOSI/SCLK)
    // uio[4..5]: Lane 2 pin 0..1 (e.g. 10BASE-T TXP/TXN)
    // uio[6..7]: Lane 3 pin 0..1 (e.g. auxiliary/CAN)
    // uo_out[2..6]: Lane 0..4 pin 0 mirror; uo_out[7]: Lane 4 pin 1
    wire [7:0] cand_uio_out = {l_out[3][1:0], l_out[2][1:0], l_out[1][1:0], l_out[0][1:0]};
    wire [7:0] cand_uio_oe  = {l_oe[3][1:0],  l_oe[2][1:0],  l_oe[1][1:0],  l_oe[0][1:0]};
    wire [7:0] cand_uio_od  = {l_od[3][1:0],  l_od[2][1:0],  l_od[1][1:0],  l_od[0][1:0]};
    wire [7:0] safe_uio_out = cand_uio_out & ~cand_uio_od;

    wire [7:0] cand_uo_out = {
        l_out[4][1],
        l_out[4][0],
        l_out[3][0],
        l_out[2][0],
        l_out[1][0],
        l_out[0][0],
        pin_reclaim ? l_out[1][1] : host_irq_n,
        pin_reclaim ? l_out[0][1] : spi_miso
    };

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            uo_out  <= 8'd0;
            uio_out <= 8'd0;
            uio_oe  <= 8'd0;
        end else begin
            uo_out  <= cand_uo_out;
            uio_out <= safe_uio_out;
            uio_oe  <= cand_uio_oe;
        end
    end

`ifdef FORMAL
    reg f_past_valid = 1'b0;
    reg f_past_valid2 = 1'b0;
    always @(posedge clk) begin
        f_past_valid  <= 1'b1;
        f_past_valid2 <= f_past_valid;
        if (!f_past_valid) assume (!rst_n);

        // Host SPI is strictly isolated when pin_reclaim == 1
        if (pin_reclaim) assert (spi_cs_n == 1'b1);

        if (f_past_valid) begin
            if (!rst_n || !$past(rst_n)) begin
                assert (uo_out == 8'd0);
                assert (uio_out == 8'd0);
                assert (uio_oe == 8'd0);
            end else begin
                // Unbounded global open-drain non-contention across all 8 bidirectional pads!
                assert (($past(cand_uio_od) & uio_out & uio_oe) == 8'd0);
            end
            cover (rst_n && pin_reclaim);
            cover (rst_n && cand_uio_od != 8'd0 && uio_oe != 8'd0);
        end
        if (f_past_valid2 && rst_n && $past(rst_n) && $past(rst_n, 2)) begin
            // Per-lane aligned 2-FF synchronized bidirectional feedback invariants
            assert (lane_pin_in_flat[0*8 +: 2] == $past(uio_in[1:0], 2));
            assert (lane_pin_in_flat[1*8 +: 2] == $past(uio_in[3:2], 2));
            assert (lane_pin_in_flat[2*8 +: 2] == $past(uio_in[5:4], 2));
            assert (lane_pin_in_flat[3*8 +: 2] == $past(uio_in[7:6], 2));
            if (pin_reclaim) begin
                assert (lane_pin_in_flat[0*8 + 5 +: 3] == $past(ui_in[2:0], 2));
            end
        end
    end
`endif
endmodule

`default_nettype wire
