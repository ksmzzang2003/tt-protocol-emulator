`timescale 1ns/1ps
// 3-Corner Post-PnR SDF-Back-Annotated Gate-Level Timing Testbench for Chronos-7.
// Annotates `tt_submission/tt_um_chronos.v` with foundry IHP SG13CMOS5L SDF delays
// across nom_slow_1p08V_125C (-Tmax), nom_typ_1p20V_25C (-Ttyp), nom_fast_1p32V_m40C (-Tmin)
// and verifies:
//   1. SRAM write/readback via Host SPI Mode 0
//   2. UART TX ("C7!", 10c/bit) decoded on physical pad uo_out[2] + exact clock-to-out ps measurement
//   3. I2C Master HW Open-Drain (START + 0x42 + 0x9B + STOP, od_vios=0, 0 X/Z glitches)
//   4. 4 sub-cycle asynchronous Host SPI input phases (0.0, 4.1, 8.3, 12.5 ns vs posedge clk)

module tb_sdf_3corner;
    parameter real CLK_PERIOD_NS = 16.6667;
    parameter integer SPI_HDIV = 3;
    parameter [1023:0] SDF_FILE = "";
    parameter [1023:0] HEX_DIR  = "build/gl_hex";

    reg        clk = 0;
    reg        ena = 1;
    reg        rst_n = 0;
    reg  [7:0] ui_in = 8'h01; // CS_N=1
    reg  [7:0] uio_in = 8'h00;
    wire [7:0] uo_out;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;

    tt_um_chronos dut (
        .clk    (clk),
        .ena    (ena),
        .rst_n  (rst_n),
        .ui_in  (ui_in),
        .uio_in (uio_in),
        .uio_oe (uio_oe),
        .uio_out(uio_out),
        .uo_out (uo_out)
    );

    initial begin
        if (SDF_FILE != "") begin
            $sdf_annotate(SDF_FILE, dut);
        end
    end

    always #(CLK_PERIOD_NS / 2.0) clk = ~clk;

    // Measure exact clock-to-out delay (in ps) on physical output uo_out[2]
    realtime last_clk_rise_ns = -1.0;
    real     tco_rise_min_ps = 1e9, tco_rise_max_ps = 0.0;
    real     tco_fall_min_ps = 1e9, tco_fall_max_ps = 0.0;
    integer  tco_rise_cnt = 0, tco_fall_cnt = 0;
    integer  x_glitches = 0;
    reg      measure_en = 0;

    always @(posedge clk) begin
        last_clk_rise_ns = $realtime;
    end

    always @(uo_out[2]) begin
        if (measure_en && last_clk_rise_ns >= 0.0) begin
            if (uo_out[2] === 1'bx || uo_out[2] === 1'bz) begin
                x_glitches = x_glitches + 1;
            end else begin
                real dt_ps;
                dt_ps = ($realtime - last_clk_rise_ns) * 1000.0;
                if (dt_ps > 0.0 && dt_ps < CLK_PERIOD_NS * 1000.0) begin
                    if (uo_out[2] === 1'b1) begin
                        if (dt_ps < tco_rise_min_ps) tco_rise_min_ps = dt_ps;
                        if (dt_ps > tco_rise_max_ps) tco_rise_max_ps = dt_ps;
                        tco_rise_cnt = tco_rise_cnt + 1;
                    end else begin
                        if (dt_ps < tco_fall_min_ps) tco_fall_min_ps = dt_ps;
                        if (dt_ps > tco_fall_max_ps) tco_fall_max_ps = dt_ps;
                        tco_fall_cnt = tco_fall_cnt + 1;
                    end
                end
            end
        end
    end

    task automatic tick(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) @(posedge clk);
        end
    endtask

    task automatic hard_reset;
        begin
            measure_en = 0;
            ena = 1'b1;
            ui_in = 8'h01;
            uio_in = 8'h00;
            rst_n = 1'b0;
            tick(8);
            rst_n = 1'b1;
            tick(4);
        end
    endtask

    // Host SPI byte with optional sub-cycle phase offset relative to posedge clk
    task automatic spi_byte_ph(input [7:0] tx, output [7:0] rx, input real phase_ns);
        integer i;
        begin
            rx = 8'h00;
            for (i = 7; i >= 0; i = i - 1) begin
                @(posedge clk);
                #(phase_ns);
                ui_in[2] = tx[i];
                ui_in[1] = 1'b0;
                tick(SPI_HDIV - 1);
                @(posedge clk);
                #(phase_ns);
                ui_in[1] = 1'b1;
                tick(SPI_HDIV - 1);
                rx = {rx[6:0], uo_out[0]};
            end
        end
    endtask

    task automatic spi_cs_lo(input real phase_ns);
        begin
            @(posedge clk); #(phase_ns);
            ui_in[0] = 1'b0; ui_in[1] = 1'b0;
            tick(SPI_HDIV);
        end
    endtask

    task automatic spi_cs_hi(input real phase_ns);
        begin
            @(posedge clk); #(phase_ns);
            ui_in[1] = 1'b0; ui_in[0] = 1'b1;
            tick(SPI_HDIV + 2);
        end
    endtask

    task automatic spi_write_csr(input [7:0] addr, input [7:0] val, input real phase_ns);
        reg [7:0] d;
        begin
            spi_cs_lo(phase_ns);
            spi_byte_ph(8'h03, d, phase_ns);
            spi_byte_ph(addr, d, phase_ns);
            spi_byte_ph(val, d, phase_ns);
            spi_cs_hi(phase_ns);
        end
    endtask

    task automatic spi_read_csr(input [7:0] addr, output [7:0] val, input real phase_ns);
        reg [7:0] d;
        begin
            spi_cs_lo(phase_ns);
            spi_byte_ph(8'h04, d, phase_ns);
            spi_byte_ph(addr, d, phase_ns);
            spi_byte_ph(8'h00, val, phase_ns);
            spi_cs_hi(phase_ns);
        end
    endtask

    task automatic spi_load_word(input [7:0] lane, input [7:0] addr, input [31:0] w);
        reg [7:0] d;
        begin
            spi_cs_lo(0.5);
            spi_byte_ph(8'h01, d, 0.5);
            spi_byte_ph(lane, d, 0.5);
            spi_byte_ph(addr, d, 0.5);
            spi_byte_ph(w[7:0], d, 0.5);
            spi_byte_ph(w[15:8], d, 0.5);
            spi_byte_ph(w[23:16], d, 0.5);
            spi_byte_ph(w[31:24], d, 0.5);
            spi_cs_hi(0.5);
        end
    endtask

    reg [31:0] prog_mem [0:63];

    task automatic spi_load_prog_arr(input [7:0] lane, input integer nwords);
        integer k;
        reg [7:0] d;
        reg [31:0] w;
        begin
            spi_cs_lo(0.5);
            spi_byte_ph(8'h01, d, 0.5);
            spi_byte_ph(lane, d, 0.5);
            spi_byte_ph(8'h00, d, 0.5);
            for (k = 0; k < nwords; k = k + 1) begin
                w = prog_mem[k];
                spi_byte_ph(w[7:0], d, 0.5);
                spi_byte_ph(w[15:8], d, 0.5);
                spi_byte_ph(w[23:16], d, 0.5);
                spi_byte_ph(w[31:24], d, 0.5);
            end
            spi_cs_hi(0.5);
        end
    endtask

    task automatic spi_read_word(input [7:0] lane, input [7:0] addr, output [31:0] w);
        reg [7:0] d, b0, b1, b2, b3;
        begin
            spi_cs_lo(0.5);
            spi_byte_ph(8'h02, d, 0.5);
            spi_byte_ph(lane, d, 0.5);
            spi_byte_ph(addr, d, 0.5);
            spi_byte_ph(8'h00, b0, 0.5);
            spi_byte_ph(8'h00, b1, 0.5);
            spi_byte_ph(8'h00, b2, 0.5);
            spi_byte_ph(8'h00, b3, 0.5);
            spi_cs_hi(0.5);
            w = {b3, b2, b1, b0};
        end
    endtask

    task automatic spi_push_byte(input [7:0] lane, input [7:0] b);
        reg [7:0] d;
        begin
            spi_cs_lo(0.5);
            spi_byte_ph(8'h05, d, 0.5);
            spi_byte_ph(lane, d, 0.5);
            spi_byte_ph(b, d, 0.5);
            spi_cs_hi(0.5);
        end
    endtask

    integer    uart_samples [0:699];
    integer    i2c_bits [0:31];

    integer fd_i;
    integer sram_ok, uart_ok, i2c_ok, phase_ok;
    integer od_vios, i2c_bit_cnt;
    integer saw_start, saw_stop;
    reg [7:0] i2c_b0, i2c_b1;
    reg [7:0] dec0, dec1, dec2;
    reg [31:0] rb;
    reg [7:0] csr_rb;
    real ph;
    integer ph_i, c, bit_i, idx, seen_idle, n_dec;
    reg [7:0] cur_b;
    integer prev_sda, prev_scl, sda, scl;
    reg [7:0] dec_buf [0:7];

    initial begin
        sram_ok = 0; uart_ok = 0; i2c_ok = 0; phase_ok = 1;

        // 1. SRAM write/readback
        hard_reset();
        spi_load_word(8'd0, 8'd0, 32'hA55A1234);
        spi_read_word(8'd0, 8'd0, rb);
        sram_ok = (rb === 32'hA55A1234);

        // 2. Sub-cycle Host SPI async input phase sweep (4 phases across clk period)
        for (ph_i = 0; ph_i < 4; ph_i = ph_i + 1) begin
            ph = (CLK_PERIOD_NS * ph_i) / 4.0 + 0.17;
            if (ph >= CLK_PERIOD_NS - 0.5) ph = CLK_PERIOD_NS - 0.5;
            spi_write_csr(8'h01, 8'h15 ^ ph_i[7:0], ph);
            spi_read_csr(8'h01, csr_rb, ph);
            if (csr_rb !== (8'h15 ^ ph_i[7:0])) phase_ok = 0;
        end
        spi_write_csr(8'h01, 8'h00, 0.5);

        // 3. UART TX ("C7!", 10c/bit) + real SDF clock-to-out measurement on uo_out[2]
        hard_reset();
        for (c = 0; c < 64; c = c + 1) prog_mem[c] = 32'h0;
        $readmemh({HEX_DIR, "/uart_tx.hex"}, prog_mem);
        spi_load_prog_arr(8'd0, 13);
        spi_push_byte(8'd0, 8'h43); // 'C'
        spi_push_byte(8'd0, 8'h37); // '7'
        spi_push_byte(8'd0, 8'h21); // '!'
        measure_en = 1;
        spi_write_csr(8'h00, 8'h01, 0.5);
        for (c = 0; c < 700; c = c + 1) begin
            @(negedge clk); // sample mid-cycle after SDF propagation settles
            if (uo_out[2] === 1'bx || uo_out[2] === 1'bz) x_glitches = x_glitches + 1;
            uart_samples[c] = (uo_out[2] === 1'b1) ? 1 : 0;
        end
        measure_en = 0;

        // Decode 8N1 LSB-first (10c/bit)
        seen_idle = 0; n_dec = 0;
        for (c = 0; c < 700; c = c + 1) begin
            if (!seen_idle) begin
                if (uart_samples[c] == 1) seen_idle = 1;
            end else if (uart_samples[c] == 0) begin
                cur_b = 8'h00;
                for (bit_i = 0; bit_i < 8; bit_i = bit_i + 1) begin
                    idx = c + 10 + bit_i * 10 + 5;
                    if (idx < 700 && uart_samples[idx] == 1) cur_b[bit_i] = 1'b1;
                end
                if (n_dec < 8) dec_buf[n_dec] = cur_b;
                n_dec = n_dec + 1;
                c = c + 94;
                seen_idle = 0;
            end
        end
        dec0 = (n_dec > 0) ? dec_buf[0] : 8'h00;
        dec1 = (n_dec > 1) ? dec_buf[1] : 8'h00;
        dec2 = (n_dec > 2) ? dec_buf[2] : 8'h00;
        uart_ok = (n_dec == 3 && dec0 === 8'h43 && dec1 === 8'h37 && dec2 === 8'h21);

        // 4. I2C Master HW Open-Drain on uio[1:0]
        hard_reset();
        for (c = 0; c < 64; c = c + 1) prog_mem[c] = 32'h0;
        $readmemh({HEX_DIR, "/i2c_master_od.hex"}, prog_mem);
        spi_load_prog_arr(8'd0, 31);
        spi_push_byte(8'd0, 8'h42);
        spi_push_byte(8'd0, 8'h9B);
        spi_write_csr(8'h00, 8'h01, 0.5);
        od_vios = 0; saw_start = 0; saw_stop = 0; i2c_bit_cnt = 0;
        prev_sda = 1; prev_scl = 1;
        for (c = 0; c < 800; c = c + 1) begin
            @(negedge clk);
            if ((uio_out[0] === 1'bx) || (uio_out[1] === 1'bx) || (uio_oe[0] === 1'bx) || (uio_oe[1] === 1'bx))
                x_glitches = x_glitches + 1;
            if ((uio_out[1:0] & uio_oe[1:0]) != 2'b00) od_vios = od_vios + 1;
            sda = uio_oe[0] ? uio_out[0] : 1;
            scl = uio_oe[1] ? uio_out[1] : 1;
            if (scl == 1 && prev_scl == 1 && prev_sda == 1 && sda == 0) saw_start = 1;
            if (scl == 1 && prev_scl == 1 && prev_sda == 0 && sda == 1) saw_stop = 1;
            if (saw_start && scl == 1 && prev_scl == 0 && i2c_bit_cnt < 32) begin
                i2c_bits[i2c_bit_cnt] = sda;
                i2c_bit_cnt = i2c_bit_cnt + 1;
            end
            prev_sda = sda; prev_scl = scl;
        end
        i2c_b0 = 8'h00; i2c_b1 = 8'h00;
        if (i2c_bit_cnt >= 17) begin
            for (bit_i = 0; bit_i < 8; bit_i = bit_i + 1) begin
                i2c_b0 = {i2c_b0[6:0], i2c_bits[bit_i][0]};
                i2c_b1 = {i2c_b1[6:0], i2c_bits[9 + bit_i][0]};
            end
        end
        i2c_ok = (od_vios == 0 && saw_start == 1 && saw_stop == 1 && i2c_b0 === 8'h42 && i2c_b1 === 8'h9B);

        $display("SDF_RESULT period_ns=%0.4f sram=%0d phase4=%0d uart=%0d(\"%c%c%c\" n=%0d) i2c=%0d(0x%02x/0x%02x start=%0d stop=%0d od_vios=%0d) x_glitches=%0d tco_rise_min_ps=%0.1f tco_rise_max_ps=%0.1f tco_fall_min_ps=%0.1f tco_fall_max_ps=%0.1f rises=%0d falls=%0d",
                 CLK_PERIOD_NS, sram_ok, phase_ok, uart_ok, dec0, dec1, dec2, n_dec,
                 i2c_ok, i2c_b0, i2c_b1, saw_start, saw_stop, od_vios, x_glitches,
                 tco_rise_min_ps, tco_rise_max_ps, tco_fall_min_ps, tco_fall_max_ps,
                 tco_rise_cnt, tco_fall_cnt);

        if (!sram_ok || !phase_ok || !uart_ok || !i2c_ok || x_glitches != 0) begin
            $fatal(1, "SDF 3-corner timing test FAILED!");
        end
        $finish;
    end
endmodule
