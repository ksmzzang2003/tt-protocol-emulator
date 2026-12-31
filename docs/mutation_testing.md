# Chronos-5.1 Mutation Testing Report

Executed **103 synthetic RTL, full-lane datapath, formal-safety, and timing-certificate mutants** in parallel (`10` workers, strictly isolated inside `build/mutants/` — frozen silicon untouched) in **`38.86 s`**.

## Summary

| Class | Verification Engine | Killed | Total | Kill Rate |
| :--- | :--- | :---: | :---: | :---: |
| **Class A — Safety / Formal** | SymbiYosys BMC (`bitwuzla`) | **15** | 15 | **100.0%** |
| **Class B — Submodule Datapath RTL** | Native ARM64 Verilator | **30** | 30 | **100.0%** |
| **Class C — Firmware Timing Certs** | Static timing + Lean 4 `decide` | **18** | 18 | **100.0%** |
| **Class D — Full `chronos_lane` / 2-FF / Refl-CRC / FIFO16** | Native ARM64 Verilator + 256×32 SRAM | **40** | 40 | **100.0%** |
| **Total** | | **103** | **103** | **100.0%** |

- **Live Lean 4 Kernel Rejection Check (`+1c` mutated `uart_tx_bit_exact`):** `KILLED` in `147.7 ms`.

## Per-Mutant Results

| ID | Class | Module | Mutant | Status | Time (ms) |
| :--- | :--- | :--- | :--- | :---: | :---: |
| `A01` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_drop_od_clamp` | **KILLED** | 476.6 |
| `A02` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_leak_spi_cs_reclaim` | **KILLED** | 465.1 |
| `A03` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_invert_uio_oe_rst` | **KILLED** | 448.9 |
| `A04` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_break_lane0_fb` | **KILLED** | 489.3 |
| `A05` | `A_formal_sby` | `chronos_fifo` | `fifo_allow_push_when_full` | **KILLED** | 573.3 |
| `A06` | `A_formal_sby` | `chronos_fifo` | `fifo_allow_pop_when_empty` | **KILLED** | 475.8 |
| `A07` | `A_formal_sby` | `chronos_fifo` | `fifo_leak_dout_when_empty` | **KILLED** | 488.0 |
| `A08` | `A_formal_sby` | `chronos_fifo` | `fifo_corrupt_cnt_clr` | **KILLED** | 494.9 |
| `A09` | `A_formal_sby` | `chronos_xbar` | `xbar_drop_evt0_set` | **KILLED** | 493.9 |
| `A10` | `A_formal_sby` | `chronos_xbar` | `xbar_wrong_rst_valid` | **KILLED** | 487.5 |
| `A11` | `A_formal_sby` | `chronos_crc32` | `crc32_drop_width_mask` | **KILLED** | 554.7 |
| `A12` | `A_formal_sby` | `chronos_crc32` | `crc32_flip_fb_branch` | **KILLED** | 561.9 |
| `A13` | `A_formal_sby` | `chronos_line_unit` | `line_unit_rlc_wrap_at_7` | **KILLED** | 544.9 |
| `A14` | `A_formal_sby` | `chronos_line_unit` | `line_unit_clear_sticky_hit` | **KILLED** | 511.3 |
| `A15` | `A_formal_sby` | `chronos_lane` | `lane_trap_keep_pin_oe` | **KILLED** | 3161.1 |
| `B01` | `B_verilator_rtl` | `chronos_crc32` | `crc32_skip_poly_xor` | **KILLED** | 5624.7 |
| `B02` | `B_verilator_rtl` | `chronos_crc32` | `crc32_invert_msb_fb` | **KILLED** | 5401.1 |
| `B03` | `B_verilator_rtl` | `chronos_crc32` | `crc32_drop_shift` | **KILLED** | 5184.5 |
| `B04` | `B_verilator_rtl` | `chronos_crc32` | `crc32_offby1_mask` | **KILLED** | 4969.8 |
| `B05` | `B_verilator_rtl` | `chronos_crc32` | `crc32_ignore_in_bit` | **KILLED** | 5753.1 |
| `B06` | `B_verilator_rtl` | `chronos_line_unit` | `line_invert_out_bit` | **KILLED** | 6195.0 |
| `B07` | `B_verilator_rtl` | `chronos_line_unit` | `line_swap_lut_idx` | **KILLED** | 5972.6 |
| `B08` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_no_reset_miss` | **KILLED** | 5528.0 |
| `B09` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_gt_vs_ge_thresh` | **KILLED** | 5732.1 |
| `B10` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_ignore_en` | **KILLED** | 3747.6 |
| `B11` | `B_verilator_rtl` | `chronos_fifo` | `fifo_no_cnt_inc` | **KILLED** | 4319.4 |
| `B12` | `B_verilator_rtl` | `chronos_fifo` | `fifo_no_cnt_dec` | **KILLED** | 4694.2 |
| `B13` | `B_verilator_rtl` | `chronos_fifo` | `fifo_bad_wr_ptr_step` | **KILLED** | 4808.0 |
| `B14` | `B_verilator_rtl` | `chronos_fifo` | `fifo_block_sim_push_pop` | **KILLED** | 5061.9 |
| `B15` | `B_verilator_rtl` | `chronos_fifo` | `fifo_invert_empty_flag` | **KILLED** | 5115.7 |
| `B16` | `B_verilator_rtl` | `chronos_xbar` | `xbar_invert_dst_match` | **KILLED** | 5107.5 |
| `B17` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_lane4_priority` | **KILLED** | 5115.3 |
| `B18` | `B_verilator_rtl` | `chronos_xbar` | `xbar_ignore_in_ack` | **KILLED** | 5108.5 |
| `B19` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_evt_clr` | **KILLED** | 5323.7 |
| `B20` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_evt_set` | **KILLED** | 4894.9 |
| `B21` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_drop_od_clamp` | **KILLED** | 5232.9 |
| `B22` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_swap_miso_irq` | **KILLED** | 5399.7 |
| `B23` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_leak_sck_reclaim` | **KILLED** | 5293.9 |
| `B24` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_break_reclaim_in` | **KILLED** | 5044.5 |
| `B25` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_gate_uio_oe_zero` | **KILLED** | 5000.5 |
| `B26` | `B_verilator_rtl` | `chronos_host_spi` | `spi_freeze_global_cyc` | **KILLED** | 4985.5 |
| `B27` | `B_verilator_rtl` | `chronos_host_spi` | `spi_drop_run_mask_wr` | **KILLED** | 4981.7 |
| `B28` | `B_verilator_rtl` | `chronos_host_spi` | `spi_drop_reclaim_wr` | **KILLED** | 4987.4 |
| `B29` | `B_verilator_rtl` | `chronos_host_spi` | `spi_invert_trap_any` | **KILLED** | 4991.1 |
| `B30` | `B_verilator_rtl` | `chronos_host_spi` | `spi_shift_rx_byte_wrong` | **KILLED** | 4996.7 |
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
| `D01` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_crc_reflect_latch` | **KILLED** | 5253.3 |
| `D02` | `D_full_lane_rtl` | `chronos_lane` | `lane_break_crc_refl_shift` | **KILLED** | 5445.8 |
| `D03` | `D_full_lane_rtl` | `chronos_lane` | `lane_force_crc_msb_mode` | **KILLED** | 5428.0 |
| `D04` | `D_full_lane_rtl` | `chronos_lane` | `lane_shrink_fifo_depth_to_8` | **KILLED** | 5634.7 |
| `D05` | `D_full_lane_rtl` | `chronos_pin_matrix` | `pin_drop_ui_2ff_stage` | **KILLED** | 5198.1 |
| `D06` | `D_full_lane_rtl` | `chronos_pin_matrix` | `pin_drop_uio_2ff_stage` | **KILLED** | 5430.7 |
| `D07` | `D_full_lane_rtl` | `chronos_lane` | `lane_invert_movl` | **KILLED** | 5462.1 |
| `D08` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_movh` | **KILLED** | 5653.3 |
| `D09` | `D_full_lane_rtl` | `chronos_lane` | `lane_alur_force_add` | **KILLED** | 5213.6 |
| `D10` | `D_full_lane_rtl` | `chronos_lane` | `lane_alui_force_add` | **KILLED** | 5426.7 |
| `D11` | `D_full_lane_rtl` | `chronos_lane` | `lane_swap_andi_to_or` | **KILLED** | 4179.5 |
| `D12` | `D_full_lane_rtl` | `chronos_lane` | `lane_swap_ori_to_and` | **KILLED** | 5211.7 |
| `D13` | `D_full_lane_rtl` | `chronos_lane` | `lane_swap_xor_to_or` | **KILLED** | 5329.3 |
| `D14` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_shl_bitrev_in` | **KILLED** | 5433.8 |
| `D15` | `D_full_lane_rtl` | `chronos_lane` | `lane_bypass_barrel_shift` | **KILLED** | 5432.5 |
| `D16` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_shl_bitrev_out` | **KILLED** | 5436.3 |
| `D17` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_hw_loop_wrap` | **KILLED** | 5415.4 |
| `D18` | `D_full_lane_rtl` | `chronos_lane` | `lane_freeze_hw_loop_cnt` | **KILLED** | 5524.1 |
| `D19` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_hw_loop_done` | **KILLED** | 5522.5 |
| `D20` | `D_full_lane_rtl` | `chronos_lane` | `lane_break_call_target` | **KILLED** | 5523.3 |
| `D21` | `D_full_lane_rtl` | `chronos_lane` | `lane_break_ret_target` | **KILLED** | 5217.9 |
| `D22` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_bz` | **KILLED** | 5357.4 |
| `D23` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_bnz` | **KILLED** | 5865.6 |
| `D24` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_bc` | **KILLED** | 5765.0 |
| `D25` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_djnz` | **KILLED** | 5121.0 |
| `D26` | `D_full_lane_rtl` | `chronos_lane` | `lane_clear_flag_z` | **KILLED** | 5564.3 |
| `D27` | `D_full_lane_rtl` | `chronos_lane` | `lane_skip_delay_countdown` | **KILLED** | 5555.8 |
| `D28` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_wait_pin` | **KILLED** | 5452.4 |
| `D29` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_wait_edge` | **KILLED** | 5670.1 |
| `D30` | `D_full_lane_rtl` | `chronos_lane` | `lane_zero_edge_delta` | **KILLED** | 5227.5 |
| `D31` | `D_full_lane_rtl` | `chronos_lane` | `lane_invert_dl_timeout` | **KILLED** | 4456.0 |
| `D32` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_od_output_clamp` | **KILLED** | 4701.5 |
| `D33` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_sideset` | **KILLED** | 4704.6 |
| `D34` | `D_full_lane_rtl` | `chronos_lane` | `lane_suppress_trap_latch` | **KILLED** | 4711.4 |
| `D35` | `D_full_lane_rtl` | `chronos_lane` | `lane_skip_shift_in_crc` | **KILLED** | 4707.2 |
| `D36` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_push_rs` | **KILLED** | 4685.0 |
| `D37` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_xbar_send` | **KILLED** | 4685.3 |
| `D38` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_xbar_ack` | **KILLED** | 4720.7 |
| `D39` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_evt_trig` | **KILLED** | 4724.7 |
| `D40` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_arb_detect` | **KILLED** | 4713.4 |
