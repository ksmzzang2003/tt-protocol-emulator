`timescale 1ns/1ps
`default_nettype none

module xbar_arb_fair_wrap (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [39:0] evt_set_flat,
    input  wire [39:0] evt_clr_flat,
    input  wire [4:0]  out_valid,
    input  wire [14:0] out_dst_flat,
    input  wire [79:0] out_data_flat,
    input  wire [4:0]  in_ack
);
    wire [7:0]  evt_latched;
    wire [4:0]  in_valid;
    wire [79:0] in_data_flat;

    chronos_xbar #(
        .N_LANES(5)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .evt_set_flat(evt_set_flat),
        .evt_clr_flat(evt_clr_flat),
        .evt_latched(evt_latched),
        .out_valid(out_valid),
        .out_dst_flat(out_dst_flat),
        .out_data_flat(out_data_flat),
        .in_ack(in_ack),
        .in_valid(in_valid),
        .in_data_flat(in_data_flat)
    );

    integer k, s;
    reg [7:0] any_set, any_clr;
    reg [4:0] had_src;
    always @(*) begin
        any_set = 8'd0;
        any_clr = 8'd0;
        for (k = 0; k < 5; k = k + 1) begin
            any_set = any_set | evt_set_flat[k*8 +: 8];
            any_clr = any_clr | evt_clr_flat[k*8 +: 8];
        end
        had_src = 5'd0;
        for (k = 0; k < 5; k = k + 1) begin
            for (s = 0; s < 5; s = s + 1) begin
                if (out_valid[s] && (out_dst_flat[s*3 +: 3] == k[2:0]))
                    had_src[k] = 1'b1;
            end
        end
    end

    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        if (f_past_valid && rst_n && $past(rst_n)) begin
            // Event set strictly dominates clear on same cycle (sticky event bus)
            assert ((evt_latched & $past(any_set)) == $past(any_set));
            // No spurious event bits appear without being previously latched or set
            assert ((evt_latched & ~($past(evt_latched) | $past(any_set))) == 8'd0);
            // No spurious mailbox valid appears without prior valid or matching source
            for (k = 0; k < 5; k = k + 1) begin
                if (in_valid[k]) begin
                    assert ($past(in_valid[k]) || $past(had_src[k]));
                end
            end
            cover (in_valid == 5'b00011);
            cover (evt_latched != 8'd0 && $past(any_clr) != 8'd0);
        end
    end
endmodule

`default_nettype wire
