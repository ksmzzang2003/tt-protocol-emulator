# Live `drand` Post-Freeze Blind Challenge

Proves **Chronos-5** generalizes cleanly to uncurated, externally seeded protocols drawn **strictly after** the cryptographic hardware freeze (`phase5-accel-freeze-v1`).

## Beacon Provenance

| Field | Value |
| :--- | :--- |
| Freeze Tag / Commit | `phase5-accel-freeze-v1` (`862889215574`) |
| Freeze Timestamp (UTC) | `2026-12-30T14:52:43+00:00` |
| Live `drand` Endpoint | `https://api.drand.sh/public/latest` |
| `drand` Round | **`6773764`** |
| `drand` Timestamp (UTC) | `2026-12-30T15:19:00+00:00` (**post-freeze verified**) |
| Randomness (SHA-256) | `fe118fc2900def90b28aecc1368c5d1fec97a97c7e0150bbd50e898e31e07d37` |
| Signature (BLS12-381) | `9314f24abe6001501f7fc4d30576916f...790d6fe255a7f445` |

## Drawn Protocols (5 / 20 Post-Freeze Pool)

| Firmware | Compliance Suite | Result |
| :--- | :---: | :---: |
| `modbus_rtu_rx` | Suite 20 | **PASS** |
| `hdlc_rx` | Suite 20 | **PASS** |
| `sent_tx` | Suite 20 | **PASS** |
| `dht22_master` | Suite 22 | **PASS** |
| `can_rx` | Suite 20 | **PASS** |

## Blind Capture -> Synthesis -> Live Hot-Swap -> Lean 4 Dual-Kernel (12 Random Seeds)

| Metric | Live Result |
| :--- | :---: |
| Blind seeds passed | **12 / 12** |
| Families | NRZ 3/3, PWM 3/3, Manchester 3/3, Clocked-2W 3/3 |
| Period accuracy (`<= 1c`) | **12 / 12** |
| Valid frame replies | **12 / 12** |
| Malformed glitch traps (`0xE2`) | **12 / 12** |
| Live hot-swap `0`-cycle jitter | **12 / 12** (55,823 bg edges) |
| Seed #0 `pluplu-clang` | **`205.3 ms`** |
| Seed #0 `aitp` | **`420.4 ms`** |
| Wall time (12 full-chip runs) | `0.088 s` |

### Derived 64-bit Seeds

```text
6bda90af8fc7c04a, 3e88c31ff4f2c577, c30ce5e3607e89d7, 8baaafc68e03752a, 02027ae1481f69c3, df4fea46c72ebbdc, 797c4e129bc84975, d6c7f07e040ac20e, 2bb5b9f3f0d2c580, 0f46a35957e15dff, 989f24bfaa82de3f, 452460fe70714acf
```

## Reproduce

```bash
./target/release/chronos_synth_bench --seed 6bda90af8fc7c04a,3e88c31ff4f2c577,c30ce5e3607e89d7,8baaafc68e03752a,02027ae1481f69c3,df4fea46c72ebbdc,797c4e129bc84975,d6c7f07e040ac20e,2bb5b9f3f0d2c580,0f46a35957e15dff,989f24bfaa82de3f,452460fe70714acf
```
