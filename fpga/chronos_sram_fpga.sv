`timescale 1ns/1ps
`default_nettype none

// Synthesizable FPGA BRAM drop-in replacement for foundry `RM_IHPSG13_1P_256x32_c2_bm_bist`.
// Infers block RAM cleanly in Yosys ECP5/iCE40 and Xilinx Vivado.
module RM_IHPSG13_1P_256x32_c2_bm_bist (
    input  wire        A_CLK,
    input  wire        A_MEN,
    input  wire        A_WEN,
    input  wire        A_REN,
    input  wire [7:0]  A_ADDR,
    input  wire [31:0] A_DIN,
    input  wire        A_DLY,
    input  wire [31:0] A_BM,
    input  wire        A_BIST_CLK,
    input  wire        A_BIST_EN,
    input  wire        A_BIST_MEN,
    input  wire        A_BIST_WEN,
    input  wire        A_BIST_REN,
    input  wire [7:0]  A_BIST_ADDR,
    input  wire [31:0] A_BIST_DIN,
    input  wire [31:0] A_BIST_BM,
    output reg  [31:0] A_DOUT
);
    reg [31:0] mem [0:255];

    always @(posedge A_CLK) begin
        if (A_MEN) begin
            if (A_WEN) begin
                mem[A_ADDR] <= (mem[A_ADDR] & ~A_BM) | (A_DIN & A_BM);
            end
            if (A_REN) begin
                A_DOUT <= mem[A_ADDR];
            end
        end
    end
endmodule

`default_nettype wire
