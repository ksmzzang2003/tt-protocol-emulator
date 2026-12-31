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
    wire [3:0] count;

    chronos_fifo #(
        .WIDTH(8),
        .DEPTH(8)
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

    // Classic formal scoreboard tracking 2 consecutive elements through the FIFO
    (* anyconst *) reg [7:0] f_d1;
    (* anyconst *) reg [7:0] f_d2;
    reg [1:0] f_state; // 0=idle, 1=saw d1, 2=saw d2
    reg [3:0] f_pos1, f_pos2;

    wire do_push = wr_en && !full;
    wire do_pop  = rd_en && !empty;

    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        if (f_past_valid && rst_n && $past(rst_n)) begin
            cover (clr && $past(full));
        end

        if (!rst_n || clr) begin
            f_state <= 2'd0;
            f_pos1  <= 4'd0;
            f_pos2  <= 4'd0;
        end else begin
            // Invariants always hold
            assert (!(full && empty));
            assert (count <= 4'd8);
            assert (empty == (count == 4'd0));
            assert (full  == (count == 4'd8));

            case (f_state)
                2'd0: begin
                    if (do_push && din == f_d1) begin
                        f_pos1  <= count - {3'd0, do_pop};
                        f_state <= 2'd1;
                    end
                end
                2'd1: begin
                    if (do_pop && f_pos1 == 4'd0) begin
                        assert (dout == f_d1);
                        f_state <= 2'd0;
                    end else begin
                        if (do_pop) f_pos1 <= f_pos1 - 4'd1;
                        if (do_push && din == f_d2) begin
                            f_pos2  <= count - {3'd0, do_pop};
                            f_state <= 2'd2;
                        end
                    end
                end
                2'd2: begin
                    if (do_pop && f_pos1 == 4'd0) begin
                        assert (dout == f_d1);
                        f_pos1  <= f_pos2 - 4'd1;
                        f_state <= 2'd3;
                    end else if (do_pop) begin
                        f_pos1 <= f_pos1 - 4'd1;
                        f_pos2 <= f_pos2 - 4'd1;
                    end
                end
                2'd3: begin
                    if (do_pop && f_pos1 == 4'd0) begin
                        assert (dout == f_d2);
                        f_state <= 2'd0;
                    end else if (do_pop) begin
                        f_pos1 <= f_pos1 - 4'd1;
                    end
                end
            endcase

            cover (full && wr_en && rd_en);
            cover (f_state == 2'd3 && do_pop && f_pos1 == 4'd0);
        end
    end
endmodule

`default_nettype wire
