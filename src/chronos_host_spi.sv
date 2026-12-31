`timescale 1ns/1ps
`default_nettype none

// Host SPI Mode 0 Slave + Global CSR Bank + Burst SRAM Loader/Reader + FIFO DMA.
//
// Frame protocol (while CS_N = 0, MSB-first):
//   0x00 NOP
//   0x01 WRITE_SRAM:   [lane:8][addr:8][w0:8][w1:8][w2:8][w3:8]... (auto-inc addr)
//   0x02 READ_SRAM:    [lane:8][addr:8][dummy:8][r0:8][r1:8][r2:8][r3:8]...
//   0x03 WRITE_CSR:    [csr_addr:8][val:8]
//   0x04 READ_CSR:     [csr_addr:8][val:8]
//   0x05 PUSH_TX_FIFO: [lane:8][byte:8]... (burst)
//   0x06 POP_RX_FIFO:  [lane:8][byte:8]... (burst)
//   0x07 STATUS_POLL:  [status:8] = {1'b0, halt_mask[4:0], trap_any, rx_any}
module chronos_host_spi #(
    parameter int N_LANES = 5,
    parameter int ADDR_W  = 8
) (
    input  wire                clk,
    input  wire                rst_n,

    // SPI slave pins
    input  wire                spi_cs_n,
    input  wire                spi_sck,
    input  wire                spi_mosi,
    output reg                 spi_miso,
    output wire                host_irq_n,

    // Global CSR outputs
    output reg  [N_LANES-1:0]  run_mask,
    output reg  [N_LANES-1:0]  lane_rst_mask,
    output reg                 pin_reclaim,
    output reg  [15:0]         global_cyc,

    // Lane status inputs
    input  wire [N_LANES-1:0]  lane_halted,
    input  wire [N_LANES-1:0]  lane_trapped,
    input  wire [N_LANES-1:0]  lane_rx_empty,
    input  wire [N_LANES*ADDR_W-1:0] lane_pc_flat,
    input  wire [N_LANES*8-1:0]      lane_trap_code_flat,
    input  wire [N_LANES*8-1:0]      lane_status_flat,

    // Host SRAM bus (writes/reads gated strictly to !run_mask[lane])
    output reg  [N_LANES-1:0]  sram_we,
    output reg  [N_LANES-1:0]  sram_re,
    output reg  [ADDR_W-1:0]   sram_addr,
    output reg  [31:0]         sram_din,
    input  wire [N_LANES*32-1:0] sram_dout_flat,

    // Host FIFO bus
    output reg  [N_LANES-1:0]  tx_we,
    output reg  [7:0]          tx_din,
    output reg  [N_LANES-1:0]  rx_re,
    input  wire [N_LANES*8-1:0] rx_dout_flat,

    // Autonomous on-chip Meta-Lane DMA interface (XBAR dst = 5, 6, 7; Host SPI always has priority)
    input  wire                meta_valid,
    input  wire [1:0]          meta_port,
    input  wire [15:0]         meta_data
);
    `include "chronos_isa_defs.svh"

    wire trap_any = |lane_trapped;
    wire rx_any   = |(~lane_rx_empty);
    assign host_irq_n = !(trap_any || rx_any);

    // 2-FF input synchronizers
    reg [1:0] cs_sync_q;
    reg [2:0] sck_sync_q;
    reg [1:0] mosi_sync_q;
    wire cs_active = !cs_sync_q[1];
    wire sck_rise  = (sck_sync_q[2:1] == 2'b01);
    wire sck_fall  = (sck_sync_q[2:1] == 2'b10);

    // SPI byte framing FSM
    localparam [2:0] ST_CMD   = 3'd0,
                     ST_ARG0  = 3'd1,
                     ST_ARG1  = 3'd2,
                     ST_DATA  = 3'd3,
                     ST_READ  = 3'd4,
                     ST_RWAIT = 3'd5;

    reg [2:0] state_q;
    reg [7:0] cmd_q;
    reg [7:0] arg0_q;
    reg [2:0] bit_cnt_q;
    reg [7:0] sh_in_q;
    reg [7:0] sh_out_q;
    reg [1:0]  wbyte_q;
    reg [23:0] wbuf_q;
    reg [23:0] rbuf_hi_q; // stores rbuf[31:8] (rbuf[7:0] goes straight to tx_next_q)
    reg [1:0]  r_pending_q;
    reg        tx_reload_q;
    reg [7:0]  tx_next_q;

    wire [7:0] rx_byte_next = {sh_in_q[6:0], mosi_sync_q[1]};

    // Selected lane read muxes (explicit 5-way cases -> ZERO out-of-bounds X bits!)
    wire [2:0] sel_lane = arg0_q[2:0];
    reg  [31:0] sel_sram_dout;
    reg  [7:0]  sel_rx_dout;
    reg  [7:0]  rx_pop_byte;
    reg  [7:0]  csr_rd_val;
    always @(*) begin
        case (sel_lane)
            3'd0: begin sel_sram_dout = sram_dout_flat[31:0];    sel_rx_dout = rx_dout_flat[7:0];   end
            3'd1: begin sel_sram_dout = sram_dout_flat[63:32];   sel_rx_dout = rx_dout_flat[15:8];  end
            3'd2: begin sel_sram_dout = sram_dout_flat[95:64];   sel_rx_dout = rx_dout_flat[23:16]; end
            3'd3: begin sel_sram_dout = sram_dout_flat[127:96];  sel_rx_dout = rx_dout_flat[31:24]; end
            3'd4: begin sel_sram_dout = sram_dout_flat[159:128]; sel_rx_dout = rx_dout_flat[39:32]; end
            default: begin sel_sram_dout = 32'd0;                sel_rx_dout = 8'd0;                end
        endcase

        case (rx_byte_next[2:0])
            3'd0: rx_pop_byte = rx_dout_flat[7:0];
            3'd1: rx_pop_byte = rx_dout_flat[15:8];
            3'd2: rx_pop_byte = rx_dout_flat[23:16];
            3'd3: rx_pop_byte = rx_dout_flat[31:24];
            3'd4: rx_pop_byte = rx_dout_flat[39:32];
            default: rx_pop_byte = 8'd0;
        endcase

        csr_rd_val = 8'd0;
        case (arg0_q)
            CSR_LANE_RUN_MASK:    csr_rd_val = {3'b000, run_mask};
            CSR_LANE_RESET_MASK:  csr_rd_val = {3'b000, lane_rst_mask};
            CSR_LANE_HALT_STATUS: csr_rd_val = {3'b000, lane_halted};
            CSR_LANE_TRAP_STATUS: csr_rd_val = {3'b000, lane_trapped};
            CSR_GLOBAL_CYCLE_LO:  csr_rd_val = global_cyc[7:0];
            CSR_GLOBAL_CYCLE_HI:  csr_rd_val = global_cyc[15:8];
            CSR_PIN_RECLAIM:      csr_rd_val = {7'd0, pin_reclaim};
            8'h10: csr_rd_val = lane_pc_flat[7:0];
            8'h11: csr_rd_val = lane_pc_flat[15:8];
            8'h12: csr_rd_val = lane_pc_flat[23:16];
            8'h13: csr_rd_val = lane_pc_flat[31:24];
            8'h14: csr_rd_val = lane_pc_flat[39:32];
            8'h20: csr_rd_val = lane_trap_code_flat[7:0];
            8'h21: csr_rd_val = lane_trap_code_flat[15:8];
            8'h22: csr_rd_val = lane_trap_code_flat[23:16];
            8'h23: csr_rd_val = lane_trap_code_flat[31:24];
            8'h24: csr_rd_val = lane_trap_code_flat[39:32];
            8'h30: csr_rd_val = lane_status_flat[7:0];
            8'h31: csr_rd_val = lane_status_flat[15:8];
            8'h32: csr_rd_val = lane_status_flat[23:16];
            8'h33: csr_rd_val = lane_status_flat[31:24];
            8'h34: csr_rd_val = lane_status_flat[39:32];
            default: csr_rd_val = 8'd0;
        endcase
    end

    wire sel_lane_running  = |(run_mask & (5'b00001 << sel_lane));

    // Meta-Lane autonomous DMA registers (27 FFs total)
    reg [2:0]        meta_lane_q;
    reg [ADDR_W-1:0] meta_addr_q;
    reg [15:0]       meta_lo_q;
    wire meta_lane_running = |(run_mask & (5'b00001 << meta_lane_q));

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cs_sync_q     <= 2'b11;
            sck_sync_q    <= 3'd0;
            mosi_sync_q   <= 2'd0;
            spi_miso      <= 1'b0;
            run_mask      <= {N_LANES{1'b0}};
            lane_rst_mask <= {N_LANES{1'b0}};
            pin_reclaim   <= 1'b0;
            global_cyc    <= 16'd0;
            state_q       <= ST_CMD;
            cmd_q         <= 8'd0;
            arg0_q        <= 8'd0;
            bit_cnt_q     <= 3'd0;
            sh_in_q       <= 8'd0;
            sh_out_q      <= 8'd0;
            wbyte_q       <= 2'd0;
            wbuf_q        <= 24'd0;
            rbuf_hi_q     <= 24'd0;
            r_pending_q   <= 2'b00;
            tx_reload_q   <= 1'b0;
            tx_next_q     <= 8'd0;
            sram_we       <= {N_LANES{1'b0}};
            sram_re       <= {N_LANES{1'b0}};
            sram_addr     <= {ADDR_W{1'b0}};
            sram_din      <= 32'd0;
            tx_we         <= {N_LANES{1'b0}};
            tx_din        <= 8'd0;
            rx_re         <= {N_LANES{1'b0}};
            meta_lane_q   <= 3'd0;
            meta_addr_q   <= {ADDR_W{1'b0}};
            meta_lo_q     <= 16'd0;
        end else begin
            global_cyc  <= global_cyc + 16'd1;
            cs_sync_q   <= {cs_sync_q[0], spi_cs_n};
            sck_sync_q  <= {sck_sync_q[1:0], spi_sck};
            mosi_sync_q <= {mosi_sync_q[0], spi_mosi};

            // One-cycle strobes default low
            sram_we <= {N_LANES{1'b0}};
            sram_re <= {N_LANES{1'b0}};
            tx_we   <= {N_LANES{1'b0}};
            rx_re   <= {N_LANES{1'b0}};

            // Auto-increment Host SPI SRAM address only when Host SPI is active
            // (Meta-Lane advances meta_addr_q independently on commit).
            if (cs_active && (|sram_we)) begin
                sram_addr <= sram_addr + 8'd1;
            end

            // Advance 2-stage SRAM read pipeline (T: strobe, T+1: SRAM dout valid, T+2: latch)
            r_pending_q <= {r_pending_q[0], 1'b0};
            if (r_pending_q[1]) begin
                rbuf_hi_q   <= sel_sram_dout[31:8];
                tx_next_q   <= sel_sram_dout[7:0];
                tx_reload_q <= 1'b1;
            end

            if (!cs_active) begin
                state_q     <= ST_CMD;
                bit_cnt_q   <= 3'd0;
                wbyte_q     <= 2'd0;
                tx_reload_q <= 1'b0;
                spi_miso    <= 1'b0;

                // Autonomous Meta-Lane DMA when Host SPI CS_N is deasserted (strict Host priority)
                if (meta_valid) begin
                    case (meta_port)
                        2'd0: begin // dst=5: META_CTRL
                            case (meta_data[15:12])
                                4'h0: begin // Set target lane & start SRAM addr
                                    meta_lane_q <= meta_data[10:8];
                                    meta_addr_q <= meta_data[7:0];
                                end
                                4'h1: begin // Atomic run_mask update: clear[9:5], set[4:0]
                                    run_mask <= (run_mask & ~meta_data[9:5]) | meta_data[4:0];
                                end
                                4'h2: begin // Atomic lane_rst_mask update
                                    lane_rst_mask <= meta_data[4:0];
                                end
                                4'h3: begin // Push byte meta_data[7:0] into target lane meta_data[10:8] TX FIFO
                                    if (meta_data[10:8] < N_LANES[2:0]) begin
                                        tx_din <= meta_data[7:0];
                                        tx_we  <= (5'b00001 << meta_data[10:8]);
                                    end
                                end
                                default: begin end
                            endcase
                        end
                        2'd1: begin // dst=6: META_LO (latch lower 16 bits)
                            meta_lo_q <= meta_data;
                        end
                        2'd2: begin // dst=7: META_HI_COMMIT (write 32-bit word to HALTED target lane SRAM)
                            if (meta_lane_q < N_LANES[2:0] && !meta_lane_running) begin
                                sram_addr   <= meta_addr_q;
                                sram_din    <= {meta_data, meta_lo_q};
                                sram_we     <= (5'b00001 << meta_lane_q);
                                meta_addr_q <= meta_addr_q + 8'd1;
                            end
                        end
                        default: begin end
                    endcase
                end
            end else begin
                if (sck_fall) begin
                    if (tx_reload_q) begin
                        spi_miso    <= tx_next_q[7];
                        sh_out_q    <= {tx_next_q[6:0], 1'b0};
                        tx_reload_q <= 1'b0;
                    end else begin
                        spi_miso <= sh_out_q[7];
                        sh_out_q <= {sh_out_q[6:0], 1'b0};
                    end
                end

                if (sck_rise) begin
                    sh_in_q   <= rx_byte_next;
                    bit_cnt_q <= bit_cnt_q + 3'd1;

                    if (bit_cnt_q == 3'd7) begin
                        case (state_q)
                            ST_CMD: begin
                                cmd_q   <= rx_byte_next;
                                wbyte_q <= 2'd0;
                                if (rx_byte_next == HOST_CMD_STATUS_POLL) begin
                                    tx_next_q   <= {1'b0, lane_halted, trap_any, rx_any};
                                    tx_reload_q <= 1'b1;
                                    state_q     <= ST_READ;
                                end else begin
                                    state_q     <= ST_ARG0;
                                end
                            end

                            ST_ARG0: begin
                                arg0_q <= rx_byte_next;
                                case (cmd_q)
                                    HOST_CMD_READ_CSR: begin
                                        state_q <= ST_RWAIT;
                                    end
                                    HOST_CMD_POP_RX_FIFO: begin
                                        if (rx_byte_next[2:0] < N_LANES[2:0]) begin
                                            tx_next_q   <= rx_pop_byte;
                                            tx_reload_q <= 1'b1;
                                            rx_re       <= (5'b00001 << rx_byte_next[2:0]);
                                        end
                                        state_q <= ST_READ;
                                    end
                                    HOST_CMD_PUSH_TX_FIFO: state_q <= ST_DATA;
                                    HOST_CMD_WRITE_CSR:    state_q <= ST_DATA;
                                    default:               state_q <= ST_ARG1;
                                endcase
                            end

                            ST_ARG1: begin
                                sram_addr <= rx_byte_next[ADDR_W-1:0];
                                if (cmd_q == HOST_CMD_READ_SRAM) begin
                                    if (sel_lane < N_LANES[2:0] && !sel_lane_running) begin
                                        sram_re        <= (5'b00001 << sel_lane);
                                        r_pending_q[0] <= 1'b1;
                                    end
                                    state_q <= ST_READ;
                                end else begin
                                    state_q <= ST_DATA;
                                end
                            end

                            ST_DATA: begin
                                case (cmd_q)
                                    HOST_CMD_WRITE_SRAM: begin
                                        case (wbyte_q)
                                            2'd0: wbuf_q[7:0]   <= rx_byte_next;
                                            2'd1: wbuf_q[15:8]  <= rx_byte_next;
                                            2'd2: wbuf_q[23:16] <= rx_byte_next;
                                            default: begin
                                                sram_din <= {rx_byte_next, wbuf_q[23:0]};
                                                if (sel_lane < N_LANES[2:0] && !sel_lane_running) begin
                                                    sram_we <= (5'b00001 << sel_lane);
                                                end
                                            end
                                        endcase
                                        wbyte_q <= wbyte_q + 2'd1;
                                    end
                                    HOST_CMD_WRITE_CSR: begin
                                        case (arg0_q)
                                            CSR_LANE_RUN_MASK:   run_mask      <= rx_byte_next[N_LANES-1:0];
                                            CSR_LANE_RESET_MASK: lane_rst_mask <= rx_byte_next[N_LANES-1:0];
                                            CSR_PIN_RECLAIM:     pin_reclaim   <= rx_byte_next[0];
                                            default: begin end
                                        endcase
                                        state_q <= ST_CMD;
                                    end
                                    HOST_CMD_PUSH_TX_FIFO: begin
                                        if (sel_lane < N_LANES[2:0]) begin
                                            tx_din <= rx_byte_next;
                                            tx_we  <= (5'b00001 << sel_lane);
                                        end
                                    end
                                    default: state_q <= ST_CMD;
                                endcase
                            end

                            ST_READ: begin
                                if (cmd_q == HOST_CMD_READ_SRAM) begin
                                    case (wbyte_q)
                                        2'd0: begin tx_next_q <= rbuf_hi_q[7:0];   tx_reload_q <= 1'b1; end
                                        2'd1: begin tx_next_q <= rbuf_hi_q[15:8];  tx_reload_q <= 1'b1; end
                                        2'd2: begin tx_next_q <= rbuf_hi_q[23:16]; tx_reload_q <= 1'b1; sram_addr <= sram_addr + 8'd1; end
                                        default: begin
                                            if (sel_lane < N_LANES[2:0] && !sel_lane_running) begin
                                                sram_re        <= (5'b00001 << sel_lane);
                                                r_pending_q[0] <= 1'b1;
                                            end
                                        end
                                    endcase
                                    wbyte_q <= wbyte_q + 2'd1;
                                end else if (cmd_q == HOST_CMD_POP_RX_FIFO) begin
                                    if (sel_lane < N_LANES[2:0]) begin
                                        tx_next_q   <= sel_rx_dout;
                                        tx_reload_q <= 1'b1;
                                        rx_re       <= (5'b00001 << sel_lane);
                                    end
                                end
                            end

                            default: state_q <= ST_CMD;
                        endcase
                    end
                end else if (state_q == ST_RWAIT) begin
                    tx_next_q   <= csr_rd_val;
                    tx_reload_q <= 1'b1;
                    state_q     <= ST_READ;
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
            if (!$past(rst_n)) begin
                assert (sram_we == {N_LANES{1'b0}});
                assert (run_mask == {N_LANES{1'b0}});
                assert (pin_reclaim == 1'b0);
            end else begin
                // Unbounded safety #1: NEVER write SRAM while target lane is running (Host SPI OR Meta-Lane)!
                assert ((sram_we & $past(run_mask)) == {N_LANES{1'b0}});
                // Unbounded safety #2: NEVER write SRAM unless CS_N active OR Meta-Lane commit port active!
                if (!$past(cs_active) && !($past(meta_valid) && $past(meta_port) == 2'd2))
                    assert (sram_we == {N_LANES{1'b0}});
            end
            cover (rst_n && cs_active && sck_rise);
            cover (rst_n && state_q == ST_ARG0);
        end
    end
`endif
endmodule

`default_nettype wire
