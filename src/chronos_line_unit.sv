`timescale 1ns/1ps
`default_nettype none

// Programmable 16-bit Line-Code LUT + sticky Run-Length Counter (RLC).
// Expresses NRZ, NRZI, differential transitions, and USB/CAN/HDLC bit-stuff detection
// with zero protocol-specific silicon.
module chronos_line_unit (
    input  wire [15:0] lut16,
    input  wire        prev_state,
    input  wire        in_bit,
    input  wire        rlc_en,
    input  wire        rlc_target,
    input  wire [2:0]  rlc_thresh,
    input  wire [2:0]  rlc_cnt,
    input  wire        rlc_hit,
    output wire        out_bit,
    output wire        next_prev,
    output wire [2:0]  next_rlc_cnt,
    output wire        next_rlc_hit
);
    wire [3:0] lut_idx = {2'b00, prev_state, in_bit};
    assign out_bit   = lut16[lut_idx];
    assign next_prev = out_bit;

    wire       match = (in_bit == rlc_target);
    wire [2:0] inc_cnt = (rlc_cnt == 3'd7) ? 3'd7 : (rlc_cnt + 3'd1);

    assign next_rlc_cnt = !rlc_en ? rlc_cnt : (match ? inc_cnt : 3'd0);
    assign next_rlc_hit = !rlc_en ? rlc_hit :
                          (rlc_hit || (match && (inc_cnt >= rlc_thresh)));

`ifdef FORMAL
    always @(*) begin
        // NRZ identity LUT = 0x000A
        if (lut16 == 16'h000A) assert (out_bit == in_bit);
        // NRZI LUT = 0x0009 (toggle on 0, hold on 1)
        if (lut16 == 16'h0009) assert (out_bit == (in_bit ? prev_state : ~prev_state));
        // Sticky rlc_hit invariant: never clears spontaneously inside line unit
        if (rlc_hit) assert (next_rlc_hit);
        // Saturating counter: never wraps from 7 to 0 on matching bit
        if (rlc_en && match && rlc_cnt == 3'd7) assert (next_rlc_cnt == 3'd7);
        // Non-matching bit resets run count to 0
        if (rlc_en && !match) assert (next_rlc_cnt == 3'd0);
    end
`endif
endmodule

`default_nettype wire
