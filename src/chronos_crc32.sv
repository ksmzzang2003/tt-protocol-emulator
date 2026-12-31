`timescale 1ns/1ps
`default_nettype none

// Universal 1..32-bit programmable GF(2) LFSR / CRC single-bit step.
// Supports MSB-first (reflect=0: USB CRC5/16, Ethernet CRC32, CAN CRC15, SD CRC7)
// and LSB-first reflected (reflect=1: Modbus RTU 0xA001, Maxim 1-Wire 0x8C, IEEE 0xEDB88320).
module chronos_crc32 (
    input  wire [31:0] lfsr_in,
    input  wire [31:0] poly,
    input  wire [4:0]  width_m1, // 0..31 -> CRC width 1..32
    input  wire        reflect,  // 0 = MSB-first left-shift, 1 = LSB-first reflected right-shift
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
    wire [31:0] poly_m    = poly & width_mask;

    // MSB-first (left-shift) path
    wire        msb_tap   = lfsr_in[width_m1];
    wire        fb_m      = msb_tap ^ in_bit;
    wire [31:0] shifted_m = {lfsr_in[30:0], 1'b0} & width_mask;
    wire [31:0] out_m     = fb_m ? (shifted_m ^ poly_m) : shifted_m;

    // LSB-first reflected (right-shift) path — native Modbus 0xA001 / Maxim 0x8C / IEEE 0xEDB88320!
    wire [31:0] lfsr_m    = lfsr_in & width_mask;
    wire        fb_r      = lfsr_in[0] ^ in_bit;
    wire [31:0] shifted_r = {1'b0, lfsr_m[31:1]};
    wire [31:0] out_r     = fb_r ? (shifted_r ^ poly_m) : shifted_r;

    assign lfsr_out = reflect ? out_r : out_m;

`ifdef FORMAL
    always @(*) begin
        // Upper bits above width_m1 are strictly masked to 0 in BOTH modes
        assert ((lfsr_out & ~width_mask) == 32'd0);
        if (!reflect) begin
            if ((lfsr_in[width_m1] ^ in_bit) == 1'b0) begin
                assert (lfsr_out == (({lfsr_in[30:0], 1'b0}) & width_mask));
            end else begin
                assert (lfsr_out == ((({lfsr_in[30:0], 1'b0}) ^ poly) & width_mask));
            end
        end else begin
            if ((lfsr_in[0] ^ in_bit) == 1'b0) begin
                assert (lfsr_out == {1'b0, lfsr_m[31:1]});
            end else begin
                assert (lfsr_out == ({1'b0, lfsr_m[31:1]} ^ poly_m));
            end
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
