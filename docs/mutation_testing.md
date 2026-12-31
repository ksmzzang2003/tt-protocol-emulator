# Chronos-5 Mutation Testing Report

Executed **63 synthetic RTL, formal-safety, and timing-certificate mutants** in parallel (`10` workers, strictly isolated inside `build/mutants/` — frozen silicon untouched) in **`23.39 s`**.

## Summary

| Class | Verification Engine | Killed | Total | Kill Rate |
| :--- | :--- | :---: | :---: | :---: |
| **Class A — Safety / Formal** | SymbiYosys BMC (`bitwuzla`) | **15** | 15 | **100.0%** |
| **Class B — Datapath / Control RTL** | Native ARM64 Verilator | **30** | 30 | **100.0%** |
| **Class C — Firmware Timing Certs** | Static timing + Lean 4 `decide` | **18** | 18 | **100.0%** |
| **Total** | | **63** | **63** | **100.0%** |

- **Live Lean 4 Kernel Rejection Check (`+1c` mutated `uart_tx_bit_exact`):** `KILLED` in `168.5 ms`.

## Per-Mutant Results

| ID | Class | Module | Mutant | Status | Time (ms) |
| :--- | :--- | :--- | :--- | :---: | :---: |
| `A01` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_drop_od_clamp` | **KILLED** | 617.2 |
| `A02` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_leak_spi_cs_reclaim` | **KILLED** | 605.7 |
| `A03` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_invert_uio_oe_rst` | **KILLED** | 605.6 |
| `A04` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_break_lane0_fb` | **KILLED** | 664.5 |
| `A05` | `A_formal_sby` | `chronos_fifo` | `fifo_allow_push_when_full` | **KILLED** | 769.8 |
| `A06` | `A_formal_sby` | `chronos_fifo` | `fifo_allow_pop_when_empty` | **KILLED** | 641.4 |
| `A07` | `A_formal_sby` | `chronos_fifo` | `fifo_leak_dout_when_empty` | **KILLED** | 650.5 |
| `A08` | `A_formal_sby` | `chronos_fifo` | `fifo_corrupt_cnt_clr` | **KILLED** | 675.0 |
| `A09` | `A_formal_sby` | `chronos_xbar` | `xbar_drop_evt0_set` | **KILLED** | 679.6 |
| `A10` | `A_formal_sby` | `chronos_xbar` | `xbar_wrong_rst_valid` | **KILLED** | 656.3 |
| `A11` | `A_formal_sby` | `chronos_crc32` | `crc32_drop_width_mask` | **KILLED** | 626.0 |
| `A12` | `A_formal_sby` | `chronos_crc32` | `crc32_flip_fb_branch` | **KILLED** | 629.0 |
| `A13` | `A_formal_sby` | `chronos_line_unit` | `line_unit_rlc_wrap_at_7` | **KILLED** | 612.8 |
| `A14` | `A_formal_sby` | `chronos_line_unit` | `line_unit_clear_sticky_hit` | **KILLED** | 599.1 |
| `A15` | `A_formal_sby` | `chronos_lane` | `lane_trap_keep_pin_oe` | **KILLED** | 4095.1 |
| `B01` | `B_verilator_rtl` | `chronos_crc32` | `crc32_skip_poly_xor` | **KILLED** | 6740.2 |
| `B02` | `B_verilator_rtl` | `chronos_crc32` | `crc32_invert_msb_fb` | **KILLED** | 7152.7 |
| `B03` | `B_verilator_rtl` | `chronos_crc32` | `crc32_drop_shift` | **KILLED** | 6933.9 |
| `B04` | `B_verilator_rtl` | `chronos_crc32` | `crc32_offby1_mask` | **KILLED** | 7340.0 |
| `B05` | `B_verilator_rtl` | `chronos_crc32` | `crc32_ignore_in_bit` | **KILLED** | 8130.9 |
| `B06` | `B_verilator_rtl` | `chronos_line_unit` | `line_invert_out_bit` | **KILLED** | 7890.9 |
| `B07` | `B_verilator_rtl` | `chronos_line_unit` | `line_swap_lut_idx` | **KILLED** | 7006.5 |
| `B08` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_no_reset_miss` | **KILLED** | 7442.5 |
| `B09` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_gt_vs_ge_thresh` | **KILLED** | 7205.8 |
| `B10` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_ignore_en` | **KILLED** | 5063.4 |
| `B11` | `B_verilator_rtl` | `chronos_fifo` | `fifo_no_cnt_inc` | **KILLED** | 6468.4 |
| `B12` | `B_verilator_rtl` | `chronos_fifo` | `fifo_no_cnt_dec` | **KILLED** | 6690.0 |
| `B13` | `B_verilator_rtl` | `chronos_fifo` | `fifo_bad_wr_ptr_step` | **KILLED** | 6723.0 |
| `B14` | `B_verilator_rtl` | `chronos_fifo` | `fifo_block_sim_push_pop` | **KILLED** | 6787.8 |
| `B15` | `B_verilator_rtl` | `chronos_fifo` | `fifo_invert_empty_flag` | **KILLED** | 7269.3 |
| `B16` | `B_verilator_rtl` | `chronos_xbar` | `xbar_invert_dst_match` | **KILLED** | 6788.4 |
| `B17` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_lane4_priority` | **KILLED** | 6369.0 |
| `B18` | `B_verilator_rtl` | `chronos_xbar` | `xbar_ignore_in_ack` | **KILLED** | 6774.1 |
| `B19` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_evt_clr` | **KILLED** | 6776.1 |
| `B20` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_evt_set` | **KILLED** | 6372.3 |
| `B21` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_drop_od_clamp` | **KILLED** | 7421.1 |
| `B22` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_swap_miso_irq` | **KILLED** | 7198.7 |
| `B23` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_leak_sck_reclaim` | **KILLED** | 7160.3 |
| `B24` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_break_reclaim_in` | **KILLED** | 7101.1 |
| `B25` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_gate_uio_oe_zero` | **KILLED** | 7090.5 |
| `B26` | `B_verilator_rtl` | `chronos_host_spi` | `spi_freeze_global_cyc` | **KILLED** | 7107.0 |
| `B27` | `B_verilator_rtl` | `chronos_host_spi` | `spi_drop_run_mask_wr` | **KILLED** | 7039.4 |
| `B28` | `B_verilator_rtl` | `chronos_host_spi` | `spi_drop_reclaim_wr` | **KILLED** | 7082.6 |
| `B29` | `B_verilator_rtl` | `chronos_host_spi` | `spi_invert_trap_any` | **KILLED** | 7071.2 |
| `B30` | `B_verilator_rtl` | `chronos_host_spi` | `spi_shift_rx_byte_wrong` | **KILLED** | 6968.7 |
| `C01` | `C_timing_cert` | `uart_tx.asm` | `uart_tx_delay_+1c` | **KILLED** | 0.2 |
| `C02` | `C_timing_cert` | `uart_tx.asm` | `uart_tx_delay_-1c` | **KILLED** | 0.2 |
| `C03` | `C_timing_cert` | `spi_master_m0.asm` | `spi_master_m0_delay_+1c` | **KILLED** | 0.2 |
| `C04` | `C_timing_cert` | `spi_master_m0.asm` | `spi_master_m0_delay_-1c` | **KILLED** | 0.2 |
| `C05` | `C_timing_cert` | `ws2812b_tx.asm` | `ws2812b_tx_delay_+1c` | **KILLED** | 0.2 |
| `C06` | `C_timing_cert` | `ws2812b_tx.asm` | `ws2812b_tx_delay_-1c` | **KILLED** | 0.2 |
| `C07` | `C_timing_cert` | `dshot600_tx.asm` | `dshot600_tx_delay_+1c` | **KILLED** | 0.2 |
| `C08` | `C_timing_cert` | `dshot600_tx.asm` | `dshot600_tx_delay_-1c` | **KILLED** | 0.2 |
| `C09` | `C_timing_cert` | `lin_commander.asm` | `lin_commander_delay_+1c` | **KILLED** | 0.2 |
| `C10` | `C_timing_cert` | `sent_tx.asm` | `sent_tx_delay_+1c` | **KILLED** | 0.2 |
| `C11` | `C_timing_cert` | `modbus_rtu_tx.asm` | `modbus_rtu_tx_delay_+1c` | **KILLED** | 0.2 |
| `C12` | `C_timing_cert` | `dmx512_tx.asm` | `dmx512_tx_delay_+1c` | **KILLED** | 0.2 |
| `C13` | `C_timing_cert` | `nec_ir_tx.asm` | `nec_ir_tx_delay_+1c` | **KILLED** | 0.2 |
| `C14` | `C_timing_cert` | `servo_pwm_tx.asm` | `servo_pwm_tx_delay_+1c` | **KILLED** | 0.2 |
| `C15` | `C_timing_cert` | `tm1637_tx.asm` | `tm1637_tx_delay_+1c` | **KILLED** | 0.2 |
| `C16` | `C_timing_cert` | `smbus_pec.asm` | `smbus_pec_delay_+1c` | **KILLED** | 0.2 |
| `C17` | `C_timing_cert` | `hdmi_cec_tx.asm` | `hdmi_cec_tx_delay_+1c` | **KILLED** | 0.2 |
| `C18` | `C_timing_cert` | `dht22_master.asm` | `dht22_master_delay_+1c` | **KILLED** | 0.2 |
