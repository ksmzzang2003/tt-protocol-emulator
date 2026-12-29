`timescale 1ns/1ps
`default_nettype none

// Universal 1..32-bit programmable GF(2) LFSR / CRC single-bit step.
// Supports USB CRC5/16, IEEE 802.3 Ethernet CRC32, CAN CRC15, 1-Wire CRC8, SD CRC7.
module chronos_crc32 (
    input  wire [31:0] lfsr_in,
    input  wire [31:0] poly,
    input  wire [4:0]  width_m1, // 0..31 -> CRC width 1..32
    input  wire        in_bit,
    output wire [31:0] lfsr_out
);
    // Exact width mask via thermometric compare (eliminates barrel shifter + subtractor)
    reg [31:0] width_mask;
    integer b;
    always @(*) begin
        for (b = 0; b < 32; b = b + 1) begin
            width_mask[b] = (b[4:0] <= width_m1);
        end
    end
    wire        msb_tap    = lfsr_in[width_m1];
    wire        fb         = msb_tap ^ in_bit;
    wire [31:0] shifted    = {lfsr_in[30:0], 1'b0} & width_mask;
    wire [31:0] poly_m     = poly & width_mask;

    assign lfsr_out = fb ? (shifted ^ poly_m) : shifted;

`ifdef FORMAL
    always @(*) begin
        // Upper bits above width_m1 are strictly masked to 0
        assert ((lfsr_out & ~width_mask) == 32'd0);
        // Zero-input stability when MSB^in_bit == 0
        if ((lfsr_in[width_m1] ^ in_bit) == 1'b0) begin
            assert (lfsr_out == (({lfsr_in[30:0], 1'b0}) & width_mask));
        end else begin
            assert (lfsr_out == ((({lfsr_in[30:0], 1'b0}) ^ poly) & width_mask));
        end
        // Concrete width=5 (USB CRC5) check
        if (width_m1 == 5'd4) begin
            assert (lfsr_out[31:5] == 27'd0);
        end
        // Concrete width=1 (parity) check
        if (width_m1 == 5'd0) begin
            assert (lfsr_out[31:1] == 31'd0);
            assert (lfsr_out[0] == ((lfsr_in[0] ^ in_bit) ? poly[0] : 1'b0));
        end
    end
`endif
endmodule

`default_nettype wire
