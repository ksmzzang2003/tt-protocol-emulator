`timescale 1ns/1ps
`default_nettype none

module fifo_seq_order_wrap (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       clr,
    input  wire       wr_en,
    input  wire [7:0] din,
    input  wire       rd_en
);
    wire [7:0] dout;
    wire       full;
    wire       empty;
    wire [4:0] count;

    chronos_fifo #(
        .WIDTH(8),
        .DEPTH(16)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .clr(clr),
        .wr_en(wr_en),
        .din(din),
        .rd_en(rd_en),
        .dout(dout),
        .full(full),
        .empty(empty),
        .count(count)
    );

    // Consecutive-slot formal scoreboard (anyconst f_a1, f_a2 = f_a1 + 1)
    // Proves exact FIFO ordering and wrap-around at full WIDTH=8, DEPTH=16.
    (* anyconst *) reg [3:0] f_a1;
    wire [3:0] f_a2 = f_a1 + 4'd1;
    reg [3:0] f_wr, f_rd;
    reg [1:0] f_state; // 0=idle, 1=a1_live, 2=a1_and_a2_live, 3=a2_next
    reg [7:0] f_d1, f_d2;

    wire do_pop  = rd_en && !empty;
    wire do_push = wr_en && (!full || do_pop);

    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        if (f_past_valid && rst_n && $past(rst_n)) begin
            cover (clr && $past(full));
        end

        if (!rst_n || clr) begin
            f_wr    <= 4'd0;
            f_rd    <= 4'd0;
            f_state <= 2'd0;
            f_d1    <= 8'd0;
            f_d2    <= 8'd0;
        end else begin
            // Invariants always hold
            assert (!(full && empty));
            assert (count <= 5'd16);
            assert (empty == (count == 5'd0));
            assert (full  == (count == 5'd16));
            assert (count[3:0] == (f_wr - f_rd));
            assert (count[4]   == full);

            if (do_push) f_wr <= f_wr + 4'd1;
            if (do_pop)  f_rd <= f_rd + 4'd1;

            case (f_state)
                2'd0: begin
                    if (do_push && (f_wr == f_a1)) begin
                        f_d1    <= din;
                        f_state <= 2'd1;
                    end
                end
                2'd1: begin
                    if (do_pop && (f_rd == f_a1)) begin
                        assert (dout == f_d1);
                        if (do_push && (f_wr == f_a2)) begin
                            f_d2    <= din;
                            f_state <= 2'd3;
                        end else begin
                            f_state <= 2'd0;
                        end
                    end else if (do_push && (f_wr == f_a2)) begin
                        f_d2    <= din;
                        f_state <= 2'd2;
                    end
                end
                2'd2: begin
                    assert (!(do_pop && (f_rd == f_a2)));
                    if (do_pop && (f_rd == f_a1)) begin
                        assert (dout == f_d1);
                        f_state <= 2'd3;
                    end
                end
                2'd3: begin
                    if (do_pop) begin
                        assert (f_rd == f_a2);
                        assert (dout == f_d2);
                        f_state <= 2'd0;
                    end
                end
            endcase

            cover (full && wr_en && rd_en);
            cover (f_state == 2'd3 && do_pop);
            cover (f_state == 2'd2 && f_a1 == 4'd15);
        end
    end
endmodule

`default_nettype wire
