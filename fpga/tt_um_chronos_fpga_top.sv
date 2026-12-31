`timescale 1ns/1ps
`default_nettype none

// Turnkey FPGA top-level wrapper for Chronos-5.1 (`tt_um_chronos`).
// Targets Lattice ECP5 (ULX3S) or Xilinx Artix-7 (Basys 3) with behavioral BRAMs.
module tt_um_chronos_fpga_top (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe
);
    tt_um_chronos u_dut (
        .ui_in(ui_in),
        .uo_out(uo_out),
        .uio_in(uio_in),
        .uio_out(uio_out),
        .uio_oe(uio_oe),
        .ena(1'b1),
        .clk(clk),
        .rst_n(rst_n)
    );
endmodule

`default_nettype wire
