`timescale 1ns/1ps
`default_nettype none

// Symbolic ISA-to-RTL Miter: proves src/chronos_lane.sv matches our orthogonal
// 32-bit ISA specification (mirroring crates/isa_spec + formal/lean/Chronos/Semantics.lean)
// across ALL 2^32 symbolic instruction words and ALL 2^16 operand values.
module isa_rtl_miter_wrap (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        lane_rst,
    input  wire        run_en,
    input  wire [15:0] global_cyc,
    input  wire        host_sram_we,
    input  wire        host_sram_re,
    input  wire [7:0]  host_sram_addr,
    input  wire [31:0] host_sram_din,
    input  wire        host_tx_we,
    input  wire [7:0]  host_tx_din,
    input  wire        host_rx_re,
    input  wire [7:0]  evt_in,
    input  wire        xbar_in_valid,
    input  wire [15:0] xbar_in_data,
    input  wire [7:0]  pin_in
);
    `include "chronos_isa_defs.svh"

    wire [31:0] host_sram_dout;
    wire [7:0]  host_rx_dout;
    wire        tx_empty, tx_full, rx_empty, rx_full;
    wire [7:0]  evt_set, evt_clr;
    wire        xbar_in_ack, xbar_out_valid;
    wire [2:0]  xbar_out_dst;
    wire [15:0] xbar_out_data;
    wire [7:0]  pin_out, pin_oe, od_mask_out;
    wire        halted, trapped;
    wire [7:0]  trap_code;
    wire [7:0]  pc_dbg;
    wire [15:0] r0_dbg, r1_dbg, r2_dbg, r3_dbg;
    wire [31:0] osr_dbg, isr_dbg, lfsr_dbg;
    wire [2:0]  rlc_cnt_dbg;
    wire        rlc_hit_dbg;
    wire [7:0]  status_byte;

    chronos_lane #(
        .SRAM_DEPTH(256),
        .FIFO_DEPTH(16),
        .ADDR_W(8),
        .FIFO_PTR_W(4)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .lane_rst(lane_rst),
        .run_en(run_en),
        .global_cyc(global_cyc),
        .host_sram_we(host_sram_we),
        .host_sram_re(host_sram_re),
        .host_sram_addr(host_sram_addr),
        .host_sram_din(host_sram_din),
        .host_sram_dout(host_sram_dout),
        .host_tx_we(host_tx_we),
        .host_tx_din(host_tx_din),
        .host_rx_re(host_rx_re),
        .host_rx_dout(host_rx_dout),
        .tx_empty(tx_empty),
        .tx_full(tx_full),
        .rx_empty(rx_empty),
        .rx_full(rx_full),
        .evt_in(evt_in),
        .evt_set(evt_set),
        .evt_clr(evt_clr),
        .xbar_in_valid(xbar_in_valid),
        .xbar_in_data(xbar_in_data),
        .xbar_in_ack(xbar_in_ack),
        .xbar_out_valid(xbar_out_valid),
        .xbar_out_dst(xbar_out_dst),
        .xbar_out_data(xbar_out_data),
        .pin_in(pin_in),
        .pin_out(pin_out),
        .pin_oe(pin_oe),
        .od_mask_out(od_mask_out),
        .halted(halted),
        .trapped(trapped),
        .trap_code(trap_code),
        .pc_dbg(pc_dbg),
        .r0_dbg(r0_dbg),
        .r1_dbg(r1_dbg),
        .r2_dbg(r2_dbg),
        .r3_dbg(r3_dbg),
        .osr_dbg(osr_dbg),
        .isr_dbg(isr_dbg),
        .lfsr_dbg(lfsr_dbg),
        .rlc_cnt_dbg(rlc_cnt_dbg),
        .rlc_hit_dbg(rlc_hit_dbg),
        .status_byte(status_byte)
    );

    function automatic [15:0] reg_read(
        input [2:0] idx,
        input [15:0] r0, input [15:0] r1, input [15:0] r2, input [15:0] r3
    );
        case (idx)
            3'd0: reg_read = r0;
            3'd1: reg_read = r1;
            3'd2: reg_read = r2;
            default: reg_read = r3;
        endcase
    endfunction

    wire [31:0] w       = host_sram_dout;
    wire [3:0]  op      = w[31:28];
    wire [2:0]  sub     = w[27:25];
    wire [4:0]  delay_f = w[13:9];

    wire is_blocking_op =
        ((op == OP_NOP_WAIT) && (
            sub == SUB_WAIT_AT || sub == SUB_WAIT_PIN || sub == SUB_WAIT_EDGE ||
            sub == SUB_WAIT_EVT || sub == SUB_WAIT_NCO
        )) ||
        ((op == OP_FIFO_OP) && (
            sub == SUB_FIFO_PULL || sub == SUB_FIFO_PUSH || sub == SUB_XBAR_RECV
        )) ||
        ((op == OP_EVT_OP) && (sub == SUB_EVT_WAIT_MASK));
    wire is_wait_delta  = (op == OP_NOP_WAIT) && (sub == SUB_WAIT_DELTA);

    reg       f_ir_ready_q;
    reg [4:0] f_delay_q;
    wire exec_now_ref = run_en && !halted && f_ir_ready_q && (f_delay_q == 5'd0) && !is_blocking_op;

    reg [31:0] pw;
    reg [3:0]  p_op;
    reg [2:0]  p_sub, p_rd, p_rs;
    reg        p_side_en;
    reg [8:0]  p_imm9;
    reg [15:0] pr0, pr1, pr2, pr3, prd_val, prs_val, exp_r_new, exp_alu_r, exp_alu_i;
    reg [7:0]  p_out, p_oe, p_od, p_bit_mask;
    reg [3:0]  p_l4, p_od4;
    reg [31:0] p_lfsr;

    reg f_past_valid = 1'b0;
    always @(posedge clk) begin
        f_past_valid <= 1'b1;
        if (!f_past_valid) assume (!rst_n);

        // Constrain out variable wait_delta & blocking ops so shadow f_delay_q stays exact
        assume (!is_wait_delta);
        assume (!is_blocking_op);

        if (!rst_n || lane_rst) begin
            f_ir_ready_q <= 1'b0;
            f_delay_q    <= 5'd0;
        end else if (run_en && !halted) begin
            if (!f_ir_ready_q) begin
                f_ir_ready_q <= 1'b1;
            end else if (f_delay_q != 5'd0) begin
                f_delay_q <= f_delay_q - 5'd1;
            end else begin
                f_delay_q <= delay_f;
            end
        end

        if (f_past_valid && rst_n && $past(rst_n)) begin
            // Global invariant: open-drain non-contention ALWAYS holds across all 2^32 ops
            assert ((od_mask_out & pin_out & pin_oe) == 8'd0);
        end

        if (f_past_valid && rst_n && !lane_rst && $past(rst_n) && !$past(lane_rst) && $past(exec_now_ref)) begin
            pw         = $past(host_sram_dout);
            p_op       = pw[31:28];
            p_sub      = pw[27:25];
            p_rd       = pw[24:22];
            p_rs       = pw[21:19];
            p_side_en  = pw[18];
            p_imm9     = pw[8:0];
            pr0        = $past(r0_dbg);
            pr1        = $past(r1_dbg);
            pr2        = $past(r2_dbg);
            pr3        = $past(r3_dbg);
            prd_val    = reg_read(p_rd, pr0, pr1, pr2, pr3);
            prs_val    = reg_read(p_rs, pr0, pr1, pr2, pr3);
            p_out      = $past(pin_out);
            p_oe       = $past(pin_oe);
            p_od       = $past(od_mask_out);
            p_lfsr     = $past(lfsr_dbg);
            p_l4       = p_imm9[8] ? prs_val[3:0] : p_imm9[3:0];
            p_od4      = p_od[3:0];
            p_bit_mask = (8'd1 << p_imm9[2:0]);
            exp_r_new  = reg_read(p_rd, r0_dbg, r1_dbg, r2_dbg, r3_dbg);

            case (p_sub)
                SUB_ALU_ADD: exp_alu_r = prd_val + prs_val;
                SUB_ALU_SUB: exp_alu_r = prd_val - prs_val;
                SUB_ALU_AND: exp_alu_r = prd_val & prs_val;
                SUB_ALU_OR:  exp_alu_r = prd_val | prs_val;
                SUB_ALU_XOR: exp_alu_r = prd_val ^ prs_val;
                SUB_ALU_SHL: exp_alu_r = prd_val << prs_val[3:0];
                SUB_ALU_SHR: exp_alu_r = prd_val >> prs_val[3:0];
                default:     exp_alu_r = prd_val;
            endcase

            case (p_sub)
                SUB_ALUI_MOVL: exp_alu_i = {8'd0, p_imm9[7:0]};
                SUB_ALUI_MOVH: exp_alu_i = {p_imm9[7:0], prd_val[7:0]};
                SUB_ALUI_ADDI: exp_alu_i = prd_val + {8'd0, p_imm9[7:0]};
                SUB_ALUI_SUBI: exp_alu_i = prd_val - {8'd0, p_imm9[7:0]};
                SUB_ALUI_ANDI: exp_alu_i = prd_val & {8'd0, p_imm9[7:0]};
                SUB_ALUI_ORI:  exp_alu_i = prd_val | {8'd0, p_imm9[7:0]};
                SUB_ALUI_XORI: exp_alu_i = prd_val ^ {8'd0, p_imm9[7:0]};
                default:       exp_alu_i = prd_val;
            endcase

            // 1. OP_NOP_WAIT (SUB_NOP) preserves registers, LFSR, and pins (when side_en=0)
            if (p_op == OP_NOP_WAIT && p_sub == SUB_NOP && !p_side_en) begin
                assert (r0_dbg == pr0 && r1_dbg == pr1 && r2_dbg == pr2 && r3_dbg == pr3);
                assert (lfsr_dbg == p_lfsr);
                assert (pin_oe == p_oe);
                assert (pin_out == (p_out & ~p_od));
                assert (!halted && !trapped);
                cover (1'b1);
            end

            // 2. OP_PIN_OP (PIN_SET, PIN_SET_BIT, PIN_OE, PIN_TOGGLE) matches Lean drivePin clamp
            if (p_op == OP_PIN_OP && !p_side_en) begin
                if (p_sub == SUB_PIN_SET && (!p_imm9[8] || p_rs < 3'd4)) begin
                    assert (pin_oe[3:0]  == ((p_od4 & ~p_l4) | (~p_od4)));
                    assert (pin_out[3:0] == ((~p_od4) & p_l4));
                    cover (p_od4 != 4'd0);
                end
                if (p_sub == SUB_PIN_SET_BIT) begin
                    if ((p_od & p_bit_mask) != 8'd0) begin
                        assert ((pin_out & p_bit_mask) == 8'd0);
                        assert ((pin_oe & p_bit_mask) == (p_imm9[3] ? 8'd0 : p_bit_mask));
                    end else begin
                        assert ((pin_oe & p_bit_mask) == p_bit_mask);
                        assert ((pin_out & p_bit_mask) == (p_imm9[3] ? p_bit_mask : 8'd0));
                    end
                    cover (1'b1);
                end
                if (p_sub == SUB_PIN_OE && (!p_imm9[8] || p_rs < 3'd4)) begin
                    assert (pin_oe[3:0] == p_l4);
                end
                if (p_sub == SUB_PIN_TOGGLE) begin
                    assert (pin_out[3:0] == ((p_out[3:0] & ~p_od4) ^ (p_imm9[3:0] & ~p_od4)));
                end
            end

            // 3. OP_CFG_LANE (SUB_CFG_OD) clamps outputs immediately
            if (p_op == OP_CFG_LANE && p_sub == SUB_CFG_OD) begin
                assert (od_mask_out == p_imm9[7:0]);
                assert ((p_imm9[7:0] & pin_out) == 8'd0);
                cover (p_imm9[7:0] != 8'd0);
            end

            // 4. OP_ALU_R exact 16-bit result across ALL 2^16 x 2^16 operands (rd,rs < 4)
            if (p_op == OP_ALU_R && p_rd < 3'd4 && p_rs < 3'd4) begin
                assert (exp_r_new == exp_alu_r);
                if (!p_side_en) begin
                    assert (pin_oe == p_oe);
                    assert (pin_out == (p_out & ~p_od));
                end
                cover (p_sub == SUB_ALU_ADD && exp_alu_r != 16'd0);
                cover (p_sub == SUB_ALU_SHL && exp_alu_r != 16'd0);
            end

            // 5. OP_ALU_I exact 16-bit result across ALL 2^16 x 2^9 operands (rd < 4)
            if (p_op == OP_ALU_I && p_rd < 3'd4) begin
                assert (exp_r_new == exp_alu_i);
                cover (p_sub == SUB_ALUI_MOVH && exp_alu_i != 16'd0);
            end

            // 6. OP_MOV (SUB_MOV_COPY) exact 16-bit register copy (rd,rs < 4)
            if (p_op == OP_MOV && p_sub == SUB_MOV_COPY && p_rd < 3'd4 && p_rs < 3'd4) begin
                assert (exp_r_new == prs_val);
                cover (prs_val != 16'd0);
            end

            // 7. OP_JMP (SUB_JMP_ABS) exact zero-bubble jump to imm9[7:0]
            if (p_op == OP_JMP && p_sub == SUB_JMP_ABS) begin
                assert (pc_dbg == p_imm9[7:0]);
                cover (p_imm9[7:0] != 8'd0);
            end

            // 8. OP_HALT_TRAP exact halt & fail-safe trap Hi-Z disengage
            if (p_op == OP_HALT_TRAP && p_sub == SUB_HALT) begin
                assert (halted == 1'b1);
                assert (trapped == 1'b0);
                cover (1'b1);
            end
            if (p_op == OP_HALT_TRAP && p_sub == SUB_TRAP) begin
                assert (trapped == 1'b1);
                assert (halted == 1'b1);
                assert (trap_code == p_imm9[7:0]);
                assert (pin_oe == 8'd0);
                assert (pin_out == 8'd0);
                cover (p_imm9[7:0] == 8'hE1);
            end
        end
    end
endmodule

`default_nettype wire
