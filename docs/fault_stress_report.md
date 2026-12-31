# Chronos-5 2,500-Case Planted-Fault Stress Report

Executed **2,500 seeded fault-injection and protocol-perturbation scenarios** directly on frozen native ARM64 Verilated `chronos_lane` / 5-lane `tt_um_chronos` silicon in **`0.843 s`** (`2964 cases/s`).

| Fault Category | Passed | Total | Pass Rate |
| :--- | :---: | :---: | :---: |
| Open-Drain Contention & Stuck-Low (`smbus_pec`, `iso9141_kline`) | **400** | 400 | **100.0%** |
| Runt Glitch Rejection (`trap 0xE2`/`0xE3` + Hi-Z disengage) | **400** | 400 | **100.0%** |
| UART Auto-Baud Clock Drift Sweep (`-3.3%..+3.3%`, 58..62c) | **400** | 400 | **100.0%** |
| Corrupted PS/2 Odd Parity Injection (`trap 0xB1` + Hi-Z) | **400** | 400 | **100.0%** |
| Understudy Mid-Message Failover (`8` kill pts × `50` payloads) | **400** | 400 | **100.0%** |
| Active Bus Firewall / Interposer (`0xDE → 0xEE` drop vs pass) | **250** | 250 | **100.0%** |
| Live Hot-Swap Random SPI Phase Stress (`274075` bg edges, **0c jitter**) | **250** | 250 | **100.0%** |
| **Total** | **2500** | **2,500** | **100.0%** |
