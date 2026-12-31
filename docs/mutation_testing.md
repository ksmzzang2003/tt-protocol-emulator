# Chronos-5.1 Mutation Testing Report

Executed **103 synthetic RTL, full-lane datapath, formal-safety, and timing-certificate mutants** in parallel (`10` workers, strictly isolated inside `build/mutants/` — frozen silicon untouched) in **`41.20 s`**.

## Summary

| Class | Verification Engine | Killed | Total | Kill Rate |
| :--- | :--- | :---: | :---: | :---: |
| **Class A — Safety / Formal** | SymbiYosys BMC (`bitwuzla`) | **15** | 15 | **100.0%** |
| **Class B — Submodule Datapath RTL** | Native ARM64 Verilator | **30** | 30 | **100.0%** |
| **Class C — Firmware Timing Certs** | Static timing + Lean 4 `decide` | **18** | 18 | **100.0%** |
| **Class D — Full `chronos_lane` / 2-FF / Refl-CRC / FIFO16** | Native ARM64 Verilator + 256×32 SRAM | **40** | 40 | **100.0%** |
| **Total** | | **103** | **103** | **100.0%** |

- **Live Lean 4 Kernel Rejection Check (`+1c` mutated `uart_tx_bit_exact`):** `KILLED` in `156.1 ms`.

## Per-Mutant Results

| ID | Class | Module | Mutant | Status | Time (ms) |
| :--- | :--- | :--- | :--- | :---: | :---: |
| `A01` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_drop_od_clamp` | **KILLED** | 526.3 |
| `A02` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_leak_spi_cs_reclaim` | **KILLED** | 503.5 |
| `A03` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_invert_uio_oe_rst` | **KILLED** | 507.2 |
| `A04` | `A_formal_sby` | `chronos_pin_matrix` | `pin_matrix_break_lane0_fb` | **KILLED** | 551.4 |
| `A05` | `A_formal_sby` | `chronos_fifo` | `fifo_allow_push_when_full` | **KILLED** | 603.1 |
| `A06` | `A_formal_sby` | `chronos_fifo` | `fifo_allow_pop_when_empty` | **KILLED** | 519.0 |
| `A07` | `A_formal_sby` | `chronos_fifo` | `fifo_leak_dout_when_empty` | **KILLED** | 510.2 |
| `A08` | `A_formal_sby` | `chronos_fifo` | `fifo_corrupt_cnt_clr` | **KILLED** | 518.6 |
| `A09` | `A_formal_sby` | `chronos_xbar` | `xbar_drop_evt0_set` | **KILLED** | 527.9 |
| `A10` | `A_formal_sby` | `chronos_xbar` | `xbar_wrong_rst_valid` | **KILLED** | 527.1 |
| `A11` | `A_formal_sby` | `chronos_crc32` | `crc32_drop_width_mask` | **KILLED** | 492.6 |
| `A12` | `A_formal_sby` | `chronos_crc32` | `crc32_flip_fb_branch` | **KILLED** | 482.4 |
| `A13` | `A_formal_sby` | `chronos_line_unit` | `line_unit_rlc_wrap_at_7` | **KILLED** | 463.3 |
| `A14` | `A_formal_sby` | `chronos_line_unit` | `line_unit_clear_sticky_hit` | **KILLED** | 434.0 |
| `A15` | `A_formal_sby` | `chronos_lane` | `lane_trap_keep_pin_oe` | **KILLED** | 3403.7 |
| `B01` | `B_verilator_rtl` | `chronos_crc32` | `crc32_skip_poly_xor` | **KILLED** | 5892.9 |
| `B02` | `B_verilator_rtl` | `chronos_crc32` | `crc32_invert_msb_fb` | **KILLED** | 5672.9 |
| `B03` | `B_verilator_rtl` | `chronos_crc32` | `crc32_drop_shift` | **KILLED** | 5246.3 |
| `B04` | `B_verilator_rtl` | `chronos_crc32` | `crc32_offby1_mask` | **KILLED** | 5440.0 |
| `B05` | `B_verilator_rtl` | `chronos_crc32` | `crc32_ignore_in_bit` | **KILLED** | 6029.9 |
| `B06` | `B_verilator_rtl` | `chronos_line_unit` | `line_invert_out_bit` | **KILLED** | 6541.0 |
| `B07` | `B_verilator_rtl` | `chronos_line_unit` | `line_swap_lut_idx` | **KILLED** | 6097.7 |
| `B08` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_no_reset_miss` | **KILLED** | 6293.9 |
| `B09` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_gt_vs_ge_thresh` | **KILLED** | 5875.9 |
| `B10` | `B_verilator_rtl` | `chronos_line_unit` | `line_rlc_ignore_en` | **KILLED** | 3779.4 |
| `B11` | `B_verilator_rtl` | `chronos_fifo` | `fifo_no_cnt_inc` | **KILLED** | 4964.2 |
| `B12` | `B_verilator_rtl` | `chronos_fifo` | `fifo_no_cnt_dec` | **KILLED** | 5157.4 |
| `B13` | `B_verilator_rtl` | `chronos_fifo` | `fifo_bad_wr_ptr_step` | **KILLED** | 5152.8 |
| `B14` | `B_verilator_rtl` | `chronos_fifo` | `fifo_block_sim_push_pop` | **KILLED** | 5229.2 |
| `B15` | `B_verilator_rtl` | `chronos_fifo` | `fifo_invert_empty_flag` | **KILLED** | 5356.1 |
| `B16` | `B_verilator_rtl` | `chronos_xbar` | `xbar_invert_dst_match` | **KILLED** | 5538.9 |
| `B17` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_lane4_priority` | **KILLED** | 5124.0 |
| `B18` | `B_verilator_rtl` | `chronos_xbar` | `xbar_ignore_in_ack` | **KILLED** | 5582.5 |
| `B19` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_evt_clr` | **KILLED** | 5136.0 |
| `B20` | `B_verilator_rtl` | `chronos_xbar` | `xbar_drop_evt_set` | **KILLED** | 5377.7 |
| `B21` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_drop_od_clamp` | **KILLED** | 5439.3 |
| `B22` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_swap_miso_irq` | **KILLED** | 5648.6 |
| `B23` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_leak_sck_reclaim` | **KILLED** | 5224.6 |
| `B24` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_break_reclaim_in` | **KILLED** | 5338.4 |
| `B25` | `B_verilator_rtl` | `chronos_pin_matrix` | `pin_gate_uio_oe_zero` | **KILLED** | 5211.8 |
| `B26` | `B_verilator_rtl` | `chronos_host_spi` | `spi_freeze_global_cyc` | **KILLED** | 5414.6 |
| `B27` | `B_verilator_rtl` | `chronos_host_spi` | `spi_drop_run_mask_wr` | **KILLED** | 4998.1 |
| `B28` | `B_verilator_rtl` | `chronos_host_spi` | `spi_drop_reclaim_wr` | **KILLED** | 5189.0 |
| `B29` | `B_verilator_rtl` | `chronos_host_spi` | `spi_invert_trap_any` | **KILLED** | 5160.2 |
| `B30` | `B_verilator_rtl` | `chronos_host_spi` | `spi_shift_rx_byte_wrong` | **KILLED** | 5178.0 |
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
| `D01` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_crc_reflect_latch` | **KILLED** | 5719.8 |
| `D02` | `D_full_lane_rtl` | `chronos_lane` | `lane_break_crc_refl_shift` | **KILLED** | 5635.9 |
| `D03` | `D_full_lane_rtl` | `chronos_lane` | `lane_force_crc_msb_mode` | **KILLED** | 5635.1 |
| `D04` | `D_full_lane_rtl` | `chronos_lane` | `lane_shrink_fifo_depth_to_8` | **KILLED** | 5660.3 |
| `D05` | `D_full_lane_rtl` | `chronos_pin_matrix` | `pin_drop_ui_2ff_stage` | **KILLED** | 5650.3 |
| `D06` | `D_full_lane_rtl` | `chronos_pin_matrix` | `pin_drop_uio_2ff_stage` | **KILLED** | 5649.8 |
| `D07` | `D_full_lane_rtl` | `chronos_lane` | `lane_invert_movl` | **KILLED** | 5646.1 |
| `D08` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_movh` | **KILLED** | 5650.3 |
| `D09` | `D_full_lane_rtl` | `chronos_lane` | `lane_alur_force_add` | **KILLED** | 5652.0 |
| `D10` | `D_full_lane_rtl` | `chronos_lane` | `lane_alui_force_add` | **KILLED** | 5629.4 |
| `D11` | `D_full_lane_rtl` | `chronos_lane` | `lane_swap_andi_to_or` | **KILLED** | 5451.1 |
| `D12` | `D_full_lane_rtl` | `chronos_lane` | `lane_swap_ori_to_and` | **KILLED** | 5693.7 |
| `D13` | `D_full_lane_rtl` | `chronos_lane` | `lane_swap_xor_to_or` | **KILLED** | 5897.2 |
| `D14` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_shl_bitrev_in` | **KILLED** | 5479.0 |
| `D15` | `D_full_lane_rtl` | `chronos_lane` | `lane_bypass_barrel_shift` | **KILLED** | 5698.3 |
| `D16` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_shl_bitrev_out` | **KILLED** | 5681.2 |
| `D17` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_hw_loop_wrap` | **KILLED** | 5705.7 |
| `D18` | `D_full_lane_rtl` | `chronos_lane` | `lane_freeze_hw_loop_cnt` | **KILLED** | 5684.5 |
| `D19` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_hw_loop_done` | **KILLED** | 5683.8 |
| `D20` | `D_full_lane_rtl` | `chronos_lane` | `lane_break_call_target` | **KILLED** | 5684.5 |
| `D21` | `D_full_lane_rtl` | `chronos_lane` | `lane_break_ret_target` | **KILLED** | 5369.5 |
| `D22` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_bz` | **KILLED** | 5785.0 |
| `D23` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_bnz` | **KILLED** | 5768.0 |
| `D24` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_bc` | **KILLED** | 5786.1 |
| `D25` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_djnz` | **KILLED** | 6275.6 |
| `D26` | `D_full_lane_rtl` | `chronos_lane` | `lane_clear_flag_z` | **KILLED** | 5781.8 |
| `D27` | `D_full_lane_rtl` | `chronos_lane` | `lane_skip_delay_countdown` | **KILLED** | 6069.2 |
| `D28` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_wait_pin` | **KILLED** | 5164.2 |
| `D29` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_wait_edge` | **KILLED** | 5893.4 |
| `D30` | `D_full_lane_rtl` | `chronos_lane` | `lane_zero_edge_delta` | **KILLED** | 5888.9 |
| `D31` | `D_full_lane_rtl` | `chronos_lane` | `lane_invert_dl_timeout` | **KILLED** | 5391.7 |
| `D32` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_od_output_clamp` | **KILLED** | 5557.5 |
| `D33` | `D_full_lane_rtl` | `chronos_lane` | `lane_disable_sideset` | **KILLED** | 5569.5 |
| `D34` | `D_full_lane_rtl` | `chronos_lane` | `lane_suppress_trap_latch` | **KILLED** | 5559.4 |
| `D35` | `D_full_lane_rtl` | `chronos_lane` | `lane_skip_shift_in_crc` | **KILLED** | 5570.4 |
| `D36` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_push_rs` | **KILLED** | 5574.2 |
| `D37` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_xbar_send` | **KILLED** | 5484.4 |
| `D38` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_xbar_ack` | **KILLED** | 5488.0 |
| `D39` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_evt_trig` | **KILLED** | 5505.1 |
| `D40` | `D_full_lane_rtl` | `chronos_lane` | `lane_drop_arb_detect` | **KILLED** | 5519.1 |
