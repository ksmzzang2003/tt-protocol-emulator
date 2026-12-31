`timescale 1ns/1ps
`default_nettype none

module line_rlc_seq_wrap (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        clr_rlc,
    input  wire [15:0] lut16,
    input  wire        in_bit,
    input  wire        rlc_en,
    input  wire        rlc_target,
    input  wire [2:0]  rlc_thresh
);
    reg       state_hi_q;
    reg       prev_state_q;
    reg [2:0] rlc_cnt_q;
    reg       rlc_hit_q;

    wire       out_bit;
    wire       next_prev;
    wire       next_state_hi;
    wire [2:0] next_rlc_cnt;
    wire       next_rlc_hit;

    chronos_line_unit dut (
        .lut16(lut16),
        .state_hi(state_hi_q),
        .prev_state(prev_state_q),
        .in_bit(in_bit),
        .rlc_en(rlc_en),
        .rlc_target(rlc_target),
        .rlc_thresh(rlc_thresh),
        .rlc_cnt(rlc_cnt_q),
        .rlc_hit(rlc_hit_q),
        .out_bit(out_bit),
        .next_prev(next_prev),
        .next_state_hi(next_state_hi),
        .next_rlc_cnt(next_rlc_cnt),
        .next_rlc_hit(next_rlc_hit)
    );

    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        if (!rst_n || clr_rlc) begin
            state_hi_q   <= 1'b0;
            prev_state_q <= 1'b0;
            rlc_cnt_q    <= 3'd0;
            rlc_hit_q    <= 1'b0;
        end else begin
            state_hi_q   <= next_state_hi;
            prev_state_q <= next_prev;
            rlc_cnt_q    <= next_rlc_cnt;
            rlc_hit_q    <= next_rlc_hit;
        end

        if (f_past_valid && rst_n && $past(rst_n) && !$past(clr_rlc)) begin
            // Sequential stickiness: once rlc_hit_q is set, it stays set until explicit clr_rlc!
            if ($past(rlc_hit_q)) assert (rlc_hit_q == 1'b1);
            // Legacy 2-state LUTs strictly keep state_hi_q == 0
            if ($past(lut16[15:4]) == 12'd0) assert (state_hi_q == 1'b0);
            // Disabled RLC strictly holds count and hit
            if (!$past(rlc_en)) begin
                assert (rlc_cnt_q == $past(rlc_cnt_q));
                assert (rlc_hit_q == $past(rlc_hit_q));
            end
            // Counter saturates at 7 (never wraps to 0 on matching run)
            if ($past(rlc_en) && $past(in_bit == rlc_target) && $past(rlc_cnt_q) == 3'd7)
                assert (rlc_cnt_q == 3'd7);
            // Reachability covers: USB 6-ones stuff hit, CAN 5-bit stuff hit, MLT-3, Deglitcher
            cover (rlc_hit_q && rlc_thresh == 3'd6);
            cover (rlc_hit_q && rlc_thresh == 3'd5);
            cover (rlc_cnt_q == 3'd7);
            cover (lut16 == 16'h7866 && {state_hi_q, prev_state_q} == 2'b11);
            cover (lut16 == 16'hAAE8 && state_hi_q == 1'b1 && prev_state_q == 1'b1);
        end
    end
endmodule

`default_nettype wire
