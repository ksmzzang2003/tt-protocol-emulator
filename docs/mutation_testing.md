# Chronos-5 Mutation Testing Report

Executed **63 synthetic RTL, formal-safety, and timing-certificate mutants** in parallel (`10` workers, strictly isolated inside `build/mutants/` — frozen silicon untouched) in **`20.46 s`**.

## Summary

| Class | Verification Engine | Killed | Total | Kill Rate |
| :--- | :--- | :---: | :---: | :---: |
| **Class A — Safety / Formal** | SymbiYosys BMC (`bitwuzla`) | **15** | 15 | **100.0%** |
| **Class B — Datapath / Control RTL** | Native ARM64 Verilator | **30** | 30 | **100.0%** |
| **Class C — Firmware Timing Certs** | Static timing + Lean 4 `decide` | **18** | 18 | **100.0%** |
| **Total** | | **63** | **63** | **100.0%** |

- **Live Lean 4 Kernel Rejection Check (`+1c` mutated `uart_tx_bit_exact`):** `KILLED` in `224.1 ms`.

## Per-Mutant Results

| ID | Class | Module | Mutant | Status | Time (ms) |
| :--- | :--- | :--- | :--- | :---: | :---: |
| `A01` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_drop_od_clamp` | **KILLED** | 489.4 |
| `A02` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_leak_spi_cs_reclaim` | **KILLED** | 452.1 |
| `A03` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_invert_uio_oe_rst` | **KILLED** | 464.3 |
| `A04` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_break_lane0_fb` | **KILLED** | 517.6 |
| `A05` | `A_formal_sby` | `chronos_fifo` | `fifo_allow_push_when_full` | **KILLED** | 654.8 |
| `A06` | `A_formal_sby` | `chronos_fifo` | `fifo_allow_pop_when_empty` | **KILLED** | 454.2 |
| `A07` | `A_formal_sby` | `chronos_fifo` | `fifo_leak_dout_when_empty` | **KILLED** | 507.7 |
| `A08` | `A_formal_sby` | `chronos_fifo` | `fifo_corrupt_cnt_clr` | **KILLED** | 476.1 |
| `A09` | `A_formal_sby` | `chronos_xbar` | `xbar_drop_evt0_set` | **KILLED** | 553.0 |
| `A10` | `A_formal_sby` | `chronos_xbar` | `xbar_wrong_rst_valid` | **KILLED** | 540.1 |
| `A11` | `A_formal_sby` | `chronos_crc32` | `crc32_drop_width_mask` | **KILLED** | 565.1 |
| `A12` | `A_formal_sby` | `chronos_crc32` | `crc32_flip_fb_branch` | **KILLED** | 555.6 |
| `A13` | `A_formal_sby` | `chronos_line_unit` | `line_unit_rlc_wrap_at_7` | **KILLED** | 496.6 |
| `A14` | `A_formal_sby` | `chronos_line_unit` | `line_unit_clear_sticky_hit` | **KILLED** | 520.2 |
| `A15` | `A_formal_sby` | `chronos_lane` | `lane_trap_keep_pin_oe` | **KILLED** | 3159.4 |
| `B01` | `B_verilator_rtl` | `chronos_crc32` | `crc32_skip_poly_xor` | **KILLED** | 6348.0 |
| `B02` | `B_verilator_rtl` | `chronos_crc32` | `crc32_invert_msb_fb` | **KILLED** | 6755.9 |
| `B03` | `B_verilator_rtl` | `chronos_crc32` | `crc32_drop_shift` | **KILLED** | 5884.5 |
| `B04` | `B_verilator_rtl` | `chronos_crc32` | `crc32_offby1_mask` | **KILLED** | 6510.8 |
| `B05` | `B_verilator_rtl` | `chronos_crc32` | `crc32_ignore_in_bit` | **KILLED** | 5978.2 |
| `B06` | `B_verilator_rtl` | `chronos_line_unit` | `line_invert_out_bit` | **KILLED** | 7149.7 |
| `B07` | `B_verilator_rtl` | `chronos_line_unit` | `line_swap_lut_idx` | **KILLED** | 6904.5 |
| `B08` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_no_reset_miss` | **KILLED** | 6496.8 |
| `B09` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_gt_vs_ge_thresh` | **KILLED** | 6673.5 |
| `B10` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_ignore_en` | **KILLED** | 4666.8 |
| `B11` | `B_verilator_rtl` | `chronos_fifo` | `fifo_no_cnt_inc` | **KILLED** | 5394.0 |
| `B12` | `B_verilator_rtl` | `chronos_fifo` | `fifo_no_cnt_dec` | **KILLED** | 5504.7 |
| `B13` | `B_verilator_rtl` | `chronos_fifo` | `fifo_bad_wr_ptr_step` | **KILLED** | 5744.3 |
| `B14` | `B_verilator_rtl` | `chronos_fifo` | `fifo_block_sim_push_pop` | **KILLED** | 5815.6 |
| `B15` | `B_verilator_rtl` | `chronos_fifo` | `fifo_invert_empty_flag` | **KILLED** | 5852.7 |
| `B16` | `B_verilator_rtl` | `chronos_xbar` | `xbar_invert_dst_match` | **KILLED** | 5823.1 |
| `B17` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_lane4_priority` | **KILLED** | 5857.5 |
| `B18` | `B_verilator_rtl` | `chronos_xbar` | `xbar_ignore_in_ack` | **KILLED** | 5856.2 |
| `B19` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_evt_clr` | **KILLED** | 5855.0 |
| `B20` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_evt_set` | **KILLED** | 5905.4 |
| `B21` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_drop_od_clamp` | **KILLED** | 6318.4 |
| `B22` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_swap_miso_irq` | **KILLED** | 6350.0 |
| `B23` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_leak_sck_reclaim` | **KILLED** | 6100.8 |
| `B24` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_break_reclaim_in` | **KILLED** | 6250.9 |
| `B25` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_gate_uio_oe_zero` | **KILLED** | 5781.5 |
| `B26` | `B_verilator_rtl` | `chronos_host_spi` | `spi_freeze_global_cyc` | **KILLED** | 6417.5 |
| `B27` | `B_verilator_rtl` | `chronos_host_spi` | `spi_drop_run_mask_wr` | **KILLED** | 5784.8 |
| `B28` | `B_verilator_rtl` | `chronos_host_spi` | `spi_drop_reclaim_wr` | **KILLED** | 5783.1 |
| `B29` | `B_verilator_rtl` | `chronos_host_spi` | `spi_invert_trap_any` | **KILLED** | 5997.6 |
| `B30` | `B_verilator_rtl` | `chronos_host_spi` | `spi_shift_rx_byte_wrong` | **KILLED** | 5948.0 |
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
