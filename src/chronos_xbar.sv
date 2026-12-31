`timescale 1ns/1ps
`default_nettype none

// 5-lane inter-lane event bus + 16-bit mailbox stream crossbar.
// Deterministic priority: higher-index lane wins simultaneous write to same destination.
module chronos_xbar #(
    parameter int N_LANES = 5
) (
    input  wire                clk,
    input  wire                rst_n,

    // Event bus (8 sticky event bits shared across all lanes)
    input  wire [N_LANES*8-1:0] evt_set_flat,
    input  wire [N_LANES*8-1:0] evt_clr_flat,
    output reg  [7:0]           evt_latched,

    // Stream mailbox inputs from lanes
    input  wire [N_LANES-1:0]    out_valid,
    input  wire [N_LANES*3-1:0]  out_dst_flat,
    input  wire [N_LANES*16-1:0] out_data_flat,

    // Stream mailbox outputs to lanes
    input  wire [N_LANES-1:0]    in_ack,
    output reg  [N_LANES-1:0]    in_valid,
    output wire [N_LANES*16-1:0] in_data_flat,

    // Virtual Meta-Lane destinations (dst = 5, 6, 7 -> autonomous SRAM DMA & hot-swap)
    output wire                  meta_valid,
    output wire [1:0]            meta_port,
    output wire [15:0]           meta_data
);
    reg [15:0] data_q [0:N_LANES-1];
    reg [7:0]  set_or;
    reg [7:0]  clr_or;

    integer i_comb;
    always @(*) begin
        set_or = 8'd0;
        clr_or = 8'd0;
        for (i_comb = 0; i_comb < N_LANES; i_comb = i_comb + 1) begin
            set_or = set_or | evt_set_flat[i_comb*8 +: 8];
            clr_or = clr_or | evt_clr_flat[i_comb*8 +: 8];
        end
    end

    wire [N_LANES-1:0] win_valid;
    wire [15:0]        win_data [0:N_LANES-1];

    genvar g, s_g;
    generate
        for (g = 0; g < N_LANES; g = g + 1) begin : g_pack
            assign in_data_flat[g*16 +: 16] = data_q[g];

            wire [N_LANES-1:0] hit;
            for (s_g = 0; s_g < N_LANES; s_g = s_g + 1) begin : g_src
                assign hit[s_g] = out_valid[s_g] && (out_dst_flat[s_g*3 +: 3] == g[2:0]);
            end

            assign win_valid[g] = |hit;

            // Balanced 5:1 priority mux: higher-index source lane wins simultaneous write.
            reg [15:0] sel_data;
            always @(*) begin
                casez (hit)
                    5'b1????: sel_data = out_data_flat[4*16 +: 16];
                    5'b01???: sel_data = out_data_flat[3*16 +: 16];
                    5'b001??: sel_data = out_data_flat[2*16 +: 16];
                    5'b0001?: sel_data = out_data_flat[1*16 +: 16];
                    5'b00001: sel_data = out_data_flat[0*16 +: 16];
                    default:  sel_data = 16'd0;
                endcase
            end
            assign win_data[g] = sel_data;
        end
    endgenerate

    // Combinational virtual Meta-Lane arbiter (dst = 5 -> port 0, 6 -> port 1, 7 -> port 2)
    // Highest-index lane wins on simultaneous write (same priority rule as lanes 0..4).
    wire [N_LANES-1:0] meta_hit;
    genvar ms;
    generate
        for (ms = 0; ms < N_LANES; ms = ms + 1) begin : g_meta_src
            assign meta_hit[ms] = out_valid[ms] && (out_dst_flat[ms*3 +: 3] >= 3'd5);
        end
    endgenerate

    assign meta_valid = |meta_hit;
    reg [2:0]  meta_sub_c;
    reg [15:0] meta_data_c;
    always @(*) begin
        casez (meta_hit)
            5'b1????: begin meta_sub_c = out_dst_flat[4*3 +: 3] - 3'd5; meta_data_c = out_data_flat[4*16 +: 16]; end
            5'b01???: begin meta_sub_c = out_dst_flat[3*3 +: 3] - 3'd5; meta_data_c = out_data_flat[3*16 +: 16]; end
            5'b001??: begin meta_sub_c = out_dst_flat[2*3 +: 3] - 3'd5; meta_data_c = out_data_flat[2*16 +: 16]; end
            5'b0001?: begin meta_sub_c = out_dst_flat[1*3 +: 3] - 3'd5; meta_data_c = out_data_flat[1*16 +: 16]; end
            5'b00001: begin meta_sub_c = out_dst_flat[0*3 +: 3] - 3'd5; meta_data_c = out_data_flat[0*16 +: 16]; end
            default:  begin meta_sub_c = 3'd0;                          meta_data_c = 16'd0; end
        endcase
    end
    assign meta_port = meta_sub_c[1:0];
    assign meta_data = meta_data_c;

    integer d;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            evt_latched <= 8'd0;
            in_valid    <= {N_LANES{1'b0}};
            for (d = 0; d < N_LANES; d = d + 1) begin
                data_q[d] <= 16'd0;
            end
        end else begin
            evt_latched <= (evt_latched & ~clr_or) | set_or;
            for (d = 0; d < N_LANES; d = d + 1) begin
                if (win_valid[d]) begin
                    in_valid[d] <= 1'b1;
                    data_q[d]   <= win_data[d];
                end else if (in_ack[d]) begin
                    in_valid[d] <= 1'b0;
                end
            end
        end
    end

`ifdef FORMAL
    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        if (f_past_valid) begin
            if (!rst_n || !$past(rst_n)) begin
                assert (evt_latched == 8'd0);
                assert (in_valid == {N_LANES{1'b0}});
            end else begin
                // Non-interference: lane 0's valid cannot rise unless some lane targeted lane 0
                if (!$past(in_valid[0]) && in_valid[0]) begin
                    assert (
                        ($past(out_valid[0]) && $past(out_dst_flat[2:0]) == 3'd0) ||
                        ($past(out_valid[1]) && $past(out_dst_flat[5:3]) == 3'd0) ||
                        ($past(out_valid[2]) && $past(out_dst_flat[8:6]) == 3'd0) ||
                        ($past(out_valid[3]) && $past(out_dst_flat[11:9]) == 3'd0) ||
                        ($past(out_valid[4]) && $past(out_dst_flat[14:12]) == 3'd0)
                    );
                end
                // Event bit 0 set dominance
                if ($past(set_or[0])) assert (evt_latched[0] == 1'b1);
            end
            cover (rst_n && in_valid[1] && !in_valid[0]);
            cover (rst_n && $past(in_valid[1]) && $past(in_ack[1]) && !in_valid[1]);
        end
    end
`endif
endmodule

`default_nettype wire
