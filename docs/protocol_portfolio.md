# Chronos-7 Protocol Portfolio (28/28 Full-Fidelity Semantic Flagships)

Every single protocol below is **semantically decoded, CRC-verified, open-drain-checked (`od_vios=0`), or decoded by Apple `/usr/sbin/tcpdump`** on real Verilated `chronos_tta_lane.sv` / `tt_um_chronos.sv` — **ZERO thin edge-counted stubs**!

- **Total words:** **`789`** across **28** flagships (average **`28.2` words/protocol**, max **`82 / 256` = `32.0%`** of one lane's SRAM).
- **Source of truth:** [`docs/results/tta_flagships.json`](results/tta_flagships.json) · human-readable `.asm` in [`firmware_tta/`](../firmware_tta/).

| # | Flagship | Words | Verified Result on Verilated RTL |
| :---: | :--- | :---: | :--- |
| 1 | [`uart_tx`](../firmware_tta/uart_tx.asm) | `13` | Decoded `"ChronosTTA"` (exact `10c/bit`) |
| 2 | [`spi_master_m0`](../firmware_tta/spi_master_m0.asm) | `13` | `MOSI=0xA5`, `MISO=0x3C` (1-reg full-duplex) |
| 3 | [`i2c_master_od`](../firmware_tta/i2c_master_od.asm) | `31` | START, `addr=0x42`, `data=0x9B`, STOP, `od_vios=0` |
| 4 | [`usb_ls_tx`](../firmware_tta/usb_ls_tx.asm) | `17` | NRZI `0x0009` + `RLC_hit=1` + SE0 EOP |
| 5 | [`eth_10base_t_tx`](../firmware_tta/eth_10base_t_tx.asm) | `82` | 0-jitter `6c/bit` 10 Mbps Manchester UDP, `FCS=0x19C7F82F`, Apple `tcpdump` OK |
| 6 | [`can_node_od`](../firmware_tta/can_node_od.asm) | `41` | HW OD CAN 2.0A, `CRC-15=0x183B`, `od_vios=0` |
| 7 | [`modbus_rtu_tx`](../firmware_tta/modbus_rtu_tx.asm) | `39` | Native reflected `CRC-16/0xA001 = 0x0BC4` (wire `C4 0B`) |
| 8 | [`ws2812b_tx`](../firmware_tta/ws2812b_tx.asm) | `24` | Exact 60 MHz `24c/48c` T0H/T1H (`800 kHz`) |
| 9 | [`dshot600_tx`](../firmware_tta/dshot600_tx.asm) | `29` | 16 exact 60 MHz `38c/75c` pulses (`600 kbps`) |
| 10 | [`mlt3_100basetx_tx`](../firmware_tta/mlt3_100basetx_tx.asm) | `11` | 4-state Mealy `0x7866`: phases `[1,2,3,0,1,2,3,0]` |
| 11 | [`deglitch_rx`](../firmware_tta/deglitch_rx.asm) | `9` | 0-bubble 1w loop Maj3 `0xAAE8`: `0x07` (1c glitch rejected) |
| 12 | [`meta_self_synth`](../firmware_tta/meta_self_synth.asm) | `32` | Zero-Host Meta-Lane DMA (`CS_N=1`, `T=12c→20c`, `p2=36/p3=36`, `0` bad) |
| 13 | [`uart_rx`](../firmware_tta/uart_rx.asm) | `16` | Decoded `"Chr7"` (back-to-back `12c/bit`) |
| 14 | [`spi_master_m3`](../firmware_tta/spi_master_m3.asm) | `13` | Mode 3 (`CPOL=1, CPHA=1`): `MOSI=0x96`, `MISO=0x5A` |
| 15 | [`spi_slave_m0`](../firmware_tta/spi_slave_m0.asm) | `13` | External SCK/CS_N: `RX_MOSI=0x3A`, `TX_MISO=0xC3` |
| 16 | [`qspi_tx`](../firmware_tta/qspi_tx.asm) | `22` | 4-bit nibbles `[A,5,3,C]` |
| 17 | [`i2c_slave_od`](../firmware_tta/i2c_slave_od.asm) | `33` | START detect, `addr=0x84`, `data=0x5E`, `ACK=[0,0]`, `od_vios=0` |
| 18 | [`onewire_tx`](../firmware_tta/onewire_tx.asm) | `27` | HW OD slots + native reflected `CRC-8/0x8C = 0x82`, `od_vios=0` |
| 19 | [`usb_ls_rx`](../firmware_tta/usb_ls_rx.asm) | `20` | NRZI decoded `0xB4`, SE0=1 |
| 20 | [`eth_10base_t_icmp_tx`](../firmware_tta/eth_10base_t_icmp_tx.asm) | `82` | 0-jitter `6c/bit` 10 Mbps Manchester ICMP, `FCS=0xF5919C2F`, Apple `tcpdump` OK |
| 21 | [`eth_10base_t_rx`](../firmware_tta/eth_10base_t_rx.asm) | `43` | Continuous `6c/bit` RX: `[DE,AD,BE,EF]`, `CRC-32=0x7C9CA35A` |
| 22 | [`modbus_rtu_rx`](../firmware_tta/modbus_rtu_rx.asm) | `30` | 6B decoded + native reflected `CRC-16/0xA001 = 0x0BC4` |
| 23 | [`ami_t1_4state_tx`](../firmware_tta/ami_t1_4state_tx.asm) | `11` | 4-state Mealy `0x3CAA`: alternating marks & polarity |
| 24 | [`i2s_audio_tx`](../firmware_tta/i2s_audio_tx.asm) | `24` | Stereo I²S PCM: `L=0x1234`, `R=0xABCD` |
| 25 | [`swd_dp_read`](../firmware_tta/swd_dp_read.asm) | `41` | ARM SWD: `hdr=0xA5`, `ACK=OK`, `data=0x5678` |
| 26 | [`jtag_tap_shift`](../firmware_tta/jtag_tap_shift.asm) | `36` | IEEE 1149.1 TAP walk + `TDI=0xB3`, `TDO=0x4E` |
| 27 | [`ps2_kbd_tx`](../firmware_tta/ps2_kbd_tx.asm) | `23` | HW OD 11-bit frame, `scan=0x1C`, `odd_par=0`, `od_vios=0` |
| 28 | [`spi_to_uart_bridge`](../firmware_tta/spi_to_uart_bridge.asm) | `14` | Dual-lane XBAR→UART live bridge: decoded `"BRG7"` |

> [!NOTE]
> The 100% pure-kernel Lean 4 certificates formally verify:
> - [`formal/lean/ChronosMin.lean`](../formal/lean/ChronosMin.lean): `flagship28_count_eq_28`, `flagship28_total_words = 789`, `flagship28_all_fit_sram` (`≤ 256`), and `flagship28_max_le_82` (`≤ 82`).
> - [`formal/lean/ChronosExec/`](../formal/lean/ChronosExec/): **43** audited theorems (`0` `sorryAx` / `Lean.ofReduceBool` / `Lean.trustCompiler`) covering cycle-exact replay of all **28 Verilated RTL flagship sessions (16,617 cycles)**, global invariants (`openDrainSafe_all_28`, `trapFree_all_28`), and wire-format/RX frame decoders (`uart_tx` `"ChronosTTA"`, `spi_master_m0` `0xA5`, WS2812B/DShot600 pulses, RX/CRC outputs). Regenerable via `scripts/gen_chronos_exec_traces.py` and `scripts/gen_chronos_exec_certs.py` (`.lean`).
