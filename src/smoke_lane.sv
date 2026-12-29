`timescale 1ns/1ps
`default_nettype none

// Phase 0 smoke-test protocol lane primitive:
// - 16-bit exact cycle counter
// - 16-bit programmable GF(2) LFSR / CRC update (1 bit/cycle)
// - Hardware-enforced open-drain output safety: od_mode -> !(pin_out && pin_oe)
module smoke_lane (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        en,
    input  wire        in_bit,
    input  wire        od_mode,
    input  wire        tx_bit,
    input  wire [15:0] poly_cfg,
    output reg  [15:0] cycle_cnt,
    output reg  [15:0] crc,
    output reg         pin_out,
    output reg         pin_oe
);
    wire fb      = crc[15] ^ in_bit;
    wire [15:0] next_crc = {crc[14:0], 1'b0} ^ (fb ? poly_cfg : 16'h0000);
    wire next_pin_out    = od_mode ? 1'b0 : tx_bit;
    wire next_pin_oe     = od_mode ? ~tx_bit : en;

    always @(posedge clk) begin
        if (!rst_n) begin
            cycle_cnt <= 16'h0000;
            crc       <= 16'hFFFF;
            pin_out   <= 1'b0;
            pin_oe    <= 1'b0;
        end else if (en) begin
            cycle_cnt <= cycle_cnt + 16'h0001;
            crc       <= next_crc;
            pin_out   <= next_pin_out;
            pin_oe    <= next_pin_oe;
        end else begin
            pin_out   <= 1'b0;
            pin_oe    <= 1'b0;
        end
    end

`ifdef FORMAL
    reg f_past_valid = 1'b0;
    reg f_ever_en    = 1'b0;

    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!rst_n) begin
            f_ever_en <= 1'b0;
        end else if (en) begin
            f_ever_en <= 1'b1;
        end

        // Force synchronous reset on cycle 0 for unbounded induction / IC3
        if (!f_past_valid) begin
            assume (!rst_n);
        end

        if (f_past_valid) begin
            if (!$past(rst_n)) begin
                assert (cycle_cnt == 16'h0000);
                assert (crc == 16'hFFFF);
                assert (pin_out == 1'b0);
                assert (pin_oe == 1'b0);
            end else begin
                // Open-drain contention freedom: whenever od_mode drove the previous edge,
                // the chip must never drive a strong high (pin_out && pin_oe).
                if ($past(od_mode)) begin
                    assert (!(pin_out && pin_oe));
                end

                // Exact 1-cycle deterministic increment when enabled
                if ($past(en)) begin
                    assert (cycle_cnt == $past(cycle_cnt) + 16'h0001);
                    assert (crc == ({$past(crc[14:0]), 1'b0} ^ (($past(crc[15]) ^ $past(in_bit)) ? $past(poly_cfg) : 16'h0000)));
                    if ($past(od_mode)) begin
                        assert (pin_out == 1'b0);
                        assert (pin_oe == ~$past(tx_bit));
                    end else begin
                        assert (pin_out == $past(tx_bit));
                        assert (pin_oe == 1'b1);
                    end
                end else begin
                    assert (cycle_cnt == $past(cycle_cnt));
                    assert (crc == $past(crc));
                    assert (pin_out == 1'b0);
                    assert (pin_oe == 1'b0);
                end
            end

            // Reachability witnesses (used by cover task)
            cover (rst_n && f_ever_en && crc != 16'hFFFF && crc != 16'h0000);
            cover (rst_n && od_mode && en && !tx_bit && !pin_out && pin_oe);
            cover (rst_n && cycle_cnt == 16'd16);
        end
    end
`endif
endmodule

`default_nettype wire
