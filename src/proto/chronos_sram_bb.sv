`timescale 1ns/1ps
`default_nettype none

// Exact blackbox wrappers matching IHP-Open-PDK sg13cmos5l_sram / sg13g2_sram macro ports.
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off DECLFILENAME */

(* blackbox *)
module RM_IHPSG13_1P_256x32_c2_bm_bist (
    input  wire        A_CLK,
    input  wire        A_MEN,
    input  wire        A_WEN,
    input  wire        A_REN,
    input  wire [7:0]  A_ADDR,
    input  wire [31:0] A_DIN,
    input  wire        A_DLY,
    output wire [31:0] A_DOUT,
    input  wire [31:0] A_BM,
    input  wire        A_BIST_CLK,
    input  wire        A_BIST_EN,
    input  wire        A_BIST_MEN,
    input  wire        A_BIST_WEN,
    input  wire        A_BIST_REN,
    input  wire [7:0]  A_BIST_ADDR,
    input  wire [31:0] A_BIST_DIN,
    input  wire [31:0] A_BIST_BM
);
`ifndef SYNTHESIS
    reg [31:0] mem [0:255];
    reg [31:0] dout_q;
    assign A_DOUT = dout_q;
    always @(posedge A_CLK) begin
        if (A_MEN && A_WEN) mem[A_ADDR] <= (mem[A_ADDR] & ~A_BM) | (A_DIN & A_BM);
        if (A_MEN && A_REN) dout_q <= mem[A_ADDR];
    end
`endif
endmodule

(* blackbox *)
module RM_IHPSG13_1P_512x32_c2_bm_bist (
    input  wire        A_CLK,
    input  wire        A_MEN,
    input  wire        A_WEN,
    input  wire        A_REN,
    input  wire [8:0]  A_ADDR,
    input  wire [31:0] A_DIN,
    input  wire        A_DLY,
    output wire [31:0] A_DOUT,
    input  wire [31:0] A_BM,
    input  wire        A_BIST_CLK,
    input  wire        A_BIST_EN,
    input  wire        A_BIST_MEN,
    input  wire        A_BIST_WEN,
    input  wire        A_BIST_REN,
    input  wire [8:0]  A_BIST_ADDR,
    input  wire [31:0] A_BIST_DIN,
    input  wire [31:0] A_BIST_BM
);
`ifndef SYNTHESIS
    reg [31:0] mem [0:511];
    reg [31:0] dout_q;
    assign A_DOUT = dout_q;
    always @(posedge A_CLK) begin
        if (A_MEN && A_WEN) mem[A_ADDR] <= (mem[A_ADDR] & ~A_BM) | (A_DIN & A_BM);
        if (A_MEN && A_REN) dout_q <= mem[A_ADDR];
    end
`endif
endmodule

(* blackbox *)
module RM_IHPSG13_1P_512x16_c2_bm_bist (
    input  wire        A_CLK,
    input  wire        A_MEN,
    input  wire        A_WEN,
    input  wire        A_REN,
    input  wire [8:0]  A_ADDR,
    input  wire [15:0] A_DIN,
    input  wire        A_DLY,
    output wire [15:0] A_DOUT,
    input  wire [15:0] A_BM,
    input  wire        A_BIST_CLK,
    input  wire        A_BIST_EN,
    input  wire        A_BIST_MEN,
    input  wire        A_BIST_WEN,
    input  wire        A_BIST_REN,
    input  wire [8:0]  A_BIST_ADDR,
    input  wire [15:0] A_BIST_DIN,
    input  wire [15:0] A_BIST_BM
);
`ifndef SYNTHESIS
    reg [15:0] mem [0:511];
    reg [15:0] dout_q;
    assign A_DOUT = dout_q;
    always @(posedge A_CLK) begin
        if (A_MEN && A_WEN) mem[A_ADDR] <= (mem[A_ADDR] & ~A_BM) | (A_DIN & A_BM);
        if (A_MEN && A_REN) dout_q <= mem[A_ADDR];
    end
`endif
endmodule

(* blackbox *)
module RM_IHPSG13_2P_512x16_c2_bm_bist (
    input  wire        A_CLK,
    input  wire        A_MEN,
    input  wire        A_WEN,
    input  wire        A_REN,
    input  wire [8:0]  A_ADDR,
    input  wire [15:0] A_DIN,
    input  wire        A_DLY,
    output wire [15:0] A_DOUT,
    input  wire [15:0] A_BM,
    input  wire        A_BIST_CLK,
    input  wire        A_BIST_EN,
    input  wire        A_BIST_MEN,
    input  wire        A_BIST_WEN,
    input  wire        A_BIST_REN,
    input  wire [8:0]  A_BIST_ADDR,
    input  wire [15:0] A_BIST_DIN,
    input  wire [15:0] A_BIST_BM,
    input  wire        B_CLK,
    input  wire        B_MEN,
    input  wire        B_WEN,
    input  wire        B_REN,
    input  wire [8:0]  B_ADDR,
    input  wire [15:0] B_DIN,
    input  wire        B_DLY,
    output wire [15:0] B_DOUT,
    input  wire [15:0] B_BM,
    input  wire        B_BIST_CLK,
    input  wire        B_BIST_EN,
    input  wire        B_BIST_MEN,
    input  wire        B_BIST_WEN,
    input  wire        B_BIST_REN,
    input  wire [8:0]  B_BIST_ADDR,
    input  wire [15:0] B_BIST_DIN,
    input  wire [15:0] B_BIST_BM
);
`ifndef SYNTHESIS
    reg [15:0] mem [0:511];
    reg [15:0] dout_a_q, dout_b_q;
    assign A_DOUT = dout_a_q;
    assign B_DOUT = dout_b_q;
    always @(posedge A_CLK) begin
        if (A_MEN && A_WEN) mem[A_ADDR] <= (mem[A_ADDR] & ~A_BM) | (A_DIN & A_BM);
        if (A_MEN && A_REN) dout_a_q <= mem[A_ADDR];
    end
    always @(posedge B_CLK) begin
        if (B_MEN && B_WEN) mem[B_ADDR] <= (mem[B_ADDR] & ~B_BM) | (B_DIN & B_BM);
        if (B_MEN && B_REN) dout_b_q <= mem[B_ADDR];
    end
`endif
endmodule

/* verilator lint_on DECLFILENAME */
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_on UNDRIVEN */
`default_nettype wire
