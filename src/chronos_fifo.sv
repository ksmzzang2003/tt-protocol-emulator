`timescale 1ns/1ps
`default_nettype none

// Parameterized synchronous FWFT FIFO supporting simultaneous push + pop and clear.
module chronos_fifo #(
    parameter int WIDTH = 8,
    parameter int DEPTH = 8,
    parameter int PTR_W = $clog2(DEPTH),
    parameter bit ALLOW_SIMUL_FULL_PUSH = 1
) (
    input  wire             clk,
    input  wire             rst_n,
    input  wire             clr,
    input  wire             wr_en,
    input  wire [WIDTH-1:0] din,
    input  wire             rd_en,
    output wire [WIDTH-1:0] dout,
    output wire             full,
    output wire             empty,
    output wire [PTR_W:0]   count
);
    reg [WIDTH-1:0] mem [0:DEPTH-1];
    reg [PTR_W-1:0] wr_ptr_q;
    reg [PTR_W-1:0] rd_ptr_q;
    reg [PTR_W:0]   cnt_q;

    localparam [PTR_W:0] DEPTH_CNT = DEPTH[PTR_W:0];

    assign empty = (cnt_q == {(PTR_W+1){1'b0}});
    assign full  = (cnt_q == DEPTH_CNT);
    assign count = cnt_q;
    assign dout  = empty ? {WIDTH{1'b0}} : mem[rd_ptr_q];

    wire do_pop  = rd_en && !empty;
    wire do_push = ALLOW_SIMUL_FULL_PUSH ? (wr_en && (!full || do_pop)) : (wr_en && !full);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr_q <= {PTR_W{1'b0}};
            rd_ptr_q <= {PTR_W{1'b0}};
            cnt_q    <= {(PTR_W+1){1'b0}};
        end else if (clr) begin
            wr_ptr_q <= {PTR_W{1'b0}};
            rd_ptr_q <= {PTR_W{1'b0}};
            cnt_q    <= {(PTR_W+1){1'b0}};
        end else begin
            if (do_push) begin
                wr_ptr_q <= wr_ptr_q + {{(PTR_W-1){1'b0}}, 1'b1};
            end
            if (do_pop) begin
                rd_ptr_q <= rd_ptr_q + {{(PTR_W-1){1'b0}}, 1'b1};
            end
            case ({do_push, do_pop})
                2'b10: cnt_q <= cnt_q + {{PTR_W{1'b0}}, 1'b1};
                2'b01: cnt_q <= cnt_q - {{PTR_W{1'b0}}, 1'b1};
                default: cnt_q <= cnt_q;
            endcase
        end
    end

    always @(posedge clk) begin
        if (do_push) begin
            mem[wr_ptr_q] <= din;
        end
    end

`ifdef FORMAL
    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        if (f_past_valid) begin
            if (!$past(rst_n) || $past(clr)) begin
                assert (cnt_q == 0);
                assert (empty);
                assert (!full);
                assert (wr_ptr_q == 0);
                assert (rd_ptr_q == 0);
            end else begin
                // Unbounded count bounds & pointer-count consistency
                assert (cnt_q <= DEPTH_CNT);
                assert (wr_ptr_q - rd_ptr_q == cnt_q[PTR_W-1:0]);
                // Gated empty output safety
                if (empty) assert (dout == {WIDTH{1'b0}});
                // No underflow
                if ($past(empty)) assert (!$past(do_pop));
                // No overflow without simultaneous pop (or ever when ALLOW_SIMUL_FULL_PUSH==0)
                if ($past(full) && (!ALLOW_SIMUL_FULL_PUSH || !$past(do_pop))) assert (!$past(do_push));
            end

            cover (rst_n && full);
            if (ALLOW_SIMUL_FULL_PUSH) begin
                cover (rst_n && $past(full) && do_push && do_pop);
            end
            cover (rst_n && $past(cnt_q) == 1 && empty);
        end
    end
`endif
endmodule

`default_nettype wire
