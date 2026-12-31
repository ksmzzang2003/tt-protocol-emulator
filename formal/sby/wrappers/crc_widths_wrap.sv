`timescale 1ns/1ps
`default_nettype none

module crc_widths_wrap (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [31:0] lfsr_in,
    input  wire [31:0] poly,
    input  wire [4:0]  width_m1,
    input  wire        reflect,
    input  wire        in_bit
);
    wire [31:0] lfsr_out;

    chronos_crc32 dut (
        .lfsr_in(lfsr_in),
        .poly(poly),
        .width_m1(width_m1),
        .reflect(reflect),
        .in_bit(in_bit),
        .lfsr_out(lfsr_out)
    );

    reg [31:0] last_out_q;
    reg [4:0]  last_wm1_q;

    // Independent mask computation for all 32 widths (both MSB-first & reflected LSB-first)
    wire [31:0] ref_mask  = (width_m1 == 5'd31) ? 32'hFFFF_FFFF : ((32'd1 << (width_m1 + 5'd1)) - 32'd1);
    wire        ref_fb_m  = lfsr_in[width_m1] ^ in_bit;
    wire [31:0] ref_out_m = (({lfsr_in[30:0], 1'b0} ^ (ref_fb_m ? poly : 32'd0)) & ref_mask);

    wire [31:0] lfsr_m    = lfsr_in & ref_mask;
    wire [31:0] poly_m    = poly & ref_mask;
    wire        ref_fb_r  = lfsr_in[0] ^ in_bit;
    wire [31:0] ref_out_r = ({1'b0, lfsr_m[31:1]} ^ (ref_fb_r ? poly_m : 32'd0));

    wire [31:0] ref_out   = reflect ? ref_out_r : ref_out_m;

    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        if (!rst_n) begin
            last_out_q <= 32'd0;
            last_wm1_q <= 5'd0;
        end else begin
            last_out_q <= lfsr_out;
            last_wm1_q <= width_m1;
            // Exact equivalence against independent shift-and-mask specification for ALL 32 widths & BOTH reflect modes
            assert (lfsr_out == ref_out);
            assert ((lfsr_out & ~ref_mask) == 32'd0);
            // Protocol-specific width invariants
            if (width_m1 == 5'd3)  assert (lfsr_out[31:4] == 28'd0);   // SENT CRC-4
            if (width_m1 == 5'd4)  assert (lfsr_out[31:5] == 27'd0);   // USB CRC-5
            if (width_m1 == 5'd6)  assert (lfsr_out[31:7] == 25'd0);   // SD CRC-7
            if (width_m1 == 5'd7)  assert (lfsr_out[31:8] == 24'd0);   // 1-Wire/SMBus CRC-8
            if (width_m1 == 5'd14) assert (lfsr_out[31:15] == 17'd0);  // CAN CRC-15
            if (width_m1 == 5'd15) assert (lfsr_out[31:16] == 16'd0);  // Modbus/USB CRC-16
            // Concrete single-step vector checks (MSB-first)
            if (!reflect && width_m1 == 5'd4 && poly == 32'h05 && lfsr_in == 32'h1F && in_bit == 1'b1)
                assert (lfsr_out == 32'h1E);
            if (!reflect && width_m1 == 5'd31 && poly == 32'h04C11DB7 && lfsr_in == 32'd0 && in_bit == 1'b1)
                assert (lfsr_out == 32'h04C11DB7);
            // Concrete single-step vector checks (reflected LSB-first)
            if (reflect && width_m1 == 5'd15 && poly == 32'hA001 && lfsr_in == 32'hFFFF && in_bit == 1'b0)
                assert (lfsr_out == (32'h7FFF ^ 32'hA001));
            if (reflect && width_m1 == 5'd7 && poly == 32'h8C && lfsr_in == 32'h00 && in_bit == 1'b1)
                assert (lfsr_out == 32'h8C);
            cover (width_m1 == 5'd4 && lfsr_out != 32'd0);
            cover (width_m1 == 5'd14 && lfsr_out != 32'd0);
            cover (width_m1 == 5'd31 && lfsr_out != 32'd0);
            cover (reflect && width_m1 == 5'd15 && lfsr_out != 32'd0);
        end
    end
endmodule

`default_nettype wire
