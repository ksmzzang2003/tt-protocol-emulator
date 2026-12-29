`timescale 1ns/1ps
`default_nettype none

// Optimized / structurally transformed variant of smoke_lane for EQY equivalence gating.
// - Explicit 1-bit masked polynomial AND reduction (avoids mux-style ternary wording)
// - Factored open-drain output enable gating
module smoke_lane (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        en,
    input  wire        in_bit,
    input  wire        od_mode,
    input  wire        tx_bit,
    input  wire [15:0] poly_cfg,
    output reg  [15:0] cycle_cnt,
    output reg  [15:0] crc,
    output reg         pin_out,
    output reg         pin_oe
);
    wire fb = crc[15] ^ in_bit;
    wire [15:0] shifted = {crc[14:0], 1'b0};
    wire [15:0] mask    = {16{fb}} & poly_cfg;
    wire [15:0] next_crc = shifted ^ mask;

    wire next_out = (~od_mode) & tx_bit;
    wire next_oe  = od_mode ? (~tx_bit) : 1'b1;

    always @(posedge clk) begin
        if (!rst_n) begin
            cycle_cnt <= 16'd0;
            crc       <= 16'hFFFF;
            pin_out   <= 1'b0;
            pin_oe    <= 1'b0;
        end else begin
            cycle_cnt <= en ? (cycle_cnt + 16'd1) : cycle_cnt;
            crc       <= en ? next_crc : crc;
            pin_out   <= en & next_out;
            pin_oe    <= en & next_oe;
        end
    end
endmodule

`default_nettype wire
