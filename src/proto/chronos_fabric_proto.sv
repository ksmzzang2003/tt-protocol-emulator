`timescale 1ns/1ps
`default_nettype none

// Multi-lane Chronos fabric prototype for real sg13cmos5l PPA sweep.
module chronos_fabric_proto #(
    parameter int N_LANES      = 4,
    parameter int SRAM_DEPTH   = 512,
    parameter int FIFO_DEPTH   = 8,
    parameter int HAS_2P_TRACE = 0,
    parameter int ADDR_W       = (SRAM_DEPTH == 256) ? 8 : 9
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe
);
    `include "chronos_isa_defs.svh"

    // Host SPI slave front-end (ui_in[0]=CS_N, ui_in[1]=SCK, ui_in[2]=MOSI)
    wire spi_cs_n = ui_in[0];
    wire spi_sck  = ui_in[1];
    wire spi_mosi = ui_in[2];

    reg [2:0] sck_sync_q;
    reg [7:0] spi_shift_q;
    reg [2:0] spi_bit_q;
    reg [7:0] run_mask_q;
    reg [7:0] evt_latched_q;
    reg [15:0] global_cyc_q;
    reg [ADDR_W-1:0] host_addr_q;
    reg [31:0] host_word_q;
    reg [1:0]  host_byte_q;
    reg [2:0]  host_lane_sel_q;
    reg        host_we_q;

    wire sck_rise = (sck_sync_q[2:1] == 2'b01);

    always @(posedge clk) begin
        if (!rst_n) begin
            sck_sync_q      <= 3'd0;
            spi_shift_q     <= 8'd0;
            spi_bit_q       <= 3'd0;
            run_mask_q      <= 8'd0;
            global_cyc_q    <= 16'd0;
            host_addr_q     <= {ADDR_W{1'b0}};
            host_word_q     <= 32'd0;
            host_byte_q     <= 2'd0;
            host_lane_sel_q <= 3'd0;
            host_we_q       <= 1'b0;
        end else begin
            global_cyc_q <= global_cyc_q + 16'd1;
            sck_sync_q   <= {sck_sync_q[1:0], spi_sck};
            host_we_q    <= 1'b0;
            if (!spi_cs_n && sck_rise) begin
                spi_shift_q <= {spi_shift_q[6:0], spi_mosi};
                spi_bit_q   <= spi_bit_q + 3'd1;
                if (spi_bit_q == 3'd7) begin
                    case (host_byte_q)
                        2'd0: host_word_q[7:0]   <= {spi_shift_q[6:0], spi_mosi};
                        2'd1: host_word_q[15:8]  <= {spi_shift_q[6:0], spi_mosi};
                        2'd2: host_word_q[23:16] <= {spi_shift_q[6:0], spi_mosi};
                        2'd3: begin
                            host_word_q[31:24] <= {spi_shift_q[6:0], spi_mosi};
                            host_we_q          <= 1'b1;
                            host_addr_q        <= host_addr_q + {{(ADDR_W-1){1'b0}}, 1'b1};
                            host_lane_sel_q    <= host_lane_sel_q + 3'd1;
                        end
                    endcase
                    host_byte_q <= host_byte_q + 2'd1;
                    if (spi_shift_q[7:4] == HOST_CMD_WRITE_CSR[7:4]) begin
                        run_mask_q <= {spi_shift_q[6:0], spi_mosi};
                    end
                end
            end
        end
    end

    // Per-lane wires
    wire [7:0] lane_evt_set [0:N_LANES-1];
    wire [7:0] lane_evt_clr [0:N_LANES-1];
    wire [7:0] lane_out     [0:N_LANES-1];
    wire [7:0] lane_oe      [0:N_LANES-1];
    wire [N_LANES-1:0] lane_halted;
    wire [N_LANES-1:0] lane_trapped;
    wire [7:0] lane_rx_dout [0:N_LANES-1];
    wire [N_LANES-1:0] lane_xbar_valid;
    wire [2:0] lane_xbar_dst  [0:N_LANES-1];
    wire [15:0] lane_xbar_data [0:N_LANES-1];

    reg [N_LANES-1:0] xbar_v_q;
    reg [15:0]        xbar_d_q [0:N_LANES-1];
    wire [N_LANES-1:0] xbar_ack;

    /* verilator lint_off PINCONNECTEMPTY */
    /* verilator lint_off WIDTHTRUNC */
    genvar gi;
    generate
        for (gi = 0; gi < N_LANES; gi = gi + 1) begin : g_lane
            chronos_lane_proto #(
                .SRAM_DEPTH(SRAM_DEPTH),
                .FIFO_DEPTH(FIFO_DEPTH)
            ) u_lane (
                .clk(clk),
                .rst_n(rst_n),
                .run_en(run_mask_q[gi]),
                .global_cyc(global_cyc_q),
                .host_sram_we(host_we_q && (host_lane_sel_q == gi[2:0])),
                .host_sram_addr(host_addr_q),
                .host_sram_din(host_word_q),
                .host_tx_we(1'b0),
                .host_tx_din(8'd0),
                .host_rx_re(1'b0),
                .host_rx_dout(lane_rx_dout[gi]),
                .tx_empty(),
                .rx_full(),
                .evt_in(evt_latched_q),
                .evt_set(lane_evt_set[gi]),
                .evt_clr(lane_evt_clr[gi]),
                .xbar_in_valid(xbar_v_q[gi]),
                .xbar_in_data(xbar_d_q[gi]),
                .xbar_in_ack(xbar_ack[gi]),
                .xbar_out_valid(lane_xbar_valid[gi]),
                .xbar_out_dst(lane_xbar_dst[gi]),
                .xbar_out_data(lane_xbar_data[gi]),
                .pin_in(uio_in ^ ui_in),
                .pin_out(lane_out[gi]),
                .pin_oe(lane_oe[gi]),
                .halted(lane_halted[gi]),
                .trapped(lane_trapped[gi]),
                .trap_code(),
                .pc_dbg()
            );
        end
    endgenerate

    integer j, d;
    reg [7:0] evt_set_or, evt_clr_or;
    always @(*) begin
        evt_set_or = 8'd0;
        evt_clr_or = 8'd0;
        for (j = 0; j < N_LANES; j = j + 1) begin
            evt_set_or = evt_set_or | lane_evt_set[j];
            evt_clr_or = evt_clr_or | lane_evt_clr[j];
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            evt_latched_q <= 8'd0;
            xbar_v_q      <= {N_LANES{1'b0}};
            for (d = 0; d < N_LANES; d = d + 1) xbar_d_q[d] <= 16'd0;
        end else begin
            evt_latched_q <= (evt_latched_q & ~evt_clr_or) | evt_set_or;
            for (d = 0; d < N_LANES; d = d + 1) begin
                if (xbar_ack[d]) xbar_v_q[d] <= 1'b0;
            end
            for (j = 0; j < N_LANES; j = j + 1) begin
                if (lane_xbar_valid[j] && lane_xbar_dst[j] < N_LANES[2:0]) begin
                    xbar_v_q[lane_xbar_dst[j]] <= 1'b1;
                    xbar_d_q[lane_xbar_dst[j]] <= lane_xbar_data[j];
                end
            end
        end
    end

    // Optional dedicated 2-port logic analyzer trace buffer (RM_IHPSG13_2P_512x16)
    wire [15:0] trace_dout;
    generate
        if (HAS_2P_TRACE != 0) begin : g_trace_2p
            RM_IHPSG13_2P_512x16_c2_bm_bist u_trace (
                .A_CLK(clk),
                .A_MEN(1'b1),
                .A_WEN(|run_mask_q),
                .A_REN(1'b0),
                .A_ADDR(global_cyc_q[8:0]),
                .A_DIN({uio_in, lane_out[0]}),
                .A_DLY(1'b0),
                .A_DOUT(),
                .A_BM(16'hFFFF),
                .A_BIST_CLK(1'b0), .A_BIST_EN(1'b0), .A_BIST_MEN(1'b0), .A_BIST_WEN(1'b0), .A_BIST_REN(1'b0),
                .A_BIST_ADDR(9'd0), .A_BIST_DIN(16'd0), .A_BIST_BM(16'd0),
                .B_CLK(clk),
                .B_MEN(1'b1),
                .B_WEN(1'b0),
                .B_REN(1'b1),
                .B_ADDR(host_addr_q[8:0]),
                .B_DIN(16'd0),
                .B_DLY(1'b0),
                .B_DOUT(trace_dout),
                .B_BM(16'hFFFF),
                .B_BIST_CLK(1'b0), .B_BIST_EN(1'b0), .B_BIST_MEN(1'b0), .B_BIST_WEN(1'b0), .B_BIST_REN(1'b0),
                .B_BIST_ADDR(9'd0), .B_BIST_DIN(16'd0), .B_BIST_BM(16'd0)
            );
        end else begin : g_no_trace
            assign trace_dout = 16'd0;
        end
    endgenerate

    // Registered output pin matrix (aggregates all lanes so synthesis keeps full fabric)
    reg [7:0] uo_q, uio_out_q, uio_oe_q;
    reg [7:0] out_acc, oe_acc;
    always @(*) begin
        out_acc = 8'd0;
        oe_acc  = 8'd0;
        for (j = 0; j < N_LANES; j = j + 1) begin
            out_acc = out_acc ^ lane_out[j] ^ lane_rx_dout[j];
            oe_acc  = oe_acc | lane_oe[j];
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            uo_q      <= 8'd0;
            uio_out_q <= 8'd0;
            uio_oe_q  <= 8'd0;
        end else begin
            uo_q      <= out_acc ^ trace_dout[7:0] ^ {{(8-N_LANES){1'b0}}, lane_halted};
            uio_out_q <= out_acc ^ trace_dout[15:8] ^ {{(8-N_LANES){1'b0}}, lane_trapped};
            uio_oe_q  <= oe_acc;
        end
    end

    assign uo_out  = uo_q;
    assign uio_out = uio_out_q;
    assign uio_oe  = uio_oe_q;
    /* verilator lint_on WIDTHTRUNC */
    /* verilator lint_on PINCONNECTEMPTY */
endmodule

`default_nettype wire
