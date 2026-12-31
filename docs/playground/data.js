window.CHRONOS_DATA = {
  "chip": {
    "name": "Chronos-6",
    "top_module": "tt_um_chronos",
    "config": "5L_256x32_F16_2FF_REFL_M4_META",
    "process": "ihp-sg13cmos5l (130nm 5-metal)",
    "tiles": "8x4 (1,724.16 x 710.64 um)",
    "area_mm2": 1.225,
    "sram": "5 x RM_IHPSG13_1P_256x32_c2_bm_bist (40 Kbit / 1,280 words)",
    "stdcells": 36504,
    "dffs": 4004,
    "core_util_pct": 64.71,
    "fmax_mhz": {
      "slow": 58.47,
      "typ": 94.4,
      "fast": 146.67
    },
    "power_mw_typ": 20.01,
    "wirelength_m": 2.43,
    "vias": 293306,
    "drc": 0,
    "antenna": 0,
    "lvs_devices": 36513,
    "lvs_nets": 36307,
    "gl_tests": "9/9 PASS (132,144 cycles in 0.946s)",
    "sta_report_excerpt": "\u250f\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2533\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2513\n\u2503 Corner/Clock Name    \u2503 clk      \u2503\n\u2521\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2547\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2529\n\u2502 nom_fast_1p32V_m40C  \u2502 146.6651 \u2502\n\u2502 nom_slow_1p08V_125C  \u2502 58.4737  \u2502\n\u2502 nom_typ_1p20V_25C    \u2502 94.3969  \u2502\n\u2502 Worst Corner         \u2502 58.4737  \u2502\n\u2502 Best Corner          \u2502 146.6651 \u2502\n\u2514\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2534\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2518"
  },
  "benchmarks": {
    "lean_theorems": 436,
    "sby_suites": 18,
    "sby_tasks": 48,
    "flagship_count": 39,
    "archive_count": 73,
    "compliance_suites": "30/30 (39 Flagship + 73 Archive = 112 FWs, 0 edge-only)",
    "cellforge": {
      "pdk": "ihp-sg13cmos5l (slow_1p08V_125C.lib)",
      "kernels": [
        {
          "kernel": "od_trap_out",
          "abc_cells": 2,
          "abc_area_um2": 14.5152,
          "cellforge_cells": 2,
          "cellforge_area_um2": 14.5152,
          "area_delta_pct": 0.0,
          "sat_equiv_pass": true
        },
        {
          "kernel": "od_trap_oe",
          "abc_cells": 1,
          "abc_area_um2": 9.072,
          "cellforge_cells": 1,
          "cellforge_area_um2": 9.072,
          "area_delta_pct": 0.0,
          "sat_equiv_pass": true
        },
        {
          "kernel": "maj3",
          "abc_cells": 3,
          "abc_area_um2": 23.5872,
          "cellforge_cells": 3,
          "cellforge_area_um2": 23.5872,
          "area_delta_pct": 0.0,
          "sat_equiv_pass": true
        },
        {
          "kernel": "crc_slice",
          "abc_cells": 3,
          "abc_area_um2": 39.9168,
          "cellforge_cells": 3,
          "cellforge_area_um2": 39.9168,
          "area_delta_pct": 0.0,
          "sat_equiv_pass": true
        },
        {
          "kernel": "rlc_hit",
          "abc_cells": 2,
          "abc_area_um2": 18.144,
          "cellforge_cells": 2,
          "cellforge_area_um2": 18.144,
          "area_delta_pct": 0.0,
          "sat_equiv_pass": true
        },
        {
          "kernel": "sub_borrow",
          "abc_cells": 3,
          "abc_area_um2": 23.5872,
          "cellforge_cells": 3,
          "cellforge_area_um2": 23.5872,
          "area_delta_pct": 0.0,
          "sat_equiv_pass": true
        }
      ],
      "totals": {
        "abc_cells": 14,
        "abc_area_um2": 128.8224,
        "cellforge_cells": 14,
        "cellforge_area_um2": 128.8224,
        "area_delta_pct": 0.0,
        "all_sat_equiv_pass": true
      },
      "macro_crc32_factored": {
        "unfactored_cells": 351,
        "unfactored_area_um2": 3392.7768,
        "factored_cells": 222,
        "factored_area_um2": 2363.8608,
        "cell_delta": -129,
        "cell_delta_pct": -36.75,
        "area_delta_um2": -1028.916,
        "area_delta_pct": -30.33,
        "chip_4lane_cell_delta": -516,
        "chip_4lane_area_delta_um2": -4115.664,
        "sat_equiv_pass": true
      }
    },
    "superopt": {
      "pass1_delay_sideset_fusion": {
        "verified_cases": 5,
        "sram_reduction_per_fusion_pct": 50.0,
        "lean_theorems": 10
      },
      "pass2_const_materialization": {
        "naive_total_words": 19,
        "opt_total_words": 15,
        "saved_words": 4,
        "savings_pct": 21.05,
        "constants": [
          {
            "name": "zero",
            "value": "0x0000",
            "naive_words": 1,
            "opt_words": 1,
            "saved_words": 0,
            "sequence": "MOVL R0, 0x000"
          },
          {
            "name": "byte_mask",
            "value": "0x00FF",
            "naive_words": 1,
            "opt_words": 1,
            "saved_words": 0,
            "sequence": "MOVL R0, 0x0FF"
          },
          {
            "name": "imm9_max",
            "value": "0x01FF",
            "naive_words": 1,
            "opt_words": 1,
            "saved_words": 0,
            "sequence": "MOVL R0, 0x1FF"
          },
          {
            "name": "mlt3_lut16",
            "value": "0x7866",
            "naive_words": 2,
            "opt_words": 2,
            "saved_words": 0,
            "sequence": "MOVL R0, 0x066; MOVH R0, 0x078"
          },
          {
            "name": "ami_lut16",
            "value": "0x3CAA",
            "naive_words": 2,
            "opt_words": 2,
            "saved_words": 0,
            "sequence": "MOVL R0, 0x0AA; MOVH R0, 0x03C"
          },
          {
            "name": "maj3_lut16",
            "value": "0xAAE8",
            "naive_words": 2,
            "opt_words": 2,
            "saved_words": 0,
            "sequence": "MOVL R0, 0x0E8; MOVH R0, 0x0AA"
          },
          {
            "name": "modbus_poly",
            "value": "0xA001",
            "naive_words": 2,
            "opt_words": 2,
            "saved_words": 0,
            "sequence": "MOVL R0, 0x001; MOVH R0, 0x0A0"
          },
          {
            "name": "msb_mask",
            "value": "0x8000",
            "naive_words": 2,
            "opt_words": 1,
            "saved_words": 1,
            "sequence": "MOVH R0, 0x080"
          },
          {
            "name": "hi_byte_mask",
            "value": "0xFF00",
            "naive_words": 2,
            "opt_words": 1,
            "saved_words": 1,
            "sequence": "SUBI R0, 0x100"
          },
          {
            "name": "neg_511_wrap",
            "value": "0xFE01",
            "naive_words": 2,
            "opt_words": 1,
            "saved_words": 1,
            "sequence": "SUBI R0, 0x1FF"
          },
          {
            "name": "all_ones",
            "value": "0xFFFF",
            "naive_words": 2,
            "opt_words": 1,
            "saved_words": 1,
            "sequence": "SUBI R0, 0x001"
          }
        ]
      },
      "pass3_portfolio_scan": {
        "firmwares_scanned": 112,
        "total_sram_words": 3019,
        "fusible_pin_nop_pairs": 0,
        "hits": []
      },
      "total_lean_theorems": 21
    },
    "postpnr_equiv_unproven": null,
    "external_wire_tcpdump": true,
    "interop": {
      "passed": 6,
      "total": 6,
      "wall_s": 0.008
    },
    "fpga_synth": {
      "target": "Lattice ECP5 (Yosys synth_ecp5 -abc9)",
      "lut4": 14203,
      "ff": 2966,
      "dp16kd": 5,
      "ccu2c": 401,
      "dpr16x4": 20,
      "time_s": 14.53,
      "problems": 0,
      "bench_tested": false
    },
    "synth_64": {
      "seeds_tested": 64,
      "single_burst_fifo16": true,
      "no_3t_probe_cheat": true,
      "clean_ok": 32,
      "clean_total": 32,
      "jitter_1c_ok": 32,
      "jitter_1c_total": 32,
      "bench_wall_s": 0.383,
      "families": {
        "nrz_uart": {
          "ok": 16,
          "total": 16
        },
        "pwm": {
          "ok": 16,
          "total": 16
        },
        "manchester": {
          "ok": 16,
          "total": 16
        },
        "clocked_2wire": {
          "ok": 16,
          "total": 16
        }
      },
      "period_within_1c": 64,
      "valid_reply_ok": 64,
      "glitch_reject_ok": 64,
      "zero_jitter_hotswap_ok": 64,
      "total_background_edges_monitored": 294832,
      "seed0_dual_kernel_lean": {
        "verified": true,
        "lean_compile_ms": 179.73,
        "leanexport_ms": 6126.94,
        "pluplu_clang_ms": 220.91,
        "aitp_ms": 416.46,
        "total_ms": 6944.03
      }
    },
    "mutation": {
      "wall_s": 38.3,
      "total_mutants": 103,
      "total_killed": 103,
      "kill_rate_pct": 100.0,
      "classes": {
        "A_formal_sby": {
          "killed": 15,
          "total": 15,
          "kill_rate_pct": 100.0
        },
        "B_verilator_rtl": {
          "killed": 30,
          "total": 30,
          "kill_rate_pct": 100.0
        },
        "C_timing_cert": {
          "killed": 18,
          "total": 18,
          "kill_rate_pct": 100.0
        },
        "D_full_lane_rtl": {
          "killed": 40,
          "total": 40,
          "kill_rate_pct": 100.0
        }
      },
      "lean4_bad_cert_mutant": {
        "killed": true,
        "ms": 154.9
      }
    },
    "atlas_proof": {
      "line_unit_atlas": {
        "lut_states": 524288,
        "rlc_states": 131072,
        "mismatches": 0,
        "ms": 18.06
      },
      "crc32_atlas": {
        "canonical_stds": 16,
        "random_polys": 1024,
        "widths_covered": 32,
        "reflect_modes": 2,
        "total_bit_steps": 33792,
        "mismatches": 0,
        "ms": 2.11
      },
      "total_checks": 689152,
      "total_mismatches": 0,
      "all_passed": true
    },
    "fault_stress": {
      "total_cases": 2500,
      "total_passed": 2500,
      "pass_rate_pct": 100.0,
      "wall_s": 0.832,
      "categories": {
        "od_contention_stuck_low": {
          "passed": 400,
          "total": 400
        },
        "runt_glitch_trap_hiz": {
          "passed": 400,
          "total": 400
        },
        "uart_autobaud_drift": {
          "passed": 400,
          "total": 400
        },
        "ps2_bad_parity_trap": {
          "passed": 400,
          "total": 400
        },
        "understudy_midmsg_failover": {
          "passed": 400,
          "total": 400
        },
        "firewall_drop_vs_forward": {
          "passed": 250,
          "total": 250
        },
        "hotswap_0c_jitter_stress": {
          "passed": 250,
          "total": 250,
          "bg_edges": 274075
        }
      }
    },
    "pin_timing_3corner": {
      "slow": {
        "pvt": "1.08 V, 125 \u00b0C (SS)",
        "fmax_mhz": 58.4737,
        "power_mw_total": 15.887,
        "setup_clk_skew_ps": 630.92,
        "hold_clk_skew_ps": -497.15,
        "bus_skew_0p039pf": {
          "uo_out": {
            "count": 8,
            "rise_min_ps": 2055.98,
            "rise_max_ps": 2545.82,
            "rise_skew_ps": 489.84,
            "fall_min_ps": 2028.65,
            "fall_max_ps": 2497.64,
            "fall_skew_ps": 468.99
          },
          "uio_out": {
            "count": 8,
            "rise_min_ps": 2084.68,
            "rise_max_ps": 2175.38,
            "rise_skew_ps": 90.7,
            "fall_min_ps": 2058.2,
            "fall_max_ps": 2134.42,
            "fall_skew_ps": 76.22
          },
          "uio_oe": {
            "count": 8,
            "rise_min_ps": 2082.05,
            "rise_max_ps": 2700.15,
            "rise_skew_ps": 618.1,
            "fall_min_ps": 2055.51,
            "fall_max_ps": 2636.45,
            "fall_skew_ps": 580.94
          },
          "all_24_outputs": {
            "count": 24,
            "rise_min_ps": 2055.98,
            "rise_max_ps": 2700.15,
            "rise_skew_ps": 644.17,
            "fall_min_ps": 2028.65,
            "fall_max_ps": 2636.45,
            "fall_skew_ps": 607.8
          }
        },
        "bus_skew_0p108pf": {
          "uo_out": {
            "count": 8,
            "rise_min_ps": 2355.12,
            "rise_max_ps": 2846.72,
            "rise_skew_ps": 491.6,
            "fall_min_ps": 2283.13,
            "fall_max_ps": 2754.59,
            "fall_skew_ps": 471.46
          },
          "uio_out": {
            "count": 8,
            "rise_min_ps": 2383.83,
            "rise_max_ps": 2474.52,
            "rise_skew_ps": 90.69,
            "fall_min_ps": 2312.68,
            "fall_max_ps": 2388.9,
            "fall_skew_ps": 76.22
          },
          "uio_oe": {
            "count": 8,
            "rise_min_ps": 2381.18,
            "rise_max_ps": 3000.75,
            "rise_skew_ps": 619.57,
            "fall_min_ps": 2310.0,
            "fall_max_ps": 2893.44,
            "fall_skew_ps": 583.44
          },
          "all_24_outputs": {
            "count": 24,
            "rise_min_ps": 2355.12,
            "rise_max_ps": 3000.75,
            "rise_skew_ps": 645.63,
            "fall_min_ps": 2283.13,
            "fall_max_ps": 2893.44,
            "fall_skew_ps": 610.31
          }
        }
      },
      "typ": {
        "pvt": "1.20 V, 25 \u00b0C (TT)",
        "fmax_mhz": 94.3969,
        "power_mw_total": 20.007,
        "setup_clk_skew_ps": 456.61,
        "hold_clk_skew_ps": -372.35,
        "bus_skew_0p039pf": {
          "uo_out": {
            "count": 8,
            "rise_min_ps": 1348.6,
            "rise_max_ps": 1733.25,
            "rise_skew_ps": 384.65,
            "fall_min_ps": 1323.9,
            "fall_max_ps": 1691.38,
            "fall_skew_ps": 367.48
          },
          "uio_out": {
            "count": 8,
            "rise_min_ps": 1364.39,
            "rise_max_ps": 1467.48,
            "rise_skew_ps": 103.09,
            "fall_min_ps": 1340.42,
            "fall_max_ps": 1430.45,
            "fall_skew_ps": 90.03
          },
          "uio_oe": {
            "count": 8,
            "rise_min_ps": 1363.55,
            "rise_max_ps": 1845.35,
            "rise_skew_ps": 481.8,
            "fall_min_ps": 1339.57,
            "fall_max_ps": 1793.03,
            "fall_skew_ps": 453.46
          },
          "all_24_outputs": {
            "count": 24,
            "rise_min_ps": 1348.6,
            "rise_max_ps": 1845.35,
            "rise_skew_ps": 496.75,
            "fall_min_ps": 1323.9,
            "fall_max_ps": 1793.03,
            "fall_skew_ps": 469.13
          }
        },
        "bus_skew_0p108pf": {
          "uo_out": {
            "count": 8,
            "rise_min_ps": 1539.84,
            "rise_max_ps": 1925.96,
            "rise_skew_ps": 386.12,
            "fall_min_ps": 1476.36,
            "fall_max_ps": 1846.22,
            "fall_skew_ps": 369.86
          },
          "uio_out": {
            "count": 8,
            "rise_min_ps": 1555.63,
            "rise_max_ps": 1658.72,
            "rise_skew_ps": 103.09,
            "fall_min_ps": 1492.89,
            "fall_max_ps": 1582.92,
            "fall_skew_ps": 90.03
          },
          "uio_oe": {
            "count": 8,
            "rise_min_ps": 1554.8,
            "rise_max_ps": 2037.71,
            "rise_skew_ps": 482.91,
            "fall_min_ps": 1492.04,
            "fall_max_ps": 1947.83,
            "fall_skew_ps": 455.79
          },
          "all_24_outputs": {
            "count": 24,
            "rise_min_ps": 1539.84,
            "rise_max_ps": 2037.71,
            "rise_skew_ps": 497.87,
            "fall_min_ps": 1476.36,
            "fall_max_ps": 1947.83,
            "fall_skew_ps": 471.47
          }
        }
      },
      "fast": {
        "pvt": "1.32 V, -40 \u00b0C (FF)",
        "fmax_mhz": 146.6651,
        "power_mw_total": 24.884,
        "setup_clk_skew_ps": 417.81,
        "hold_clk_skew_ps": -299.05,
        "bus_skew_0p039pf": {
          "uo_out": {
            "count": 8,
            "rise_min_ps": 935.2,
            "rise_max_ps": 1254.63,
            "rise_skew_ps": 319.43,
            "fall_min_ps": 923.73,
            "fall_max_ps": 1234.39,
            "fall_skew_ps": 310.66
          },
          "uio_out": {
            "count": 8,
            "rise_min_ps": 942.98,
            "rise_max_ps": 1048.27,
            "rise_skew_ps": 105.29,
            "fall_min_ps": 932.01,
            "fall_max_ps": 1031.88,
            "fall_skew_ps": 99.87
          },
          "uio_oe": {
            "count": 8,
            "rise_min_ps": 943.36,
            "rise_max_ps": 1343.25,
            "rise_skew_ps": 399.89,
            "fall_min_ps": 932.33,
            "fall_max_ps": 1316.95,
            "fall_skew_ps": 384.62
          },
          "all_24_outputs": {
            "count": 24,
            "rise_min_ps": 935.2,
            "rise_max_ps": 1343.25,
            "rise_skew_ps": 408.05,
            "fall_min_ps": 923.73,
            "fall_max_ps": 1316.95,
            "fall_skew_ps": 393.22
          }
        },
        "bus_skew_0p108pf": {
          "uo_out": {
            "count": 8,
            "rise_min_ps": 1056.69,
            "rise_max_ps": 1377.69,
            "rise_skew_ps": 321.0,
            "fall_min_ps": 1025.81,
            "fall_max_ps": 1338.55,
            "fall_skew_ps": 312.74
          },
          "uio_out": {
            "count": 8,
            "rise_min_ps": 1064.47,
            "rise_max_ps": 1169.77,
            "rise_skew_ps": 105.3,
            "fall_min_ps": 1034.09,
            "fall_max_ps": 1133.96,
            "fall_skew_ps": 99.87
          },
          "uio_oe": {
            "count": 8,
            "rise_min_ps": 1064.85,
            "rise_max_ps": 1466.3,
            "rise_skew_ps": 401.45,
            "fall_min_ps": 1034.41,
            "fall_max_ps": 1421.14,
            "fall_skew_ps": 386.73
          },
          "all_24_outputs": {
            "count": 24,
            "rise_min_ps": 1056.69,
            "rise_max_ps": 1466.3,
            "rise_skew_ps": 409.61,
            "fall_min_ps": 1025.81,
            "fall_max_ps": 1421.14,
            "fall_skew_ps": 395.33
          }
        }
      }
    },
    "cloud_ci": null,
    "drand_challenge": {
      "round": 6776025,
      "timestamp_utc": "2026-12-31T10:09:30+00:00",
      "randomness": "12c8cace6491e5b1c985b52a1cad0955fa0f6cb73abe08fd0d816fddc8e7bbdd",
      "drawn_protocols": [
        {
          "firmware": "lin_responder",
          "compliance_suite": 20,
          "passed": true
        },
        {
          "firmware": "j1850_vpw_tx",
          "compliance_suite": 20,
          "passed": true
        },
        {
          "firmware": "dmx512_tx",
          "compliance_suite": 20,
          "passed": true
        },
        {
          "firmware": "spi_flash_read",
          "compliance_suite": 22,
          "passed": true
        },
        {
          "firmware": "mil1553_bc",
          "compliance_suite": 20,
          "passed": true
        }
      ],
      "novel_synth_results": {
        "seeds_tested": 16,
        "single_burst_fifo16": true,
        "no_3t_probe_cheat": true,
        "clean_ok": 8,
        "clean_total": 8,
        "jitter_1c_ok": 8,
        "jitter_1c_total": 8,
        "bench_wall_s": 0.111,
        "families": {
          "nrz_uart": {
            "ok": 4,
            "total": 4
          },
          "pwm": {
            "ok": 4,
            "total": 4
          },
          "manchester": {
            "ok": 4,
            "total": 4
          },
          "clocked_2wire": {
            "ok": 4,
            "total": 4
          }
        },
        "period_within_1c": 16,
        "valid_reply_ok": 16,
        "glitch_reject_ok": 16,
        "zero_jitter_hotswap_ok": 16,
        "total_background_edges_monitored": 73489,
        "seed0_dual_kernel_lean": {
          "verified": true,
          "lean_compile_ms": 988.03,
          "leanexport_ms": 6504.8,
          "pluplu_clang_ms": 207.59,
          "aitp_ms": 427.5,
          "total_ms": 8127.92
        }
      },
      "synth_results": {
        "seeds_tested": 16,
        "single_burst_fifo16": true,
        "no_3t_probe_cheat": true,
        "clean_ok": 8,
        "clean_total": 8,
        "jitter_1c_ok": 8,
        "jitter_1c_total": 8,
        "bench_wall_s": 0.111,
        "families": {
          "nrz_uart": {
            "ok": 4,
            "total": 4
          },
          "pwm": {
            "ok": 4,
            "total": 4
          },
          "manchester": {
            "ok": 4,
            "total": 4
          },
          "clocked_2wire": {
            "ok": 4,
            "total": 4
          }
        },
        "period_within_1c": 16,
        "valid_reply_ok": 16,
        "glitch_reject_ok": 16,
        "zero_jitter_hotswap_ok": 16,
        "total_background_edges_monitored": 73489,
        "seed0_dual_kernel_lean": {
          "verified": true,
          "lean_compile_ms": 988.03,
          "leanexport_ms": 6504.8,
          "pluplu_clang_ms": 207.59,
          "aitp_ms": 427.5,
          "total_ms": 8127.92
        }
      },
      "all_passed": true
    }
  },
  "firmwares": [
    {
      "id": "ads1115_i2c",
      "flagship": false,
      "category": "Display / Sensor / Mem / Auth",
      "description": "ADS1115 I2C 16-Bit ADC Config Write \u2014 Strictly Open-Drain (SDA/SCL)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 29,
      "timings": [
        {
          "name": "ads1115_scl",
          "spec": "exact=24"
        }
      ],
      "asm": "; ADS1115 I2C 16-Bit ADC Config Write \u2014 Strictly Open-Drain (SDA/SCL)\n; Pin 0: SDA (OD), Pin 1: SCL (OD). TX FIFO: [addr, ptr, msb, lsb].\n.lane 1\n.clock_hz 60000000\n\n    cfg_od 0x03\n    pin_set 0x03 [11]\n    ; START\n    pin_set 0x02 [11]\n    pin_set 0x00 [11]\nad_n:\n    btx_ne ad_g\n    ; STOP\n    pin_set 0x00 [11]\n    pin_set 0x02 [11]\n    pin_set 0x03 [11]\n    halt\nad_g:\n    pull\n    movl r1, 8\nad_b:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz ad_hi\n    .timing_begin ads1115_scl exact=24\n    pin_set 0x00 [5]\n    pin_set 0x02 [11]\n    pin_set 0x00 [5]\n    .timing_end ads1115_scl\n    jmp ad_a\nad_hi:\n    pin_set 0x01 [5]\n    pin_set 0x03 [11]\n    pin_set 0x01 [5]\nad_a:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, ad_b\n    ; ACK clock\n    pin_set 0x01 [5]\n    pin_set 0x03 [11]\n    pin_set 0x01 [5]\n    jmp ad_n\n"
    },
    {
      "id": "ami_t1_4state_tx",
      "flagship": true,
      "category": "Mealy4 / Meta-Lane",
      "description": "Chronos-6 Showcase: T1 Bipolar AMI 4-State Mealy Encoder",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 19,
      "timings": [
        {
          "name": "ami_4state_step",
          "spec": "exact=4"
        },
        {
          "name": "ami_4state_hi",
          "spec": "exact=4"
        },
        {
          "name": "ami_4state_lo",
          "spec": "exact=4"
        }
      ],
      "asm": "; Chronos-6 Showcase: T1 Bipolar AMI 4-State Mealy Encoder\n; Uses unlocked 4-state Mealy LUT16 = 0x3CAA:\n;   out_bit = in_bit (mark=1 on pin_out[0]), next_state_hi = state_hi ^ prev_state.\n; Consecutive marks alternate polarity (pin_out[1] = 0 -> 1 -> 0 -> 1) while\n; spaces emit 0 and hold next-mark polarity untouched!\n\n.lane 0\n.clock_hz 60000000\n\n    movl r0, 0xAA\n    movh r0, 0x3C\n    cfg_lut r0              ; Unlock 4-state Mealy Bipolar AMI (16'h3CAA)\n    pin_oe 0x03\n    pin_set 0x00\n    rlc_clr                 ; Reset polarity state_hi = 0\n    pull\n    movl r1, 8\n    loop_set r1, bit_end\n\n.timing_begin ami_4state_step exact=4\n    shift_out_lut 1, 0      ; pin0 = mark (in_bit), updates state_hi = state_hi ^ prev_state\n    ld_rlc r2               ; r2[4] = updated polarity state_hi\n    andi r2, 0x10\n    bz pol_zero\n.timing_end ami_4state_step\n.timing_begin ami_4state_hi exact=4\n    pin_set_bit 1, 1 [2]\n    jmp bit_end\n.timing_end ami_4state_hi\npol_zero:\n.timing_begin ami_4state_lo exact=4\n    pin_set_bit 1, 0 [2]\n    nop\n.timing_end ami_4state_lo\nbit_end:\n    nop\n\n    halt\n"
    },
    {
      "id": "apa102_tx",
      "flagship": false,
      "category": "Audio / Display / LED",
      "description": "APA102 / DotStar 2-Wire RGB LED TX \u2014 32b Start Frame + LED Frames + 32b End Frame",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 21,
      "timings": [
        {
          "name": "apa102_bit",
          "spec": "exact=4"
        }
      ],
      "asm": "; APA102 / DotStar 2-Wire RGB LED TX \u2014 32b Start Frame + LED Frames + 32b End Frame\n; Pin 0: MOSI/DATA, Pin 1 (side-set): SCLK (4 cyc/bit exact @ 60 MHz = 15 Mbps!)\n; TX FIFO: [brightness] [blue] [green] [red]\n.lane 2\n.clock_hz 60000000\n\n    pin_set 0x00 [3]\n    ; 32-bit Start Frame (0x00000000)\n    movl r3, 4\napa_st:\n    osr_imm 0x00\n    call apa_tx_byte\n    djnz r3, apa_st\n\n    ; Stream all LED bytes from TX FIFO\napa_data:\n    btx_ne apa_have\n    jmp apa_end\napa_have:\n    pull\n    call apa_tx_byte\n    jmp apa_data\n\n    ; 32-bit End Frame (0xFFFFFFFF)\napa_end:\n    movl r3, 4\napa_el:\n    osr_imm 0xFF\n    call apa_tx_byte\n    djnz r3, apa_el\n    pin_set 0x00\n    halt\n\napa_tx_byte:\n    movl r1, 8\n    loop_set r1, apa_bit_end\n    .timing_begin apa102_bit exact=4\n    shift_out 1, 1 side 0x0 [1] ; 2 cyc: data setup, CLK=0\napa_bit_end:\n    nop            side 0x1 [1] ; 2 cyc: CLK=1 -> 4 cyc/bit exact (15 Mbps)!\n    .timing_end apa102_bit\n    ret\n"
    },
    {
      "id": "arinc429_tx",
      "flagship": false,
      "category": "Automotive / Avionics / Space",
      "description": "ARINC 429 Avionics Bipolar Return-to-Zero (BRZ) TX \u2014 32-bit Word",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 20,
      "timings": [
        {
          "name": "arinc429_rz",
          "spec": "exact=12"
        }
      ],
      "asm": "; ARINC 429 Avionics Bipolar Return-to-Zero (BRZ) TX \u2014 32-bit Word\n; Pin 0: +A rail, Pin 1: -B rail. TX FIFO: 4 bytes (label + data + SDI/SSM).\n.lane 0\n.clock_hz 60000000\n\n    pin_set 0x00 [7]\na4_n:\n    btx_ne a4_g\n    pin_set 0x00 [15]          ; inter-word NULL gap\n    halt\na4_g:\n    pull\n    movl r1, 8\na4_b:\n    shift_peek r0, 0\n    andi r0, 1\n    bnz a4_hi\n    .timing_begin arinc429_rz exact=12\n    pin_set 0x02 [5]           ; NULL-return low rail\n    pin_set 0x00 [5]\n    .timing_end arinc429_rz\n    jmp a4_a\na4_hi:\n    pin_set 0x01 [5]           ; NULL-return high rail\n    pin_set 0x00 [5]\na4_a:\n    mov r0, osr\n    movl r2, 1\n    shr r0, r2\n    mov osr, r0\n    djnz r1, a4_b\n    jmp a4_n\n"
    },
    {
      "id": "biss_c_master",
      "flagship": false,
      "category": "Industrial / Fieldbus / Telecom",
      "description": "BiSS-C Absolute Encoder Master \u2014 MA Clock + SLO Data RX Capture",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 13,
      "timings": [
        {
          "name": "biss_c_bit",
          "spec": "exact=8"
        }
      ],
      "asm": "; BiSS-C Absolute Encoder Master \u2014 MA Clock + SLO Data RX Capture\n; Pin 1 (side): MA clock, Pin 2: SLO input. Captures 16-bit encoder word into RX FIFO.\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0 side 0x1 [7]     ; idle MA high\n    ; ACK low -> start pulse\n    nop side 0x0 [3]\n    nop side 0x1 [3]\n    movl r3, 2                 ; read 2 bytes (16 bits)\nbc_byte:\n    clr_isr\n    movl r1, 8\n    loop_set r1, bc_end\n    .timing_begin biss_c_bit exact=8\n    nop            side 0x0 [3]\nbc_end:\n    shift_in 1, 1, 2 side 0x1 [3]\n    .timing_end biss_c_bit\n    push\n    djnz r3, bc_byte\n    nop side 0x1 [3]\n    halt\n"
    },
    {
      "id": "bridge_spi_rx",
      "flagship": true,
      "category": "Safety / Bridge / Meta",
      "description": "On-Chip Zero-Host Bridge (Lane 1): SPI Slave Mode 0 -> Crossbar -> Lane 0",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 12,
      "timings": [],
      "asm": "; On-Chip Zero-Host Bridge (Lane 1): SPI Slave Mode 0 -> Crossbar -> Lane 0\n; Pin 0: MOSI (in) | Pin 1: SCLK (in)\n; Forwards every received byte directly to Lane 0 via zero-latency xbar_send + evt_trig!\n.lane 1\n.clock_hz 60000000\n\n    movl r3, 8                 ; forward 8 bytes (\"CHRONOS!\")\nbr_byte:\n    clr_isr\n    movl r1, 8\n    loop_set r1, br_bit_end\n    wait_edge 1, 0             ; SCLK rising\nbr_bit_end:\n    shift_in 1, 1, 0           ; sample MOSI MSB-first\n    mov r2, isr\n    xbar_send 0, r2            ; zero-latency crossbar send to Lane 0!\n    evt_trig 0x01              ; wake Lane 0!\n    wait_edge 1, 1             ; wait SCLK falling before next byte\n    djnz r3, br_byte\n    halt\n"
    },
    {
      "id": "bridge_uart_tx",
      "flagship": true,
      "category": "Safety / Bridge / Meta",
      "description": "On-Chip Zero-Host Bridge (Lane 0): Crossbar <- Lane 1 -> 1 Mbaud UART TX 8N1",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 16,
      "timings": [],
      "asm": "; On-Chip Zero-Host Bridge (Lane 0): Crossbar <- Lane 1 -> 1 Mbaud UART TX 8N1\n; Pin 0: UART TX (idle high, 60 cycles/bit exact @ 60 MHz)\n.lane 0\n.clock_hz 60000000\n\n    pin_set 1                  ; UART idle high\n    movl r3, 8                 ; transmit 8 bridged bytes (\"CHRONOS!\")\nbu_byte:\n    wait_evt 0x01              ; wait for Lane 1 byte arrival\n    xbar_recv r0               ; zero-latency receive from crossbar\n    evt_clr 0x01\n    mov osr, r0\n    pin_set 0 [29]             ; start bit part 1 (30 cyc)\n    nop       [29]             ; start bit part 2 (30 cyc -> 60 cyc exact)\n    movl r1, 8\n    loop_set r1, bu_bit_end\n    shift_out 1, 0 [28]        ; 29 cyc\nbu_bit_end:\n    nop            [30]        ; 31 cyc -> 60 cyc/bit exact!\n    pin_set 1      [29]        ; stop bit part 1\n    nop            [29]        ; stop bit part 2 -> 60 cyc exact\n    djnz r3, bu_byte\n    halt\n"
    },
    {
      "id": "bus_arbiter_2l",
      "flagship": false,
      "category": "Timing / LFSR / Meta",
      "description": "2-Lane Hardware Bus Arbiter Meta-Protocol \u2014 Grants Access via Event + Mailbox",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 7,
      "timings": [
        {
          "name": "bus_arb_latency",
          "spec": "exact=4"
        }
      ],
      "asm": "; 2-Lane Hardware Bus Arbiter Meta-Protocol \u2014 Grants Access via Event + Mailbox\n; Lane 0 polls requester event 0x01; grants token 0xAA over xbar -> Lane 1, else 0x00.\n.lane 0\n.clock_hz 60000000\n\n    wait_evt 0x01\n    .timing_begin bus_arb_latency exact=4\n    movl r0, 0xAA\n    xbar_send 1, r0\n    evt_clr 0x01\n    evt_trig 0x02\n    .timing_end bus_arb_latency\n    push_rs r0\n    halt\n"
    },
    {
      "id": "can_fd_tx",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "CAN-FD Dual-Rate Frame TX \u2014 Slow Arbitration (40c) + Fast BRS Data Phase (10c)",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 19,
      "timings": [
        {
          "name": "can_fd_arb_bit",
          "spec": "exact=40"
        },
        {
          "name": "can_fd_data_bit",
          "spec": "exact=10"
        }
      ],
      "asm": "; CAN-FD Dual-Rate Frame TX \u2014 Slow Arbitration (40c) + Fast BRS Data Phase (10c)\n; Pin 0: TXD (idle recessive 1). Demonstrates dynamic mid-frame baud switching!\n.lane 3\n.clock_hz 60000000\n\n    pin_set 1 [7]\n    movl r0, 0x99\n    movh r0, 0x45\n    crc_poly_lo r0\n    crc_cfg 15, 0\n    ; Arbitration byte at slow rate (40c/bit)\n    pull\n    movl r1, 8\n    loop_set r1, cfd_ae\n    .timing_begin can_fd_arb_bit exact=40\n    shift_out_raw_crc 1 [19]\ncfd_ae:\n    nop [19]\n    .timing_end can_fd_arb_bit\n    ; BRS switch -> fast data phase (10c/bit = 4x speedup!)\ncfd_dl:\n    btx_ne cfd_dg\n    pin_set 1 [15]\n    halt\ncfd_dg:\n    pull\n    movl r1, 8\n    loop_set r1, cfd_de\n    .timing_begin can_fd_data_bit exact=10\n    shift_out_raw_crc 1 [4]\ncfd_de:\n    nop [4]\n    .timing_end can_fd_data_bit\n    jmp cfd_dl\n"
    },
    {
      "id": "can_node",
      "flagship": true,
      "category": "Automotive / Industrial",
      "description": "CAN 2.0B Standard 11-bit Frame TX \u2014 1 Mbps @ 60 MHz (60 cycles/bit exact!)",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 149,
      "timings": [
        {
          "name": "can_bit",
          "spec": "exact=60"
        }
      ],
      "asm": "; CAN 2.0B Standard 11-bit Frame TX \u2014 1 Mbps @ 60 MHz (60 cycles/bit exact!)\n; Pin 0: CAN bus (strictly open-drain: 0 = dominant low, 1 = recessive hi-Z)\n; Features: live non-destructive ID arbitration (trap 0xC1), dynamic 5-bit stuffing,\n;           inline hardware CAN CRC-15 (poly=0x4599, seed=0), ACK slot check (trap 0xC2), EOF.\n; Register packing:\n;   r0 = scratch | r1 = bit counter | r2 = prev wire bit (0/1)\n;   r3 = (run_cnt << 4) | 1  (keeps r3[3:0] == 1 for 1-bit right shift!)\n; TX FIFO: [id_hi (bits 10..3)] [id_lo (bits 2..0 in [7:5])] [dlc (0..8)] [data0] ...\n.lane 3\n.clock_hz 60000000\n\n    cfg_od 0x01                ; pin 0 strictly open-drain!\n    pin_set_bit 0, 1           ; recessive idle\n    movl r0, 0x99\n    movh r0, 0x45\n    crc_poly_lo r0\n    movl r0, 0x00\n    crc_seed_lo r0\n    crc_cfg 15, 0\n\n    sync_dl 60\n    ; SOF (dominant 0, starts CRC15!)\n    wait_at\n    pin_set_bit 0, 0\n    add_dl 60\n    crc_step_i 0\n    movl r2, 0                 ; prev bit = 0\n    movl r3, 17                ; run_cnt = 1 (1*16 + 1 = 17), shift_amt = 1\n\n    ; --- 11-bit ID with live arbitration check ---\n    pull                       ; id_hi (bits 10..3)\n    movl r1, 8\nid_hi_loop:\n    call can_tx_bit_arb\n    djnz r1, id_hi_loop\n\n    pull                       ; id_lo[7:5] = bits 2..0\n    movl r1, 3\nid_lo_loop:\n    call can_tx_bit_arb\n    djnz r1, id_lo_loop\n\n    ; --- Control field: RTR=0, IDE=0, r0=0 ---\n    osr_imm 0x00\n    movl r1, 3\nctrl_loop:\n    call can_tx_bit_crc\n    djnz r1, ctrl_loop\n\n    ; --- DLC (4 bits from TX FIFO byte, shifted into osr[7:4]) ---\n    pull_rd r0\n    movl r1, 4\n    shl  r0, r1\n    mov  osr, r0\n    movl r1, 4\ndlc_loop:\n    call can_tx_bit_crc\n    djnz r1, dlc_loop\n\n    ; --- Data bytes (stream until TX FIFO empty) ---\n    btx_ne can_data_loop\n    jmp can_send_crc\ncan_data_loop:\n    pull\n    movl r1, 8\ncan_data_bits:\n    call can_tx_bit_crc\n    djnz r1, can_data_bits\n    btx_ne can_data_loop\n\n    ; --- 15-bit CAN CRC15 (MSB-first, WITH 5-bit stuffing, NO CRC step on CRC!) ---\ncan_send_crc:\n    crc_rd_lo r0\n    add r0, r0                 ; shift 15b CRC left 1 so bit 14 -> bit 15\n    brev16 osr, r0             ; osr[0..14] = CRC[14..0]!\n    movl r1, 15\ncan_crc_loop:\n    call can_tx_crc_lsb\n    djnz r1, can_crc_loop\n\n    ; --- CRC delimiter (recessive 1, NO stuffing!) ---\n    wait_at\n    pin_set_bit 0, 1\n    add_dl 60\n\n    ; --- ACK slot (release bus recessive, sample at ~40 cyc; if 1 -> NO ACK trap 0xC2!) ---\n    wait_at\n    pin_set_bit 0, 1\n    nop [31]\n    nop [7]\n    pin_get r0, 0\n    add_dl 60\n    andi r0, 1\n    bnz can_no_ack\n\n    ; --- ACK delimiter + 7-bit EOF (8 recessive bits: 7 deadline-locked + final 60c cert) ---\n    movl r1, 7\ncan_eof_loop:\n    wait_at\n    pin_set_bit 0, 1 [29]      ; 30 cyc\n    nop              [25]      ; 26 cyc + wait_at + add_dl + djnz = 60 cyc!\n    add_dl 60\n    djnz r1, can_eof_loop\n    wait_at\n    .timing_begin can_bit exact=60\n    pin_set_bit 0, 1 [29]      ; 30 cyc\n    nop              [29]      ; 30 cyc -> 60 cyc exact @ 60 MHz = 1 Mbps!\n    .timing_end can_bit\n    halt\n\ncan_no_ack:\n    trap 0xC2\n\ncan_arb_lost:\n    pin_set_bit 0, 1           ; immediately release bus recessive!\n    trap 0xC1\n\n; --- Emit stuff bit if run_cnt == 5 (r3 == 5*16 + 1 == 81) ---\ncan_maybe_stuff:\n    cmpi r3, 81\n    bnz can_no_stuff\n    ; Toggle wire bit, emit stuffed bit (NO CRC step!), reset run_cnt = 1\n    xori r2, 1\n    movl r3, 17                ; run_cnt = 1 (the stuffed bit itself counts toward next run!)\n    wait_at\n    mov  r0, r2\n    andi r0, 1\n    bnz can_st_hi\n    pin_set_bit 0, 0\n    jmp can_st_done\ncan_st_hi:\n    pin_set_bit 0, 1\ncan_st_done:\n    add_dl 60\ncan_no_stuff:\n    ret\n\n; --- Helpers: send 1 bit from OSR[7] (MSB-first) with stuffing + CRC15 + optional arb ---\ncan_tx_bit_arb:\n    call can_maybe_stuff\n    shift_peek r0, 1\n    crc_step r0\n    ; Update run_cnt\n    cmp r0, r2\n    bnz can_arb_diff\n    addi r3, 16\n    jmp can_arb_emit\ncan_arb_diff:\n    mov r2, r0\n    movl r3, 17\ncan_arb_emit:\n    wait_at\n    mov r0, r2\n    andi r0, 1\n    bnz can_arb_hi\n    pin_set_bit 0, 0\n    jmp can_arb_done\ncan_arb_hi:\n    pin_set_bit 0, 1\n    nop [4]                    ; settle pad + 2-cyc matrix round-trip\n    arb_check 0\n    barb can_arb_lost\ncan_arb_done:\n    add_dl 60\n    mov r0, osr\n    add r0, r0                 ; OSR <<= 1 without touching pin 0\n    mov osr, r0\n    ret\n\ncan_tx_bit_crc:\n    call can_maybe_stuff\n    shift_peek r0, 1\n    crc_step r0\n    cmp r0, r2\n    bnz can_c_diff\n    addi r3, 16\n    jmp can_c_emit\ncan_c_diff:\n    mov r2, r0\n    movl r3, 17\ncan_c_emit:\n    wait_at\n    mov r0, r2\n    andi r0, 1\n    bnz can_c_hi\n    pin_set_bit 0, 0\n    jmp can_c_done\ncan_c_hi:\n    pin_set_bit 0, 1\ncan_c_done:\n    add_dl 60\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    ret\n\ncan_tx_crc_lsb:\n    call can_maybe_stuff\n    shift_peek r0, 0\n    cmp r0, r2\n    bnz can_l_diff\n    addi r3, 16\n    jmp can_l_emit\ncan_l_diff:\n    mov r2, r0\n    movl r3, 17\ncan_l_emit:\n    wait_at\n    mov r0, r2\n    andi r0, 1\n    bnz can_l_hi\n    pin_set_bit 0, 0\n    jmp can_l_done\ncan_l_hi:\n    pin_set_bit 0, 1\ncan_l_done:\n    add_dl 60\n    mov r0, osr\n    shr r0, r3                 ; OSR >>= 1 (uses r3[3:0] == 1)\n    mov osr, r0\n    ret\n"
    },
    {
      "id": "can_rx",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "CAN 2.0B Frame RX \u2014 SOF Sync + Bit Sample + Inline CRC-15 (poly=0x4599) + ACK Slot",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 31,
      "timings": [
        {
          "name": "can_rx_ack",
          "spec": "exact=60"
        }
      ],
      "asm": "; CAN 2.0B Frame RX \u2014 SOF Sync + Bit Sample + Inline CRC-15 (poly=0x4599) + ACK Slot\n; Pin 2: CAN RX, Pin 0: CAN open-drain ACK drive (60 cyc/bit exact @ 60 MHz = 1 Mbps)\n.lane 3\n.clock_hz 60000000\n\n    cfg_od 0x01\n    pin_set_bit 0, 1\n    movl r0, 0x99\n    movh r0, 0x45\n    crc_poly_lo r0\n    movl r0, 0x00\n    crc_seed_lo r0\n    crc_cfg 15, 0\n\n    pull_rd r3                 ; bytes to sample (0 -> 2)\n    bnz crx_go\n    movl r3, 2\ncrx_go:\n    wait_edge 2, 1             ; SOF falling edge\n    sync_dl 0\n    add_dl 30                  ; mid SOF\n    crc_step_i 0               ; SOF contributes 0 to CRC-15\n    add_dl 60                  ; mid bit 0\ncrx_byte:\n    clr_isr\n    movl r1, 8\n    loop_set r1, crx_bit\n    wait_at\n    shift_in_crc 1, 2          ; MSB-first + inline CRC-15!\ncrx_bit:\n    add_dl 60\n    push\n    djnz r3, crx_byte\n\n    ; Drive dominant ACK pulse (60 cyc exact)\n    wait_at\n    .timing_begin can_rx_ack exact=60\n    pin_set_bit 0, 0 [29]\n    nop              [29]\n    .timing_end can_rx_ack\n    pin_set_bit 0, 1\n    crc_rd_lo r0\n    push_rs r0\n    halt\n"
    },
    {
      "id": "cc_link_tx",
      "flagship": false,
      "category": "Industrial / Fieldbus / Telecom",
      "description": "CC-Link Industrial Fieldbus TX \u2014 HDLC-style Flag + Inline CRC-16/CCITT",
      "lane": 4,
      "clock_hz": 60000000,
      "instr_count": 27,
      "timings": [
        {
          "name": "cc_link_bit",
          "spec": "exact=12"
        }
      ],
      "asm": "; CC-Link Industrial Fieldbus TX \u2014 HDLC-style Flag + Inline CRC-16/CCITT\n; Pin 0: TX (idle high). Emits 0x7E preamble + TX FIFO payload + 16-bit CRC.\n.lane 4\n.clock_hz 60000000\n\n    pin_set 1 [7]\n    movl r0, 0x21\n    movh r0, 0x10\n    crc_poly_lo r0\n    movl r0, 0xFF\n    movh r0, 0xFF\n    crc_seed_lo r0\n    crc_cfg 16, 0\n    osr_imm 0x7E\n    call cc_tx\ncc_lp:\n    btx_ne cc_go\n    crc_rd_lo r3\n    mov osr, r3\n    call cc_tx\n    pin_set 1\n    halt\ncc_go:\n    pull\n    movl r1, 8\n    loop_set r1, cc_e\n    .timing_begin cc_link_bit exact=12\n    shift_out_raw_crc 0 [5]\ncc_e:\n    nop [5]\n    .timing_end cc_link_bit\n    jmp cc_lp\ncc_tx:\n    movl r1, 8\n    loop_set r1, ct_e\n    shift_out 1, 0 [5]\nct_e:\n    nop [5]\n    ret\n"
    },
    {
      "id": "crsf_tx",
      "flagship": false,
      "category": "Consumer / Home / RC / IR",
      "description": "TBS Crossfire (CRSF) RC Link TX \u2014 8N1 + Inline CRC-8/DVB-S2 (poly=0xD5)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 27,
      "timings": [
        {
          "name": "crsf_bit",
          "spec": "exact=16"
        }
      ],
      "asm": "; TBS Crossfire (CRSF) RC Link TX \u2014 8N1 + Inline CRC-8/DVB-S2 (poly=0xD5)\n; Pin 0: TX (idle high). Streams bytes and appends exact CRC-8/DVB-S2.\n.lane 1\n.clock_hz 60000000\n\n    pin_set 1 [7]\n    movl r0, 0xD5\n    crc_poly_lo r0\n    movl r0, 0x00\n    crc_seed_lo r0\n    crc_cfg 8, 0\ncr_n:\n    btx_ne cr_g\n    crc_rd_lo r0\n    mov osr, r0\n    call cr_raw\n    pin_set 1\n    halt\ncr_g:\n    pull\n    .timing_begin crsf_bit exact=16\n    pin_set 0 [15]\n    .timing_end crsf_bit\n    movl r1, 8\n    loop_set r1, cr_e\n    shift_out_raw_crc 0 [7]\ncr_e:\n    nop [7]\n    pin_set 1 [15]\n    jmp cr_n\ncr_raw:\n    pin_set 0 [15]\n    movl r1, 8\n    loop_set r1, crr_e\n    shift_out 1, 0 [7]\ncrr_e:\n    nop [7]\n    pin_set 1 [15]\n    ret\n"
    },
    {
      "id": "dali_tx",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "IEC 62386 DALI Forward Frame TX \u2014 Manchester Bi-Phase (Start + Addr + Data + Stop)",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 23,
      "timings": [
        {
          "name": "dali_half",
          "spec": "exact=25"
        }
      ],
      "asm": "; IEC 62386 DALI Forward Frame TX \u2014 Manchester Bi-Phase (Start + Addr + Data + Stop)\n; Pin 0: DALI TX (idle high). Half-bit = 25 cyc @ 60 MHz (50 cyc/bit exact).\n; TX FIFO: [addr] [cmd]\n.lane 3\n.clock_hz 60000000\n\n    pin_set 1 [15]\n    ; Start bit = logical 1 (LOW 25c -> HIGH 25c)\n    .timing_begin dali_half exact=25\n    pin_set 0 [24]             ; 25 cyc exact\n    .timing_end dali_half\n    pin_set 1 [24]\n\n    movl r3, 2\ndali_byte:\n    pull\n    movl r1, 8\ndali_bl:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz dali_one\n    ; Logical 0: HIGH then LOW\n    pin_set 1 [24]\n    pin_set 0 [24]\n    jmp dali_adv\ndali_one:\n    ; Logical 1: LOW then HIGH\n    pin_set 0 [24]\n    pin_set 1 [24]\ndali_adv:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, dali_bl\n    djnz r3, dali_byte\n\n    ; Stop condition: 2 full bits idle HIGH\n    pin_set 1 [31]\n    nop       [31]\n    pin_set 1\n    halt\n"
    },
    {
      "id": "dcf77_tx",
      "flagship": false,
      "category": "Timing / LFSR / Meta",
      "description": "DCF77 German Time-Signal AM Carrier TX \u2014 0=100ms drop (16c), 1=200ms drop (32c)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 21,
      "timings": [
        {
          "name": "dcf77_drop0",
          "spec": "exact=16"
        }
      ],
      "asm": "; DCF77 German Time-Signal AM Carrier TX \u2014 0=100ms drop (16c), 1=200ms drop (32c)\n; Pin 0: Carrier envelope (idle high). Scaled @ 60 MHz.\n.lane 0\n.clock_hz 60000000\n\n    pin_set 1 [7]\ndc_n:\n    btx_ne dc_g\n    pin_set 1\n    halt\ndc_g:\n    pull\n    movl r1, 8\ndc_b:\n    shift_peek r0, 0\n    andi r0, 1\n    bnz dc_1\n    .timing_begin dcf77_drop0 exact=16\n    pin_set 0 [15]\n    .timing_end dcf77_drop0\n    pin_set 1 [29]\n    nop       [17]\n    jmp dc_a\ndc_1:\n    pin_set 0 [31]\n    pin_set 1 [31]\ndc_a:\n    mov r0, osr\n    movl r2, 1\n    shr r0, r2\n    mov osr, r0\n    djnz r1, dc_b\n    jmp dc_n\n"
    },
    {
      "id": "deglitch_rx",
      "flagship": true,
      "category": "Mealy4 / Meta-Lane",
      "description": "Chronos-6 Showcase: 4-State 3-Tap Majority Hardware Deglitcher RX",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 10,
      "timings": [
        {
          "name": "deglitch_smp",
          "spec": "exact=2"
        }
      ],
      "asm": "; Chronos-6 Showcase: 4-State 3-Tap Majority Hardware Deglitcher RX\n; Uses unlocked 4-state Mealy LUT16 = 0xAAE8:\n;   out_bit = maj3(state_hi, prev_state, in_bit), next_state_hi = in_bit.\n; Rejects any single-cycle glitch in hardware in 1 clock cycle (zero software overhead)!\n\n.lane 0\n.clock_hz 60000000\n\n    movl r0, 0xE8\n    movh r0, 0xAA\n    cfg_lut r0              ; Unlock 4-state 3-tap majority deglitcher (16'hAAE8)\n    clr_isr\n    rlc_clr                 ; Start from steady (0, 0)\n    movl r1, 8\n    loop_set r1, smp_loop\n\n.timing_begin deglitch_smp exact=2\nsmp_loop:\n    shift_in_lut 1, 2 [1]   ; Sample pin_in[2] through maj3(s1, prev, in) -> ISR\n.timing_end deglitch_smp\n\n    push\n    halt\n"
    },
    {
      "id": "dht22_master",
      "flagship": false,
      "category": "Power / Sensor",
      "description": "DHT22 Single-Wire Open-Drain Sensor Master \u2014 Request + Response Pulse-Width Capture",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 15,
      "timings": [
        {
          "name": "dht22_start",
          "spec": "exact=60"
        }
      ],
      "asm": "; DHT22 Single-Wire Open-Drain Sensor Master \u2014 Request + Response Pulse-Width Capture\n; Pin 0: DATA (strictly open-drain). Measures high-pulse widths via edge_delta -> RX FIFO.\n.lane 3\n.clock_hz 60000000\n\n    cfg_od 0x01\n    pin_set_bit 0, 1 [15]\n    ; Host start pulse (low 60c, release 20c)\n    .timing_begin dht22_start exact=60\n    pin_set_bit 0, 0 [29]\n    nop              [29]\n    .timing_end dht22_start\n    pin_set_bit 0, 1 [19]\n\n    ; Sensor response ack (low -> high -> low)\n    wait_edge 0, 1\n    wait_edge 0, 0\n    wait_edge 0, 1\n\n    ; Capture 8 data bit high-pulse widths (short=0, long=1)\n    movl r3, 8\ndht_loop:\n    wait_edge 0, 0             ; rising edge starts high pulse\n    wait_edge 0, 1             ; falling edge ends high pulse -> edge_delta!\n    mov r0, edge_delta\n    push_rs r0\n    djnz r3, dht_loop\n    halt\n"
    },
    {
      "id": "diff_manchester_tx",
      "flagship": false,
      "category": "High-Speed / Net",
      "description": "IEEE 802.5 Differential Manchester (Token Ring) TX \u2014 Transition-Based Clock Encoding",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 26,
      "timings": [
        {
          "name": "diff_manch_half",
          "spec": "exact=10"
        }
      ],
      "asm": "; IEEE 802.5 Differential Manchester (Token Ring) TX \u2014 Transition-Based Clock Encoding\n; Pin 0: Differential output (10 cyc/half-bit @ 60 MHz, 20 cyc/bit exact!).\n; Rules: Always transitions at bit boundary; logical 0 transitions mid-bit, 1 stays steady.\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0 [7]\n    movl r2, 0\ndm_next:\n    btx_ne dm_have\n    pin_set 0\n    halt\ndm_have:\n    pull\n    movl r1, 8\ndm_bl:\n    xori r2, 1                 ; always transition at bit start\n    call dm_half\n    shift_peek r0, 1           ; MSB-first\n    andi r0, 1\n    bnz dm_no_mid\n    xori r2, 1                 ; 0 = mid-bit transition\ndm_no_mid:\n    call dm_half\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, dm_bl\n    jmp dm_next\n\ndm_half:\n    mov r0, r2\n    andi r0, 1\n    bnz dm_hi\n    .timing_begin diff_manch_half exact=10\n    pin_set 0 [9]\n    .timing_end diff_manch_half\n    ret\ndm_hi:\n    pin_set 1 [9]\n    ret\n"
    },
    {
      "id": "dmx512_tx",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "DMX512 Lighting Frame TX \u2014 Break + Mark-After-Break (MAB) + 250 kbaud 8N2 Slots",
      "lane": 4,
      "clock_hz": 60000000,
      "instr_count": 22,
      "timings": [
        {
          "name": "dmx_bit",
          "spec": "exact=32"
        }
      ],
      "asm": "; DMX512 Lighting Frame TX \u2014 Break + Mark-After-Break (MAB) + 250 kbaud 8N2 Slots\n; Pin 0: TX (idle high). Scaled cleanly: 1 bit = 32 cyc @ 60 MHz (exact 8N2 framing).\n.lane 4\n.clock_hz 60000000\n\n    pin_set 1 [7]\n    ; Break (>= 22 bit times = 22 * 32 = 704 cyc)\n    movl r1, 22\ndmx_brk:\n    .timing_begin dmx_bit exact=32\n    pin_set 0 [30]             ; 31 cyc\n    djnz r1, dmx_brk           ; 1 cyc -> 32 cyc exact!\n    .timing_end dmx_bit\n    ; MAB (2 bit times = 64 cyc)\n    pin_set 1 [31]\n    nop       [31]\n\n    ; Start code 0x00 + TX FIFO channel slots (8N2)\n    movl r0, 0x00\n    call dmx_tx_slot\ndmx_loop:\n    btx_ne dmx_have\n    pin_set 1\n    halt\ndmx_have:\n    pull_rd r0\n    call dmx_tx_slot\n    jmp dmx_loop\n\ndmx_tx_slot:\n    mov osr, r0\n    pin_set 0 [31]             ; start bit (32 cyc)\n    movl r1, 8\ndmx_bl:\n    shift_out 1, 0 [30]\n    djnz r1, dmx_bl\n    pin_set 1 [31]             ; stop bit 1 (32 cyc)\n    nop       [31]             ; stop bit 2 (32 cyc)\n    ret\n"
    },
    {
      "id": "dshot600_tx",
      "flagship": true,
      "category": "Motor / IR / Control",
      "description": "DShot600 Drone ESC Frame TX \u2014 16-bit (11b Throttle + 1b Telem + 4b XOR CRC) @ 600 kbps",
      "lane": 4,
      "clock_hz": 60000000,
      "instr_count": 23,
      "timings": [
        {
          "name": "dshot_t0h",
          "spec": "exact=38"
        },
        {
          "name": "dshot_t0l",
          "spec": "exact=62"
        },
        {
          "name": "dshot_t1h",
          "spec": "exact=75"
        },
        {
          "name": "dshot_t1l",
          "spec": "exact=25"
        }
      ],
      "asm": "; DShot600 Drone ESC Frame TX \u2014 16-bit (11b Throttle + 1b Telem + 4b XOR CRC) @ 600 kbps\n; Pin 0: DShot output. At 60 MHz, 1 bit = 100 cyc exact (1.67 us):\n;   Bit 0: T0H = 38 cyc (633 ns), T0L = 62 cyc (1033 ns)\n;   Bit 1: T1H = 75 cyc (1250 ns), T1L = 25 cyc (417 ns)\n; TX FIFO: [frame_hi] [frame_lo] (pre-packed 16b DShot frame incl. 4b CRC)\n.lane 4\n.clock_hz 60000000\n\n    pin_set 0 [7]\n    movl r3, 2\nds_byte:\n    pull\n    movl r1, 8\nds_bit:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz ds_one\n    ; Bit 0: T0H = 38c, T0L = 62c\n    .timing_begin dshot_t0h exact=38\n    pin_set 1 [29]             ; 30 cyc\n    nop       [7]              ; 8 cyc -> 38 cyc exact\n    .timing_end dshot_t0h\n    .timing_begin dshot_t0l exact=62\n    pin_set 0 [29]             ; 30 cyc\n    nop       [31]             ; 32 cyc -> 62 cyc exact\n    .timing_end dshot_t0l\n    jmp ds_adv\nds_one:\n    ; Bit 1: T1H = 75c, T1L = 25c\n    .timing_begin dshot_t1h exact=75\n    pin_set 1 [29]             ; 30 cyc\n    nop       [29]             ; 30 cyc\n    nop       [14]             ; 15 cyc -> 75 cyc exact\n    .timing_end dshot_t1h\n    .timing_begin dshot_t1l exact=25\n    pin_set 0 [24]             ; 25 cyc exact\n    .timing_end dshot_t1l\nds_adv:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, ds_bit\n    djnz r3, ds_byte\n    pin_set 0\n    halt\n"
    },
    {
      "id": "dsmx_tx",
      "flagship": false,
      "category": "Consumer / Home / RC / IR",
      "description": "Spektrum DSMX Satellite RC Receiver TX \u2014 8N1 (16c/bit exact @ 60 MHz)",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 12,
      "timings": [
        {
          "name": "dsmx_bit",
          "spec": "exact=16"
        }
      ],
      "asm": "; Spektrum DSMX Satellite RC Receiver TX \u2014 8N1 (16c/bit exact @ 60 MHz)\n; Pin 0: TX (idle high). Streams 16-bit channel words from TX FIFO.\n.lane 3\n.clock_hz 60000000\n\n    pin_set 1 [7]\ndx_n:\n    btx_ne dx_g\n    pin_set 1\n    halt\ndx_g:\n    pull\n    .timing_begin dsmx_bit exact=16\n    pin_set 0 [15]\n    .timing_end dsmx_bit\n    movl r1, 8\n    loop_set r1, dx_e\n    shift_out 1, 0 [7]\ndx_e:\n    nop [7]\n    pin_set 1 [15]\n    jmp dx_n\n"
    },
    {
      "id": "e1_hdb3_tx",
      "flagship": false,
      "category": "Industrial / Fieldbus / Telecom",
      "description": "ITU-T E1 HDB3 Bipolar Line-Code TX (Positive/Negative Rail Pair)",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 38,
      "timings": [
        {
          "name": "e1_hdb3_pulse",
          "spec": "exact=8"
        }
      ],
      "asm": "; ITU-T E1 HDB3 Bipolar Line-Code TX (Positive/Negative Rail Pair)\n; Pin 0: +V rail, Pin 1: -V rail. Encodes AMI with B00V/000V zero-suppression.\n.lane 2\n.clock_hz 60000000\n\n    pin_set 0x00 [7]\n    movl r2, 0                 ; last mark polarity (0 -> +, 1 -> -)\n    movl r3, 0                 ; consecutive zeros count\ne1_next:\n    btx_ne e1_go\n    pin_set 0x00\n    halt\ne1_go:\n    pull\n    movl r1, 8\ne1_bl:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz e1_one\n    addi r3, 1\n    mov r0, r3\n    subi r0, 4\n    bz e1_viol\n    pin_set 0x00 [7]\n    jmp e1_adv\ne1_viol:\n    movl r3, 0\n    mov r0, r2\n    andi r0, 1\n    bnz e1_vn\n    pin_set 0x01 [7]           ; repeat + polarity (violation)\n    jmp e1_adv\ne1_vn:\n    pin_set 0x02 [7]\n    jmp e1_adv\ne1_one:\n    movl r3, 0\n    xori r2, 1\n    mov r0, r2\n    andi r0, 1\n    bnz e1_pos\n    .timing_begin e1_hdb3_pulse exact=8\n    pin_set 0x02 [7]\n    .timing_end e1_hdb3_pulse\n    jmp e1_adv\ne1_pos:\n    pin_set 0x01 [7]\ne1_adv:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, e1_bl\n    jmp e1_next\n"
    },
    {
      "id": "eth_10base_t_rx",
      "flagship": true,
      "category": "High-Speed / Net",
      "description": "10BASE-T Ethernet Manchester RX \u2014 10 Mbps @ 60 MHz (6 cyc/bit, \u00b11 cyc jitter tolerant!)",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 50,
      "timings": [],
      "asm": "; 10BASE-T Ethernet Manchester RX \u2014 10 Mbps @ 60 MHz (6 cyc/bit, \u00b11 cyc jitter tolerant!)\n; Pin 2: RX input\n; Locks onto SFD (0xD5) end '11', captures (payload_len + 4 FCS) bytes using edge-locked\n; mid-bit sampling, computes inline IEEE 802.3 CRC32 (poly=0x04C11DB7, seed=0xFFFFFFFF),\n; checks exact magic residue 0xC704DD7B (traps 0xE1 on corrupt FCS!).\n; TX FIFO: [total_bytes_incl_fcs]\n.lane 2\n.clock_hz 60000000\n\n    movl r0, 0xB7\n    movh r0, 0x1D\n    crc_poly_lo r0\n    movl r0, 0xC1\n    movh r0, 0x04\n    crc_poly_hi r0\n    movl r0, 0xFF\n    movh r0, 0xFF\n    crc_seed_lo r0\n    crc_seed_hi r0\n    crc_cfg 32, 0\n\n    pull_rd r3                 ; total frame bytes (payload + 4 FCS bytes)\n\n    ; Wait for SFD end: two consecutive '1' bits (0xD5 ends in 1,1 LSB-first)\n    ; On mid-bit transition, rising edge = '1' (L->H), falling edge = '0' (H->L)!\nsfd_wait0:\n    wait_edge 2, 0             ; wait RISING mid-bit edge (bit == 1)\n    nop [2]                    ; blank any inter-bit falling edge at cyc 3\n    wait_edge 2, 2             ; wait next mid-bit edge (handles \u00b11 cyc jitter)\n    bpin_lo 2, sfd_wait0       ; if falling (bit==0), keep waiting\n    nop [1]                    ; blank inter-bit edge after SFD '11' -> straight into rx_byte!\n\n    ; Synced! Receive r3 bytes (payload + 4 FCS bytes) LSB-first\nrx_byte:\n    clr_isr\n    wait_edge 2, 2\n    shift_in_crc 0, 2 [3]\n    wait_edge 2, 2\n    shift_in_crc 0, 2 [3]\n    wait_edge 2, 2\n    shift_in_crc 0, 2 [3]\n    wait_edge 2, 2\n    shift_in_crc 0, 2 [3]\n    wait_edge 2, 2\n    shift_in_crc 0, 2 [3]\n    wait_edge 2, 2\n    shift_in_crc 0, 2 [3]\n    wait_edge 2, 2\n    shift_in_crc 0, 2 [3]\n    wait_edge 2, 2\n    shift_in_crc 0, 2\n    push                       ; 4-cyc blanking exact: [1] + push + djnz + clr_isr = 4 cyc!\n    djnz r3, rx_byte\n\n    ; Verify exact IEEE 802.3 CRC32 Magic Residue: 0xC704DD7B\n    crc_rd_lo r0\n    movl r1, 0x7B\n    movh r1, 0xDD\n    cmp r0, r1\n    bnz crc_bad\n    crc_rd_hi r0\n    movl r1, 0x04\n    movh r1, 0xC7\n    cmp r0, r1\n    bnz crc_bad\n    movl r0, 0x01\n    push_rs r0                 ; push 0x01 = CRC OK!\n    halt\n\ncrc_bad:\n    trap 0xE1\n"
    },
    {
      "id": "eth_10base_t_tx",
      "flagship": true,
      "category": "High-Speed / Net",
      "description": "10BASE-T Ethernet Manchester TX \u2014 10 Mbps @ 60 MHz (6 cycles/bit = 3 cyc/half-bit exact!)",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 158,
      "timings": [
        {
          "name": "eth_tx_bit",
          "spec": "exact=6"
        },
        {
          "name": "eth_nlp_pulse",
          "spec": "exact=6"
        }
      ],
      "asm": "; 10BASE-T Ethernet Manchester TX \u2014 10 Mbps @ 60 MHz (6 cycles/bit = 3 cyc/half-bit exact!)\n; Pin 0: TXP (IEEE 802.3 Manchester: 0 -> H->L, 1 -> L->H)\n; Features:\n;   - 7x 0x55 Preamble + 0xD5 SFD (NO CRC)\n;   - Zero-gap payload bytes from TX FIFO (inline IEEE 802.3 CRC32: poly=0x04C11DB7, seed=0xFFFFFFFF)\n;   - Zero-gap 3-cycle exact `crc_rd_hi r2; brev16 osr, r2` handoff to 32-bit FCS!\n;   - TP_IDL high hold + 100 ns (6-cycle) Normal Link Pulse (NLP)\n; TX FIFO: [payload_len (>=1)] [byte0] [byte1] ...\n.lane 2\n.clock_hz 60000000\n\n    ; Configure IEEE 802.3 CRC32 (rev32(0xEDB88320) = 0x04C11DB7)\n    movl r0, 0xB7\n    movh r0, 0x1D\n    crc_poly_lo r0\n    movl r0, 0xC1\n    movh r0, 0x04\n    crc_poly_hi r0\n    movl r0, 0xFF\n    movh r0, 0xFF\n    crc_seed_lo r0\n    crc_seed_hi r0\n    crc_cfg 32, 0\n\n    ; Configure Line-Code LUT16 = 0x0005 (inverts bit: 0->1 first half, 1->0 first half)\n    movl r0, 0x05\n    cfg_lut r0\n\n    ; Read payload byte count (r1 = payload_len)\n    pull_rd r1\n\n    ; --- 7 bytes Preamble (0x55) ---\n    movl r3, 7\npre_byte:\n    osr_imm 0x55\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1               ; 1 cyc + djnz (1) + osr_imm (1) = 3 cyc exact!\n    djnz r3, pre_byte\n\n    ; --- SFD (0xD5) ---\n    osr_imm 0xD5\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [2]\n    shift_out_lut 0, 0 [2]\n    pin_toggle 1       [0]     ; 1 cyc\n    pull                       ; 1 cyc (load first payload byte!)\n    subi r1, 1                 ; 1 cyc (remaining bytes before last; len >= 2) -> 3 cyc exact!\n\n    ; --- Payload bytes 0 .. len-2 (EXACT 48 cycles/byte, ZERO gap!) ---\npayload_byte:\n    .timing_begin eth_tx_bit exact=6\n    shift_out_lut_crc 0, 0 [2] ; 3 cyc: 1st half = !bit, inline IEEE CRC32 step\n    pin_toggle 1           [2] ; 3 cyc: 2nd half = bit -> 6 cyc/bit exact!\n    .timing_end eth_tx_bit\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1               ; 1 cyc\n    pull                       ; 1 cyc (loads next payload byte!)\n    djnz r1, payload_byte      ; 1 cyc -> 3 cyc exact!\n\n    ; --- Peeled last payload byte (EXACT 48 cycles, zero-gap handoff to FCS!) ---\nlast_payload_byte:\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2]\n    pin_toggle 1           [2]\n    shift_out_lut_crc 0, 0 [2] ; lfsr_q is NOW final IEEE 802.3 CRC32!\n    pin_toggle 1               ; 1 cyc: 2nd half of last payload bit\n    crc_rd_hi r2               ; 1 cyc: r2 = lfsr[31:16]\n    brev16 osr, r2             ; 1 cyc: osr[0..15] = lfsr[31..16] = !FCS[0..15]!!\n\n    ; --- FCS bits 0..15 (unrolled for ZERO-gap 6 cyc/bit exact!) ---\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1               ; 1 cyc\n    crc_rd_lo r2               ; 1 cyc: r2 = lfsr[15:0]\n    brev16 osr, r2             ; 1 cyc: osr[0..15] = lfsr[15..0] = !FCS[16..31]!\n\n    ; --- FCS bits 16..31 (unrolled for ZERO-gap 6 cyc/bit exact!) ---\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n    shift_out 1, 0 [2]\n    pin_toggle 1   [2]\n\n    ; --- TP_IDL (idle high >= 250 ns = 15 cyc) + 100 ns NLP (6 cyc exact) ---\n    pin_set 0 [29]\n    .timing_begin eth_nlp_pulse exact=6\n    pin_set 1 [5]              ; 6 cycles exact @ 60 MHz = 100 ns NLP!\n    .timing_end eth_nlp_pulse\n    pin_set 0\n    halt\n"
    },
    {
      "id": "fault_injector",
      "flagship": true,
      "category": "Safety / Bridge / Meta",
      "description": "Programmable Fault & Margin Injector (UART 8N1 + configurable bit timing & XOR flip)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 15,
      "timings": [
        {
          "name": "fault_inj_bit",
          "spec": "exact=60"
        }
      ],
      "asm": "; Programmable Fault & Margin Injector (UART 8N1 + configurable bit timing & XOR flip)\n; Pin 0: TX (idle high)\n; TX FIFO: [delay_lo (T_bit/2 - 1)] [xor_mask (0=clean, nonzero=corrupt data)] [byte0] ...\n.lane 1\n.clock_hz 60000000\n\n    pin_set 1 [7]\n    pull_rd r2                 ; r2 = extra delay per half-bit (0..31 -> T_bit = 2*(r2+1))\n    pull_rd r3                 ; r3 = XOR fault mask (applied to payload byte)\n    pull_rd r0\n    xor r0, r3\n    mov osr, r0\n    ; Start bit (0)\n    .timing_begin fault_inj_bit exact=60\n    pin_set 0 [29]             ; 30 cyc\n    nop       [29]             ; 30 cyc -> 60 cyc baseline exact @ 60 MHz!\n    .timing_end fault_inj_bit\n    movl r1, 8\nfi_bit:\n    shift_out 1, 0 [28]\n    nop            [29]\n    djnz r1, fi_bit\n    pin_set 1      [29]        ; stop bit\n    nop            [29]\n    halt\n"
    },
    {
      "id": "flexray_tx",
      "flagship": false,
      "category": "Automotive / Avionics / Space",
      "description": "FlexRay Automotive Dual-Channel Frame TX \u2014 TSS + BSS + 8-bit Payload",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 22,
      "timings": [
        {
          "name": "flexray_bit",
          "spec": "exact=16"
        }
      ],
      "asm": "; FlexRay Automotive Dual-Channel Frame TX \u2014 TSS + BSS + 8-bit Payload\n; Pin 0: BP, Pin 1: BM (complementary differential pair). 16c/bit @ 60 MHz.\n.lane 2\n.clock_hz 60000000\n\n    pin_set 0x00 [7]\n    ; Transmission Start Sequence (TSS): dominant low 40c\n    pin_set 0x02 [19]\n    nop          [19]\nfr_n:\n    btx_ne fr_g\n    pin_set 0x00 [15]          ; idle\n    halt\nfr_g:\n    pull\n    ; Byte Start Sequence (BSS): 1 then 0\n    pin_set 0x01 [7]\n    pin_set 0x02 [7]\n    movl r1, 8\nfr_b:\n    shift_peek r0, 0\n    andi r0, 1\n    bnz fr_hi\n    .timing_begin flexray_bit exact=16\n    pin_set 0x02 [15]\n    .timing_end flexray_bit\n    jmp fr_a\nfr_hi:\n    pin_set 0x01 [15]\nfr_a:\n    mov r0, osr\n    movl r2, 1\n    shr r0, r2\n    mov osr, r0\n    djnz r1, fr_b\n    jmp fr_n\n"
    },
    {
      "id": "hart_fsk_tx",
      "flagship": false,
      "category": "Industrial / Fieldbus / Telecom",
      "description": "HART FSK Bell-202 Modulator TX \u2014 Mark (1200 Hz) / Space (2200 Hz) Carrier",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 22,
      "timings": [
        {
          "name": "hart_fsk_half",
          "spec": "exact=16"
        }
      ],
      "asm": "; HART FSK Bell-202 Modulator TX \u2014 Mark (1200 Hz) / Space (2200 Hz) Carrier\n; Pin 0: FSK carrier output. Scaled @ 60 MHz: mark=16c half, space=9c half.\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0 [7]\nhf_next:\n    btx_ne hf_go\n    pin_set 0\n    halt\nhf_go:\n    pull\n    movl r1, 8\nhf_bit:\n    shift_peek r0, 0\n    andi r0, 1\n    bnz hf_mark\n    ; Space (bit 0): 2 faster cycles (9c half)\n    movl r3, 2\nhf_sp:\n    pin_set 1 [8]\n    pin_set 0 [8]\n    djnz r3, hf_sp\n    jmp hf_adv\nhf_mark:\n    ; Mark (bit 1): 1 slower cycle (16c half)\n    .timing_begin hart_fsk_half exact=16\n    pin_set 1 [15]\n    .timing_end hart_fsk_half\n    pin_set 0 [15]\nhf_adv:\n    mov r0, osr\n    movl r2, 1\n    shr r0, r2\n    mov osr, r0\n    djnz r1, hf_bit\n    jmp hf_next\n"
    },
    {
      "id": "hd44780_4bit",
      "flagship": false,
      "category": "Display / Sensor / Mem / Auth",
      "description": "HD44780 Character LCD 4-Bit Parallel Nibble Strobe TX",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 17,
      "timings": [
        {
          "name": "hd44780_en",
          "spec": "exact=12"
        }
      ],
      "asm": "; HD44780 Character LCD 4-Bit Parallel Nibble Strobe TX\n; Pins [3:0] = D7..D4 via pin_set, Pin 1 (wait: Pin 4 side 0x8) = EN strobe.\n.lane 3\n.clock_hz 60000000\n\n    pin_set 0x00 [7]\nhd_n:\n    btx_ne hd_g\n    pin_set 0x00\n    halt\nhd_g:\n    pull\n    mov r3, osr\n    ; High nibble strobe\n    mov r0, r3\n    movl r2, 4\n    shr r0, r2\n    andi r0, 0x0F\n    .timing_begin hd44780_en exact=12\n    pin_set_r r0 side 0x8 [5]\n    nop          side 0x0 [5]\n    .timing_end hd44780_en\n    ; Low nibble strobe\n    mov r0, r3\n    andi r0, 0x0F\n    pin_set_r r0 side 0x8 [5]\n    nop          side 0x0 [5]\n    jmp hd_n\n"
    },
    {
      "id": "hdlc_rx",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "HDLC / PPP Frame RX \u2014 0x7E Flag Sync + 5-Ones Unstuffing + RX FIFO",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 23,
      "timings": [],
      "asm": "; HDLC / PPP Frame RX \u2014 0x7E Flag Sync + 5-Ones Unstuffing + RX FIFO\n; Pin 2: RX (10 cyc/bit exact @ 60 MHz).\n.lane 3\n.clock_hz 60000000\n\n    cfg_rlc 5, 1, 1\n    pull_rd r3                 ; payload bytes to receive (0 -> 2)\n    bnz hrx_ok\n    movl r3, 2\nhrx_ok:\n    clr_isr\n    wait_edge 2, 1             ; start of opening flag 0x7E (bit 0 = 0)\n    sync_dl 0\n    add_dl 5                   ; sample bit 0 midpoint!\n    movl r1, 8\n    loop_set r1, hrx_flag\n    wait_at\n    shift_in 1, 0, 2\nhrx_flag:\n    add_dl 10\n    push                       ; push detected flag byte\n\nhrx_data:\n    clr_isr\n    movl r1, 8\n    loop_set r1, hrx_bit\n    wait_at\n    shift_in 1, 0, 2\nhrx_bit:\n    add_dl 10\n    push\n    djnz r3, hrx_data\n    halt\n"
    },
    {
      "id": "hdlc_tx",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "HDLC / PPP Frame TX \u2014 0x7E Flag + 5-Ones Bit-Stuffing + Inline CRC-16/CCITT (poly=0x1021)",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 37,
      "timings": [
        {
          "name": "hdlc_bit",
          "spec": "exact=10"
        }
      ],
      "asm": "; HDLC / PPP Frame TX \u2014 0x7E Flag + 5-Ones Bit-Stuffing + Inline CRC-16/CCITT (poly=0x1021)\n; Pin 0: TX (idle 1). 10 cyc/bit exact @ 60 MHz (= 6 Mbps scaled cleanly).\n.lane 2\n.clock_hz 60000000\n\n    pin_set 1 [7]\n    movl r0, 0x21\n    movh r0, 0x10\n    crc_poly_lo r0\n    movl r0, 0xFF\n    movh r0, 0xFF\n    crc_seed_lo r0\n    crc_cfg 16, 0\n    cfg_rlc 5, 1, 1            ; stuff 0 after 5 consecutive 1s!\n\n    ; Opening flag 0x7E (no stuffing)\n    osr_imm 0x7E\n    movl r1, 8\n    loop_set r1, hf_open\n    .timing_begin hdlc_bit exact=10\n    shift_out 1, 0 [8]         ; 9 cyc + 1c? wait: loop_set is 0-bubble -> 9c+nop=10c\nhf_open:\n    nop\n    .timing_end hdlc_bit\n\n    ; Payload bytes with inline CRC-16 + 5-ones bit-stuffing\nhdlc_data:\n    btx_ne hdlc_have\n    jmp hdlc_fcs\nhdlc_have:\n    pull\n    movl r1, 8\nhdlc_bl:\n    rlc_clr\n    shift_peek r0, 0\n    crc_step r0\n    shift_out 1, 0 [6]\n    djnz r1, hdlc_bl\n    jmp hdlc_data\n\nhdlc_fcs:\n    crc_rd_lo r0\n    mov osr, r0\n    movl r1, 8\n    loop_set r1, hdlc_fcs1\n    shift_out 1, 0 [8]\nhdlc_fcs1:\n    nop\n    osr_imm 0x7E\n    movl r1, 8\n    loop_set r1, hdlc_close\n    shift_out 1, 0 [8]\nhdlc_close:\n    nop\n    pin_set 1\n    halt\n"
    },
    {
      "id": "hdmi_cec_tx",
      "flagship": false,
      "category": "Storage / AV",
      "description": "HDMI-CEC Open-Drain Single-Wire Block TX \u2014 Start Bit + 8 Data + EOM + ACK",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 41,
      "timings": [
        {
          "name": "cec_t1_low",
          "spec": "exact=25"
        }
      ],
      "asm": "; HDMI-CEC Open-Drain Single-Wire Block TX \u2014 Start Bit + 8 Data + EOM + ACK\n; Pin 0: CEC (strictly open-drain; scaled 100c/bit, 160c start @ 60 MHz).\n; TX FIFO: [header_byte] [eom (0/1)]\n.lane 1\n.clock_hz 60000000\n\n    cfg_od 0x01\n    pin_set_bit 0, 1 [15]\n    ; Start bit: low 120c, release 40c\n    pin_set_bit 0, 0 [29]\n    nop              [29]\n    nop              [29]\n    nop              [29]\n    pin_set_bit 0, 1 [29]\n    nop              [9]\n\n    ; 8 data bits MSB-first (bit0: low 60c + high 40c; bit1: low 25c + high 75c)\n    pull\n    movl r1, 8\ncec_bl:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz cec_one\n    pin_set_bit 0, 0 [29]\n    nop              [29]\n    pin_set_bit 0, 1 [29]\n    nop              [9]\n    jmp cec_adv\ncec_one:\n    .timing_begin cec_t1_low exact=25\n    pin_set_bit 0, 0 [24]\n    .timing_end cec_t1_low\n    pin_set_bit 0, 1 [29]\n    nop              [29]\n    nop              [14]\ncec_adv:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, cec_bl\n\n    ; EOM bit from TX FIFO\n    pull_rd r0\n    andi r0, 1\n    bnz cec_eom1\n    pin_set_bit 0, 0 [29]\n    nop              [29]\n    pin_set_bit 0, 1 [29]\n    nop              [9]\n    jmp cec_ack\ncec_eom1:\n    pin_set_bit 0, 0 [24]\n    pin_set_bit 0, 1 [29]\n    nop              [29]\n    nop              [14]\ncec_ack:\n    ; ACK slot: initiator drives 1 (recessive release)\n    pin_set_bit 0, 0 [24]\n    pin_set_bit 0, 1 [31]\n    halt\n"
    },
    {
      "id": "hx711_rx",
      "flagship": false,
      "category": "Display / Sensor / Mem / Auth",
      "description": "HX711 24-Bit Load-Cell ADC Reader \u2014 3-Byte Clocked Read + Gain Select Pulse",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 13,
      "timings": [
        {
          "name": "hx711_clk",
          "spec": "exact=8"
        }
      ],
      "asm": "; HX711 24-Bit Load-Cell ADC Reader \u2014 3-Byte Clocked Read + Gain Select Pulse\n; Pin 1 (side): PD_SCK, Pin 2: DOUT (data ready when low).\n.lane 0\n.clock_hz 60000000\n\n    pin_set 0 side 0x0 [7]\n    wait_edge 2, 1             ; DOUT falls low -> data ready!\n    movl r3, 3                 ; 24 bits = 3 bytes\nhx_b:\n    clr_isr\n    movl r1, 8\n    loop_set r1, hx_e\n    .timing_begin hx711_clk exact=8\n    nop            side 0x1 [3]\nhx_e:\n    shift_in 1, 1, 2 side 0x0 [3]\n    .timing_end hx711_clk\n    push\n    djnz r3, hx_b\n    ; 25th pulse selects Channel A gain=128\n    nop side 0x1 [3]\n    nop side 0x0 [3]\n    halt\n"
    },
    {
      "id": "i2c_auto_target",
      "flagship": true,
      "category": "Core Serial",
      "description": "Autonomous Host-Disconnected I2C Target (Open-Drain, CSR_PIN_RECLAIM=1 Ready)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 35,
      "timings": [
        {
          "name": "i2c_auto_ack",
          "spec": "exact=2"
        }
      ],
      "asm": "; Autonomous Host-Disconnected I2C Target (Open-Drain, CSR_PIN_RECLAIM=1 Ready)\n; Pin 0: SDA (OD), Pin 1: SCL (OD). TX FIFO preloads [match_addr_rw, reply_byte].\n; Detects START, captures 7-bit addr + R/W, ACKs match, clocks out reply byte autonomously!\n.lane 1\n.clock_hz 60000000\n\n    cfg_od 0x03\n    pin_set 0x03               ; release SDA & SCL\n    pull_rd r3                 ; expected address+R/W byte (e.g. 0xA1 for 0x50 read)\n    pull                       ; preload response byte into OSR\n\n    ; Wait for START: SDA falls (pin 0 falling edge)\n    wait_edge 0, 1\n    ; Shift in 8 bits MSB-first on rising SCL (pin 1)\n    clr_isr\n    movl r1, 8\niat_rx:\n    wait_edge 1, 0             ; SCL rising edge\n    shift_in 1, 1, 0           ; sample SDA (pin 0) MSB-first\n    djnz r1, iat_rx\n\n    ; Check address match\n    mov r0, isr\n    push_rs r0                 ; record seen address\n    cmp r0, r3\n    bnz iat_nack\n\n    ; Drive ACK (SDA=0) during 9th SCL pulse\n    wait_edge 1, 1             ; SCL falls after bit 7\n    .timing_begin i2c_auto_ack exact=2\n    pin_set_bit 0, 0 [1]\n    .timing_end i2c_auto_ack\n    wait_edge 1, 0             ; SCL rises for ACK sample\n    wait_edge 1, 1             ; SCL falls after ACK\n\n    ; Serve pre-loaded response byte MSB-first (strictly OD via shift_peek!)\n    movl r1, 8\niat_tx:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz iat_t1\n    pin_set_bit 0, 0\n    jmp iat_wclk\niat_t1:\n    pin_set_bit 0, 1\niat_wclk:\n    wait_edge 1, 0             ; master samples on rising SCL\n    wait_edge 1, 1             ; prepare next bit on falling SCL\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, iat_tx\n\n    pin_set_bit 0, 1           ; release SDA after byte\n    halt\n\niat_nack:\n    pin_set_bit 0, 1\n    halt\n"
    },
    {
      "id": "i2c_master",
      "flagship": true,
      "category": "Core Serial",
      "description": "I2C Fast-Mode Master (400 kHz @ 60 MHz) \u2014 Strictly Open-Drain!",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 63,
      "timings": [
        {
          "name": "i2c_low",
          "spec": "min=78 max=100"
        },
        {
          "name": "i2c_high",
          "spec": "min=36 max=100"
        }
      ],
      "asm": "; I2C Fast-Mode Master (400 kHz @ 60 MHz) \u2014 Strictly Open-Drain!\n; Pin 0: SDA (OD) | Pin 1: SCL (OD)\n; Supports: slave clock stretching, multi-master arbitration loss (trap 0xA1),\n;           ACK/NACK check (trap 0xA2), and clean START/STOP framing.\n; TX FIFO format: [byte_count] [addr_rw] [data0] ...\n.lane 0\n.clock_hz 60000000\n\n    cfg_od 0x03                ; pins 0 (SDA) & 1 (SCL) strictly open-drain!\n    pin_set_bit 0, 1           ; release SDA high\n    pin_set_bit 1, 1           ; release SCL high\n    nop [15]\n\n    pull_rd r3                 ; total bytes to transmit (incl. addr_rw)\n    ; START condition: SDA low while SCL high, then SCL low\n    pin_set_bit 0, 0 [29]\n    nop              [10]\n    pin_set_bit 1, 0 [29]\n\ni2c_byte_loop:\n    pull                       ; load next byte into OSR\n    movl r1, 8\ni2c_bit_loop:\n    shift_peek r2, 1           ; r2 = MSB of OSR\n    pin_set_bit 0, 1           ; default release SDA high (1)\n    movl r0, 1\n    and r2, r0\n    bnz i2c_sda_hi\n    pin_set_bit 0, 0           ; drive SDA low (0)\ni2c_sda_hi:\n    .timing_begin i2c_low min=78 max=100\n    nop [29]\n    nop [29]\n    nop [20]                   ; 81 cyc low phase (>= 78 cyc = 1.30 us)\n    .timing_end i2c_low\n    pin_set_bit 1, 1           ; release SCL high\n    wait_pin 1, 1              ; SLAVE CLOCK STRETCHING: wait until SCL truly high!\n    nop [3]                    ; let pad + 2-cyc matrix round-trip settle for arb_check\n    ; Multi-master arbitration check when releasing SDA high\n    mov r0, r2\n    and r0, r0\n    bz i2c_skip_arb\n    arb_check 0                ; if SDA pulled low externally -> ARB_LOSS!\n    barb i2c_arb_lost\ni2c_skip_arb:\n    .timing_begin i2c_high min=36 max=100\n    nop [29]\n    nop [29]\n    nop [8]                    ; 69 cyc high phase (>= 36 cyc = 0.60 us)\n    .timing_end i2c_high\n    pin_set_bit 1, 0           ; pull SCL low\n    mov r0, osr\n    add r0, r0                 ; shift OSR left by 1 without touching SDA pin!\n    mov osr, r0\n    djnz r1, i2c_bit_loop\n\n    ; 9th bit: ACK slot\n    pin_set_bit 0, 1           ; release SDA so slave can pull low for ACK\n    nop [29]\n    nop [29]\n    pin_set_bit 1, 1           ; release SCL high\n    wait_pin 1, 1              ; allow clock stretching on ACK bit\n    nop [4]                    ; settle pad round-trip\n    pin_get r2, 0              ; sample SDA ACK (0=ACK, 1=NACK)\n    nop [29]\n    pin_set_bit 1, 0           ; pull SCL low\n    movl r0, 1\n    and r2, r0\n    bnz i2c_nack_stop\n\n    djnz r3, i2c_byte_loop\n\n    ; Clean STOP condition: SDA low -> SCL high -> SDA high\n    pin_set_bit 0, 0 [29]\n    pin_set_bit 1, 1 [29]\n    wait_pin 1, 1\n    nop [20]\n    pin_set_bit 0, 1 [29]\n    halt\n\ni2c_nack_stop:\n    pin_set_bit 0, 0 [29]\n    pin_set_bit 1, 1 [29]\n    wait_pin 1, 1\n    nop [20]\n    pin_set_bit 0, 1 [29]\n    trap 0xA2\n\ni2c_arb_lost:\n    pin_set_bit 0, 1           ; release SDA immediately\n    pin_set_bit 1, 1           ; release SCL immediately\n    trap 0xA1\n"
    },
    {
      "id": "i2c_slave",
      "flagship": true,
      "category": "Core Serial",
      "description": "I2C Fast-Mode Slave \u2014 Strictly Open-Drain!",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 39,
      "timings": [],
      "asm": "; I2C Fast-Mode Slave \u2014 Strictly Open-Drain!\n; Pin 0: SDA (OD) | Pin 1: SCL (OD)\n; Receives [addr_rw] + 2 data bytes after START, sends ACK on matching address & data,\n; pushes decoded bytes into RX FIFO, waits for STOP.\n; Expected 8-bit address+W in TX FIFO (defaults to 0xA0 if empty).\n.lane 0\n.clock_hz 60000000\n\n    cfg_od 0x03                ; pins 0 (SDA) & 1 (SCL) strictly open-drain!\n    pin_set_bit 0, 1           ; release SDA\n    pin_set_bit 1, 1           ; release SCL\n    pull_rd r3                 ; expected addr_rw byte\n    bnz wait_start\n    movl r3, 0xA0\n\nwait_start:\n    wait_pin 1, 1              ; SCL must be high\n    wait_edge 0, 1             ; SDA falling edge while SCL high = START!\n    bpin_lo 1, wait_start      ; ignore if SCL wasn't high\n\n    ; Receive address byte MSB-first on rising SCL\n    clr_isr\n    movl r1, 8\n    loop_set r1, addr_end\n    wait_edge 1, 0             ; SCL rising edge\naddr_end:\n    shift_in 1, 1, 0           ; sample SDA (pin 0)\n    mov r0, isr\n    cmp r0, r3\n    bnz addr_nack\n\n    ; ACK address on falling SCL\n    wait_edge 1, 1             ; SCL falling\n    pin_set_bit 0, 0           ; pull SDA low (ACK)\n    wait_edge 1, 0             ; SCL rising (master samples ACK)\n    wait_edge 1, 1             ; SCL falling\n    pin_set_bit 0, 1           ; release SDA\n\n    ; Receive 2 data bytes\n    movl r2, 2\ndata_byte_loop:\n    clr_isr\n    movl r1, 8\n    loop_set r1, d_end\n    wait_edge 1, 0\nd_end:\n    shift_in 1, 1, 0\n    push\n    wait_edge 1, 1\n    pin_set_bit 0, 0           ; ACK\n    wait_edge 1, 0\n    wait_edge 1, 1\n    pin_set_bit 0, 1           ; release SDA\n    djnz r2, data_byte_loop\n\n    ; Wait for STOP: SDA rising while SCL high\nwait_stop:\n    wait_edge 0, 0\n    bpin_lo 1, wait_stop\n    halt\n\naddr_nack:\n    trap 0xA3\n"
    },
    {
      "id": "i2s_tx",
      "flagship": true,
      "category": "Audio / Display / LED",
      "description": "Philips I2S Stereo Audio Master TX \u2014 7.5 MHz BCLK @ 60 MHz (8 cycles/bit exact!)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 26,
      "timings": [
        {
          "name": "i2s_bit",
          "spec": "exact=8"
        }
      ],
      "asm": "; Philips I2S Stereo Audio Master TX \u2014 7.5 MHz BCLK @ 60 MHz (8 cycles/bit exact!)\n; Pin 0: SD (serial data, MSB-first)\n; Pin 1: BCLK (side[0] = 0x1)\n; Pin 2: WS / LRCK (side[1] = 0x2: 0=Left, 1=Right, transitions 1 BCLK ahead of MSB!)\n; TX FIFO: [L_hi] [L_lo] [R_hi] [R_lo]\n.lane 1\n.clock_hz 60000000\n\n    ; Philips I2S: assert WS=0 (Left) 1 BCLK before MSB\n    pin_set 0 side 0x0 [3]     ; BCLK=0, WS=0\n    nop       side 0x1 [3]     ; BCLK=1, WS=0 (1-BCLK lead!)\n\n    ; Transmit 16 Left bits (WS=0)\n    pull\n    movl r1, 8\ni2s_l_hi:\n    .timing_begin i2s_bit exact=8\n    shift_out 1, 1 side 0x0 [3] ; 4 cyc: SD=MSB, BCLK=0, WS=0\n    nop            side 0x1 [3] ; 4 cyc: BCLK=1 (receiver samples SD) -> 8 cyc exact!\n    .timing_end i2s_bit\n    djnz r1, i2s_l_hi\n\n    pull\n    movl r1, 8\ni2s_l_lo:\n    shift_out 1, 1 side 0x0 [3]\n    nop            side 0x1 [3]\n    djnz r1, i2s_l_lo\n\n    ; Assert WS=1 (Right) 1 BCLK before MSB\n    pin_set 0 side 0x2 [3]     ; BCLK=0, WS=1 (Right)\n    nop       side 0x3 [3]     ; BCLK=1, WS=1\n\n    pull\n    movl r1, 8\ni2s_r_hi:\n    shift_out 1, 1 side 0x2 [3]\n    nop            side 0x3 [3]\n    djnz r1, i2s_r_hi\n\n    pull\n    movl r1, 8\ni2s_r_lo:\n    shift_out 1, 1 side 0x2 [3]\n    nop            side 0x3 [3]\n    djnz r1, i2s_r_lo\n    pin_set 0 side 0x2\n    halt\n"
    },
    {
      "id": "ibus_tx",
      "flagship": false,
      "category": "Consumer / Home / RC / IR",
      "description": "FlySky i-BUS RC Telemetry TX \u2014 8N1 + 16-bit Inverted Additive Checksum",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 24,
      "timings": [
        {
          "name": "ibus_bit",
          "spec": "exact=20"
        }
      ],
      "asm": "; FlySky i-BUS RC Telemetry TX \u2014 8N1 + 16-bit Inverted Additive Checksum\n; Pin 0: TX (idle high). Appends (0xFFFF - sum) little-endian 16-bit checksum.\n.lane 2\n.clock_hz 60000000\n\n    pin_set 1 [7]\n    movl r2, 0xFF\n    movh r2, 0xFF\nib_n:\n    btx_ne ib_g\n    ; Append 2-byte checksum\n    mov osr, r2\n    call ib_tx\n    movl r0, 8\n    shr r2, r0\n    mov osr, r2\n    call ib_tx\n    pin_set 1\n    halt\nib_g:\n    pull\n    mov r0, osr\n    sub r2, r0\n    call ib_tx\n    jmp ib_n\nib_tx:\n    .timing_begin ibus_bit exact=20\n    pin_set 0 [19]\n    .timing_end ibus_bit\n    movl r1, 8\n    loop_set r1, ib_e\n    shift_out 1, 0 [9]\nib_e:\n    nop [9]\n    pin_set 1 [19]\n    ret\n"
    },
    {
      "id": "interposer_rx",
      "flagship": true,
      "category": "Safety / Bridge / Meta",
      "description": "Zero-Host Active Bus Interposer / Firewall \u2014 RX Front-End",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 20,
      "timings": [],
      "asm": "; Zero-Host Active Bus Interposer / Firewall \u2014 RX Front-End\n; Pin 2: Upstream UART RX (1 Mbaud @ 60 MHz, 60 cyc/bit).\n; Receives byte, optionally transforms/filters blocked value (TX FIFO byte = blocked cmd),\n; and forwards approved bytes directly over 16-bit crossbar to Lane 1 + triggers evt 0x01.\n.lane 0\n.clock_hz 60000000\n\n    pull_rd r3                 ; blocked byte pattern (e.g. 0xDE); drops matches!\nip_rx_next:\n    clr_isr\n    wait_edge 2, 1             ; falling edge of start bit\n    sync_dl 0\n    add_dl 30\n    add_dl 60\n    movl r1, 8\n    loop_set r1, ip_rx_bit\n    wait_at\n    shift_in 1, 0, 2\nip_rx_bit:\n    add_dl 60\n    mov r0, isr\n    cmp r0, r3\n    bz ip_drop                 ; firewall dropped forbidden byte!\n    xbar_send 1, r0\n    evt_trig 0x01\n    jmp ip_rx_next\nip_drop:\n    movl r0, 0xEE              ; log dropped event to RX FIFO\n    push_rs r0\n    jmp ip_rx_next\n"
    },
    {
      "id": "interposer_tx",
      "flagship": true,
      "category": "Safety / Bridge / Meta",
      "description": "Zero-Host Active Bus Interposer / Firewall \u2014 TX Back-End",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 15,
      "timings": [
        {
          "name": "interposer_tx_bit",
          "spec": "exact=60"
        }
      ],
      "asm": "; Zero-Host Active Bus Interposer / Firewall \u2014 TX Back-End\n; Pin 0: Downstream UART TX (1 Mbaud @ 60 MHz, 60 cyc/bit).\n; Waits on crossbar mailbox from Lane 0, forwards byte untouched to downstream wire + logs RX.\n.lane 1\n.clock_hz 60000000\n\n    pin_set 1 [7]\nip_tx_loop:\n    wait_evt 0x01\n    evt_clr 0x01\n    xbar_recv r0\n    mov osr, r0\n    push_rs r0                 ; optional audit tap copy to RX FIFO\n    pin_set 0 [29]\n    nop       [29]\n    movl r1, 8\n    loop_set r1, ip_tx_bit\n    .timing_begin interposer_tx_bit exact=60\n    shift_out 1, 0 [28]\nip_tx_bit:\n    nop            [30]\n    .timing_end interposer_tx_bit\n    pin_set 1 [29]\n    nop       [29]\n    jmp ip_tx_loop\n"
    },
    {
      "id": "irig_b_tx",
      "flagship": false,
      "category": "Timing / LFSR / Meta",
      "description": "IRIG-B Aerospace Timecode PWM TX \u2014 Marker (40c), One (25c), Zero (10c)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 24,
      "timings": [
        {
          "name": "irig_b_zero",
          "spec": "exact=10"
        }
      ],
      "asm": "; IRIG-B Aerospace Timecode PWM TX \u2014 Marker (40c), One (25c), Zero (10c)\n; Pin 0: IRIG-B signal (50c total bit window).\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0 [7]\n    ; Reference position marker (40c H, 10c L)\n    pin_set 1 [19]\n    nop       [19]\n    pin_set 0 [9]\nir_n:\n    btx_ne ir_g\n    pin_set 0\n    halt\nir_g:\n    pull\n    movl r1, 8\nir_b:\n    shift_peek r0, 0\n    andi r0, 1\n    bnz ir_1\n    .timing_begin irig_b_zero exact=10\n    pin_set 1 [9]\n    .timing_end irig_b_zero\n    pin_set 0 [19]\n    nop       [19]\n    jmp ir_a\nir_1:\n    pin_set 1 [24]\n    pin_set 0 [24]\nir_a:\n    mov r0, osr\n    movl r2, 1\n    shr r0, r2\n    mov osr, r0\n    djnz r1, ir_b\n    jmp ir_n\n"
    },
    {
      "id": "iso9141_kline",
      "flagship": false,
      "category": "Automotive / Avionics / Space",
      "description": "ISO 9141-2 K-Line OBD-II Diagnostic Open-Drain TX \u2014 8N1 (30c/bit exact)",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 20,
      "timings": [
        {
          "name": "iso9141_bit",
          "spec": "exact=30"
        }
      ],
      "asm": "; ISO 9141-2 K-Line OBD-II Diagnostic Open-Drain TX \u2014 8N1 (30c/bit exact)\n; Pin 0: K-Line (strictly open-drain via cfg_od 0x01 + shift_peek).\n.lane 2\n.clock_hz 60000000\n\n    cfg_od 0x01\n    pin_set_bit 0, 1 [15]\nkl_n:\n    btx_ne kl_g\n    pin_set_bit 0, 1\n    halt\nkl_g:\n    pull\n    mov r3, osr\n    ; Start bit low (30c exact)\n    .timing_begin iso9141_bit exact=30\n    pin_set_bit 0, 0 [29]\n    .timing_end iso9141_bit\n    movl r1, 8\nkl_b:\n    mov r0, r3\n    andi r0, 1\n    bnz kl_1\n    pin_set_bit 0, 0 [29]\n    jmp kl_a\nkl_1:\n    pin_set_bit 0, 1 [29]\nkl_a:\n    movl r2, 1\n    shr r3, r2\n    djnz r1, kl_b\n    pin_set_bit 0, 1 [29]\n    jmp kl_n\n"
    },
    {
      "id": "j1708_tx",
      "flagship": false,
      "category": "Automotive / Avionics / Space",
      "description": "SAE J1708 Heavy-Duty Vehicle Bus TX \u2014 RS-485 8N1 (20c/bit exact @ 60 MHz)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 12,
      "timings": [
        {
          "name": "j1708_bit",
          "spec": "exact=20"
        }
      ],
      "asm": "; SAE J1708 Heavy-Duty Vehicle Bus TX \u2014 RS-485 8N1 (20c/bit exact @ 60 MHz)\n; Pin 0: TXD (idle recessive 1).\n.lane 1\n.clock_hz 60000000\n\n    pin_set 1 [7]\nj7_n:\n    btx_ne j7_g\n    pin_set 1\n    halt\nj7_g:\n    pull\n    .timing_begin j1708_bit exact=20\n    pin_set 0 [19]\n    .timing_end j1708_bit\n    movl r1, 8\n    loop_set r1, j7_e\n    shift_out 1, 0 [9]\nj7_e:\n    nop            [9]\n    pin_set 1 [19]\n    jmp j7_n\n"
    },
    {
      "id": "j1850_vpw_tx",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "SAE J1850 VPW (Variable Pulse Width) Frame TX \u2014 SOF + Data + CRC-8 (poly=0x1D)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 53,
      "timings": [
        {
          "name": "j1850_sof",
          "spec": "exact=60"
        }
      ],
      "asm": "; SAE J1850 VPW (Variable Pulse Width) Frame TX \u2014 SOF + Data + CRC-8 (poly=0x1D)\n; Pin 0: Single-wire bus (short=20c, long=40c, SOF=60c @ 60 MHz).\n.lane 0\n.clock_hz 60000000\n\n    pin_set 0 [7]\n    movl r0, 0x1D\n    crc_poly_lo r0\n    movl r0, 0xFF\n    crc_seed_lo r0\n    crc_cfg 8, 0\n\n    ; SOF: active high 60 cyc exact\n    .timing_begin j1850_sof exact=60\n    pin_set 1 [29]\n    nop       [29]\n    .timing_end j1850_sof\n    movl r2, 0                 ; next passive/active phase toggle (0=passive low, 1=active high)\n\nvpw_next:\n    btx_ne vpw_have\n    jmp vpw_crc\nvpw_have:\n    pull\n    movl r1, 8\nvpw_bl:\n    shift_peek r0, 1\n    crc_step r0\n    call vpw_emit_bit\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, vpw_bl\n    jmp vpw_next\n\nvpw_crc:\n    crc_rd_lo r0\n    xori r0, 0xFF\n    mov osr, r0\n    movl r1, 8\nvpw_cl:\n    shift_peek r0, 1\n    call vpw_emit_bit\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, vpw_cl\n    pin_set 0 [31]\n    halt\n\nvpw_emit_bit:\n    mov r3, r0\n    andi r3, 1\n    mov r0, r2\n    andi r0, 1\n    bnz vpw_hi\n    ; Passive low: 0=long(40c), 1=short(20c)\n    mov r0, r3\n    bnz vpw_lo_s\n    pin_set 0 [29]\n    nop       [9]\n    jmp vpw_tog\nvpw_lo_s:\n    pin_set 0 [19]\n    jmp vpw_tog\nvpw_hi:\n    ; Active high: 0=short(20c), 1=long(40c)\n    mov r0, r3\n    bnz vpw_hi_l\n    pin_set 1 [19]\n    jmp vpw_tog\nvpw_hi_l:\n    pin_set 1 [29]\n    nop       [9]\nvpw_tog:\n    xori r2, 1\n    ret\n"
    },
    {
      "id": "jtag_master",
      "flagship": true,
      "category": "Debug / HID",
      "description": "IEEE 1149.1 JTAG TAP Master \u2014 7.5 MHz TCK @ 60 MHz (8 cycles/bit exact!)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 35,
      "timings": [
        {
          "name": "jtag_bit",
          "spec": "exact=8"
        }
      ],
      "asm": "; IEEE 1149.1 JTAG TAP Master \u2014 7.5 MHz TCK @ 60 MHz (8 cycles/bit exact!)\n; Pin 0: TDI (out) | Pin 1: TCK (side[0]=0x1) | Pin 2: TMS (side[1]=0x2) | Pin 3: TDO (in)\n; Sequences:\n;   5x TMS=1 (Test-Logic-Reset) -> TMS=0 (Run-Test/Idle)\n;   -> TMS=1,0,0 (Select-DR -> Capture-DR -> Shift-DR)\n;   -> Shifts 32-bit IDCODE out of TDO LSB-first into RX FIFO (4 bytes)\n;   -> Exit1-DR (TMS=1 on bit 31) -> Update-DR (TMS=1) -> Run-Test/Idle (TMS=0)\n.lane 0\n.clock_hz 60000000\n\n    ; 5x TMS=1: force Test-Logic-Reset from any TAP state\n    pin_set 0 side 0x2 [3]\n    movl r1, 5\n    loop_set r1, jtag_rst_end\n    nop side 0x2 [3]           ; TCK=0, TMS=1\njtag_rst_end:\n    nop side 0x3 [3]           ; TCK=1, TMS=1\n\n    ; Run-Test/Idle (TMS=0)\n    nop side 0x0 [3]\n    nop side 0x1 [3]\n\n    ; Select-DR-Scan (TMS=1)\n    nop side 0x2 [3]\n    nop side 0x3 [3]\n\n    ; Capture-DR (TMS=0)\n    nop side 0x0 [3]\n    nop side 0x1 [3]\n\n    ; Shift-DR (TMS=0)\n    nop side 0x0 [3]\n    nop side 0x1 [3]\n\n    ; Shift 32-bit IDCODE (4 bytes LSB-first): bytes 0..2 with TMS=0\n    movl r3, 3\njtag_rd_byte:\n    clr_isr\n    movl r1, 8\njtag_rd_bit:\n    .timing_begin jtag_bit exact=8\n    nop              side 0x0 [3] ; 4 cyc: TCK=0, TMS=0\n    shift_in 1, 0, 3 side 0x1 [3] ; 4 cyc: TCK=1, sample TDO (pin 3) -> 8 cyc exact!\n    .timing_end jtag_bit\n    djnz r1, jtag_rd_bit\n    push\n    djnz r3, jtag_rd_byte\n\n    ; Final byte (byte 3): bits 0..6 with TMS=0, bit 7 with TMS=1 (Exit1-DR per IEEE 1149.1!)\n    clr_isr\n    movl r1, 7\njtag_last_bits:\n    nop              side 0x0 [3]\n    shift_in 1, 0, 3 side 0x1 [3]\n    djnz r1, jtag_last_bits\n    nop              side 0x2 [3] ; TMS=1 on last shift bit -> Exit1-DR!\n    shift_in 1, 0, 3 side 0x3 [3]\n    push\n\n    ; Update-DR (TMS=1)\n    nop side 0x2 [3]\n    nop side 0x3 [3]\n\n    ; Run-Test/Idle (TMS=0)\n    nop side 0x0 [3]\n    nop side 0x1 [3]\n    nop side 0x0\n    halt\n"
    },
    {
      "id": "knx_tp_tx",
      "flagship": false,
      "category": "Industrial / Fieldbus / Telecom",
      "description": "KNX TP1 Twisted-Pair TX \u2014 Active Dominant Pulse (1/3 bit) + Idle Recessive",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 21,
      "timings": [
        {
          "name": "knx_tp_pulse",
          "spec": "exact=20"
        }
      ],
      "asm": "; KNX TP1 Twisted-Pair TX \u2014 Active Dominant Pulse (1/3 bit) + Idle Recessive\n; Pin 0: TP TX (1=active pulse). Scaled 60c/bit (20c pulse + 40c idle) @ 60 MHz.\n.lane 2\n.clock_hz 60000000\n\n    pin_set 0 [7]\nknx_next:\n    btx_ne knx_go\n    pin_set 0\n    halt\nknx_go:\n    pull\n    movl r1, 8\nknx_bl:\n    shift_peek r0, 0\n    andi r0, 1\n    bnz knx_one\n    ; Dominant 0: 20c pulse + 40c rest\n    .timing_begin knx_tp_pulse exact=20\n    pin_set 1 [19]\n    .timing_end knx_tp_pulse\n    pin_set 0 [19]\n    nop       [19]\n    jmp knx_adv\nknx_one:\n    ; Recessive 1: 60c idle\n    pin_set 0 [29]\n    nop       [29]\nknx_adv:\n    mov r0, osr\n    movl r2, 1\n    shr r0, r2\n    mov osr, r0\n    djnz r1, knx_bl\n    jmp knx_next\n"
    },
    {
      "id": "lin_break_detect",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "LIN 2.x Break + Sync Field Detector \u2014 Measures dominant break width -> RX FIFO",
      "lane": 4,
      "clock_hz": 60000000,
      "instr_count": 11,
      "timings": [
        {
          "name": "lin_break_guard",
          "spec": "exact=4"
        }
      ],
      "asm": "; LIN 2.x Break + Sync Field Detector \u2014 Measures dominant break width -> RX FIFO\n; Pin 2: LIN bus input (idle high). Rejects runt pulses < 20c via trap 0xE3.\n.lane 4\n.clock_hz 60000000\n\n    wait_edge 2, 1             ; falling edge starts dominant break\n    wait_edge 2, 0             ; rising edge ends break -> edge_delta!\n    mov r0, edge_delta\n    mov r3, r0\n    movl r2, 20\n    sub r0, r2\n    bc lb_bad\n    .timing_begin lin_break_guard exact=4\n    nop [3]\n    .timing_end lin_break_guard\n    push_rs r3\n    halt\nlb_bad:\n    trap 0xE3\n"
    },
    {
      "id": "lin_commander",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "LIN 2.x Commander \u2014 13-bit Break + Sync (0x55) + PID + Payload + Classic Checksum",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 44,
      "timings": [
        {
          "name": "lin_break_bit",
          "spec": "exact=30"
        },
        {
          "name": "lin_bit",
          "spec": "exact=60"
        }
      ],
      "asm": "; LIN 2.x Commander \u2014 13-bit Break + Sync (0x55) + PID + Payload + Classic Checksum\n; Pin 0: LIN bus (open-drain; scaled cleanly to 60 cyc/bit @ 60 MHz = 1 Mbaud equivalent)\n; TX FIFO: [pid] [data0] ... (computes inverted sum-mod-255 checksum)\n.lane 0\n.clock_hz 60000000\n\n    cfg_od 0x01\n    pin_set_bit 0, 1 [15]\n    ; 13-bit Break (13 * 30 = 390 cyc) + 1-bit delimiter\n    movl r1, 13\nlin_brk:\n    .timing_begin lin_break_bit exact=30\n    pin_set_bit 0, 0 [28]      ; 29 cyc\n    djnz r1, lin_brk           ; 1 cyc -> 30 cyc/bit exact!\n    .timing_end lin_break_bit\n    pin_set_bit 0, 1 [29]      ; break delimiter\n\n    ; Sync byte 0x55\n    movl r0, 0x55\n    movl r3, 0                 ; checksum accumulator\n    call lin_tx_byte\n    ; PID byte\n    pull_rd r0\n    call lin_tx_byte\nlin_data_loop:\n    btx_ne lin_have_data\n    jmp lin_send_chk\nlin_have_data:\n    pull_rd r0\n    add r3, r0\n    movl r2, 0xFF\n    and r3, r2\n    call lin_tx_byte\n    jmp lin_data_loop\nlin_send_chk:\n    mov r0, r3\n    xori r0, 0xFF\n    call lin_tx_byte\n    pin_set_bit 0, 1\n    halt\n\nlin_tx_byte:\n    mov osr, r0\n    .timing_begin lin_bit exact=60\n    pin_set_bit 0, 0 [29]      ; 30 cyc start\n    nop              [29]      ; 30 cyc -> 60 cyc exact\n    .timing_end lin_bit\n    movl r1, 8\nlin_bl:\n    shift_peek r0, 0\n    andi r0, 1\n    bnz lin_b1\n    pin_set_bit 0, 0 [29]\n    nop              [22]\n    jmp lin_bnext\nlin_b1:\n    pin_set_bit 0, 1 [29]\n    nop              [22]\nlin_bnext:\n    mov r0, osr\n    movl r2, 1\n    shr r0, r2\n    mov osr, r0\n    djnz r1, lin_bl\n    pin_set_bit 0, 1 [29]\n    nop              [29]\n    ret\n"
    },
    {
      "id": "lin_responder",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "LIN 2.x Responder \u2014 Break detect + 0x55 Auto-Baud + PID capture -> RX FIFO",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 24,
      "timings": [],
      "asm": "; LIN 2.x Responder \u2014 Break detect + 0x55 Auto-Baud + PID capture -> RX FIFO\n; Pin 2: LIN RX. Measures exact bit period from 0x55 sync byte edge_delta.\n.lane 1\n.clock_hz 60000000\n\n    ; Wait for Break (long dominant low) then rising delimiter\n    wait_edge 2, 1\n    wait_edge 2, 0\n    ; Measure 1 bit period on 0x55 sync byte (start falling -> bit0 rising)\n    wait_edge 2, 1\n    wait_edge 2, 0\n    mov r0, edge_delta\n    push_rs r0                 ; report measured bit period\n    ; Skip remainder of 0x55 sync byte (bits 1..7 + stop bit) cleanly\n    sync_dl 0\n    add_dl 30\n    movl r1, 8\n    loop_set r1, linr_skip\nlinr_skip:\n    add_dl 60\n    wait_at\n    ; Capture PID byte (at nominal 60 cyc/bit)\n    clr_isr\n    wait_edge 2, 1\n    sync_dl 0\n    add_dl 30\n    add_dl 60\n    movl r1, 8\n    loop_set r1, linr_end\n    wait_at\n    shift_in 1, 0, 2\nlinr_end:\n    add_dl 60\n    push\n    halt\n"
    },
    {
      "id": "m_bus_tx",
      "flagship": false,
      "category": "Industrial / Fieldbus / Telecom",
      "description": "EN 13757-2 M-Bus Wired Master TX \u2014 8E1 Current-Loop Mark/Space",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 12,
      "timings": [
        {
          "name": "m_bus_bit",
          "spec": "exact=30"
        }
      ],
      "asm": "; EN 13757-2 M-Bus Wired Master TX \u2014 8E1 Current-Loop Mark/Space\n; Pin 0: M-Bus TX (idle mark=1). 30c/bit exact @ 60 MHz.\n.lane 0\n.clock_hz 60000000\n\n    pin_set 1 [7]\nmb_n:\n    btx_ne mb_g\n    pin_set 1\n    halt\nmb_g:\n    pull\n    .timing_begin m_bus_bit exact=30\n    pin_set 0 [29]\n    .timing_end m_bus_bit\n    movl r1, 8\n    loop_set r1, mb_e\n    shift_out 1, 0 [14]\nmb_e:\n    nop            [14]\n    pin_set 1 [29]             ; even-parity/stop guard\n    jmp mb_n\n"
    },
    {
      "id": "max7219_tx",
      "flagship": false,
      "category": "Display / Sensor / Mem / Auth",
      "description": "MAX7219 8x8 LED Matrix Driver TX \u2014 16-bit Frame (Addr + Data) + CS Latch",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 12,
      "timings": [
        {
          "name": "max7219_bit",
          "spec": "exact=8"
        }
      ],
      "asm": "; MAX7219 8x8 LED Matrix Driver TX \u2014 16-bit Frame (Addr + Data) + CS Latch\n; Pin 0: DIN, Pin 1 (side): CLK, Pin 2 (or 0x04): LOAD/CS_N.\n.lane 0\n.clock_hz 60000000\n\n    pin_set 0x04 [3]           ; LOAD high\n    pin_set 0x00 [3]           ; LOAD low\nm7_n:\n    btx_ne m7_g\n    pin_set 0x04 [7]           ; latch pulse!\n    pin_set 0x00 [3]\n    halt\nm7_g:\n    pull\n    movl r1, 8\n    loop_set r1, m7_e\n    .timing_begin max7219_bit exact=8\n    shift_out 1, 1 side 0x0 [3]\nm7_e:\n    nop            side 0x1 [3]\n    .timing_end max7219_bit\n    jmp m7_n\n"
    },
    {
      "id": "mdio_c22_master",
      "flagship": false,
      "category": "High-Speed / Net",
      "description": "IEEE 802.3 Clause 22 MDIO Master \u2014 Preamble + ST/OP/PHYAD/REGAD + TA + 16-bit Data",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 16,
      "timings": [
        {
          "name": "mdio_bit",
          "spec": "exact=20"
        }
      ],
      "asm": "; IEEE 802.3 Clause 22 MDIO Master \u2014 Preamble + ST/OP/PHYAD/REGAD + TA + 16-bit Data\n; Pin 0: MDIO, Pin 1 (side-set): MDC (20 cyc/bit exact @ 60 MHz = 3 MHz scaled).\n; TX FIFO: [hi_hdr] [lo_hdr] [data_hi] [data_lo] (32-bit Clause 22 write frame)\n.lane 3\n.clock_hz 60000000\n\n    pin_set 0x01 [7]\n    ; 32-bit preamble of 1s (4 bytes)\n    movl r3, 4\nmd_pre:\n    osr_imm 0xFF\n    call md_tx_byte\n    djnz r3, md_pre\n\n    ; Stream 4 frame bytes (ST+OP+PHY+REG, TA+DATA)\n    movl r3, 4\nmd_body:\n    pull\n    call md_tx_byte\n    djnz r3, md_body\n    pin_set 0x01\n    halt\n\nmd_tx_byte:\n    movl r1, 8\n    loop_set r1, md_bit_end\n    .timing_begin mdio_bit exact=20\n    shift_out 1, 1 side 0x0 [9] ; 10 cyc MDC=0\nmd_bit_end:\n    nop            side 0x1 [9] ; 10 cyc MDC=1 -> 20 cyc/bit exact!\n    .timing_end mdio_bit\n    ret\n"
    },
    {
      "id": "meta_self_synth",
      "flagship": true,
      "category": "Mealy4 / Meta-Lane",
      "description": "Chronos-6 Showcase: Zero-Host Autonomous On-Chip Meta-Lane Self-Synthesizer",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 45,
      "timings": [],
      "asm": "; Chronos-6 Showcase: Zero-Host Autonomous On-Chip Meta-Lane Self-Synthesizer\n; Runs on Lane 0 with Host SPI CS_N = 1 forever!\n;   1. Measures incoming external wire half-period on pin_in[2] (ui_in[3]) via wait_edge + DELTA\n;   2. Tracks previous period in OSR so unchanged wire frequency never re-halts Lane 1!\n;   3. On change, dynamically synthesizes a 3-word exact-period square-wave program for Lane 1\n;   4. Halts & resets Lane 1 via Meta-Lane CSR port (XBAR dst=5)\n;   5. Streams synthesized 32-bit Chronos words into Lane 1 SRAM (XBAR dst=6/7)\n;   6. Atomically restarts Lane 1 with 0-cycle jitter on peer Lanes 2 & 3!\n\n.lane 0\n.clock_hz 60000000\n\n    movl r3, 9              ; Constant shift amount (delay field sits at bits [13:9])\n    movl r0, 0\n    mov osr, r0             ; Last synthesized half-period = 0 (forces initial synth)\nloop:\n    ; Measure exact high half-period (rising -> falling) on dedicated ui_in[3] (pin_in[2])\n    wait_edge 2, 0\n    wait_edge 2, 1\n    mov r0, DELTA           ; r0 = measured half-period in clock cycles (e.g. 6c or 10c)\n\n    ; Skip noise/glitches (half_period < 3 -> can't form delay_lo = hp - 2)\n    cmpi r0, 3\n    bc loop\n\n    ; Skip re-synthesis if wire half-period is unchanged!\n    mov r1, osr\n    cmp r0, r1\n    bz loop\n    mov osr, r0             ; Record new half-period\n\n    ; Compute HIGH delay = r0 - 1, LOW delay = r0 - 2 (accounts for 1c jmp 0)\n    mov r1, r0\n    subi r1, 1              ; d_hi = half_period - 1\n    mov r2, r1\n    subi r2, 1              ; d_lo = half_period - 2\n\n    ; Synthesize Word 0: OP_PIN_OP SUB_PIN_SET delay=d_hi imm9=1  (0x1000_0001 | (d_hi << 9))\n    shl r1, r3\n    ori r1, 1\n\n    ; Synthesize Word 1: OP_PIN_OP SUB_PIN_SET delay=d_lo imm9=0  (0x1000_0000 | (d_lo << 9))\n    shl r2, r3\n\n    ; Step 1: Halt Lane 1 (META_CTRL: clear=0x02 -> [9:5]=0x02 => 0x1040)\n    movl r0, 0x40\n    movh r0, 0x10\n    xbar_send 5, r0\n\n    ; Step 2: Pulse Lane 1 reset (assert 0x2002, deassert 0x2000) -> PC=0, clean state\n    movl r0, 0x02\n    movh r0, 0x20\n    xbar_send 5, r0\n    movl r0, 0x00\n    movh r0, 0x20\n    xbar_send 5, r0\n\n    ; Step 3: Select target Lane 1, SRAM addr 0 (0x0100)\n    movl r0, 0x00\n    movh r0, 0x01\n    xbar_send 5, r0\n\n    ; Step 4: Write Word 0 (pin_set 1 [d_hi]) via META_LO (dst=6) + META_HI_COMMIT (dst=7)\n    xbar_send 6, r1\n    movl r0, 0x00\n    movh r0, 0x10\n    xbar_send 7, r0\n\n    ; Step 5: Write Word 1 (pin_set 0 [d_lo])\n    xbar_send 6, r2\n    xbar_send 7, r0\n\n    ; Step 6: Write Word 2 (jmp 0 = 0xB000_0000)\n    movl r0, 0x00\n    xbar_send 6, r0\n    movh r0, 0xB0\n    xbar_send 7, r0\n\n    ; Step 7: Atomically start Lane 1 (META_CTRL: set=0x02 => 0x1002)\n    movl r0, 0x02\n    movh r0, 0x10\n    xbar_send 5, r0\n\n    ; Track autonomously forever!\n    jmp loop\n"
    },
    {
      "id": "microwire_93c46",
      "flagship": false,
      "category": "Display / Sensor / Mem / Auth",
      "description": "MICROWIRE 93C46 Serial EEPROM Master TX \u2014 Active-High CS + Start Bit + Cmd",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 13,
      "timings": [
        {
          "name": "microwire_bit",
          "spec": "exact=8"
        }
      ],
      "asm": "; MICROWIRE 93C46 Serial EEPROM Master TX \u2014 Active-High CS + Start Bit + Cmd\n; Pin 0: DI, Pin 1 (side): SK, Pin 2: DO (MISO), Pin 3: CS (active HIGH!).\n.lane 2\n.clock_hz 60000000\n\n    pin_set 0x00 [3]\n    pin_set 0x08 [3]           ; CS high!\n    ; Emit mandatory '1' start bit\n    pin_set 0x09 side 0x0 [3]\n    nop          side 0x1 [3]\nmw_n:\n    btx_ne mw_g\n    pin_set 0x00 [3]           ; drop CS\n    halt\nmw_g:\n    pull\n    movl r1, 8\n    loop_set r1, mw_e\n    .timing_begin microwire_bit exact=8\n    shift_out 1, 1 side 0x0 [3]\nmw_e:\n    nop            side 0x1 [3]\n    .timing_end microwire_bit\n    jmp mw_n\n"
    },
    {
      "id": "midi_tx",
      "flagship": false,
      "category": "Audio / Display / LED",
      "description": "MIDI 31.25 kbaud 8N1 Serial TX (Scaled 100 cyc/bit exact @ 60 MHz for fast verification)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 20,
      "timings": [
        {
          "name": "midi_bit",
          "spec": "exact=100"
        }
      ],
      "asm": "; MIDI 31.25 kbaud 8N1 Serial TX (Scaled 100 cyc/bit exact @ 60 MHz for fast verification)\n; Pin 0: TX (idle high). Streams 3-byte MIDI messages from TX FIFO.\n.lane 0\n.clock_hz 60000000\n\n    pin_set 1 [15]\nmidi_next:\n    btx_ne midi_have\n    pin_set 1\n    halt\nmidi_have:\n    pull\n    ; Start bit = 100 cyc exact\n    .timing_begin midi_bit exact=100\n    pin_set 0 [31]\n    nop       [31]\n    nop       [31]\n    nop       [3]\n    .timing_end midi_bit\n    movl r1, 8\nmidi_bl:\n    shift_out 1, 0 [31]\n    nop            [31]\n    nop            [31]\n    nop            [2]\n    djnz r1, midi_bl\n    pin_set 1      [31]\n    nop            [31]\n    nop            [31]\n    nop            [3]\n    jmp midi_next\n"
    },
    {
      "id": "mil1553_bc",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "MIL-STD-1553B Bus Controller TX \u2014 3-Bit Command Sync + 16-Bit Diff Manchester + Odd Parity",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 38,
      "timings": [
        {
          "name": "mil1553_sync_hi",
          "spec": "exact=90"
        },
        {
          "name": "mil1553_half",
          "spec": "exact=30"
        }
      ],
      "asm": "; MIL-STD-1553B Bus Controller TX \u2014 3-Bit Command Sync + 16-Bit Diff Manchester + Odd Parity\n; Pin 0/1: Differential TXP/TXN (1 Mbps @ 60 MHz = 60 cyc/bit, 30 cyc/half-bit exact!)\n; TX FIFO: [word_hi] [word_lo]\n.lane 0\n.clock_hz 60000000\n\n    pin_set 0x00 [5]\n    ; 3-bit Command Sync: HIGH 1.5 bits (90c), LOW 1.5 bits (90c)\n    .timing_begin mil1553_sync_hi exact=90\n    pin_set 0x01 [29]\n    nop          [29]\n    nop          [29]\n    .timing_end mil1553_sync_hi\n    pin_set 0x02 [29]\n    nop          [29]\n    nop          [29]\n\n    ; Compute odd parity across 16-bit word using 1-bit GF(2) LFSR!\n    movl r0, 1\n    crc_poly_lo r0\n    crc_seed_lo r0\n    crc_cfg 1, 0\n\n    movl r3, 2\nm15_byte:\n    pull\n    movl r1, 8\nm15_bit:\n    shift_peek r0, 1\n    crc_step r0\n    andi r0, 1\n    bnz m15_one\n    ; Logical 0: LOW->HIGH Manchester\n    .timing_begin mil1553_half exact=30\n    pin_set 0x02 [29]\n    .timing_end mil1553_half\n    pin_set 0x01 [29]\n    jmp m15_adv\nm15_one:\n    ; Logical 1: HIGH->LOW Manchester\n    pin_set 0x01 [29]\n    pin_set 0x02 [29]\nm15_adv:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, m15_bit\n    djnz r3, m15_byte\n\n    ; Odd parity bit\n    crc_rd_lo r0\n    andi r0, 1\n    bnz m15_p1\n    pin_set 0x02 [29]\n    pin_set 0x01 [29]\n    jmp m15_done\nm15_p1:\n    pin_set 0x01 [29]\n    pin_set 0x02 [29]\nm15_done:\n    pin_set 0x00\n    halt\n"
    },
    {
      "id": "mlt3_100basetx_tx",
      "flagship": true,
      "category": "Mealy4 / Meta-Lane",
      "description": "Chronos-6 Showcase: 100BASE-TX MLT-3 4-State Mealy Encoder",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 19,
      "timings": [
        {
          "name": "mlt3_step",
          "spec": "exact=4"
        },
        {
          "name": "mlt3_hi",
          "spec": "exact=4"
        },
        {
          "name": "mlt3_lo",
          "spec": "exact=4"
        }
      ],
      "asm": "; Chronos-6 Showcase: 100BASE-TX MLT-3 4-State Mealy Encoder\n; Uses unlocked 4-state Mealy LUT16 = 0x7866 (0 -> + -> 0 -> - on '1', hold on '0').\n; Drives 2-bit MLT-3 phase symbol on {pin_out[1], pin_out[0]} = {state_hi, prev_state}.\n; Zero RTL edits beyond the universal 4-state Mealy LUT16!\n\n.lane 0\n.clock_hz 60000000\n\n    movl r0, 0x66\n    movh r0, 0x78\n    cfg_lut r0              ; Unlock 4-state Mealy MLT-3 (16'h7866)\n    pin_oe 0x03\n    pin_set 0x00\n    rlc_clr                 ; Reset phase {state_hi, prev_state} = 00\n    pull\n    movl r1, 8              ; 8 data bits MSB-first\n    loop_set r1, bit_end\n\n.timing_begin mlt3_step exact=4\n    shift_out_lut 1, 0      ; Drive pin0 = next_prev, update state_hi = next_state_hi\n    ld_rlc r2               ; r2[4] = line_s1_q (MLT-3 phase bit 1)\n    andi r2, 0x10\n    bz hi_zero\n.timing_end mlt3_step\n.timing_begin mlt3_hi exact=4\n    pin_set_bit 1, 1 [2]\n    jmp bit_end\n.timing_end mlt3_hi\nhi_zero:\n.timing_begin mlt3_lo exact=4\n    pin_set_bit 1, 0 [2]\n    nop\n.timing_end mlt3_lo\nbit_end:\n    nop\n\n    halt\n"
    },
    {
      "id": "modbus_rtu_rx",
      "flagship": true,
      "category": "Automotive / Industrial",
      "description": "Modbus RTU Frame RX \u2014 8N1 + Inline Hardware CRC-16/Modbus Check (trap 0xB1 on bad CRC)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 27,
      "timings": [],
      "asm": "; Modbus RTU Frame RX \u2014 8N1 + Inline Hardware CRC-16/Modbus Check (trap 0xB1 on bad CRC)\n; Pin 2: RX. TX FIFO byte = total frame bytes including 2 CRC bytes.\n.lane 1\n.clock_hz 60000000\n\n    movl r0, 0x01\n    movh r0, 0xA0\n    crc_poly_lo r0\n    movl r0, 0xFF\n    movh r0, 0xFF\n    crc_seed_lo r0\n    crc_cfg 16, 1\n\n    pull_rd r3                 ; total byte count incl. 2 CRC bytes\nmbrx_byte:\n    clr_isr\n    wait_edge 2, 1\n    sync_dl 0\n    add_dl 30\n    add_dl 60\n    movl r1, 8\n    loop_set r1, mbrx_bit\n    wait_at\n    shift_in_crc 0, 2          ; LSB-first + inline HW CRC-16!\nmbrx_bit:\n    add_dl 60\n    push\n    wait_at\n    djnz r3, mbrx_byte\n    crc_rd_lo r0\n    bnz mbrx_bad_crc\n    movl r0, 0x01\n    push_rs r0\n    halt\nmbrx_bad_crc:\n    trap 0xB1\n"
    },
    {
      "id": "modbus_rtu_tx",
      "flagship": true,
      "category": "Automotive / Industrial",
      "description": "Modbus RTU Frame TX \u2014 8N1 + Inline Hardware CRC-16/Modbus (poly=0x8005, seed=0xFFFF)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 36,
      "timings": [
        {
          "name": "modbus_bit",
          "spec": "exact=60"
        }
      ],
      "asm": "; Modbus RTU Frame TX \u2014 8N1 + Inline Hardware CRC-16/Modbus (poly=0x8005, seed=0xFFFF)\n; Pin 0: TX (idle high). Streams TX FIFO bytes then appends exact 2-byte CRC-16/Modbus.\n.lane 0\n.clock_hz 60000000\n\n    pin_set 1 [15]\n    ; Configure standard reflected CRC-16/Modbus (poly=0xA001, seed=0xFFFF, reflect=1)\n    movl r0, 0x01\n    movh r0, 0xA0\n    crc_poly_lo r0\n    movl r0, 0xFF\n    movh r0, 0xFF\n    crc_seed_lo r0\n    crc_cfg 16, 1\n\nmb_next_byte:\n    pull\n    ; Start bit (60 cyc exact)\n    .timing_begin modbus_bit exact=60\n    pin_set 0 [29]\n    nop       [29]\n    .timing_end modbus_bit\n    movl r1, 8\n    loop_set r1, mb_bit_end\n    shift_out_raw_crc 0 [28]   ; LSB-first + inline HW CRC-16!\nmb_bit_end:\n    nop                 [30]\n    pin_set 1           [29]\n    nop                 [28]\n    btx_ne mb_next_byte\n\n    ; Append CRC-16 low byte then high byte (LSB-first)\n    crc_rd_lo r3\n    mov osr, r3\n    call mb_tx_raw_osr\n    movl r2, 8\n    shr r3, r2\n    mov osr, r3\n    call mb_tx_raw_osr\n    pin_set 1\n    halt\n\nmb_tx_raw_osr:\n    pin_set 0 [29]\n    nop       [29]\n    movl r1, 8\n    loop_set r1, mbr_end\n    shift_out 1, 0 [28]\nmbr_end:\n    nop            [30]\n    pin_set 1      [29]\n    nop            [29]\n    ret\n"
    },
    {
      "id": "nec_ir_rx",
      "flagship": false,
      "category": "Motor / IR / Control",
      "description": "NEC Infrared Protocol RX \u2014 Edge-Delta Pulse-Distance Decoder",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 12,
      "timings": [],
      "asm": "; NEC Infrared Protocol RX \u2014 Edge-Delta Pulse-Distance Decoder\n; Pin 2: IR demodulated input. Records pulse space durations into RX FIFO for decoding.\n.lane 1\n.clock_hz 60000000\n\n    pull_rd r3                 ; number of bits to capture (0 -> 8)\n    bnz nir_ok\n    movl r3, 8\nnir_ok:\n    ; Wait for AGC rising/falling preamble\n    wait_edge 2, 0\n    wait_edge 2, 1\n    wait_edge 2, 0             ; end of AGC space\nnir_bit:\n    wait_edge 2, 1             ; end of mark\n    wait_edge 2, 0             ; end of space -> edge_delta = space width!\n    mov r0, edge_delta\n    push_rs r0\n    djnz r3, nir_bit\n    halt\n"
    },
    {
      "id": "nec_ir_tx",
      "flagship": false,
      "category": "Motor / IR / Control",
      "description": "NEC Infrared Protocol TX \u2014 32-bit Pulse-Distance Frame (addr, ~addr, cmd, ~cmd)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 38,
      "timings": [
        {
          "name": "nec_unit",
          "spec": "exact=20"
        }
      ],
      "asm": "; NEC Infrared Protocol TX \u2014 32-bit Pulse-Distance Frame (addr, ~addr, cmd, ~cmd)\n; Pin 0: IR envelope output (scaled 1 unit = 20 cyc @ 60 MHz):\n;   AGC burst = 16u (320c), Space = 8u (160c), Mark = 1u (20c),\n;   Bit 0 space = 1u (20c), Bit 1 space = 3u (60c).\n; TX FIFO: [addr] [cmd] (automatically emits inverted bytes!)\n.lane 0\n.clock_hz 60000000\n\n    pin_set 0 [7]\n    ; AGC leader: 16 * 20c = 320c high, 8 * 20c = 160c low\n    movl r1, 16\nnec_agc:\n    .timing_begin nec_unit exact=20\n    pin_set 1 [18]             ; 19 cyc\n    djnz r1, nec_agc           ; 1 cyc -> 20 cyc exact!\n    .timing_end nec_unit\n    movl r1, 8\nnec_spc:\n    pin_set 0 [18]\n    djnz r1, nec_spc\n\n    pull_rd r2                 ; addr\n    pull_rd r3                 ; cmd\n    mov r0, r2\n    call nec_tx_byte\n    mov r0, r2\n    xori r0, 0xFF\n    call nec_tx_byte\n    mov r0, r3\n    call nec_tx_byte\n    mov r0, r3\n    xori r0, 0xFF\n    call nec_tx_byte\n    ; Trailing stop mark (20c)\n    pin_set 1 [19]\n    pin_set 0\n    halt\n\nnec_tx_byte:\n    mov osr, r0\n    movl r1, 8\nnec_bl:\n    pin_set 1 [19]             ; 1u mark (20c)\n    shift_peek r0, 0           ; LSB-first\n    andi r0, 1\n    bnz nec_one\n    pin_set 0 [19]             ; 1u space (20c)\n    jmp nec_adv\nnec_one:\n    pin_set 0 [29]\n    nop       [29]             ; 3u space (60c)\nnec_adv:\n    mov r0, osr\n    movl r2, 1\n    shr r0, r2\n    mov osr, r0\n    djnz r1, nec_bl\n    ret\n"
    },
    {
      "id": "nmea0183_tx",
      "flagship": false,
      "category": "Automotive / Avionics / Space",
      "description": "NMEA 0183 Marine GPS Sentence TX \u2014 8N1 with XOR Checksum appended",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 19,
      "timings": [
        {
          "name": "nmea0183_bit",
          "spec": "exact=20"
        }
      ],
      "asm": "; NMEA 0183 Marine GPS Sentence TX \u2014 8N1 with XOR Checksum appended\n; Pin 0: TX (idle high). Streams TX FIFO bytes then appends XOR checksum byte.\n.lane 0\n.clock_hz 60000000\n\n    pin_set 1 [7]\n    movl r2, 0                 ; running XOR checksum\nnm_n:\n    btx_ne nm_g\n    ; Append computed XOR checksum byte\n    mov osr, r2\n    call nm_tx\n    pin_set 1\n    halt\nnm_g:\n    pull\n    mov r0, osr\n    xor r2, r0\n    call nm_tx\n    jmp nm_n\nnm_tx:\n    .timing_begin nmea0183_bit exact=20\n    pin_set 0 [19]\n    .timing_end nmea0183_bit\n    movl r1, 8\n    loop_set r1, nm_e\n    shift_out 1, 0 [9]\nnm_e:\n    nop [9]\n    pin_set 1 [19]\n    ret\n"
    },
    {
      "id": "onewire_master",
      "flagship": true,
      "category": "Core Serial",
      "description": "Dallas/Maxim 1-Wire Master \u2014 Strictly Open-Drain!",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 57,
      "timings": [
        {
          "name": "onewire_slot",
          "spec": "exact=60"
        }
      ],
      "asm": "; Dallas/Maxim 1-Wire Master \u2014 Strictly Open-Drain!\n; Pin 0: DQ (strictly open-drain: 0 = pull low, 1 = release hi-Z)\n; Features: Reset pulse + Presence Detect (trap 0x11 if no device), Write 0x33 Read ROM,\n;           Read 4 ROM bytes + inline Maxim CRC-8 (poly=0x31, seed=0), push bytes + CRC status.\n; Note: Scaled cleanly for fast cycle-accurate verification (1 slot = 60 cyc @ 60 MHz = 1 us unit).\n.lane 0\n.clock_hz 60000000\n\n    cfg_od 0x01                ; pin 0 (DQ) strictly open-drain!\n    pin_set_bit 0, 1           ; idle released\n\n    ; Initialize Maxim 1-Wire CRC-8 (reflected 0x8C -> rev8 = 0x31, seed = 0x00)\n    movl r0, 0x31\n    crc_poly_lo r0\n    movl r0, 0x00\n    crc_seed_lo r0\n    crc_cfg 8, 0\n\n    ; --- Reset pulse (pull low 180 cyc) + release + sample Presence ---\n    pin_set_bit 0, 0 [29]\n    nop [29]\n    nop [29]\n    nop [29]\n    nop [29]\n    nop [29]\n    pin_set_bit 0, 1 [19]      ; release DQ, wait 20 cyc for presence pulse\n    pin_get r0, 0              ; slave pulls DQ LOW (0) if present!\n    nop [29]\n    movl r1, 1\n    and r0, r1\n    bnz ow_no_presence\n\n    ; --- Write command byte 0x33 (Read ROM) LSB-first (60 cyc/slot) ---\n    osr_imm 0x33\n    movl r1, 8\now_wr_loop:\n    shift_peek r0, 0\n    movl r2, 1\n    and r0, r2\n    bnz ow_wr_one\n    ; Write 0 slot: low 50 cyc, release 10 cyc\n    pin_set_bit 0, 0 [29]\n    nop              [19]\n    pin_set_bit 0, 1 [9]\n    jmp ow_wr_next\now_wr_one:\n    ; Write 1 slot: low 6 cyc, release 54 cyc\n    pin_set_bit 0, 0 [5]\n    pin_set_bit 0, 1 [29]\n    nop              [23]\now_wr_next:\n    ; Advance OSR LSB-first via ALU\n    mov r0, osr\n    movl r2, 1\n    shr r0, r2\n    mov osr, r0\n    djnz r1, ow_wr_loop\n\n    ; --- Read 4 ROM bytes + 1 CRC-8 byte LSB-first (inline Maxim CRC-8!) ---\n    movl r3, 5\now_rd_byte:\n    clr_isr\n    movl r1, 8\now_rd_bit:\n    .timing_begin onewire_slot exact=60\n    pin_set_bit 0, 0 [3]       ; 4 cyc: master initiates read slot\n    pin_set_bit 0, 1 [11]      ; 12 cyc: release DQ, settle\n    shift_in_crc 0, 0 [14]     ; 15 cyc: sample DQ + step inline Maxim CRC-8!\n    nop [28]                   ; 29 cyc -> 60 cyc/slot exact!\n    .timing_end onewire_slot\n    djnz r1, ow_rd_bit\n    push\n    djnz r3, ow_rd_byte\n\n    ; Check CRC-8 residue (0x00 if valid!)\n    crc_rd_lo r0\n    andi r0, 0xFF\n    bnz ow_crc_bad\n    movl r0, 0x01\n    push_rs r0\n    halt\n\now_crc_bad:\n    movl r0, 0x00\n    push_rs r0\n    halt\n\now_no_presence:\n    trap 0x11\n"
    },
    {
      "id": "opentherm_tx",
      "flagship": false,
      "category": "Consumer / Home / RC / IR",
      "description": "OpenTherm Boiler Control TX \u2014 32-bit Manchester + Even Parity",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 23,
      "timings": [
        {
          "name": "opentherm_half",
          "spec": "exact=20"
        }
      ],
      "asm": "; OpenTherm Boiler Control TX \u2014 32-bit Manchester + Even Parity\n; Pin 0: Current-loop TX. Half-bit = 20c exact @ 60 MHz.\n.lane 3\n.clock_hz 60000000\n\n    pin_set 0 [7]\n    ; Start bit '1' (0->1)\n    pin_set 0 [19]\n    pin_set 1 [19]\not_n:\n    btx_ne ot_g\n    ; Stop bit '1'\n    pin_set 0 [19]\n    pin_set 1 [19]\n    pin_set 0\n    halt\not_g:\n    pull\n    movl r1, 8\not_b:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz ot_1\n    .timing_begin opentherm_half exact=20\n    pin_set 1 [19]\n    .timing_end opentherm_half\n    pin_set 0 [19]\n    jmp ot_a\not_1:\n    pin_set 0 [19]\n    pin_set 1 [19]\not_a:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, ot_b\n    jmp ot_n\n"
    },
    {
      "id": "pps_sync_gen",
      "flagship": false,
      "category": "Timing / LFSR / Meta",
      "description": "Precision 1-PPS Timing Reference Pulse Generator \u2014 N-Pulse Exact Train",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 9,
      "timings": [
        {
          "name": "pps_pulse",
          "spec": "exact=20"
        }
      ],
      "asm": "; Precision 1-PPS Timing Reference Pulse Generator \u2014 N-Pulse Exact Train\n; Pin 0: PPS output. TX FIFO optional pulse count (default 4).\n.lane 2\n.clock_hz 60000000\n\n    pin_set 0 [7]\n    pull_rd r3\n    bnz pp_lp\n    movl r3, 4\npp_lp:\n    .timing_begin pps_pulse exact=20\n    pin_set 1 [19]\n    .timing_end pps_pulse\n    pin_set 0 [29]\n    nop       [9]\n    djnz r3, pp_lp\n    halt\n"
    },
    {
      "id": "prbs7_lfsr_tx",
      "flagship": false,
      "category": "Timing / LFSR / Meta",
      "description": "PRBS-7 BERT Pseudorandom Pattern Generator TX \u2014 Inline HW LFSR (x^7+x^6+1)",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 20,
      "timings": [
        {
          "name": "prbs7_bit",
          "spec": "exact=6"
        }
      ],
      "asm": "; PRBS-7 BERT Pseudorandom Pattern Generator TX \u2014 Inline HW LFSR (x^7+x^6+1)\n; Pin 0: NRZ PRBS-7 stream. TX FIFO optional bit count (default 32).\n.lane 3\n.clock_hz 60000000\n\n    pin_set 0 [7]\n    movl r0, 0x41              ; poly x^7+x^6+1 (bits 6 & 0)\n    crc_poly_lo r0\n    movl r0, 0x7F              ; non-zero seed\n    crc_seed_lo r0\n    crc_cfg 7, 0\n    pull_rd r3\n    bnz pr_lp\n    movl r3, 32\npr_lp:\n    crc_rd_lo r0\n    andi r0, 1\n    crc_step r0\n    bnz pr_1\n    .timing_begin prbs7_bit exact=6\n    pin_set 0 [5]\n    .timing_end prbs7_bit\n    jmp pr_a\npr_1:\n    pin_set 1 [5]\npr_a:\n    djnz r3, pr_lp\n    crc_rd_lo r0\n    push_rs r0\n    halt\n"
    },
    {
      "id": "profibus_dp_tx",
      "flagship": false,
      "category": "Industrial / Fieldbus / Telecom",
      "description": "PROFIBUS-DP Fieldbus TX \u2014 RS-485 8E1 (even parity) + DE transceiver enable",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 30,
      "timings": [
        {
          "name": "profibus_dp_bit",
          "spec": "exact=40"
        }
      ],
      "asm": "; PROFIBUS-DP Fieldbus TX \u2014 RS-485 8E1 (even parity) + DE transceiver enable\n; Pin 0: TXD, Pin 1: DE (active high while transmitting). 40 cyc/bit exact @ 60 MHz.\n.lane 0\n.clock_hz 60000000\n\n    pin_set 0x01 [7]           ; idle high, DE=0\npb_next:\n    btx_ne pb_send\n    pin_set 0x01\n    halt\npb_send:\n    pull\n    mov r3, osr                ; compute even parity in r2\n    movl r2, 0\n    movl r1, 8\npb_par:\n    mov r0, r3\n    andi r0, 1\n    xor r2, r0\n    movl r0, 1\n    shr r3, r0\n    djnz r1, pb_par\n    ; Assert DE=1, Start bit=0 (40c exact)\n    .timing_begin profibus_dp_bit exact=40\n    pin_set 0x02 [19]          ; TXD=0, DE=1\n    nop          [19]\n    .timing_end profibus_dp_bit\n    ; 8 data bits LSB-first (40c each)\n    movl r1, 8\n    loop_set r1, pb_dend\n    shift_out 1, 0 [19]\npb_dend:\n    nop            [19]\n    ; Even parity bit (40c)\n    andi r2, 1\n    bnz pb_p1\n    pin_set 0x02 [19]\n    nop          [19]\n    jmp pb_stop\npb_p1:\n    pin_set 0x03 [19]\n    nop          [19]\npb_stop:\n    pin_set 0x03 [19]          ; stop=1, DE=1\n    nop          [19]\n    jmp pb_next\n"
    },
    {
      "id": "proto_bridge_lin_uart",
      "flagship": false,
      "category": "Timing / LFSR / Meta",
      "description": "Zero-Host LIN->UART Protocol Bridge \u2014 Crossbar Forwarder (Lane 1 side)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 13,
      "timings": [
        {
          "name": "lin_uart_br_bit",
          "spec": "exact=30"
        }
      ],
      "asm": "; Zero-Host LIN->UART Protocol Bridge \u2014 Crossbar Forwarder (Lane 1 side)\n; Waits on event 0x02 from peer lane, receives byte via xbar_recv, emits 8N1 UART!\n.lane 1\n.clock_hz 60000000\n\n    pin_set 1 [7]\n    wait_evt 0x02\n    xbar_recv r3\n    mov osr, r3\n    push_rs r3\n    evt_clr 0x02\n    .timing_begin lin_uart_br_bit exact=30\n    pin_set 0 [29]\n    .timing_end lin_uart_br_bit\n    movl r1, 8\n    loop_set r1, lu_e\n    shift_out 1, 0 [14]\nlu_e:\n    nop [14]\n    pin_set 1 [29]\n    halt\n"
    },
    {
      "id": "ps2_host",
      "flagship": true,
      "category": "Debug / HID",
      "description": "PS/2 Keyboard/Mouse Host RX \u2014 Strictly Open-Drain!",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 30,
      "timings": [
        {
          "name": "ps2_inhibit",
          "spec": "exact=60"
        }
      ],
      "asm": "; PS/2 Keyboard/Mouse Host RX \u2014 Strictly Open-Drain!\n; Pin 0: DATA (OD) | Pin 1: CLK (OD)\n; Receives 11-bit device-clocked frame on falling CLK edges:\n;   [Start=0] [D0..D7 LSB-first] [Odd Parity] [Stop=1]\n; Uses 1-bit hardware GF(2) CRC engine (width=1, poly=1, seed=1) for exact odd-parity check!\n; Traps 0xB1 on parity error, 0xB2 on framing (start/stop) error.\n; On any trap, Chronos-6 hardware automatically releases all pins to hi-Z!\n.lane 0\n.clock_hz 60000000\n\n    cfg_od 0x03                ; pins 0 (DATA) & 1 (CLK) strictly open-drain!\n    pin_set_bit 0, 1           ; release DATA\n    pin_set_bit 1, 1           ; release CLK\n\n    ; Configure 1-bit GF(2) parity checker (seed=1 -> residue 0 iff odd number of '1's!)\n    movl r0, 0x01\n    crc_poly_lo r0\n    crc_seed_lo r0\n    crc_cfg 1, 0\n\n    ; Bit 0: Start bit (must be 0 on falling CLK edge)\n    wait_edge 1, 1\n    bpin_hi 0, ps2_frame_err\n\n    ; Bits 1..8: 8 data bits LSB-first + inline hardware parity step\n    clr_isr\n    movl r1, 8\n    loop_set r1, ps2_data_end\n    wait_edge 1, 1\nps2_data_end:\n    shift_in_crc 0, 0\n\n    ; Bit 9: Odd parity bit (steps 1-bit CRC; valid odd parity leaves lfsr[0] == 0)\n    wait_edge 1, 1\n    pin_get r0, 0\n    crc_step r0\n\n    ; Bit 10: Stop bit (must be 1 on falling CLK edge)\n    wait_edge 1, 1\n    bpin_lo 0, ps2_frame_err\n\n    ; Verify odd parity residue == 0\n    crc_rd_lo r0\n    andi r0, 1\n    bnz ps2_parity_err\n\n    ; Valid frame -> push scancode byte to RX FIFO!\n    push\n    halt\n\nps2_parity_err:\n    trap 0xB1\n\nps2_frame_err:\n    trap 0xB2\n\n; Reusable open-drain host inhibit pulse helper (60 cyc cert)\nps2_inhibit:\n    .timing_begin ps2_inhibit exact=60\n    pin_set_bit 1, 0 [29]\n    nop              [29]\n    .timing_end ps2_inhibit\n    pin_set_bit 1, 1\n    ret\n"
    },
    {
      "id": "psi5_rx",
      "flagship": false,
      "category": "Automotive / Avionics / Space",
      "description": "PSI5 Automotive Airbag Sensor Manchester RX \u2014 Captures 8-bit frame -> RX FIFO",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 10,
      "timings": [
        {
          "name": "psi5_sample",
          "spec": "exact=10"
        }
      ],
      "asm": "; PSI5 Automotive Airbag Sensor Manchester RX \u2014 Captures 8-bit frame -> RX FIFO\n; Pin 2: PSI5 Manchester input. Sampled on edge transition.\n.lane 0\n.clock_hz 60000000\n\n    clr_isr\n    pull_rd r3\n    bnz p5_go\n    movl r3, 8\np5_go:\n    .timing_begin psi5_sample exact=10\n    nop [9]\n    .timing_end psi5_sample\np5_lp:\n    wait_edge 2, 0\n    mov r0, edge_delta\n    push_rs r0\n    djnz r3, p5_lp\n    halt\n"
    },
    {
      "id": "qi_ask_tx",
      "flagship": false,
      "category": "Power / Sensor",
      "description": "Qi Wireless Power ASK/BMC Packet TX \u2014 11-Bit Preamble + Payload + XOR Checksum",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 39,
      "timings": [
        {
          "name": "qi_bmc_half",
          "spec": "exact=15"
        }
      ],
      "asm": "; Qi Wireless Power ASK/BMC Packet TX \u2014 11-Bit Preamble + Payload + XOR Checksum\n; Pin 0: Coil modulation (BMC: 15 cyc/half-cell @ 60 MHz, 30 cyc/bit exact!).\n; TX FIFO: [header] [data]\n.lane 2\n.clock_hz 60000000\n\n    pin_set 0 [7]\n    movl r2, 0                 ; BMC phase state\n    ; 11-bit preamble of 1s (alternating every half-cell)\n    movl r1, 11\nqi_pre:\n    xori r2, 1\n    call qi_half\n    xori r2, 1\n    call qi_half\n    djnz r1, qi_pre\n\n    pull_rd r3                 ; header\n    mov r0, r3\n    call qi_tx_byte\n    pull_rd r0                 ; data\n    xor r3, r0                 ; XOR checksum\n    call qi_tx_byte\n    mov r0, r3\n    call qi_tx_byte\n    pin_set 0\n    halt\n\nqi_tx_byte:\n    mov osr, r0\n    movl r1, 8\nqi_bl:\n    xori r2, 1                 ; always toggle at bit boundary\n    call qi_half\n    shift_peek r0, 1           ; MSB-first (avoids extra shift-amount reg!)\n    andi r0, 1\n    bz qi_no_mid\n    xori r2, 1                 ; toggle mid-bit for 1\nqi_no_mid:\n    call qi_half\n    mov r0, osr\n    add r0, r0                 ; OSR <<= 1 cleanly without touching r2/r3\n    mov osr, r0\n    djnz r1, qi_bl\n    ret\n\nqi_half:\n    mov r0, r2\n    andi r0, 1\n    bnz qi_hi\n    .timing_begin qi_bmc_half exact=15\n    pin_set 0 [14]\n    .timing_end qi_bmc_half\n    ret\nqi_hi:\n    pin_set 1 [14]\n    ret\n"
    },
    {
      "id": "qspi_master",
      "flagship": true,
      "category": "Core Serial",
      "description": "Quad SPI (QSPI) 4-bit Master \u2014 60 Mbps (15 MHz \u00d7 4) @ 60 MHz (4 cycles/nibble exact)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 18,
      "timings": [
        {
          "name": "qspi_nibble",
          "spec": "exact=4"
        }
      ],
      "asm": "; Quad SPI (QSPI) 4-bit Master \u2014 60 Mbps (15 MHz \u00d7 4) @ 60 MHz (4 cycles/nibble exact)\n; Pin[3:0]: IO[3:0] (bidirectional nibble) | Pin 4: SCLK (side[3] = 0x8)\n; Streams TX bytes (2 nibbles/byte MSB-first) and performs 4-bit RX turnaround readback.\n.lane 0\n.clock_hz 60000000\n\n    pin_oe 0x0F                ; drive IO[3:0] for TX phase\n    pull_rd r3                 ; byte count (TX bytes, followed by RX byte count)\nnext_tx:\n    pull\n    movl r1, 2\n    loop_set r1, qspi_tx_end\n    .timing_begin qspi_nibble exact=4\n    shift_out 4, 1 side 0x0 [1] ; 2 cyc: drive IO[3:0] nibble, SCLK(pin4)=0\nqspi_tx_end:\n    pin_set_bit 4, 1        [1] ; 2 cyc: SCLK(pin4)=1 (leaves IO[3:0] untouched!)\n    .timing_end qspi_nibble\n    djnz r3, next_tx\n\n    ; Turnaround to 4-bit QSPI RX\n    pin_oe 0x00 side 0x0       ; release IO[3:0] to input\n    pull_rd r3                 ; RX byte count\nnext_rx:\n    clr_isr\n    movl r1, 2\n    loop_set r1, qspi_rx_end\n    pin_set_bit 4, 0 [1]       ; 2 cyc: SCLK=0\nqspi_rx_end:\n    shift_in 4, 1, 0 side 0x8 [1] ; 2 cyc: SCLK=1, sample IO[3:0] nibble\n    push side 0x0\n    djnz r3, next_rx\n    halt\n"
    },
    {
      "id": "quad_enc_rx",
      "flagship": false,
      "category": "Motor / IR / Control",
      "description": "AB Quadrature Rotary Encoder Decoder",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 13,
      "timings": [],
      "asm": "; AB Quadrature Rotary Encoder Decoder\n; Pin 2: Phase A, Pin 3: Phase B. TX FIFO byte = edge count to decode (0 -> 4).\n; Pushes direction byte (0x01 = CW when B=0 on A rising, 0xFF = CCW when B=1) to RX FIFO.\n.lane 1\n.clock_hz 60000000\n\n    pull_rd r3\n    bnz qe_ok\n    movl r3, 4\nqe_ok:\nqe_loop:\n    wait_edge 2, 0             ; wait for A rising edge\n    pin_get r0, 3              ; sample phase B\n    andi r0, 1\n    bnz qe_ccw\n    movl r0, 0x01              ; CW step\n    jmp qe_push\nqe_ccw:\n    movl r0, 0xFF              ; CCW step\nqe_push:\n    push_rs r0\n    djnz r3, qe_loop\n    halt\n"
    },
    {
      "id": "rc5_ir_tx",
      "flagship": false,
      "category": "Consumer / Home / RC / IR",
      "description": "Philips RC-5 Infrared Remote TX \u2014 Bi-Phase Manchester (14-bit frame)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 19,
      "timings": [
        {
          "name": "rc5_half",
          "spec": "exact=16"
        }
      ],
      "asm": "; Philips RC-5 Infrared Remote TX \u2014 Bi-Phase Manchester (14-bit frame)\n; Pin 0: IR LED drive. Half-bit = 16c exact @ 60 MHz.\n.lane 0\n.clock_hz 60000000\n\n    pin_set 0 [7]\nrc5_n:\n    btx_ne rc5_g\n    pin_set 0\n    halt\nrc5_g:\n    pull\n    movl r1, 8\nrc5_b:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz rc5_1\n    .timing_begin rc5_half exact=16\n    pin_set 1 [15]\n    .timing_end rc5_half\n    pin_set 0 [15]\n    jmp rc5_a\nrc5_1:\n    pin_set 0 [15]\n    pin_set 1 [15]\nrc5_a:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, rc5_b\n    jmp rc5_n\n"
    },
    {
      "id": "rc6_ir_tx",
      "flagship": false,
      "category": "Consumer / Home / RC / IR",
      "description": "Philips RC-6 Infrared Remote TX \u2014 Leader Pulse + Bi-Phase Manchester",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 22,
      "timings": [
        {
          "name": "rc6_half",
          "spec": "exact=10"
        }
      ],
      "asm": "; Philips RC-6 Infrared Remote TX \u2014 Leader Pulse + Bi-Phase Manchester\n; Pin 0: IR LED drive. Leader=48c mark/16c space, half-bit=10c exact.\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0 [7]\n    pin_set 1 [23]\n    nop       [23]\n    pin_set 0 [15]\nrc6_n:\n    btx_ne rc6_g\n    pin_set 0\n    halt\nrc6_g:\n    pull\n    movl r1, 8\nrc6_b:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz rc6_1\n    .timing_begin rc6_half exact=10\n    pin_set 1 [9]\n    .timing_end rc6_half\n    pin_set 0 [9]\n    jmp rc6_a\nrc6_1:\n    pin_set 0 [9]\n    pin_set 1 [9]\nrc6_a:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, rc6_b\n    jmp rc6_n\n"
    },
    {
      "id": "rmii_100m_rx_match",
      "flagship": true,
      "category": "Other",
      "description": "100 Mb/s RMII Ethernet Header Matcher @ 50 MHz (2 bits/clock exact!)",
      "lane": 0,
      "clock_hz": 50000000,
      "instr_count": 39,
      "timings": [
        {
          "name": "rmii_100m_dibit",
          "spec": "exact=1"
        }
      ],
      "asm": "; 100 Mb/s RMII Ethernet Header Matcher @ 50 MHz (2 bits/clock exact!)\n; Pin 0: RXD[0], Pin 1: RXD[1], Pin 2: CRS_DV (active high).\n; Matches 4-byte RMII header prefix [0x55, 0xD5, 0x08, 0x00] (Preamble/SFD + IPv4 EtherType)\n; at full 100 Mb/s line rate (4 cycles/byte exact @ 50 MHz!).\n; Raises HIT pin_out[0]=1 + pushes 0xA1 to RX FIFO on match; stays 0 + pushes 0x00 on mismatch.\n.lane 0\n.clock_hz 50000000\n\n    pin_set 0                  ; HIT=0\n    movl r3, 0                 ; match status = 0\n    wait_pin 2, 1              ; wait CRS_DV high\n\n    ; --- Byte 0: expect 0x55 (4 dibits @ 1 cyc/dibit = 4 cycles exact = 100 Mb/s!) ---\n    clr_isr\n    movl r1, 4\n    loop_set r1, rm_b0\nrm_b0:\n    .timing_begin rmii_100m_dibit exact=1\n    shift_in 2, 0, 0\n    .timing_end rmii_100m_dibit\n    mov r0, isr\n    subi r0, 0x55\n    bnz rm_miss\n\n    ; --- Byte 1: expect 0xD5 ---\n    clr_isr\n    movl r1, 4\n    loop_set r1, rm_b1\nrm_b1:\n    shift_in 2, 0, 0\n    mov r0, isr\n    subi r0, 0xD5\n    bnz rm_miss\n\n    ; --- Byte 2: expect 0x08 ---\n    clr_isr\n    movl r1, 4\n    loop_set r1, rm_b2\nrm_b2:\n    shift_in 2, 0, 0\n    mov r0, isr\n    subi r0, 0x08\n    bnz rm_miss\n\n    ; --- Byte 3: expect 0x00 ---\n    clr_isr\n    movl r1, 4\n    loop_set r1, rm_b3\nrm_b3:\n    shift_in 2, 0, 0\n    mov r0, isr\n    subi r0, 0x00\n    bnz rm_miss\n\n    ; Exact 4-byte RMII header match!\n    pin_set 1                  ; raise HIT output = 1\n    movl r0, 0xA1\n    push_rs r0\n    halt\n\nrm_miss:\n    pin_set 0                  ; keep HIT output = 0\n    movl r0, 0x00\n    push_rs r0\n    halt\n"
    },
    {
      "id": "rs485_tx_de",
      "flagship": false,
      "category": "Industrial / Fieldbus / Telecom",
      "description": "RS-485 Half-Duplex TX with Automatic DE/RE Turnaround Envelope",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 14,
      "timings": [
        {
          "name": "rs485_de_bit",
          "spec": "exact=20"
        }
      ],
      "asm": "; RS-485 Half-Duplex TX with Automatic DE/RE Turnaround Envelope\n; Pin 0: TXD (idle high), Pin 1: DE (high during frame, released cleanly after stop).\n.lane 0\n.clock_hz 60000000\n\n    pin_set 0x01 [7]           ; TXD=1, DE=0\n    pin_set 0x03 [15]          ; assert DE=1 lead-in\nr4_next:\n    btx_ne r4_go\n    pin_set 0x03 [15]          ; stop hold before DE drop\n    pin_set 0x01               ; release DE=0\n    halt\nr4_go:\n    pull\n    .timing_begin rs485_de_bit exact=20\n    pin_set 0x02 [19]          ; start bit, DE=1\n    .timing_end rs485_de_bit\n    movl r1, 8\n    loop_set r1, r4_end\n    shift_out 1, 0 side 0x1 [9]\nr4_end:\n    nop            side 0x1 [9]\n    pin_set 0x03 [19]          ; stop bit, DE=1\n    jmp r4_next\n"
    },
    {
      "id": "sbus_rx",
      "flagship": false,
      "category": "Consumer / Home / RC / IR",
      "description": "Futaba SBUS Inverted RC Receiver RX \u2014 Captures 8E2 (inverted polarity) bytes",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 15,
      "timings": [
        {
          "name": "sbus_half_sample",
          "spec": "exact=30"
        }
      ],
      "asm": "; Futaba SBUS Inverted RC Receiver RX \u2014 Captures 8E2 (inverted polarity) bytes\n; Pin 2: Inverted SBUS input (idle low, start high). 20c/bit exact.\n.lane 0\n.clock_hz 60000000\n\n    pull_rd r3\n    bnz sb_lp\n    movl r3, 2\nsb_lp:\n    wait_edge 2, 0             ; inverted start bit rises 0->1\n    .timing_begin sbus_half_sample exact=30\n    nop [29]                   ; center of bit 0 (1.5 bit times = 30c)\n    .timing_end sbus_half_sample\n    clr_isr\n    movl r1, 8\n    loop_set r1, sb_e\n    shift_in 1, 0, 2 [9]       ; sample LSB-first\nsb_e:\n    nop [9]\n    mov r0, isr\n    xori r0, 0xFF              ; invert SBUS logic back to true data!\n    push_rs r0\n    djnz r3, sb_lp\n    halt\n"
    },
    {
      "id": "sd_spi_cmd",
      "flagship": false,
      "category": "Storage / AV",
      "description": "SD Card SPI-Mode 48-Bit Command TX + Inline Hardware CRC-7 (poly=0x09)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 24,
      "timings": [
        {
          "name": "sd_spi_bit",
          "spec": "exact=8"
        }
      ],
      "asm": "; SD Card SPI-Mode 48-Bit Command TX + Inline Hardware CRC-7 (poly=0x09)\n; Pin 0: MOSI, Pin 1 (side-set): SCLK (8 cyc/bit exact @ 60 MHz = 7.5 MHz!).\n; TX FIFO: [cmd (0x40|idx)] [arg3] [arg2] [arg1] [arg0] -> appends (CRC7 << 1) | 1!\n.lane 0\n.clock_hz 60000000\n\n    pin_set 0x01 [7]\n    ; CRC-7: poly = x^7 + x^3 + 1 (0x09), seed = 0, width = 7\n    movl r0, 0x09\n    crc_poly_lo r0\n    movl r0, 0x00\n    crc_seed_lo r0\n    crc_cfg 7, 0\n\n    movl r3, 5\nsd_cmd_loop:\n    pull\n    movl r1, 8\n    loop_set r1, sd_bit_end\n    .timing_begin sd_spi_bit exact=8\n    shift_out_raw_crc 1 side 0x0 [3] ; 4 cyc: MSB out + inline CRC-7, SCLK=0\nsd_bit_end:\n    nop                 side 0x1 [3] ; 4 cyc: SCLK=1 -> 8 cyc/bit exact!\n    .timing_end sd_spi_bit\n    djnz r3, sd_cmd_loop\n\n    ; Send trailer byte: (crc7 << 1) | 1\n    crc_rd_lo r0\n    add r0, r0\n    ori r0, 1\n    mov osr, r0\n    push_rs r0                 ; expose computed CRC-7 trailer byte for easy check\n    movl r1, 8\n    loop_set r1, sd_crc_end\n    shift_out 1, 1 side 0x0 [3]\nsd_crc_end:\n    nop            side 0x1 [3]\n    pin_set 0x01\n    halt\n"
    },
    {
      "id": "sent_tx",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "SAE J2716 SENT Sensor Frame TX \u2014 Calibration(56t) + Status + 6 Nibbles + Inline CRC-4",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 44,
      "timings": [
        {
          "name": "sent_cal_seg",
          "spec": "exact=30"
        }
      ],
      "asm": "; SAE J2716 SENT Sensor Frame TX \u2014 Calibration(56t) + Status + 6 Nibbles + Inline CRC-4\n; Pin 0: SENT single-wire output (tick = 10 cycles @ 60 MHz; 5t low sync + variable high)\n; TX FIFO: [status_nibble] [n0..n5] (7 bytes, low 4 bits each)\n.lane 2\n.clock_hz 60000000\n\n    pin_set 1 [7]\n    ; SENT CRC-4: poly = x^4 + x^3 + 1 (0x09? reflected/MSB 0x1D -> 4b poly 0x0D? J2716 is poly=0x0D, seed=5)\n    movl r0, 0x0D\n    crc_poly_lo r0\n    movl r0, 0x05\n    crc_seed_lo r0\n    crc_cfg 4, 0\n\n    ; Calibration / Sync pulse: 56 ticks (5t low = 50c, 51t high = 510c -> 560c exact)\n    pin_set 0 [29]\n    nop       [19]             ; 50 cyc low\n    movl r1, 17\nsent_cal_hi:\n    .timing_begin sent_cal_seg exact=30\n    pin_set 1 [28]             ; 29 cyc\n    djnz r1, sent_cal_hi       ; 1 cyc -> 30 cyc exact!\n    .timing_end sent_cal_seg\n\n    ; Status nibble (NOT included in CRC-4)\n    pull_rd r3\n    call sent_tx_nibble\n\n    ; 6 data nibbles (included in CRC-4 MSB-first)\n    movl r2, 6\nsent_data_loop:\n    pull_rd r3\n    mov r0, r3\n    andi r0, 0x0F\n    add r0, r0\n    add r0, r0\n    add r0, r0\n    add r0, r0                 ; align nibble into OSR[7:4]\n    mov osr, r0\n    movl r1, 4\nsent_crc_bits:\n    shift_peek r0, 1\n    crc_step r0\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, sent_crc_bits\n    call sent_tx_nibble\n    djnz r2, sent_data_loop\n\n    ; CRC-4 nibble\n    crc_rd_lo r3\n    call sent_tx_nibble\n    pin_set 1\n    halt\n\n; Emit 1 SENT nibble in r3[3:0]: 5t low (50c), then (12 + val)t high (scaled 10c/tick)\nsent_tx_nibble:\n    pin_set 0 [29]\n    nop       [19]             ; 50 cyc low\n    mov r0, r3\n    andi r0, 0x0F\n    addi r0, 12                ; total ticks = 12 + nibble\n    mov r1, r0\nsent_nib_hi:\n    pin_set 1 [8]              ; 9 cyc + 1c djnz = 10 cyc/tick\n    djnz r1, sent_nib_hi\n    ret\n"
    },
    {
      "id": "servo_pwm_tx",
      "flagship": false,
      "category": "Motor / IR / Control",
      "description": "RC Servo Precision PWM Generator \u2014 10-cycle Tick Resolution",
      "lane": 4,
      "clock_hz": 60000000,
      "instr_count": 13,
      "timings": [
        {
          "name": "servo_tick",
          "spec": "exact=10"
        }
      ],
      "asm": "; RC Servo Precision PWM Generator \u2014 10-cycle Tick Resolution\n; Pin 0: Servo PWM output. TX FIFO byte = pulse width in ticks (10..20 -> 100..200c high).\n.lane 4\n.clock_hz 60000000\n\n    pin_set 0 [7]\n    pull_rd r2                 ; pulse width ticks (e.g. 15 = neutral)\n    bnz sv_ok\n    movl r2, 15\nsv_ok:\n    mov r1, r2\nsv_hi:\n    .timing_begin servo_tick exact=10\n    pin_set 1 [8]              ; 9 cyc + 1c djnz = 10 cyc/tick exact\n    djnz r1, sv_hi\n    .timing_end servo_tick\n    movl r1, 40\n    sub r1, r2                 ; remainder of 40-tick scaled frame\nsv_lo:\n    pin_set 0 [8]\n    djnz r1, sv_lo\n    pin_set 0\n    halt\n"
    },
    {
      "id": "sk6812_rgbw_tx",
      "flagship": false,
      "category": "Display / Sensor / Mem / Auth",
      "description": "SK6812 RGBW 4-Channel Smart LED TX \u2014 32-bit GRBW (T0H=18c, T1H=36c, T=75c)",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 22,
      "timings": [
        {
          "name": "sk6812_t0h",
          "spec": "exact=18"
        }
      ],
      "asm": "; SK6812 RGBW 4-Channel Smart LED TX \u2014 32-bit GRBW (T0H=18c, T1H=36c, T=75c)\n; Pin 0: DIN. Streams 4 bytes (G, R, B, W) MSB-first @ 60 MHz.\n.lane 2\n.clock_hz 60000000\n\n    pin_set 0 [7]\nsk_n:\n    btx_ne sk_g\n    pin_set 0 [29]\n    halt\nsk_g:\n    pull\n    movl r1, 8\nsk_b:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz sk_1\n    .timing_begin sk6812_t0h exact=18\n    pin_set 1 [17]\n    .timing_end sk6812_t0h\n    pin_set 0 [29]\n    nop       [26]\n    jmp sk_a\nsk_1:\n    pin_set 1 [29]\n    nop       [5]\n    pin_set 0 [29]\n    nop       [8]\nsk_a:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, sk_b\n    jmp sk_n\n"
    },
    {
      "id": "smbus_pec",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "SMBus Write-Byte with Inline PEC (CRC-8 poly=0x07, seed=0x00) \u2014 Open-Drain!",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 49,
      "timings": [
        {
          "name": "smbus_bit",
          "spec": "exact=40"
        }
      ],
      "asm": "; SMBus Write-Byte with Inline PEC (CRC-8 poly=0x07, seed=0x00) \u2014 Open-Drain!\n; Pin 0: SDA (OD), Pin 1: SCL (OD). TX FIFO: [addr] [cmd] [data] -> appends PEC byte.\n.lane 2\n.clock_hz 60000000\n\n    cfg_od 0x03\n    pin_set 0x03 [15]\n    movl r0, 0x07\n    crc_poly_lo r0\n    movl r0, 0x00\n    crc_seed_lo r0\n    crc_cfg 8, 0\n\n    ; START condition: SDA low while SCL high\n    pin_set 0x02 [15]\n    pin_set 0x00 [15]\n\n    movl r3, 3\nsmb_bytes:\n    pull\n    movl r1, 8\nsmb_bl:\n    shift_peek r0, 1\n    crc_step r0\n    call smb_tx_bit\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, smb_bl\n    ; ACK clock\n    call smb_ack\n    djnz r3, smb_bytes\n\n    ; Send computed PEC CRC-8 byte\n    crc_rd_lo r0\n    mov osr, r0\n    movl r1, 8\nsmb_pec_l:\n    shift_peek r0, 1\n    call smb_tx_bit\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, smb_pec_l\n    call smb_ack\n\n    ; STOP condition\n    pin_set 0x00 [15]\n    pin_set 0x02 [15]\n    pin_set 0x03 [15]\n    halt\n\nsmb_tx_bit:\n    andi r0, 1\n    bnz smb_hi\n    .timing_begin smbus_bit exact=40\n    pin_set 0x00 [9]           ; SDA=0, SCL=0\n    pin_set 0x02 [19]          ; SCL=1\n    pin_set 0x00 [9]           ; SCL=0 -> 40 cyc exact\n    .timing_end smbus_bit\n    ret\nsmb_hi:\n    pin_set 0x01 [9]           ; SDA=1, SCL=0\n    pin_set 0x03 [19]          ; SCL=1\n    pin_set 0x01 [9]           ; SCL=0\n    ret\n\nsmb_ack:\n    pin_set 0x01 [9]\n    pin_set 0x03 [19]\n    pin_set 0x01 [9]\n    ret\n"
    },
    {
      "id": "sony_sirc_tx",
      "flagship": false,
      "category": "Motor / IR / Control",
      "description": "Sony SIRC 12-Bit Infrared Protocol TX \u2014 Pulse-Width Modulation",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 27,
      "timings": [
        {
          "name": "sirc_start",
          "spec": "exact=80"
        }
      ],
      "asm": "; Sony SIRC 12-Bit Infrared Protocol TX \u2014 Pulse-Width Modulation\n; Pin 0: IR envelope (scaled 1 unit = 20 cyc @ 60 MHz):\n;   Start = 4u (80c) high, 1u (20c) low;\n;   Bit 0 = 1u (20c) high, 1u low; Bit 1 = 2u (40c) high, 1u low.\n; TX FIFO: [cmd7] [addr5]\n.lane 2\n.clock_hz 60000000\n\n    pin_set 0 [7]\n    ; Start burst: 4u high (80c), 1u low (20c)\n    .timing_begin sirc_start exact=80\n    pin_set 1 [29]\n    nop       [29]\n    nop       [19]\n    .timing_end sirc_start\n    pin_set 0 [19]\n\n    ; 7-bit command LSB-first\n    pull\n    movl r1, 7\n    call sirc_tx_n\n    ; 5-bit address LSB-first\n    pull\n    movl r1, 5\n    call sirc_tx_n\n    pin_set 0\n    halt\n\nsirc_tx_n:\n    shift_peek r0, 0\n    andi r0, 1\n    bnz sirc_one\n    pin_set 1 [19]             ; 1u high (20c)\n    jmp sirc_gap\nsirc_one:\n    pin_set 1 [29]\n    nop       [9]              ; 2u high (40c)\nsirc_gap:\n    pin_set 0 [19]             ; 1u low (20c)\n    mov r0, osr\n    movl r2, 1\n    shr r0, r2\n    mov osr, r0\n    djnz r1, sirc_tx_n\n    ret\n"
    },
    {
      "id": "spacewire_ds_tx",
      "flagship": false,
      "category": "Automotive / Avionics / Space",
      "description": "SpaceWire (ECSS-E-ST-50-12C) Data-Strobe (DS) Link TX",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 37,
      "timings": [
        {
          "name": "spacewire_ds_bit",
          "spec": "exact=6"
        }
      ],
      "asm": "; SpaceWire (ECSS-E-ST-50-12C) Data-Strobe (DS) Link TX\n; Pin 0: DATA, Pin 1: STROBE (toggles iff DATA did NOT change!).\n; r2[0]=prev_data, r2[1]=prev_strobe, r3=working OSR copy.\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0x00 [7]\n    movl r2, 0\nspw_n:\n    btx_ne spw_g\n    halt\nspw_g:\n    pull\n    mov r3, osr\n    movl r1, 8\nspw_b:\n    mov r0, r3\n    andi r0, 1                 ; cur_data in r0[0]\n    xor r0, r2                 ; r0[0] = cur_data ^ prev_data\n    andi r0, 1\n    bnz spw_dchg               ; if changed, keep strobe\n    xori r2, 2                 ; unchanged -> toggle strobe bit (r2[1])\nspw_dchg:\n    ; Replace r2[0] with cur_data\n    mov r0, r2\n    andi r0, 2                 ; keep strobe bit\n    mov r2, r0\n    mov r0, r3\n    andi r0, 1\n    or r2, r0                  ; r2[1:0] = {strobe, cur_data}\n    ; Drive exact {strobe, data} onto pins [1:0]\n    mov r0, r2\n    andi r0, 3\n    bz spw_00\n    subi r0, 1\n    bz spw_01\n    subi r0, 1\n    bz spw_10\n    pin_set 0x03 [5]\n    jmp spw_adv\nspw_00:\n    .timing_begin spacewire_ds_bit exact=6\n    pin_set 0x00 [5]\n    .timing_end spacewire_ds_bit\n    jmp spw_adv\nspw_01:\n    pin_set 0x01 [5]\n    jmp spw_adv\nspw_10:\n    pin_set 0x02 [5]\nspw_adv:\n    movl r0, 1\n    shr r3, r0\n    djnz r1, spw_b\n    jmp spw_n\n"
    },
    {
      "id": "spdif_tx",
      "flagship": false,
      "category": "Audio / Display / LED",
      "description": "S/PDIF Bi-Phase Mark Code (BMC) Audio Subframe TX \u2014 Preamble + 8b Sample + Even Parity",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 40,
      "timings": [
        {
          "name": "spdif_half",
          "spec": "exact=10"
        }
      ],
      "asm": "; S/PDIF Bi-Phase Mark Code (BMC) Audio Subframe TX \u2014 Preamble + 8b Sample + Even Parity\n; Pin 0: BMC output (10 cyc/half-cell @ 60 MHz, 20 cyc/bit exact!).\n; TX FIFO: [b0] [b1] (emits preamble 'B' then 16 audio bits BMC-encoded + parity bit)\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0 [5]\n    ; S/PDIF 'B' preamble pattern: 11100010 (8 half-cells x 10c = 80c)\n    osr_imm 0xE2\n    movl r1, 8\nsp_pre:\n    shift_out 1, 1 [8]         ; 9 cyc + 1c djnz = 10 cyc/half-cell!\n    djnz r1, sp_pre\n\n    ; 1-bit GF(2) even parity over payload\n    movl r0, 1\n    crc_poly_lo r0\n    movl r0, 0\n    crc_seed_lo r0\n    crc_cfg 1, 0\n\n    movl r2, 0                 ; current BMC wire state\n    movl r3, 2\nsp_byte:\n    pull\n    movl r1, 8\nsp_bl:\n    shift_peek r0, 0           ; LSB-first\n    crc_step r0\n    andi r0, 1\n    xori r2, 1                 ; BMC always transitions at bit boundary!\n    call sp_drive_half\n    mov r0, osr\n    andi r0, 1\n    bz sp_no_mid\n    xori r2, 1                 ; logical 1 also transitions at mid-bit!\nsp_no_mid:\n    call sp_drive_half\n    mov r0, osr\n    movl r3, 1                 ; wait: preserve r3? use fixed shift via helper\n    shr r0, r3\n    mov osr, r0\n    djnz r1, sp_bl\n    crc_rd_lo r0\n    push_rs r0                 ; report running even parity\n    pin_set 0\n    halt\n\nsp_drive_half:\n    mov r0, r2\n    andi r0, 1\n    bnz sp_hi\n    .timing_begin spdif_half exact=10\n    pin_set 0 [9]              ; 10 cyc exact\n    .timing_end spdif_half\n    ret\nsp_hi:\n    pin_set 1 [9]\n    ret\n"
    },
    {
      "id": "spi_flash_read",
      "flagship": false,
      "category": "Core Serial",
      "description": "JEDEC SPI Flash Read (0x03) \u2014 CS_N + 0x03 + 24-bit Addr + N-byte RX Stream",
      "lane": 4,
      "clock_hz": 60000000,
      "instr_count": 25,
      "timings": [
        {
          "name": "spi_flash_bit",
          "spec": "exact=4"
        }
      ],
      "asm": "; JEDEC SPI Flash Read (0x03) \u2014 CS_N + 0x03 + 24-bit Addr + N-byte RX Stream\n; Pin 0: MOSI, Pin 1 (side-set): SCLK, Pin 2: MISO, Pin 3: CS_N (active low)\n; TX FIFO: [addr2] [addr1] [addr0] [n_bytes]\n.lane 4\n.clock_hz 60000000\n\n    pin_set 0x08 [7]           ; CS_N high\n    pin_set 0x00 [3]           ; assert CS_N low\n    ; Opcode 0x03\n    osr_imm 0x03\n    call sf_tx_byte\n    ; 24-bit address\n    movl r3, 3\nsf_addr:\n    pull\n    call sf_tx_byte\n    djnz r3, sf_addr\n    ; Read N bytes\n    pull_rd r3\n    bnz sf_rd_loop\n    movl r3, 2\nsf_rd_loop:\n    clr_isr\n    movl r1, 8\n    loop_set r1, sf_rx_end\n    nop            side 0x0 [1]\nsf_rx_end:\n    shift_in 1, 1, 2 side 0x1 [1]\n    push\n    djnz r3, sf_rd_loop\n    pin_set 0x08\n    halt\n\nsf_tx_byte:\n    movl r1, 8\n    loop_set r1, sf_tx_end\n    .timing_begin spi_flash_bit exact=4\n    shift_out 1, 1 side 0x0 [1]\nsf_tx_end:\n    nop            side 0x1 [1]\n    .timing_end spi_flash_bit\n    ret\n"
    },
    {
      "id": "spi_master_m0",
      "flagship": true,
      "category": "Core Serial",
      "description": "SPI Master Mode 0 (CPOL=0, CPHA=0) \u2014 15 MHz SCLK @ 60 MHz (4 cycles/bit exact)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 10,
      "timings": [
        {
          "name": "spi_m0_bit",
          "spec": "exact=4"
        }
      ],
      "asm": "; SPI Master Mode 0 (CPOL=0, CPHA=0) \u2014 15 MHz SCLK @ 60 MHz (4 cycles/bit exact)\n; Pin 0: MOSI | Pin 1: SCLK (side[0]) | Pin 2: MISO\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0                  ; idle: SCLK=0, MOSI=0\n    ; Stream all bytes from TX FIFO until empty; full-duplex RX pushed to RX FIFO.\nnext_byte:\n    pull                       ; wait/pop next TX byte into OSR\n    clr_isr\n    movl r1, 8\n    loop_set r1, spi0_end\n    .timing_begin spi_m0_bit exact=4\n    shift_out 1, 1 side 0x0 [1] ; 2 cyc: MOSI=OSR[7], SCLK=0\nspi0_end:\n    shift_in  1, 1, 2 side 0x1 [1] ; 2 cyc: SCLK=1, sample MISO (pin 2)\n    .timing_end spi_m0_bit\n    push side 0x0              ; return SCLK low, push RX byte\n    btx_ne next_byte\n    halt\n"
    },
    {
      "id": "spi_master_m1",
      "flagship": true,
      "category": "Core Serial",
      "description": "SPI Master Mode 1 (CPOL=0, CPHA=1) \u2014 15 MHz SCLK @ 60 MHz (4 cycles/bit exact)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 10,
      "timings": [
        {
          "name": "spi_m1_bit",
          "spec": "exact=4"
        }
      ],
      "asm": "; SPI Master Mode 1 (CPOL=0, CPHA=1) \u2014 15 MHz SCLK @ 60 MHz (4 cycles/bit exact)\n; Pin 0: MOSI | Pin 1: SCLK (side[0]) | Pin 2: MISO\n; Data driven on rising edge, sampled on falling edge.\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0                  ; idle: SCLK=0\nnext_byte:\n    pull\n    clr_isr\n    movl r1, 8\n    loop_set r1, spi1_end\n    .timing_begin spi_m1_bit exact=4\n    shift_out 1, 1 side 0x1 [1] ; 2 cyc: SCLK=1, drive MOSI\nspi1_end:\n    shift_in  1, 1, 2 side 0x0 [1] ; 2 cyc: SCLK=0, sample MISO\n    .timing_end spi_m1_bit\n    push side 0x0\n    btx_ne next_byte\n    halt\n"
    },
    {
      "id": "spi_master_m2",
      "flagship": true,
      "category": "Core Serial",
      "description": "SPI Master Mode 2 (CPOL=1, CPHA=0) \u2014 15 MHz SCLK @ 60 MHz (4 cycles/bit exact)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 10,
      "timings": [
        {
          "name": "spi_m2_bit",
          "spec": "exact=4"
        }
      ],
      "asm": "; SPI Master Mode 2 (CPOL=1, CPHA=0) \u2014 15 MHz SCLK @ 60 MHz (4 cycles/bit exact)\n; Pin 0: MOSI | Pin 1: SCLK (side[0]) | Pin 2: MISO\n; Idle SCLK=1; drive MOSI while SCLK=1, sample MISO on falling edge (SCLK=0).\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0x02               ; idle: SCLK=1, MOSI=0\nnext_byte:\n    pull\n    clr_isr\n    movl r1, 8\n    loop_set r1, spi2_end\n    .timing_begin spi_m2_bit exact=4\n    shift_out 1, 1 side 0x1 [1] ; 2 cyc: SCLK=1, drive MOSI\nspi2_end:\n    shift_in  1, 1, 2 side 0x0 [1] ; 2 cyc: SCLK=0, sample MISO\n    .timing_end spi_m2_bit\n    push side 0x1              ; return SCLK idle high\n    btx_ne next_byte\n    halt\n"
    },
    {
      "id": "spi_master_m3",
      "flagship": true,
      "category": "Core Serial",
      "description": "SPI Master Mode 3 (CPOL=1, CPHA=1) \u2014 15 MHz SCLK @ 60 MHz (4 cycles/bit exact)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 10,
      "timings": [
        {
          "name": "spi_m3_bit",
          "spec": "exact=4"
        }
      ],
      "asm": "; SPI Master Mode 3 (CPOL=1, CPHA=1) \u2014 15 MHz SCLK @ 60 MHz (4 cycles/bit exact)\n; Pin 0: MOSI | Pin 1: SCLK (side[0]) | Pin 2: MISO\n; Idle SCLK=1; drive MOSI on falling edge (SCLK=0), sample MISO on rising edge (SCLK=1).\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0x02               ; idle: SCLK=1, MOSI=0\nnext_byte:\n    pull\n    clr_isr\n    movl r1, 8\n    loop_set r1, spi3_end\n    .timing_begin spi_m3_bit exact=4\n    shift_out 1, 1 side 0x0 [1] ; 2 cyc: SCLK=0, drive MOSI\nspi3_end:\n    shift_in  1, 1, 2 side 0x1 [1] ; 2 cyc: SCLK=1, sample MISO\n    .timing_end spi_m3_bit\n    push side 0x1              ; keep SCLK idle high\n    btx_ne next_byte\n    halt\n"
    },
    {
      "id": "spi_slave_m0",
      "flagship": true,
      "category": "Core Serial",
      "description": "SPI Slave Mode 0 (CPOL=0, CPHA=0)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 12,
      "timings": [],
      "asm": "; SPI Slave Mode 0 (CPOL=0, CPHA=0)\n; Pin 0: MOSI (in) | Pin 1: SCLK (in) | Pin 2: MISO (out driven via pin_set_bit)\n; Byte count passed in TX FIFO (defaults to 4 if empty). Pushes received bytes to RX FIFO.\n.lane 1\n.clock_hz 60000000\n\n    pull_rd r3\n    bnz slv_start\n    movl r3, 4\nslv_start:\nslv_byte:\n    clr_isr\n    movl r1, 8\n    loop_set r1, slv_bit_end\n    wait_edge 1, 0             ; wait SCLK rising edge\n    shift_in 1, 1, 0           ; sample MOSI (pin 0) MSB-first\nslv_bit_end:\n    wait_edge 1, 1             ; wait SCLK falling edge\n    push\n    djnz r3, slv_byte\n    halt\n"
    },
    {
      "id": "ssi_encoder_rx",
      "flagship": false,
      "category": "Industrial / Fieldbus / Telecom",
      "description": "SSI (Synchronous Serial Interface) Gray-Code Encoder Reader \u2014 2 Bytes",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 10,
      "timings": [
        {
          "name": "ssi_enc_bit",
          "spec": "exact=10"
        }
      ],
      "asm": "; SSI (Synchronous Serial Interface) Gray-Code Encoder Reader \u2014 2 Bytes\n; Pin 1 (side): CLK (idle high), Pin 2: DATA input. Captures 2 bytes -> RX FIFO.\n.lane 2\n.clock_hz 60000000\n\n    pin_set 0 side 0x1 [7]     ; idle high\n    movl r3, 2\nssi_b:\n    clr_isr\n    movl r1, 8\n    loop_set r1, ssi_e\n    .timing_begin ssi_enc_bit exact=10\n    nop            side 0x0 [4]\nssi_e:\n    shift_in 1, 1, 2 side 0x1 [4]\n    .timing_end ssi_enc_bit\n    push\n    djnz r3, ssi_b\n    halt\n"
    },
    {
      "id": "step_dir_tx",
      "flagship": false,
      "category": "Motor / IR / Control",
      "description": "CNC Step/Dir Deterministic Pulse Train Generator",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 16,
      "timings": [
        {
          "name": "step_pulse",
          "spec": "exact=20"
        }
      ],
      "asm": "; CNC Step/Dir Deterministic Pulse Train Generator\n; Pin 0: STEP, Pin 1: DIR. TX FIFO: [dir (0/1)] [step_count]\n.lane 2\n.clock_hz 60000000\n\n    pull_rd r2                 ; dir bit\n    andi r2, 1\n    pull_rd r3                 ; step count\n    bnz sd_ok\n    movl r3, 8\nsd_ok:\n    mov r0, r2\n    shl r0, r2                 ; keep clean dir setting via branch\n    bnz sd_dir1\nsd_loop0:\n    .timing_begin step_pulse exact=20\n    pin_set 0x01 [19]          ; STEP=1, DIR=0 (20 cyc exact)\n    .timing_end step_pulse\n    pin_set 0x00 [19]          ; STEP=0, DIR=0\n    djnz r3, sd_loop0\n    halt\nsd_dir1:\nsd_loop1:\n    pin_set 0x03 [19]          ; STEP=1, DIR=1\n    pin_set 0x02 [19]          ; STEP=0, DIR=1\n    djnz r3, sd_loop1\n    halt\n"
    },
    {
      "id": "swcan_tx",
      "flagship": false,
      "category": "Automotive / Avionics / Space",
      "description": "Single-Wire CAN (GMLAN SWCAN) TX \u2014 SOF + Data + Inline CRC-15 (OD clamped)",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 24,
      "timings": [
        {
          "name": "swcan_sof",
          "spec": "exact=24"
        }
      ],
      "asm": "; Single-Wire CAN (GMLAN SWCAN) TX \u2014 SOF + Data + Inline CRC-15 (OD clamped)\n; Pin 0: SWCAN (strictly open-drain, recessive=1, dominant=0).\n.lane 3\n.clock_hz 60000000\n\n    cfg_od 0x01\n    pin_set_bit 0, 1 [15]\n    movl r0, 0x99\n    movh r0, 0x45\n    crc_poly_lo r0\n    crc_cfg 15, 0\n    ; SOF dominant\n    .timing_begin swcan_sof exact=24\n    pin_set_bit 0, 0 [23]\n    .timing_end swcan_sof\nsw_n:\n    btx_ne sw_g\n    pin_set_bit 0, 1 [23]\n    halt\nsw_g:\n    pull\n    movl r1, 8\nsw_b:\n    shift_peek r0, 1\n    crc_step r0\n    andi r0, 1\n    bnz sw_1\n    pin_set_bit 0, 0 [23]\n    jmp sw_a\nsw_1:\n    pin_set_bit 0, 1 [23]\nsw_a:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, sw_b\n    jmp sw_n\n"
    },
    {
      "id": "swd_master",
      "flagship": true,
      "category": "Debug / HID",
      "description": "ARM Serial Wire Debug (SWD) Master \u2014 7.5 MHz SWCLK @ 60 MHz (8 cyc/bit exact!)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 34,
      "timings": [
        {
          "name": "swd_bit",
          "spec": "exact=8"
        }
      ],
      "asm": "; ARM Serial Wire Debug (SWD) Master \u2014 7.5 MHz SWCLK @ 60 MHz (8 cyc/bit exact!)\n; Pin 0: SWDIO (bidirectional) | Pin 1: SWCLK (side[0] = 0x1)\n; Sends 8-bit DPIDR read request (0xA5) LSB-first, 1-cycle Hi-Z turnaround,\n; reads 3-bit ACK (expects 0b001 = OK, else traps 0xD1), reads 32-bit DPIDR + parity\n; into RX FIFO (4 bytes LSB-first + parity status byte 0x01=OK/0x00=BAD).\n.lane 0\n.clock_hz 60000000\n\n    ; --- Drive 8-bit DPIDR read request (0xA5) LSB-first ---\n    osr_imm 0xA5\n    movl r1, 8\nswd_req_loop:\n    .timing_begin swd_bit exact=8\n    shift_out 1, 0 side 0x0 [3] ; 4 cyc: SWCLK=0, drive SWDIO\n    nop            side 0x1 [3] ; 4 cyc: SWCLK=1 (target samples) -> 8 cyc exact!\n    .timing_end swd_bit\n    djnz r1, swd_req_loop\n\n    ; --- 1-cycle turnaround: release SWDIO to input ---\n    pin_oe_bit 0, 0 side 0x0 [3]\n    nop             side 0x1 [3]\n\n    ; --- Read 3-bit ACK LSB-first (0b001 = OK) ---\n    clr_isr\n    movl r1, 3\nswd_ack_loop:\n    nop            side 0x0 [3]\n    shift_in 1, 0, 0 side 0x1 [3]\n    djnz r1, swd_ack_loop\n    ; shift_in LSB-first puts 3 bits in isr[7:5] -> shift right 5!\n    mov r0, isr\n    movl r2, 5\n    shr r0, r2\n    cmpi r0, 0x01\n    bnz swd_ack_err\n\n    ; --- Read 32-bit DPIDR (4 bytes LSB-first) into RX FIFO ---\n    movl r3, 4\nswd_rd_byte:\n    clr_isr\n    movl r1, 8\nswd_rd_bit:\n    nop            side 0x0 [3]\n    shift_in 1, 0, 0 side 0x1 [3]\n    djnz r1, swd_rd_bit\n    push\n    djnz r3, swd_rd_byte\n\n    ; --- Read 1 parity bit (target sends even parity) ---\n    clr_isr\n    nop            side 0x0 [3]\n    shift_in 1, 0, 0 side 0x1 [3]\n    mov r0, isr\n    movl r2, 7\n    shr r0, r2\n    push_rs r0\n    halt\n\nswd_ack_err:\n    trap 0xD1\n"
    },
    {
      "id": "swi_atsha_tx",
      "flagship": false,
      "category": "Display / Sensor / Mem / Auth",
      "description": "Microchip ATSHA204A Single-Wire Crypto Auth TX \u2014 Open-Drain Pulse Encoding",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 24,
      "timings": [
        {
          "name": "atsha_pulse",
          "spec": "exact=8"
        }
      ],
      "asm": "; Microchip ATSHA204A Single-Wire Crypto Auth TX \u2014 Open-Drain Pulse Encoding\n; Pin 0: SWI (strictly open-drain). Zero = 2 short low pulses, One = 1 short low.\n.lane 3\n.clock_hz 60000000\n\n    cfg_od 0x01\n    pin_set_bit 0, 1 [11]\nsa_n:\n    btx_ne sa_g\n    pin_set_bit 0, 1\n    halt\nsa_g:\n    pull\n    movl r1, 8\nsa_b:\n    shift_peek r0, 0\n    andi r0, 1\n    bnz sa_1\n    ; Zero: low 8c, high 8c, low 8c, high 24c\n    .timing_begin atsha_pulse exact=8\n    pin_set_bit 0, 0 [7]\n    .timing_end atsha_pulse\n    pin_set_bit 0, 1 [7]\n    pin_set_bit 0, 0 [7]\n    pin_set_bit 0, 1 [23]\n    jmp sa_a\nsa_1:\n    ; One: low 8c, high 40c\n    pin_set_bit 0, 0 [7]\n    pin_set_bit 0, 1 [19]\n    nop              [19]\nsa_a:\n    mov r0, osr\n    movl r2, 1\n    shr r0, r2\n    mov osr, r0\n    djnz r1, sa_b\n    jmp sa_n\n"
    },
    {
      "id": "t1_ami_tx",
      "flagship": false,
      "category": "Industrial / Fieldbus / Telecom",
      "description": "DS1/T1 Alternate Mark Inversion (AMI) Bipolar TX",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 26,
      "timings": [
        {
          "name": "t1_ami_pulse",
          "spec": "exact=10"
        }
      ],
      "asm": "; DS1/T1 Alternate Mark Inversion (AMI) Bipolar TX\n; Pin 0: +V rail, Pin 1: -V rail. Alternating +1/-1 on every mark bit, 0 on space.\n.lane 3\n.clock_hz 60000000\n\n    pin_set 0x00 [7]\n    movl r2, 0\nt1_n:\n    btx_ne t1_g\n    pin_set 0x00\n    halt\nt1_g:\n    pull\n    movl r1, 8\nt1_b:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz t1_m\n    pin_set 0x00 [9]\n    jmp t1_a\nt1_m:\n    xori r2, 1\n    mov r0, r2\n    andi r0, 1\n    bnz t1_p\n    .timing_begin t1_ami_pulse exact=10\n    pin_set 0x02 [4]\n    pin_set 0x00 [4]\n    .timing_end t1_ami_pulse\n    jmp t1_a\nt1_p:\n    pin_set 0x01 [4]\n    pin_set 0x00 [4]\nt1_a:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, t1_b\n    jmp t1_n\n"
    },
    {
      "id": "tm1637_tx",
      "flagship": false,
      "category": "Audio / Display / LED",
      "description": "TM1637 2-Wire Open-Drain LED Display TX \u2014 Start + Bytes (LSB-First) + ACK + Stop",
      "lane": 3,
      "clock_hz": 60000000,
      "instr_count": 31,
      "timings": [
        {
          "name": "tm1637_bit",
          "spec": "exact=40"
        }
      ],
      "asm": "; TM1637 2-Wire Open-Drain LED Display TX \u2014 Start + Bytes (LSB-First) + ACK + Stop\n; Pin 0: DIO (OD), Pin 1: CLK (OD). TX FIFO: [cmd/data bytes...]\n.lane 3\n.clock_hz 60000000\n\n    cfg_od 0x03\n    pin_set 0x03 [15]\n    ; START: DIO low while CLK high\n    pin_set 0x02 [15]\n    pin_set 0x00 [15]\n\ntm_next:\n    btx_ne tm_have\n    jmp tm_stop\ntm_have:\n    pull\n    movl r1, 8\ntm_bl:\n    shift_peek r0, 0           ; LSB-first!\n    andi r0, 1\n    bnz tm_hi\n    .timing_begin tm1637_bit exact=40\n    pin_set 0x00 [9]           ; DIO=0, CLK=0\n    pin_set 0x02 [19]          ; DIO=0, CLK=1\n    pin_set 0x00 [9]           ; DIO=0, CLK=0 -> 40 cyc exact\n    .timing_end tm1637_bit\n    jmp tm_adv\ntm_hi:\n    pin_set 0x01 [9]           ; DIO=1, CLK=0\n    pin_set 0x03 [19]          ; DIO=1, CLK=1\n    pin_set 0x01 [9]           ; DIO=1, CLK=0\ntm_adv:\n    mov r0, osr\n    movl r2, 1\n    shr r0, r2\n    mov osr, r0\n    djnz r1, tm_bl\n    ; 9th ACK clock\n    pin_set 0x01 [9]\n    pin_set 0x03 [19]\n    pin_set 0x01 [9]\n    jmp tm_next\n\ntm_stop:\n    pin_set 0x00 [15]\n    pin_set 0x02 [15]\n    pin_set 0x03 [15]\n    halt\n"
    },
    {
      "id": "uart_9n1_tx",
      "flagship": false,
      "category": "Core Serial",
      "description": "9-Bit Multiprocessor UART TX (9N1, RS-485 Address-Mark Wakeup)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 20,
      "timings": [
        {
          "name": "uart9_bit",
          "spec": "exact=60"
        }
      ],
      "asm": "; 9-Bit Multiprocessor UART TX (9N1, RS-485 Address-Mark Wakeup)\n; Pin 0: TX (idle high). TX FIFO: [addr_mark (0/1)] [byte]\n; 60 cyc/bit exact @ 60 MHz (1 Mbaud 9N1).\n.lane 0\n.clock_hz 60000000\n\n    pin_set 1 [15]\n    pull_rd r3                 ; 9th bit (1=address, 0=data)\n    pull                       ; 8-bit payload\n    ; Start bit\n    .timing_begin uart9_bit exact=60\n    pin_set 0 [29]\n    nop       [29]\n    .timing_end uart9_bit\n    ; 8 data bits LSB-first\n    movl r1, 8\n    loop_set r1, u9_end\n    shift_out 1, 0 [28]\nu9_end:\n    nop            [30]\n    ; 9th bit\n    mov r0, r3\n    andi r0, 1\n    bnz u9_m1\n    pin_set 0 [29]\n    nop       [29]\n    jmp u9_stop\nu9_m1:\n    pin_set 1 [29]\n    nop       [29]\nu9_stop:\n    pin_set 1 [29]\n    nop       [29]\n    halt\n"
    },
    {
      "id": "uart_rx_autobaud",
      "flagship": true,
      "category": "Core Serial",
      "description": "UART 8N1 Auto-Baud RX \u2014 tracks \u00b13% clock drift (58..62 cyc/bit @ 60 MHz)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 29,
      "timings": [],
      "asm": "; UART 8N1 Auto-Baud RX \u2014 tracks \u00b13% clock drift (58..62 cyc/bit @ 60 MHz)\n; Pin 2: RX (dedicated input ui_in[3..6] on chip).\n; Protocol: first byte MUST be 0x55 sync byte (measures exact bit period via start falling -> bit0 rising).\n; Streams decoded bytes to RX FIFO until TX FIFO byte-count exhausted (or 4 bytes if TX empty).\n.lane 0\n.clock_hz 60000000\n\n    pull_rd r3                 ; byte count from TX FIFO (0 -> default 4)\n    bnz got_cnt\n    movl r3, 4\ngot_cnt:\n    ; Measure exact 1-bit period from 0x55 sync byte: start(0) falling -> bit0(1) rising\n    wait_edge 2, 1             ; falling edge of start bit\n    wait_edge 2, 0             ; rising edge of bit 0 -> edge_delta = 1 bit period!\n    mov r0, edge_delta         ; r0 = T_bit (e.g. 58, 60, or 62 cycles)\n    movl r2, 1\n    mov r1, r0\n    shr r1, r2                 ; r1 = T_bit / 2 (half-bit sample offset)\n    ; Skip remainder of 0x55 (8 data bits + 0.5 stop bit) so we wait cleanly on stop bit!\n    sync_dl 0\n    add_dl_r r1\n    movl r2, 8\n    loop_set r2, sync_skip_end\nsync_skip_end:\n    add_dl_r r0\n    wait_at                    ; now at midpoint of 0x55 stop bit (high!)\n\nrx_byte_loop:\n    clr_isr\n    wait_edge 2, 1             ; falling edge of start bit of next data byte\n    sync_dl 0                  ; deadline = now\n    add_dl_r r1                ; deadline = start + T_bit/2 (mid start bit)\n    add_dl_r r0                ; deadline = start + 1.5*T_bit (mid bit 0!)\n    movl r2, 8\n    loop_set r2, rx_bit_end\n    wait_at\n    shift_in 1, 0, 2           ; sample pin 2 LSB-first into ISR\nrx_bit_end:\n    add_dl_r r0                ; advance deadline by exactly T_bit\n    push                       ; push decoded byte to RX FIFO\n    wait_at                    ; wait until midpoint of stop bit\n    djnz r3, rx_byte_loop\n    halt\n"
    },
    {
      "id": "uart_tx",
      "flagship": true,
      "category": "Core Serial",
      "description": "UART 8N1 TX \u2014 1 Mbaud @ 60 MHz (60 cycles/bit exact)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 14,
      "timings": [
        {
          "name": "uart_tx_bit",
          "spec": "exact=60"
        }
      ],
      "asm": "; UART 8N1 TX \u2014 1 Mbaud @ 60 MHz (60 cycles/bit exact)\n; Pin 0: TX (idle high). Streams all bytes from TX FIFO, halts when empty.\n.lane 0\n.clock_hz 60000000\n\n    pin_set 1 [15]             ; idle high preamble before first start bit\n    pull                       ; wait for first byte\ntx_byte:\n    pin_set 0 [29]             ; start bit part 1 (30 cyc)\n    nop       [29]             ; start bit part 2 (30 cyc -> 60 cyc exact)\n    movl r1, 8\n    loop_set r1, bit_end\n    .timing_begin uart_tx_bit exact=60\n    shift_out 1, 0 [28]        ; 29 cyc: LSB-first on pin 0\nbit_end:\n    nop            [30]        ; 31 cyc -> 60 cyc/bit exact!\n    .timing_end uart_tx_bit\n    pin_set 1      [29]        ; stop bit part 1 (30 cyc)\n    nop            [28]        ; stop bit part 2 (29 cyc)\n    btx_ne tx_next             ; 1 cyc -> 60 cyc stop bit exact!\n    halt\ntx_next:\n    pull                       ; pop next byte\n    jmp tx_byte\n"
    },
    {
      "id": "understudy_primary",
      "flagship": true,
      "category": "Safety / Bridge / Meta",
      "description": "Chronos Understudy \u2014 Primary Transmitter (Open-Drain UART-style 8N1 + XOR checksum)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 29,
      "timings": [
        {
          "name": "understudy_bit",
          "spec": "exact=32"
        }
      ],
      "asm": "; Chronos Understudy \u2014 Primary Transmitter (Open-Drain UART-style 8N1 + XOR checksum)\n; Pin 0: shared open-drain wire (0 = pull low, 1 = release hi-Z)\n; Designed to pair with understudy_shadow.asm: if primary is halted mid-frame, shadow\n; takes over and seamlessly completes the message + valid XOR checksum!\n; TX FIFO: [b0] [b1] (emits b0, b1, then b0^b1)\n.lane 0\n.clock_hz 60000000\n\n    cfg_od 0x01\n    pin_set_bit 0, 1 [15]\n    pull_rd r2                 ; byte 0\n    pull_rd r3                 ; byte 1\n    mov osr, r2\n    call up_tx_osr\n    mov osr, r3\n    call up_tx_osr\n    mov r0, r2\n    xor r0, r3\n    mov osr, r0\n    call up_tx_osr\n    pin_set_bit 0, 1\n    halt\n\nup_tx_osr:\n    ; Start bit = dominant 0 (32 cyc exact)\n    .timing_begin understudy_bit exact=32\n    pin_set_bit 0, 0 [15]\n    nop              [15]\n    .timing_end understudy_bit\n    movl r1, 8\nup_bloop:\n    shift_peek r0, 1           ; 1c MSB-first: 0-glitch open-drain drive!\n    andi r0, 1                 ; 1c\n    bnz up_b1                  ; 1c\n    pin_set_bit 0, 0 [23]      ; 24c\n    jmp up_bnext               ; 1c -> 25c\nup_b1:\n    pin_set_bit 0, 1 [24]      ; 25c\nup_bnext:\n    mov r0, osr                ; 1c\n    add r0, r0                 ; 1c\n    mov osr, r0                ; 1c\n    djnz r1, up_bloop          ; 1c -> 32c/bit exact!\n    pin_set_bit 0, 1 [31]\n    ret\n"
    },
    {
      "id": "understudy_shadow",
      "flagship": true,
      "category": "Safety / Bridge / Meta",
      "description": "Chronos Understudy \u2014 Silent Shadow Failover Engine (Open-Drain!)",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 30,
      "timings": [
        {
          "name": "understudy_shadow_bit",
          "spec": "exact=32"
        }
      ],
      "asm": "; Chronos Understudy \u2014 Silent Shadow Failover Engine (Open-Drain!)\n; Pin 0: shared open-drain wire (observes primary; takes over seamlessly on evt 0x01!)\n; TX FIFO preloaded with same [b0] [b1] so shadow knows what primary owed on death.\n.lane 1\n.clock_hz 60000000\n\n    cfg_od 0x01\n    pin_set_bit 0, 1\n    pull_rd r2                 ; backup byte 0\n    pull_rd r3                 ; backup byte 1\n    wait_evt 0x01\n    mov osr, r2\n    call us_tx_osr\n    mov osr, r3\n    call us_tx_osr\n    mov r0, r2\n    xor r0, r3\n    mov osr, r0\n    call us_tx_osr\n    pin_set_bit 0, 1\n    halt\n\nus_tx_osr:\n    .timing_begin understudy_shadow_bit exact=32\n    pin_set_bit 0, 0 [15]\n    nop              [15]\n    .timing_end understudy_shadow_bit\n    movl r1, 8\nus_bloop:\n    shift_peek r0, 1           ; 1c\n    andi r0, 1                 ; 1c\n    bnz us_b1                  ; 1c\n    pin_set_bit 0, 0 [23]      ; 24c\n    jmp us_bnext               ; 1c -> 25c\nus_b1:\n    pin_set_bit 0, 1 [24]      ; 25c\nus_bnext:\n    mov r0, osr                ; 1c\n    add r0, r0                 ; 1c\n    mov osr, r0                ; 1c\n    djnz r1, us_bloop          ; 1c -> 32c/bit exact!\n    pin_set_bit 0, 1 [31]\n    ret\n"
    },
    {
      "id": "usb_fs_12m_tx",
      "flagship": true,
      "category": "High-Speed / Net",
      "description": "USB 1.1 Full-Speed 12 Mb/s TX @ 48 MHz (4 cycles/bit exact!)",
      "lane": 1,
      "clock_hz": 48000000,
      "instr_count": 26,
      "timings": [
        {
          "name": "usb_fs_12m_bit",
          "spec": "exact=4"
        },
        {
          "name": "usb_fs_se0_eop",
          "spec": "exact=8"
        }
      ],
      "asm": "; USB 1.1 Full-Speed 12 Mb/s TX @ 48 MHz (4 cycles/bit exact!)\n; Pin 0: D+ | Pin 1: D- (uses HW LUT16=0x0009 NRZI + sticky RLC 6-ones + inline CRC-16).\n; TX FIFO: [PID] [DATA0] ... Emits NRZI stream + inline CRC-16 + 8-cycle SE0 EOP!\n.lane 1\n.clock_hz 48000000\n\n    ; Configure HW NRZI Line-Code LUT (0x0009: toggle on 0, hold on 1) + RLC (6 ones)\n    movl r0, 0x09\n    cfg_lut r0\n    cfg_rlc 6, 1, 1\n    ; Configure USB CRC-16 (0x8005, seed=0xFFFF)\n    movl r0, 0x05\n    movh r0, 0x80\n    crc_poly_lo r0\n    movl r0, 0xFF\n    movh r0, 0xFF\n    crc_seed_lo r0\n    crc_cfg 16, 0\n\n    pin_set 0x02 [7]           ; FS idle J (D+=1, D-=0)\n    ; SYNC byte 0x80 (4 cycles/bit exact @ 48 MHz = 12.000 Mb/s!)\n    osr_imm 0x80\n    movl r1, 8\n    loop_set r1, ufs_sy\n    .timing_begin usb_fs_12m_bit exact=4\n    shift_out_lut_crc 0 [1]\nufs_sy:\n    nop [1]\n    .timing_end usb_fs_12m_bit\n\nufs_next:\n    btx_ne ufs_go\n    ; Emit exact 8-cycle SE0 EOP (2 bit-times @ 12 Mb/s) then return to J idle\n    .timing_begin usb_fs_se0_eop exact=8\n    pin_set 0x00 [7]\n    .timing_end usb_fs_se0_eop\n    pin_set 0x02 [3]\n    halt\n\nufs_go:\n    pull\n    movl r1, 8\n    loop_set r1, ufs_db\n    shift_out_lut_crc 0 [1]\nufs_db:\n    nop [1]\n    jmp ufs_next\n"
    },
    {
      "id": "usb_ls_rx",
      "flagship": true,
      "category": "High-Speed / Net",
      "description": "USB 1.1 Low-Speed RX \u2014 1.5 Mbps @ 48 MHz (32 cyc/bit, edge-locked \u00b11.5%+ drift!)",
      "lane": 0,
      "clock_hz": 48000000,
      "instr_count": 88,
      "timings": [],
      "asm": "; USB 1.1 Low-Speed RX \u2014 1.5 Mbps @ 48 MHz (32 cyc/bit, edge-locked \u00b11.5%+ drift!)\n; Pin 0: D+ | Pin 1: D-\n; Detects K start, skips SYNC (0x80 ending in KK), decodes NRZI, strips stuffed '0'\n; after 6 consecutive '1's, detects SE0 EOP, verifies USB CRC16 magic residue (0x800D\n; for MSB-shifting poly=0x8005 per USB 1.1 \u00a78.3.5.2), pushes PID + DATA + CRC + status.\n; Register packing:\n;   r0 = scratch | r1 = bit counter | r2 = prev D+ | r3 = (ones_run << 4) | 1\n.lane 0\n.clock_hz 48000000\n\n    movl r0, 0x05\n    movh r0, 0x80\n    crc_poly_lo r0\n    movl r0, 0xFF\n    movh r0, 0xFF\n    crc_seed_lo r0\n    crc_cfg 16, 0\n\n    ; Wait for idle J (D+=0), then rising edge of first SYNC K bit (D+=1)\n    wait_pin 0, 0\n    wait_edge 0, 0\n    sync_dl 48                 ; sample midpoint of 2nd SYNC bit (1.5 bit-times)\n\n    ; Wait for SYNC end (two consecutive K bits: D+==1 twice in a row)\n    movl r2, 1                 ; prev D+ = 1\nsync_wait:\n    wait_at\n    pin_get r0, 0\n    add_dl 32\n    cmp r0, r2\n    mov r2, r0\n    bnz sync_wait\n\n    ; Synced at midpoint of SYNC bit 7 (K) + ~4 cyc. Arm next edge window at prev_mid + 12.\n    sync_dl 8\n\n    ; First receive PID byte (8 bits, NOT fed into CRC16)\n    clr_isr\n    movl r3, 1                 ; ones_run = 0, shift_amt = 1\n    movl r1, 8\npid_rx_loop:\n    call rx_sample_and_shift\n    djnz r1, pid_rx_loop\n    push                       ; push PID byte\n\n    ; Now receive DATA + 2-byte CRC16 until SE0 (D+==0 && D-==0)\nrx_data_loop:\n    clr_isr\n    movl r1, 8\nrx_data_bits:\n    call rx_sample_and_shift\n    crc_step r0                ; step CRC16 with unstuffed data bit in r0\n    djnz r1, rx_data_bits\n    push                       ; push decoded DATA / CRC byte\n    jmp rx_data_loop\n\neop_done:\n    ; Verify exact USB 1.1 CRC16 MSB-shifting magic residue: 0x800D\n    crc_rd_lo r0\n    movl r1, 0x0D\n    movh r1, 0x80\n    cmp r0, r1\n    bnz usb_crc_bad\n    movl r0, 0x01\n    push_rs r0                 ; 0x01 = CRC16 OK!\n    halt\n\nusb_crc_bad:\n    movl r0, 0x00\n    push_rs r0                 ; 0x00 = CRC16 BAD!\n    halt\n\n; --- Edge-locked bit sampler: 2 polls x 6 cyc covering [prev_mid+12 .. prev_mid+24] ---\nrx_sample_and_shift:\n    wait_at                    ; enter at prev_mid + 12\n    pin_get_all r0             ; poll 1 @ +12 (catches early edges!)\n    andi r0, 0x03\n    bz eop_done\n    andi r0, 0x01\n    cmp r0, r2\n    bnz rx_edge_hit\n\n    pin_get_all r0             ; poll 2 @ +18 (catches nominal +16 & late +17/+18!)\n    andi r0, 0x03\n    bz eop_done\n    andi r0, 0x01\n    cmp r0, r2\n    bnz rx_edge_hit\n\n    ; No transition in [+12..+24] -> exit at +24, shift 1 (7 cyc -> +31), +13 = +44 (exact 32c!)\n    addi r3, 16\n    mov  r0, isr\n    shr  r0, r3\n    ori  r0, 0x80\n    mov  isr, r0\n\n    ; If ones_run == 6 (r3 == 97), wait for stuffed '0' transition & re-center!\n    cmpi r3, 97\n    bnz rx_one_ret\n    movl r3, 1\n    sync_dl 13\n    call rx_wait_stuff_edge\n    movl r0, 1\n    ret\nrx_one_ret:\n    sync_dl 13\n    movl r0, 1\n    ret\n\nrx_edge_hit:\n    ; Transition detected -> shift 0 (5 cyc), then re-center next window to t_edge + 28 (= next_mid + 12)!\n    mov  r2, r0\n    movl r3, 1\n    mov  r0, isr\n    shr  r0, r3\n    mov  isr, r0\n    sync_dl 18\n    movl r0, 0\n    ret\n\nrx_wait_stuff_edge:\n    wait_at\nrx_stuff_poll:\n    pin_get_all r0\n    andi r0, 0x03\n    bz eop_done\n    andi r0, 0x01\n    cmp r0, r2\n    bz rx_stuff_poll\n    mov r2, r0                 ; consume stuffed polarity\n    sync_dl 26                 ; re-center next edge-poll window!\n    ret\n"
    },
    {
      "id": "usb_ls_tx",
      "flagship": true,
      "category": "High-Speed / Net",
      "description": "USB 1.1 Low-Speed TX \u2014 1.5 Mbps @ 48 MHz (32 cycles/bit exact!)",
      "lane": 0,
      "clock_hz": 48000000,
      "instr_count": 64,
      "timings": [
        {
          "name": "usb_ls_eop_se0",
          "spec": "exact=64"
        },
        {
          "name": "usb_ls_bit",
          "spec": "exact=32"
        }
      ],
      "asm": "; USB 1.1 Low-Speed TX \u2014 1.5 Mbps @ 48 MHz (32 cycles/bit exact!)\n; Pin 0: D+ | Pin 1: D- (zero-skew differential drive via pin_set_r!)\n; LS J (idle) = 0b10 (0x02), K = 0b01 (0x01), SE0 = 0b00 (0x00).\n; Hardware features: NRZI encoding, dynamic 6-ones bit-stuffing, inline USB CRC16\n;   (poly=0x8005, seed=0xFFFF, MSB-shift == rev16(reflected 0xA001)!), 64-cyc SE0 EOP.\n; Register packing:\n;   r0 = scratch | r1 = bit counter | r2 = wire state (0x02=J, 0x01=K)\n;   r3 = (ones_run << 4) | 1  (keeps r3[3:0] == 1 for 1-bit right shift of OSR!)\n; TX FIFO: [PID] [DATA0] [DATA1] ... (streams all bytes until TX FIFO empty)\n.lane 0\n.clock_hz 48000000\n\n    ; Initialize USB CRC16 (rev16(0xA001) = 0x8005, seed = 0xFFFF)\n    movl r0, 0x05\n    movh r0, 0x80\n    crc_poly_lo r0\n    movl r0, 0xFF\n    movh r0, 0xFF\n    crc_seed_lo r0\n    crc_cfg 16, 0\n\n    movl r2, 0x02              ; r2 = LS J idle\n    pin_set_r r2 [15]\n    movl r3, 1                 ; ones_run = 0, shift_amt = 1\n\n    sync_dl 32                 ; align first SYNC bit deadline\n\n    ; --- SYNC byte (0x80 LSB-first = KJKJKJKK, NO CRC16) ---\n    osr_imm 0x80\n    movl r1, 8\nsync_loop:\n    call tx_bit_nocrc\n    djnz r1, sync_loop\n\n    ; --- PID byte (NOT included in CRC16 per USB 1.1 \u00a77.1.9) ---\n    pull\n    movl r1, 8\npid_loop:\n    call tx_bit_nocrc\n    djnz r1, pid_loop\n\n    ; --- Optional DATA bytes (INCLUDED in CRC16!) ---\n    btx_ne data_byte_loop\n    jmp send_eop\n\ndata_byte_loop:\n    pull\n    movl r1, 8\ndata_bit_loop:\n    call tx_bit_crc\n    djnz r1, data_bit_loop\n    btx_ne data_byte_loop\n\n    ; --- Append inverted 16-bit USB CRC16 FCS (LSB-first on wire, WITH stuffing, NO CRC step) ---\n    crc_rd_lo r0\n    brev16 r0, r0\n    movl r1, 0xFF\n    movh r1, 0xFF\n    xor  r0, r1\n    mov  osr, r0\n    movl r1, 16\nfcs_loop:\n    call tx_bit_nocrc\n    djnz r1, fcs_loop\n\nsend_eop:\n    wait_at\n    .timing_begin usb_ls_eop_se0 exact=64\n    pin_set 0x00 [31]          ; SE0 bit 1 (32 cyc)\n    nop          [31]          ; SE0 bit 2 (32 cyc -> 64 cyc exact!)\n    .timing_end usb_ls_eop_se0\n    .timing_begin usb_ls_bit exact=32\n    pin_set 0x02 [31]          ; return to J idle (32 cyc exact @ 48 MHz = 1.5 Mbps!)\n    .timing_end usb_ls_bit\n    halt\n\n; --- Subroutine: transmit OSR[0] WITH CRC16 step & 6-ones bit-stuffing ---\ntx_bit_crc:\n    shift_peek r0, 0\n    crc_step r0\n    jmp tx_nrzi_common\n\n; --- Subroutine: transmit OSR[0] WITHOUT CRC16 step & 6-ones bit-stuffing ---\ntx_bit_nocrc:\n    shift_peek r0, 0\n\ntx_nrzi_common:\n    ; r0 = data bit (0 or 1). Shift OSR right by 1 (uses r3[3:0] == 1).\n    andi r0, 1\n    bnz tx_is_one\n    xori r2, 0x03              ; data 0 -> toggle J<->K\n    movl r3, 1                 ; reset ones_run = 0 (keep shift_amt = 1)\n    jmp tx_emit\ntx_is_one:\n    addi r3, 16                ; ones_run += 1 (keeps wire state)\ntx_emit:\n    wait_at\n    pin_set_r r2               ; drive zero-skew differential D+/D- at EXACT deadline!\n    add_dl 32\n    mov  r0, osr\n    shr  r0, r3                ; OSR >>= 1 (without touching pins!)\n    mov  osr, r0\n\n    ; If ones_run == 6 (r3 == 6*16 + 1 == 97), emit a stuffed '0' toggle right away!\n    cmpi r3, 97\n    bnz  tx_ret\n    movl r3, 1                 ; reset ones_run = 0\n    xori r2, 0x03              ; stuffed '0' toggles J<->K (NO CRC step!)\n    wait_at\n    pin_set_r r2\n    add_dl 32\ntx_ret:\n    ret\n"
    },
    {
      "id": "vga_sync_gen",
      "flagship": false,
      "category": "Audio / Display / LED",
      "description": "VGA HSYNC/VSYNC Cycle-Exact Timing Generator (scaled 1:10 line timing for fast sim)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 13,
      "timings": [
        {
          "name": "vga_hsync",
          "spec": "exact=32"
        }
      ],
      "asm": "; VGA HSYNC/VSYNC Cycle-Exact Timing Generator (scaled 1:10 line timing for fast sim)\n; Pin 0: HSYNC (active low), Pin 1: VSYNC (active low)\n; TX FIFO: number of scanlines (0 -> 4)\n.lane 0\n.clock_hz 60000000\n\n    pin_set 0x03\n    pull_rd r3\n    bnz vga_ok\n    movl r3, 4\nvga_ok:\nvga_line:\n    ; Front porch (16c), HSYNC pulse (32c), Back porch (16c), Active (64c)\n    pin_set 0x03 [15]          ; front porch\n    .timing_begin vga_hsync exact=32\n    pin_set 0x02 [31]          ; HSYNC low 32 cyc exact\n    .timing_end vga_hsync\n    pin_set 0x03 [15]          ; back porch\n    pin_set 0x03 [31]          ; active line part 1\n    nop          [31]          ; active line part 2\n    djnz r3, vga_line\n    ; VSYNC pulse\n    pin_set 0x01 [31]\n    pin_set 0x03\n    halt\n"
    },
    {
      "id": "wiegand_tx",
      "flagship": false,
      "category": "Automotive / Industrial",
      "description": "Wiegand-26 Access Control Dual-Wire TX \u2014 D0/D1 Active-Low Pulses",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 19,
      "timings": [
        {
          "name": "wiegand_pulse",
          "spec": "exact=20"
        },
        {
          "name": "wiegand_gap",
          "spec": "exact=40"
        }
      ],
      "asm": "; Wiegand-26 Access Control Dual-Wire TX \u2014 D0/D1 Active-Low Pulses\n; Pin 0: D0 (idle high), Pin 1: D1 (idle high). Pulse = 20 cyc low, 40 cyc gap @ 60 MHz.\n; TX FIFO: [b0] [b1] [b2] (24 payload bits -> wrapped with leading even + trailing odd parity)\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0x03 [7]\n    ; Send 3 data bytes = 24 bits (Wiegand payload) with exact 20/40 pulse timing\n    movl r3, 3\nwg_byte:\n    pull\n    movl r1, 8\nwg_bit:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz wg_one\n    .timing_begin wiegand_pulse exact=20\n    pin_set 0x02 [19]          ; D0 low, D1 high (20 cyc exact)\n    .timing_end wiegand_pulse\n    jmp wg_gap\nwg_one:\n    pin_set 0x01 [19]          ; D1 low, D0 high (20 cyc exact)\nwg_gap:\n    .timing_begin wiegand_gap exact=40\n    pin_set 0x03 [29]          ; both high (30 cyc)\n    nop          [9]           ; 10 cyc -> 40 cyc gap exact!\n    .timing_end wiegand_gap\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, wg_bit\n    djnz r3, wg_byte\n    pin_set 0x03\n    halt\n"
    },
    {
      "id": "wire_capture",
      "flagship": true,
      "category": "Safety / Bridge / Meta",
      "description": "Universal Wire Edge-Delta Capture Sniffer (powers Unknown-Protocol Auto-Synthesizer)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 17,
      "timings": [],
      "asm": "; Universal Wire Edge-Delta Capture Sniffer (powers Unknown-Protocol Auto-Synthesizer)\n; Pin 2: Input wire under observation.\n; TX FIFO optional count (0 -> default 8 edges = 4 full intervals).\n; Records alternating edge polarity + cycle deltas (lo8, hi8) into RX FIFO.\n.lane 0\n.clock_hz 60000000\n\n    pull_rd r3                 ; number of transitions to record (0 -> 16)\n    bnz cap_have_cnt\n    movl r3, 16\ncap_have_cnt:\n    wait_edge 2, 0             ; arm on first rising edge\n    push_rs r3                 ; marker byte = requested edge count\n    movl r1, 1                 ; next expected edge polarity = falling (1)\ncap_loop:\n    mov r0, r1\n    andi r0, 1\n    bnz cap_wait_fall\n    wait_edge 2, 0\n    jmp cap_rec\ncap_wait_fall:\n    wait_edge 2, 1\ncap_rec:\n    mov r0, edge_delta\n    push_rs r0                 ; push delta[7:0] (capped/low byte)\n    xori r1, 1\n    djnz r3, cap_loop\n    halt\n"
    },
    {
      "id": "ws2801_tx",
      "flagship": false,
      "category": "Display / Sensor / Mem / Auth",
      "description": "WS2801 2-Wire RGB LED Strip TX \u2014 Clocked 24-bit GRB + Latch Low Pause",
      "lane": 1,
      "clock_hz": 60000000,
      "instr_count": 10,
      "timings": [
        {
          "name": "ws2801_bit",
          "spec": "exact=6"
        }
      ],
      "asm": "; WS2801 2-Wire RGB LED Strip TX \u2014 Clocked 24-bit GRB + Latch Low Pause\n; Pin 0: DATA, Pin 1 (side): CKI. 6c/bit exact @ 60 MHz.\n.lane 1\n.clock_hz 60000000\n\n    pin_set 0x00 [7]\nw1_n:\n    btx_ne w1_g\n    pin_set 0x00 [29]          ; latch idle >500us scaled\n    halt\nw1_g:\n    pull\n    movl r1, 8\n    loop_set r1, w1_e\n    .timing_begin ws2801_bit exact=6\n    shift_out 1, 1 side 0x0 [2]\nw1_e:\n    nop            side 0x1 [2]\n    .timing_end ws2801_bit\n    jmp w1_n\n"
    },
    {
      "id": "ws2812b_tx",
      "flagship": true,
      "category": "Audio / Display / LED",
      "description": "WS2812B 800 kHz RGB LED Driver \u2014 60 MHz (75 cycles/bit exact!)",
      "lane": 4,
      "clock_hz": 60000000,
      "instr_count": 21,
      "timings": [
        {
          "name": "ws2812b_t0h",
          "spec": "exact=24"
        },
        {
          "name": "ws2812b_t0l",
          "spec": "exact=51"
        },
        {
          "name": "ws2812b_t1h",
          "spec": "exact=48"
        },
        {
          "name": "ws2812b_t1l",
          "spec": "exact=27"
        }
      ],
      "asm": "; WS2812B 800 kHz RGB LED Driver \u2014 60 MHz (75 cycles/bit exact!)\n; Pin 0: DIN\n; Timing specs (at 60 MHz, 16.67 ns/cycle):\n;   Bit 0: T0H = 24 cyc (400 ns), T0L = 51 cyc (850 ns) -> 75 cyc total!\n;   Bit 1: T1H = 48 cyc (800 ns), T1L = 27 cyc (450 ns) -> 75 cyc total!\n; Streams 24-bit GRB bytes from TX FIFO MSB-first.\n.lane 4\n.clock_hz 60000000\n\n    pin_set 0\nnext_byte:\n    pull\n    movl r1, 8\nbit_loop:\n    shift_peek r0, 1           ; r0 = MSB of OSR (0 or 1)\n    movl r2, 1\n    and r0, r2\n    bnz send_one\n\n    ; Bit 0: T0H = 24 cyc, T0L = 51 cyc\n    .timing_begin ws2812b_t0h exact=24\n    pin_set 1 [23]             ; 24 cyc high exact (400 ns)\n    .timing_end ws2812b_t0h\n    .timing_begin ws2812b_t0l exact=51\n    pin_set 0 [29]             ; 30 cyc low\n    nop       [20]             ; 21 cyc low -> 51 cyc low exact (850 ns)\n    .timing_end ws2812b_t0l\n    jmp bit_adv\n\nsend_one:\n    ; Bit 1: T1H = 48 cyc, T1L = 27 cyc\n    .timing_begin ws2812b_t1h exact=48\n    pin_set 1 [29]             ; 30 cyc high\n    nop       [17]             ; 18 cyc high -> 48 cyc high exact (800 ns)\n    .timing_end ws2812b_t1h\n    .timing_begin ws2812b_t1l exact=27\n    pin_set 0 [26]             ; 27 cyc low exact (450 ns)\n    .timing_end ws2812b_t1l\n\nbit_adv:\n    mov r0, osr\n    add r0, r0                 ; shift OSR left by 1 without touching pin 0\n    mov osr, r0\n    djnz r1, bit_loop\n    btx_ne next_byte\n    pin_set 0\n    halt\n"
    },
    {
      "id": "x10_tx",
      "flagship": false,
      "category": "Consumer / Home / RC / IR",
      "description": "X10 Powerline Home Automation TX \u2014 Complementary Pulse-Burst Encoding",
      "lane": 2,
      "clock_hz": 60000000,
      "instr_count": 19,
      "timings": [
        {
          "name": "x10_burst",
          "spec": "exact=16"
        }
      ],
      "asm": "; X10 Powerline Home Automation TX \u2014 Complementary Pulse-Burst Encoding\n; Pin 0: 120 kHz burst envelope (bit1=1-0, bit0=0-1). 16c/half exact.\n.lane 2\n.clock_hz 60000000\n\n    pin_set 0 [7]\nx10_n:\n    btx_ne x10_g\n    pin_set 0\n    halt\nx10_g:\n    pull\n    movl r1, 8\nx10_b:\n    shift_peek r0, 1\n    andi r0, 1\n    bnz x10_1\n    pin_set 0 [15]\n    pin_set 1 [15]\n    jmp x10_a\nx10_1:\n    .timing_begin x10_burst exact=16\n    pin_set 1 [15]\n    .timing_end x10_burst\n    pin_set 0 [15]\nx10_a:\n    mov r0, osr\n    add r0, r0\n    mov osr, r0\n    djnz r1, x10_b\n    jmp x10_n\n"
    }
  ]
};
