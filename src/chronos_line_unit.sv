`timescale 1ns/1ps
`default_nettype none

// Programmable 16-bit 4-State Universal Mealy Line-Code LUT + sticky Run-Length Counter (RLC).
// - Legacy 2-state mode (auto-selected when lut16[15:4] == 12'd0): 100% backward compatible
//   (NRZ 0x000A, NRZI 0x0009, etc.), next_state_hi strictly 0.
// - Unlocked 4-state Mealy mode (lut16[15:4] != 12'd0, uses all 16 bits of lut16):
//   idx = {state_hi, prev_state, in_bit}
//   out_bit = lut16[idx], next_prev = out_bit, next_state_hi = lut16[{1'b1, idx}]
//   Examples: MLT-3 (16'h7866), Bipolar AMI (16'h3CAA), 3-tap majority deglitch (16'hAAE8).
module chronos_line_unit (
    input  wire [15:0] lut16,
    input  wire        state_hi,
    input  wire        prev_state,
    input  wire        in_bit,
    input  wire        rlc_en,
    input  wire        rlc_target,
    input  wire [2:0]  rlc_thresh,
    input  wire [2:0]  rlc_cnt,
    input  wire        rlc_hit,
    output wire        out_bit,
    output wire        next_prev,
    output wire        next_state_hi,
    output wire [2:0]  next_rlc_cnt,
    output wire        next_rlc_hit
);
    wire       mealy4_en = |lut16[15:4];
    wire [2:0] lut_idx   = {mealy4_en ? state_hi : 1'b0, prev_state, in_bit};
    assign out_bit       = lut16[{1'b0, lut_idx}];
    assign next_prev     = out_bit;
    assign next_state_hi = mealy4_en ? lut16[{1'b1, lut_idx}] : 1'b0;

    wire       match = (in_bit == rlc_target);
    wire [2:0] inc_cnt = (rlc_cnt == 3'd7) ? 3'd7 : (rlc_cnt + 3'd1);

    assign next_rlc_cnt = !rlc_en ? rlc_cnt : (match ? inc_cnt : 3'd0);
    assign next_rlc_hit = !rlc_en ? rlc_hit :
                          (rlc_hit || (match && (inc_cnt >= rlc_thresh)));

`ifdef FORMAL
    always @(*) begin
        // Backward compatibility: legacy 2-state LUTs strictly force next_state_hi == 0
        if (lut16[15:4] == 12'd0) assert (next_state_hi == 1'b0);
        // NRZ identity LUT = 0x000A
        if (lut16 == 16'h000A) assert (out_bit == in_bit);
        // NRZI LUT = 0x0009 (toggle on 0, hold on 1)
        if (lut16 == 16'h0009) assert (out_bit == (in_bit ? prev_state : ~prev_state));
        // 4-state MLT-3 (16'h7866): hold on 0, increment phase mod 4 on 1
        if (lut16 == 16'h7866) begin
            if (!in_bit) assert ({next_state_hi, next_prev} == {state_hi, prev_state});
            else         assert ({next_state_hi, next_prev} == ({state_hi, prev_state} + 2'd1));
        end
        // 4-state Bipolar AMI (16'h3CAA): out=in_bit, state_hi tracks next mark polarity
        if (lut16 == 16'h3CAA) begin
            assert (out_bit == in_bit);
            assert (next_state_hi == (state_hi ^ prev_state));
        end
        // 4-state 3-tap majority deglitcher (16'hAAE8): out=maj3(state_hi, prev_state, in_bit), next_state_hi=in_bit
        if (lut16 == 16'hAAE8) begin
            assert (out_bit == ((state_hi & prev_state) | (state_hi & in_bit) | (prev_state & in_bit)));
            assert (next_state_hi == in_bit);
        end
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
