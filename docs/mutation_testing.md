# Chronos-5.1 Mutation Testing Report

Executed **103 synthetic RTL, full-lane datapath, formal-safety, and timing-certificate mutants** in parallel (`10` workers, strictly isolated inside `build/mutants/` — frozen silicon untouched) in **`38.30 s`**.

## Summary

| Class | Verification Engine | Killed | Total | Kill Rate |
| :--- | :--- | :---: | :---: | :---: |
| **Class A — Safety / Formal** | SymbiYosys BMC (`bitwuzla`) | **15** | 15 | **100.0%** |
| **Class B — Submodule Datapath RTL** | Native ARM64 Verilator | **30** | 30 | **100.0%** |
| **Class C — Firmware Timing Certs** | Static timing + Lean 4 `decide` | **18** | 18 | **100.0%** |
| **Class D — Full `chronos_lane` / 2-FF / Refl-CRC / FIFO16** | Native ARM64 Verilator + 256×32 SRAM | **40** | 40 | **100.0%** |
| **Total** | | **103** | **103** | **100.0%** |

- **Live Lean 4 Kernel Rejection Check (`+1c` mutated `uart_tx_bit_exact`):** `KILLED` in `154.9 ms`.

## Per-Mutant Results

| ID | Class | Module | Mutant | Status | Time (ms) |
| :--- | :--- | :--- | :--- | :---: | :---: |
| `A01` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_drop_od_clamp` | **KILLED** | 457.0 |
| `A02` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_leak_spi_cs_reclaim` | **KILLED** | 440.4 |
| `A03` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_invert_uio_oe_rst` | **KILLED** | 419.2 |
| `A04` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_break_lane0_fb` | **KILLED** | 478.8 |
| `A05` | `A_formal_sby` | `chronos_fifo` | `fifo_allow_push_when_full` | **KILLED** | 534.6 |
| `A06` | `A_formal_sby` | `chronos_fifo` | `fifo_allow_pop_when_empty` | **KILLED** | 445.0 |
| `A07` | `A_formal_sby` | `chronos_fifo` | `fifo_leak_dout_when_empty` | **KILLED** | 443.1 |
| `A08` | `A_formal_sby` | `chronos_fifo` | `fifo_corrupt_cnt_clr` | **KILLED** | 426.6 |
| `A09` | `A_formal_sby` | `chronos_xbar` | `xbar_drop_evt0_set` | **KILLED** | 480.6 |
| `A10` | `A_formal_sby` | `chronos_xbar` | `xbar_wrong_rst_valid` | **KILLED** | 461.0 |
| `A11` | `A_formal_sby` | `chronos_crc32` | `crc32_drop_width_mask` | **KILLED** | 511.3 |
| `A12` | `A_formal_sby` | `chronos_crc32` | `crc32_flip_fb_branch` | **KILLED** | 520.9 |
| `A13` | `A_formal_sby` | `chronos_line_unit` | `line_unit_rlc_wrap_at_7` | **KILLED** | 508.8 |
| `A14` | `A_formal_sby` | `chronos_line_unit` | `line_unit_clear_sticky_hit` | **KILLED** | 541.3 |
| `A15` | `A_formal_sby` | `chronos_lane` | `lane_trap_keep_pin_oe` | **KILLED** | 3884.2 |
| `B01` | `B_verilator_rtl` | `chronos_crc32` | `crc32_skip_poly_xor` | **KILLED** | 5519.0 |
| `B02` | `B_verilator_rtl` | `chronos_crc32` | `crc32_invert_msb_fb` | **KILLED** | 5038.0 |
| `B03` | `B_verilator_rtl` | `chronos_crc32` | `crc32_drop_shift` | **KILLED** | 5702.2 |
| `B04` | `B_verilator_rtl` | `chronos_crc32` | `crc32_offby1_mask` | **KILLED** | 4802.8 |
| `B05` | `B_verilator_rtl` | `chronos_crc32` | `crc32_ignore_in_bit` | **KILLED** | 5200.8 |
| `B06` | `B_verilator_rtl` | `chronos_line_unit` | `line_invert_out_bit` | **KILLED** | 6126.2 |
| `B07` | `B_verilator_rtl` | `chronos_line_unit` | `line_swap_lut_idx` | **KILLED** | 5456.4 |
| `B08` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_no_reset_miss` | **KILLED** | 5662.1 |
| `B09` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_gt_vs_ge_thresh` | **KILLED** | 5848.9 |
| `B10` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_ignore_en` | **KILLED** | 3605.1 |
| `B11` | `B_verilator_rtl` | `chronos_fifo` | `fifo_no_cnt_inc` | **KILLED** | 4580.0 |
| `B12` | `B_verilator_rtl` | `chronos_fifo` | `fifo_no_cnt_dec` | **KILLED** | 4716.0 |
| `B13` | `B_verilator_rtl` | `chronos_fifo` | `fifo_bad_wr_ptr_step` | **KILLED** | 4868.3 |
| `B14` | `B_verilator_rtl` | `chronos_fifo` | `fifo_block_sim_push_pop` | **KILLED** | 5045.5 |
| `B15` | `B_verilator_rtl` | `chronos_fifo` | `fifo_invert_empty_flag` | **KILLED** | 5072.2 |
| `B16` | `B_verilator_rtl` | `chronos_xbar` | `xbar_invert_dst_match` | **KILLED** | 5061.1 |
| `B17` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_lane4_priority` | **KILLED** | 5078.0 |
| `B18` | `B_verilator_rtl` | `chronos_xbar` | `xbar_ignore_in_ack` | **KILLED** | 5072.3 |
| `B19` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_evt_clr` | **KILLED** | 5074.9 |
| `B20` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_evt_set` | **KILLED** | 4532.7 |
| `B21` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_drop_od_clamp` | **KILLED** | 5009.1 |
| `B22` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_swap_miso_irq` | **KILLED** | 4906.8 |
| `B23` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_leak_sck_reclaim` | **KILLED** | 4935.9 |
| `B24` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_break_reclaim_in` | **KILLED** | 5040.4 |
| `B25` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_gate_uio_oe_zero` | **KILLED** | 5654.4 |
| `B26` | `B_verilator_rtl` | `chronos_host_spi` | `spi_freeze_global_cyc` | **KILLED** | 4817.7 |
| `B27` | `B_verilator_rtl` | `chronos_host_spi` | `spi_drop_run_mask_wr` | **KILLED** | 5008.0 |
| `B28` | `B_verilator_rtl` | `chronos_host_spi` | `spi_drop_reclaim_wr` | **KILLED** | 4580.8 |
| `B29` | `B_verilator_rtl` | `chronos_host_spi` | `spi_invert_trap_any` | **KILLED** | 5010.7 |
| `B30` | `B_verilator_rtl` | `chronos_host_spi` | `spi_shift_rx_byte_wrong` | **KILLED** | 4886.0 |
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
| `D01` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_crc_reflect_latch` | **KILLED** | 5106.2 |
| `D02` | `D_full_lane_rtl` | `chronos_lane` | `lane_break_crc_refl_shift` | **KILLED** | 5250.0 |
| `D03` | `D_full_lane_rtl` | `chronos_lane` | `lane_force_crc_msb_mode` | **KILLED** | 5092.6 |
| `D04` | `D_full_lane_rtl` | `chronos_lane` | `lane_shrink_fifo_depth_to_8` | **KILLED** | 5215.4 |
| `D05` | `D_full_lane_rtl` | `chronos_pin_matrix` | `pin_drop_ui_2ff_stage` | **KILLED** | 5218.5 |
| `D06` | `D_full_lane_rtl` | `chronos_pin_matrix` | `pin_drop_uio_2ff_stage` | **KILLED** | 5471.8 |
| `D07` | `D_full_lane_rtl` | `chronos_lane` | `lane_invert_movl` | **KILLED** | 5043.1 |
| `D08` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_movh` | **KILLED** | 5262.7 |
| `D09` | `D_full_lane_rtl` | `chronos_lane` | `lane_alur_force_add` | **KILLED** | 5249.7 |
| `D10` | `D_full_lane_rtl` | `chronos_lane` | `lane_alui_force_add` | **KILLED** | 5277.4 |
| `D11` | `D_full_lane_rtl` | `chronos_lane` | `lane_swap_andi_to_or` | **KILLED** | 5376.4 |
| `D12` | `D_full_lane_rtl` | `chronos_lane` | `lane_swap_ori_to_and` | **KILLED** | 5232.0 |
| `D13` | `D_full_lane_rtl` | `chronos_lane` | `lane_swap_xor_to_or` | **KILLED** | 5282.4 |
| `D14` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_shl_bitrev_in` | **KILLED** | 5304.5 |
| `D15` | `D_full_lane_rtl` | `chronos_lane` | `lane_bypass_barrel_shift` | **KILLED** | 5464.4 |
| `D16` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_shl_bitrev_out` | **KILLED** | 5460.0 |
| `D17` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_hw_loop_wrap` | **KILLED** | 5440.3 |
| `D18` | `D_full_lane_rtl` | `chronos_lane` | `lane_freeze_hw_loop_cnt` | **KILLED** | 5448.7 |
| `D19` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_hw_loop_done` | **KILLED** | 5447.6 |
| `D20` | `D_full_lane_rtl` | `chronos_lane` | `lane_break_call_target` | **KILLED** | 5418.1 |
| `D21` | `D_full_lane_rtl` | `chronos_lane` | `lane_break_ret_target` | **KILLED** | 4780.0 |
| `D22` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_bz` | **KILLED** | 5203.2 |
| `D23` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_bnz` | **KILLED** | 5120.1 |
| `D24` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_bc` | **KILLED** | 5422.6 |
| `D25` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_djnz` | **KILLED** | 5933.1 |
| `D26` | `D_full_lane_rtl` | `chronos_lane` | `lane_clear_flag_z` | **KILLED** | 5261.6 |
| `D27` | `D_full_lane_rtl` | `chronos_lane` | `lane_skip_delay_countdown` | **KILLED** | 5296.8 |
| `D28` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_wait_pin` | **KILLED** | 5513.3 |
| `D29` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_wait_edge` | **KILLED** | 5512.9 |
| `D30` | `D_full_lane_rtl` | `chronos_lane` | `lane_zero_edge_delta` | **KILLED** | 5518.9 |
| `D31` | `D_full_lane_rtl` | `chronos_lane` | `lane_invert_dl_timeout` | **KILLED** | 4857.0 |
| `D32` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_od_output_clamp` | **KILLED** | 5065.2 |
| `D33` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_sideset` | **KILLED** | 5066.0 |
| `D34` | `D_full_lane_rtl` | `chronos_lane` | `lane_suppress_trap_latch` | **KILLED** | 4691.8 |
| `D35` | `D_full_lane_rtl` | `chronos_lane` | `lane_skip_shift_in_crc` | **KILLED** | 4731.6 |
| `D36` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_push_rs` | **KILLED** | 4281.1 |
| `D37` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_xbar_send` | **KILLED** | 4524.9 |
| `D38` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_xbar_ack` | **KILLED** | 4711.8 |
| `D39` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_evt_trig` | **KILLED** | 4283.3 |
| `D40` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_arb_detect` | **KILLED** | 4492.8 |
