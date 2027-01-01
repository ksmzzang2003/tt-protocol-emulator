window.CHRONOS_DATA = {
  "chip": {
    "name": "Chronos-7",
    "top_module": "tt_um_chronos",
    "config": "1-Format TTA (PIPE_IR=1, 5x 256x32 SRAM, FIFO-16, 2-FF CDC, Mealy-4, Meta-Lane)",
    "process": "ihp-sg13cmos5l (130nm 5-metal)",
    "tiles": "8x4 (1,724.16 x 710.64 um)",
    "area_mm2": 1.225,
    "sram": "5 x RM_IHPSG13_1P_256x32_c2_bm_bist (40 Kbit / 1,280 words)",
    "stdcells": 28210,
    "dffs": 3654,
    "core_util_pct": 56.35,
    "fmax_mhz": {
      "slow": 75.48,
      "typ": 119.96,
      "fast": 181.41
    },
    "power_mw_typ": 23.67,
    "wirelength_m": 1.677,
    "vias": 201236,
    "drc": 0,
    "antenna": 0,
    "lvs_devices": 28219,
    "lvs_nets": 28200,
    "gl_tests": "9/9 PASS (44,551 cycles in 0.230s)",
    "harden_wall_time": "16m17s"
  },
  "benchmarks": {
    "lean_theorems": 33,
    "lean_decls": 68728,
    "lean_pluplu_ms": 266.6,
    "lean_aitp_ms": 568.8,
    "sby_suites": 16,
    "sby_tasks": 42,
    "eqy_passed": "8/8",
    "flagship_count": 28,
    "archive_count": 0,
    "compliance_suites": "28/28 semantic flagships (0 edge-only)",
    "lockstep": "1,000,000 cycles (0 mismatches)",
    "external_wire_tcpdump": true,
    "simd64": {
      "threads": 10,
      "concurrent_lanes": 640,
      "iverilog_baselines": {
        "top5_chip_cycles_per_s": 89310.0,
        "top5_lane_cycles_per_s": 446560.0,
        "single_lane_cycles_per_s": 822000.0
      },
      "crosscheck": {
        "lane_cycles": 640000,
        "wall_s": 0.0127,
        "mismatches": 0
      },
      "mutant_sweep_64": {
        "killed": 64,
        "total": 64,
        "wall_ms": 0.0189
      },
      "mutant_campaign_2560": {
        "killed": 2560,
        "total": 2560,
        "wall_ms": 0.0352
      },
      "dynamic_swar": {
        "lane_cycles": 614400000,
        "wall_s": 0.0282,
        "gcycles_per_s": 21.771,
        "speedup_vs_5l_iverilog_lane": 48751.9,
        "speedup_vs_1l_iverilog": 26485.0,
        "speedup_vs_5l_iverilog_chip": 243765.2
      },
      "compiled_swar": {
        "lane_cycles": 614400000,
        "wall_s": 0.02,
        "gcycles_per_s": 30.649,
        "speedup_vs_5l_iverilog_lane": 68633.4,
        "speedup_vs_1l_iverilog": 37285.8,
        "speedup_vs_5l_iverilog_chip": 343174.7
      }
    },
    "splice": {
      "cold_full": {
        "nodes_run": 5,
        "nodes_cached": 0,
        "wall_ms": 2445.56,
        "nodes": [
          {
            "id": "lint_top",
            "effect": "Effect::Lint",
            "ran": true,
            "ms": 116.197
          },
          {
            "id": "sby_tta_safe",
            "effect": "Effect::SbyProof",
            "ran": true,
            "ms": 1807.022
          },
          {
            "id": "simd_check",
            "effect": "Effect::SimdCheck",
            "ran": true,
            "ms": 67.782
          },
          {
            "id": "verilator_flagships",
            "effect": "Effect::VerilatorFlagship",
            "ran": true,
            "ms": 245.317
          },
          {
            "id": "lean_chronosmin",
            "effect": "Effect::LeanCheck",
            "ran": true,
            "ms": 207.057
          }
        ]
      },
      "warm_noop": {
        "nodes_run": 0,
        "nodes_cached": 5,
        "wall_ms": 0.576,
        "nodes": [
          {
            "id": "lint_top",
            "effect": "Effect::Lint",
            "ran": false,
            "ms": 0.0
          },
          {
            "id": "sby_tta_safe",
            "effect": "Effect::SbyProof",
            "ran": false,
            "ms": 0.0
          },
          {
            "id": "simd_check",
            "effect": "Effect::SimdCheck",
            "ran": false,
            "ms": 0.0
          },
          {
            "id": "verilator_flagships",
            "effect": "Effect::VerilatorFlagship",
            "ran": false,
            "ms": 0.0
          },
          {
            "id": "lean_chronosmin",
            "effect": "Effect::LeanCheck",
            "ran": false,
            "ms": 0.0
          }
        ]
      },
      "splice_1_fw": {
        "nodes_run": 1,
        "nodes_cached": 4,
        "wall_ms": 224.24,
        "nodes": [
          {
            "id": "lint_top",
            "effect": "Effect::Lint",
            "ran": false,
            "ms": 0.0
          },
          {
            "id": "sby_tta_safe",
            "effect": "Effect::SbyProof",
            "ran": false,
            "ms": 0.0
          },
          {
            "id": "simd_check",
            "effect": "Effect::SimdCheck",
            "ran": false,
            "ms": 0.0
          },
          {
            "id": "verilator_flagships",
            "effect": "Effect::VerilatorFlagship",
            "ran": true,
            "ms": 223.719
          },
          {
            "id": "lean_chronosmin",
            "effect": "Effect::LeanCheck",
            "ran": false,
            "ms": 0.0
          }
        ]
      },
      "splice_1_lean": {
        "nodes_run": 1,
        "nodes_cached": 4,
        "wall_ms": 209.001,
        "nodes": [
          {
            "id": "lint_top",
            "effect": "Effect::Lint",
            "ran": false,
            "ms": 0.0
          },
          {
            "id": "sby_tta_safe",
            "effect": "Effect::SbyProof",
            "ran": false,
            "ms": 0.0
          },
          {
            "id": "simd_check",
            "effect": "Effect::SimdCheck",
            "ran": false,
            "ms": 0.0
          },
          {
            "id": "verilator_flagships",
            "effect": "Effect::VerilatorFlagship",
            "ran": false,
            "ms": 0.0
          },
          {
            "id": "lean_chronosmin",
            "effect": "Effect::LeanCheck",
            "ran": true,
            "ms": 208.491
          }
        ]
      },
      "warm_speedup_vs_cold": 4248.8,
      "fw_splice_speedup_vs_cold": 10.91,
      "lean_splice_speedup_vs_cold": 11.7
    },
    "fpga_synth": {
      "target": "Lattice ECP5 (Yosys synth_ecp5 -abc9)",
      "lut4": 7596,
      "ff": 2616,
      "dp16kd": 5,
      "ccu2c": 590,
      "dpr16x4": 20,
      "time_s": 6.89,
      "problems": 0,
      "bench_tested": false
    },
    "synth_64": {
      "seeds_tested": 64,
      "clean_ok": 32,
      "clean_total": 32,
      "jitter_1c_ok": 32,
      "jitter_1c_total": 32,
      "period_within_1c": 64,
      "valid_reply_ok": 64,
      "glitch_reject_ok": 64,
      "zero_jitter_hotswap_ok": 64,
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
      "chip_5lane_hotswap": "META_RESULT cs_high=1 t1_before=12 t1_after=20 p2_samples=36 p2_bad=0 p3_samples=36 p3_bad=0",
      "bench_wall_s": 0.2488,
      "all_passed": true
    },
    "atlas_proof": {
      "line_unit_atlas": {
        "lut_states": 524288,
        "rlc_states": 131072,
        "mismatches": 0,
        "ms": 14.83
      },
      "crc32_atlas": {
        "canonical_stds": 16,
        "random_polys": 1024,
        "widths_covered": 32,
        "reflect_modes": 2,
        "total_bit_steps": 33792,
        "mismatches": 0,
        "ms": 0.81
      },
      "total_checks": 689152,
      "total_mismatches": 0,
      "all_passed": true
    },
    "gl_suite": {
      "suite": "Chronos-7 Post-PnR Gate-Level Suite",
      "netlist": "tt_submission/tt_um_chronos.v",
      "tests_passed": 9,
      "tests_total": 9,
      "total_cycles": 44551,
      "wall_s": 0.2302,
      "kcycles_per_s": 193.56,
      "meta_lane_cs_high": true,
      "meta_lane_peer_jitter_cycles": 0,
      "live_hotswap_peer_jitter_cycles": 0
    },
    "pin_timing_3corner": {
      "slow": {
        "corner_name": "nom_slow_1p08V_125C",
        "pvt": "1.08 V, 125 \u00b0C (SS)",
        "fmax_mhz": 75.4772,
        "setup_clock_skew_ps": 524.47,
        "hold_clock_skew_ps": -454.56,
        "power_mw": {
          "sequential": 11.742,
          "combinational": 0.285,
          "clock": 6.333,
          "macro": 0.415,
          "total": 18.774
        },
        "clk": {
          "cap_pf": 0.2286,
          "min_clock_tree_path_ps": {
            "rise": 1462.59,
            "fall": 1407.7
          },
          "max_clock_tree_path_ps": {
            "rise": 1626.92,
            "fall": 1537.26
          }
        },
        "input_worst_setup_rising_ps": -639.98,
        "input_worst_hold_rising_ps": 1381.56,
        "bus_skew_0p039pf": {
          "uo_out": {
            "count": 8,
            "rise_min_ps": 1982.93,
            "rise_max_ps": 2080.15,
            "rise_skew_ps": 97.22,
            "fall_min_ps": 1956.37,
            "fall_max_ps": 2044.66,
            "fall_skew_ps": 88.29
          },
          "uio_out": {
            "count": 8,
            "rise_min_ps": 2002.73,
            "rise_max_ps": 2091.29,
            "rise_skew_ps": 88.56,
            "fall_min_ps": 1976.27,
            "fall_max_ps": 2054.89,
            "fall_skew_ps": 78.62
          },
          "uio_oe": {
            "count": 8,
            "rise_min_ps": 1987.19,
            "rise_max_ps": 2073.86,
            "rise_skew_ps": 86.67,
            "fall_min_ps": 1959.87,
            "fall_max_ps": 2039.25,
            "fall_skew_ps": 79.38
          },
          "all_24_outputs": {
            "count": 24,
            "rise_min_ps": 1982.93,
            "rise_max_ps": 2091.29,
            "rise_skew_ps": 108.36,
            "fall_min_ps": 1956.37,
            "fall_max_ps": 2054.89,
            "fall_skew_ps": 98.52
          }
        },
        "bus_skew_0p108pf": {
          "uo_out": {
            "count": 8,
            "rise_min_ps": 2282.06,
            "rise_max_ps": 2379.28,
            "rise_skew_ps": 97.22,
            "fall_min_ps": 2210.85,
            "fall_max_ps": 2299.14,
            "fall_skew_ps": 88.29
          },
          "uio_out": {
            "count": 8,
            "rise_min_ps": 2301.88,
            "rise_max_ps": 2390.42,
            "rise_skew_ps": 88.54,
            "fall_min_ps": 2230.75,
            "fall_max_ps": 2309.37,
            "fall_skew_ps": 78.62
          },
          "uio_oe": {
            "count": 8,
            "rise_min_ps": 2286.34,
            "rise_max_ps": 2372.98,
            "rise_skew_ps": 86.64,
            "fall_min_ps": 2214.36,
            "fall_max_ps": 2293.73,
            "fall_skew_ps": 79.37
          },
          "all_24_outputs": {
            "count": 24,
            "rise_min_ps": 2282.06,
            "rise_max_ps": 2390.42,
            "rise_skew_ps": 108.36,
            "fall_min_ps": 2210.85,
            "fall_max_ps": 2309.37,
            "fall_skew_ps": 98.52
          }
        },
        "outputs": {
          "uio_oe[7]": {
            "cap_pf": 0.2401,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2063.82,
              "cell_fall_ps": 2029.19,
              "rise_slew_ps": 255.76,
              "fall_slew_ps": 206.8
            },
            "load_0p108pf": {
              "cell_rise_ps": 2362.95,
              "cell_fall_ps": 2283.67,
              "rise_slew_ps": 683.18,
              "fall_slew_ps": 547.66
            }
          },
          "uio_oe[6]": {
            "cap_pf": 0.2329,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2073.86,
              "cell_fall_ps": 2039.25,
              "rise_slew_ps": 255.76,
              "fall_slew_ps": 206.8
            },
            "load_0p108pf": {
              "cell_rise_ps": 2372.98,
              "cell_fall_ps": 2293.73,
              "rise_slew_ps": 683.18,
              "fall_slew_ps": 547.66
            }
          },
          "uio_oe[5]": {
            "cap_pf": 0.192,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2048.12,
              "cell_fall_ps": 2015.4,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.84
            },
            "load_0p108pf": {
              "cell_rise_ps": 2347.26,
              "cell_fall_ps": 2269.88,
              "rise_slew_ps": 683.2,
              "fall_slew_ps": 547.66
            }
          },
          "uio_oe[4]": {
            "cap_pf": 0.1683,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2068.9,
              "cell_fall_ps": 2036.18,
              "rise_slew_ps": 255.78,
              "fall_slew_ps": 207.29
            },
            "load_0p108pf": {
              "cell_rise_ps": 2368.13,
              "cell_fall_ps": 2290.68,
              "rise_slew_ps": 683.35,
              "fall_slew_ps": 547.66
            }
          },
          "uio_oe[3]": {
            "cap_pf": 0.0018,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2002.84,
              "cell_fall_ps": 1976.37,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.89
            },
            "load_0p108pf": {
              "cell_rise_ps": 2301.99,
              "cell_fall_ps": 2230.86,
              "rise_slew_ps": 683.21,
              "fall_slew_ps": 547.66
            }
          },
          "uio_oe[2]": {
            "cap_pf": 0.001,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2002.82,
              "cell_fall_ps": 1976.37,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.89
            },
            "load_0p108pf": {
              "cell_rise_ps": 2301.97,
              "cell_fall_ps": 2230.85,
              "rise_slew_ps": 683.21,
              "fall_slew_ps": 547.66
            }
          },
          "uio_oe[1]": {
            "cap_pf": 0.0432,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1987.19,
              "cell_fall_ps": 1959.87,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.88
            },
            "load_0p108pf": {
              "cell_rise_ps": 2286.34,
              "cell_fall_ps": 2214.36,
              "rise_slew_ps": 683.21,
              "fall_slew_ps": 547.66
            }
          },
          "uio_oe[0]": {
            "cap_pf": 0.0324,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1989.67,
              "cell_fall_ps": 1962.41,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.86
            },
            "load_0p108pf": {
              "cell_rise_ps": 2288.81,
              "cell_fall_ps": 2216.89,
              "rise_slew_ps": 683.2,
              "fall_slew_ps": 547.66
            }
          },
          "uio_out[7]": {
            "cap_pf": 0.2393,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2091.29,
              "cell_fall_ps": 2054.89,
              "rise_slew_ps": 255.76,
              "fall_slew_ps": 206.8
            },
            "load_0p108pf": {
              "cell_rise_ps": 2390.42,
              "cell_fall_ps": 2309.37,
              "rise_slew_ps": 683.18,
              "fall_slew_ps": 547.66
            }
          },
          "uio_out[6]": {
            "cap_pf": 0.252,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2086.36,
              "cell_fall_ps": 2050.72,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.91
            },
            "load_0p108pf": {
              "cell_rise_ps": 2385.52,
              "cell_fall_ps": 2305.21,
              "rise_slew_ps": 683.22,
              "fall_slew_ps": 547.66
            }
          },
          "uio_out[5]": {
            "cap_pf": 0.1563,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2054.22,
              "cell_fall_ps": 2022.87,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.93
            },
            "load_0p108pf": {
              "cell_rise_ps": 2353.37,
              "cell_fall_ps": 2277.36,
              "rise_slew_ps": 683.23,
              "fall_slew_ps": 547.66
            }
          },
          "uio_out[4]": {
            "cap_pf": 0.0011,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2004.21,
              "cell_fall_ps": 1977.75,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.9
            },
            "load_0p108pf": {
              "cell_rise_ps": 2303.36,
              "cell_fall_ps": 2232.24,
              "rise_slew_ps": 683.22,
              "fall_slew_ps": 547.66
            }
          },
          "uio_out[3]": {
            "cap_pf": 0.002,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2004.22,
              "cell_fall_ps": 1977.75,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.9
            },
            "load_0p108pf": {
              "cell_rise_ps": 2303.37,
              "cell_fall_ps": 2232.24,
              "rise_slew_ps": 683.22,
              "fall_slew_ps": 547.66
            }
          },
          "uio_out[2]": {
            "cap_pf": 0.0021,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2004.07,
              "cell_fall_ps": 1977.6,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.9
            },
            "load_0p108pf": {
              "cell_rise_ps": 2303.22,
              "cell_fall_ps": 2232.08,
              "rise_slew_ps": 683.22,
              "fall_slew_ps": 547.66
            }
          },
          "uio_out[1]": {
            "cap_pf": 0.0012,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2002.91,
              "cell_fall_ps": 1976.45,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.9
            },
            "load_0p108pf": {
              "cell_rise_ps": 2302.06,
              "cell_fall_ps": 2230.93,
              "rise_slew_ps": 683.22,
              "fall_slew_ps": 547.66
            }
          },
          "uio_out[0]": {
            "cap_pf": 0.0012,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2002.73,
              "cell_fall_ps": 1976.27,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.9
            },
            "load_0p108pf": {
              "cell_rise_ps": 2301.88,
              "cell_fall_ps": 2230.75,
              "rise_slew_ps": 683.22,
              "fall_slew_ps": 547.66
            }
          },
          "uo_out[7]": {
            "cap_pf": 0.1558,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2023.22,
              "cell_fall_ps": 1991.56,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.87
            },
            "load_0p108pf": {
              "cell_rise_ps": 2322.36,
              "cell_fall_ps": 2246.04,
              "rise_slew_ps": 683.21,
              "fall_slew_ps": 547.66
            }
          },
          "uo_out[6]": {
            "cap_pf": 0.1896,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2025.45,
              "cell_fall_ps": 1992.66,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.88
            },
            "load_0p108pf": {
              "cell_rise_ps": 2324.6,
              "cell_fall_ps": 2247.15,
              "rise_slew_ps": 683.21,
              "fall_slew_ps": 547.66
            }
          },
          "uo_out[5]": {
            "cap_pf": 0.2359,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2080.15,
              "cell_fall_ps": 2044.66,
              "rise_slew_ps": 255.76,
              "fall_slew_ps": 206.8
            },
            "load_0p108pf": {
              "cell_rise_ps": 2379.28,
              "cell_fall_ps": 2299.14,
              "rise_slew_ps": 683.18,
              "fall_slew_ps": 547.66
            }
          },
          "uo_out[4]": {
            "cap_pf": 0.1044,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2041.45,
              "cell_fall_ps": 2012.39,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.91
            },
            "load_0p108pf": {
              "cell_rise_ps": 2340.6,
              "cell_fall_ps": 2266.88,
              "rise_slew_ps": 683.22,
              "fall_slew_ps": 547.66
            }
          },
          "uo_out[3]": {
            "cap_pf": 0.0135,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1982.93,
              "cell_fall_ps": 1956.37,
              "rise_slew_ps": 255.76,
              "fall_slew_ps": 206.82
            },
            "load_0p108pf": {
              "cell_rise_ps": 2282.06,
              "cell_fall_ps": 2210.85,
              "rise_slew_ps": 683.19,
              "fall_slew_ps": 547.66
            }
          },
          "uo_out[2]": {
            "cap_pf": 0.0008,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2003.42,
              "cell_fall_ps": 1976.97,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.9
            },
            "load_0p108pf": {
              "cell_rise_ps": 2302.57,
              "cell_fall_ps": 2231.45,
              "rise_slew_ps": 683.22,
              "fall_slew_ps": 547.66
            }
          },
          "uo_out[1]": {
            "cap_pf": 0.0115,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1987.44,
              "cell_fall_ps": 1960.9,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.88
            },
            "load_0p108pf": {
              "cell_rise_ps": 2286.58,
              "cell_fall_ps": 2215.38,
              "rise_slew_ps": 683.21,
              "fall_slew_ps": 547.66
            }
          },
          "uo_out[0]": {
            "cap_pf": 0.0132,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 2001.78,
              "cell_fall_ps": 1975.2,
              "rise_slew_ps": 255.77,
              "fall_slew_ps": 206.88
            },
            "load_0p108pf": {
              "cell_rise_ps": 2300.92,
              "cell_fall_ps": 2229.68,
              "rise_slew_ps": 683.21,
              "fall_slew_ps": 547.66
            }
          }
        },
        "inputs": {
          "ui_in[7]": {
            "setup_rising_ps": {
              "rise": -1144.16,
              "fall": -1187.45
            },
            "hold_rising_ps": {
              "rise": 1270.06,
              "fall": 1349.96
            }
          },
          "ui_in[6]": {
            "setup_rising_ps": {
              "rise": -1180.54,
              "fall": -1219.53
            },
            "hold_rising_ps": {
              "rise": 1305.78,
              "fall": 1381.56
            }
          },
          "ui_in[5]": {
            "setup_rising_ps": {
              "rise": -1180.07,
              "fall": -1219.01
            },
            "hold_rising_ps": {
              "rise": 1305.35,
              "fall": 1381.06
            }
          },
          "ui_in[4]": {
            "setup_rising_ps": {
              "rise": -1129.48,
              "fall": -1174.54
            },
            "hold_rising_ps": {
              "rise": 1255.94,
              "fall": 1337.57
            }
          },
          "ui_in[3]": {
            "setup_rising_ps": {
              "rise": -1174.19,
              "fall": -1213.74
            },
            "hold_rising_ps": {
              "rise": 1299.64,
              "fall": 1375.93
            }
          },
          "ui_in[2]": {
            "setup_rising_ps": {
              "rise": -686.7,
              "fall": -810.47
            },
            "hold_rising_ps": {
              "rise": 1004.12,
              "fall": 1118.33
            }
          },
          "ui_in[1]": {
            "setup_rising_ps": {
              "rise": -639.98,
              "fall": -758.25
            },
            "hold_rising_ps": {
              "rise": 972.7,
              "fall": 1087.53
            }
          },
          "ui_in[0]": {
            "setup_rising_ps": {
              "rise": -848.94,
              "fall": -857.47
            },
            "hold_rising_ps": {
              "rise": 1021.87,
              "fall": 1110.88
            }
          },
          "uio_in[7]": {
            "setup_rising_ps": {
              "rise": -1179.09,
              "fall": -1218.19
            },
            "hold_rising_ps": {
              "rise": 1304.3,
              "fall": 1380.16
            }
          },
          "uio_in[6]": {
            "setup_rising_ps": {
              "rise": -1180.57,
              "fall": -1219.49
            },
            "hold_rising_ps": {
              "rise": 1305.74,
              "fall": 1381.42
            }
          },
          "uio_in[5]": {
            "setup_rising_ps": {
              "rise": -1109.34,
              "fall": -1157.13
            },
            "hold_rising_ps": {
              "rise": 1236.38,
              "fall": 1320.6
            }
          },
          "uio_in[4]": {
            "setup_rising_ps": {
              "rise": -1179.99,
              "fall": -1219.03
            },
            "hold_rising_ps": {
              "rise": 1305.25,
              "fall": 1381.06
            }
          },
          "uio_in[3]": {
            "setup_rising_ps": {
              "rise": -1178.71,
              "fall": -1217.88
            },
            "hold_rising_ps": {
              "rise": 1303.95,
              "fall": 1379.89
            }
          },
          "uio_in[2]": {
            "setup_rising_ps": {
              "rise": -1178.06,
              "fall": -1217.38
            },
            "hold_rising_ps": {
              "rise": 1303.37,
              "fall": 1379.46
            }
          },
          "uio_in[1]": {
            "setup_rising_ps": {
              "rise": -1128.85,
              "fall": -1173.99
            },
            "hold_rising_ps": {
              "rise": 1255.28,
              "fall": 1336.95
            }
          },
          "uio_in[0]": {
            "setup_rising_ps": {
              "rise": -1139.73,
              "fall": -1183.9
            },
            "hold_rising_ps": {
              "rise": 1264.93,
              "fall": 1345.67
            }
          }
        }
      },
      "typ": {
        "corner_name": "nom_typ_1p20V_25C",
        "pvt": "1.20 V, 25 \u00b0C (TT)",
        "fmax_mhz": 119.9612,
        "setup_clock_skew_ps": 402.41,
        "hold_clock_skew_ps": -327.7,
        "power_mw": {
          "sequential": 14.663,
          "combinational": 0.357,
          "clock": 8.115,
          "macro": 0.533,
          "total": 23.669
        },
        "clk": {
          "cap_pf": 0.2301,
          "min_clock_tree_path_ps": {
            "rise": 955.99,
            "fall": 891.66
          },
          "max_clock_tree_path_ps": {
            "rise": 1065.52,
            "fall": 1018.07
          }
        },
        "input_worst_setup_rising_ps": -428.98,
        "input_worst_hold_rising_ps": 917.53,
        "bus_skew_0p039pf": {
          "uo_out": {
            "count": 8,
            "rise_min_ps": 1302.88,
            "rise_max_ps": 1383.7,
            "rise_skew_ps": 80.82,
            "fall_min_ps": 1278.85,
            "fall_max_ps": 1348.01,
            "fall_skew_ps": 69.16
          },
          "uio_out": {
            "count": 8,
            "rise_min_ps": 1317.11,
            "rise_max_ps": 1393.87,
            "rise_skew_ps": 76.76,
            "fall_min_ps": 1293.15,
            "fall_max_ps": 1356.58,
            "fall_skew_ps": 63.43
          },
          "uio_oe": {
            "count": 8,
            "rise_min_ps": 1304.05,
            "rise_max_ps": 1379.38,
            "rise_skew_ps": 75.33,
            "fall_min_ps": 1279.22,
            "fall_max_ps": 1344.08,
            "fall_skew_ps": 64.86
          },
          "all_24_outputs": {
            "count": 24,
            "rise_min_ps": 1302.88,
            "rise_max_ps": 1393.87,
            "rise_skew_ps": 90.99,
            "fall_min_ps": 1278.85,
            "fall_max_ps": 1356.58,
            "fall_skew_ps": 77.73
          }
        },
        "bus_skew_0p108pf": {
          "uo_out": {
            "count": 8,
            "rise_min_ps": 1494.13,
            "rise_max_ps": 1574.94,
            "rise_skew_ps": 80.81,
            "fall_min_ps": 1431.31,
            "fall_max_ps": 1500.47,
            "fall_skew_ps": 69.16
          },
          "uio_out": {
            "count": 8,
            "rise_min_ps": 1508.35,
            "rise_max_ps": 1585.12,
            "rise_skew_ps": 76.77,
            "fall_min_ps": 1445.61,
            "fall_max_ps": 1509.04,
            "fall_skew_ps": 63.43
          },
          "uio_oe": {
            "count": 8,
            "rise_min_ps": 1495.29,
            "rise_max_ps": 1570.63,
            "rise_skew_ps": 75.34,
            "fall_min_ps": 1431.69,
            "fall_max_ps": 1496.54,
            "fall_skew_ps": 64.85
          },
          "all_24_outputs": {
            "count": 24,
            "rise_min_ps": 1494.13,
            "rise_max_ps": 1585.12,
            "rise_skew_ps": 90.99,
            "fall_min_ps": 1431.31,
            "fall_max_ps": 1509.04,
            "fall_skew_ps": 77.73
          }
        },
        "outputs": {
          "uio_oe[7]": {
            "cap_pf": 0.2401,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1369.59,
              "cell_fall_ps": 1334.46,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1560.84,
              "cell_fall_ps": 1486.92,
              "rise_slew_ps": 442.43,
              "fall_slew_ps": 331.29
            }
          },
          "uio_oe[6]": {
            "cap_pf": 0.2329,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1379.38,
              "cell_fall_ps": 1344.08,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1570.63,
              "cell_fall_ps": 1496.54,
              "rise_slew_ps": 442.43,
              "fall_slew_ps": 331.29
            }
          },
          "uio_oe[5]": {
            "cap_pf": 0.192,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1361.09,
              "cell_fall_ps": 1330.18,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1552.33,
              "cell_fall_ps": 1482.64,
              "rise_slew_ps": 442.44,
              "fall_slew_ps": 331.3
            }
          },
          "uio_oe[4]": {
            "cap_pf": 0.1683,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1371.43,
              "cell_fall_ps": 1339.74,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1562.62,
              "cell_fall_ps": 1492.22,
              "rise_slew_ps": 442.63,
              "fall_slew_ps": 331.33
            }
          },
          "uio_oe[3]": {
            "cap_pf": 0.0018,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1317.42,
              "cell_fall_ps": 1293.46,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1508.66,
              "cell_fall_ps": 1445.93,
              "rise_slew_ps": 442.46,
              "fall_slew_ps": 331.3
            }
          },
          "uio_oe[2]": {
            "cap_pf": 0.001,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1317.41,
              "cell_fall_ps": 1293.45,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1508.64,
              "cell_fall_ps": 1445.91,
              "rise_slew_ps": 442.46,
              "fall_slew_ps": 331.3
            }
          },
          "uio_oe[1]": {
            "cap_pf": 0.0432,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1304.05,
              "cell_fall_ps": 1279.22,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1495.29,
              "cell_fall_ps": 1431.69,
              "rise_slew_ps": 442.45,
              "fall_slew_ps": 331.3
            }
          },
          "uio_oe[0]": {
            "cap_pf": 0.0324,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1305.03,
              "cell_fall_ps": 1280.4,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1496.27,
              "cell_fall_ps": 1432.86,
              "rise_slew_ps": 442.45,
              "fall_slew_ps": 331.3
            }
          },
          "uio_out[7]": {
            "cap_pf": 0.2393,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1393.87,
              "cell_fall_ps": 1356.58,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1585.12,
              "cell_fall_ps": 1509.04,
              "rise_slew_ps": 442.43,
              "fall_slew_ps": 331.29
            }
          },
          "uio_out[6]": {
            "cap_pf": 0.252,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1386.9,
              "cell_fall_ps": 1351.21,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1578.13,
              "cell_fall_ps": 1503.68,
              "rise_slew_ps": 442.47,
              "fall_slew_ps": 331.3
            }
          },
          "uio_out[5]": {
            "cap_pf": 0.1563,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1365.57,
              "cell_fall_ps": 1335.55,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1556.8,
              "cell_fall_ps": 1488.02,
              "rise_slew_ps": 442.48,
              "fall_slew_ps": 331.3
            }
          },
          "uio_out[4]": {
            "cap_pf": 0.0011,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1318.67,
              "cell_fall_ps": 1294.71,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1509.91,
              "cell_fall_ps": 1447.18,
              "rise_slew_ps": 442.46,
              "fall_slew_ps": 331.3
            }
          },
          "uio_out[3]": {
            "cap_pf": 0.002,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1318.69,
              "cell_fall_ps": 1294.72,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1509.92,
              "cell_fall_ps": 1447.19,
              "rise_slew_ps": 442.46,
              "fall_slew_ps": 331.3
            }
          },
          "uio_out[2]": {
            "cap_pf": 0.0021,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1318.52,
              "cell_fall_ps": 1294.56,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1509.76,
              "cell_fall_ps": 1447.02,
              "rise_slew_ps": 442.46,
              "fall_slew_ps": 331.3
            }
          },
          "uio_out[1]": {
            "cap_pf": 0.0012,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1317.3,
              "cell_fall_ps": 1293.34,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1508.54,
              "cell_fall_ps": 1445.8,
              "rise_slew_ps": 442.46,
              "fall_slew_ps": 331.3
            }
          },
          "uio_out[0]": {
            "cap_pf": 0.0012,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1317.11,
              "cell_fall_ps": 1293.15,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1508.35,
              "cell_fall_ps": 1445.61,
              "rise_slew_ps": 442.46,
              "fall_slew_ps": 331.3
            }
          },
          "uo_out[7]": {
            "cap_pf": 0.1558,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1335.75,
              "cell_fall_ps": 1305.07,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1526.99,
              "cell_fall_ps": 1457.53,
              "rise_slew_ps": 442.45,
              "fall_slew_ps": 331.3
            }
          },
          "uo_out[6]": {
            "cap_pf": 0.1896,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1337.38,
              "cell_fall_ps": 1306.3,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1528.62,
              "cell_fall_ps": 1458.77,
              "rise_slew_ps": 442.46,
              "fall_slew_ps": 331.3
            }
          },
          "uo_out[5]": {
            "cap_pf": 0.2359,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1383.7,
              "cell_fall_ps": 1348.01,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1574.94,
              "cell_fall_ps": 1500.47,
              "rise_slew_ps": 442.43,
              "fall_slew_ps": 331.29
            }
          },
          "uo_out[4]": {
            "cap_pf": 0.1044,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1354.19,
              "cell_fall_ps": 1327.51,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1545.42,
              "cell_fall_ps": 1479.97,
              "rise_slew_ps": 442.47,
              "fall_slew_ps": 331.3
            }
          },
          "uo_out[3]": {
            "cap_pf": 0.0135,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1302.88,
              "cell_fall_ps": 1278.85,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1494.13,
              "cell_fall_ps": 1431.31,
              "rise_slew_ps": 442.43,
              "fall_slew_ps": 331.3
            }
          },
          "uo_out[2]": {
            "cap_pf": 0.0008,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1317.84,
              "cell_fall_ps": 1293.88,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1509.08,
              "cell_fall_ps": 1446.35,
              "rise_slew_ps": 442.46,
              "fall_slew_ps": 331.3
            }
          },
          "uo_out[1]": {
            "cap_pf": 0.0115,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1303.79,
              "cell_fall_ps": 1279.76,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1495.03,
              "cell_fall_ps": 1432.22,
              "rise_slew_ps": 442.46,
              "fall_slew_ps": 331.3
            }
          },
          "uo_out[0]": {
            "cap_pf": 0.0132,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 1315.83,
              "cell_fall_ps": 1291.74,
              "rise_slew_ps": 165.51,
              "fall_slew_ps": 125.04
            },
            "load_0p108pf": {
              "cell_rise_ps": 1507.07,
              "cell_fall_ps": 1444.21,
              "rise_slew_ps": 442.45,
              "fall_slew_ps": 331.3
            }
          }
        },
        "inputs": {
          "ui_in[7]": {
            "setup_rising_ps": {
              "rise": -775.43,
              "fall": -791.88
            },
            "hold_rising_ps": {
              "rise": 854.96,
              "fall": 895.56
            }
          },
          "ui_in[6]": {
            "setup_rising_ps": {
              "rise": -800.71,
              "fall": -813.87
            },
            "hold_rising_ps": {
              "rise": 879.91,
              "fall": 917.53
            }
          },
          "ui_in[5]": {
            "setup_rising_ps": {
              "rise": -800.42,
              "fall": -813.54
            },
            "hold_rising_ps": {
              "rise": 879.68,
              "fall": 917.26
            }
          },
          "ui_in[4]": {
            "setup_rising_ps": {
              "rise": -766.85,
              "fall": -784.75
            },
            "hold_rising_ps": {
              "rise": 846.78,
              "fall": 888.74
            }
          },
          "ui_in[3]": {
            "setup_rising_ps": {
              "rise": -796.68,
              "fall": -810.29
            },
            "hold_rising_ps": {
              "rise": 876.05,
              "fall": 914.06
            }
          },
          "ui_in[2]": {
            "setup_rising_ps": {
              "rise": -475.71,
              "fall": -544.34
            },
            "hold_rising_ps": {
              "rise": 690.79,
              "fall": 754.95
            }
          },
          "ui_in[1]": {
            "setup_rising_ps": {
              "rise": -428.98,
              "fall": -496.21
            },
            "hold_rising_ps": {
              "rise": 665.25,
              "fall": 727.03
            }
          },
          "ui_in[0]": {
            "setup_rising_ps": {
              "rise": -577.92,
              "fall": -589.73
            },
            "hold_rising_ps": {
              "rise": 688.76,
              "fall": 743.88
            }
          },
          "uio_in[7]": {
            "setup_rising_ps": {
              "rise": -799.61,
              "fall": -812.84
            },
            "hold_rising_ps": {
              "rise": 878.78,
              "fall": 916.46
            }
          },
          "uio_in[6]": {
            "setup_rising_ps": {
              "rise": -800.51,
              "fall": -813.61
            },
            "hold_rising_ps": {
              "rise": 879.65,
              "fall": 917.21
            }
          },
          "uio_in[5]": {
            "setup_rising_ps": {
              "rise": -753.23,
              "fall": -773.4
            },
            "hold_rising_ps": {
              "rise": 833.54,
              "fall": 877.5
            }
          },
          "uio_in[4]": {
            "setup_rising_ps": {
              "rise": -800.32,
              "fall": -813.51
            },
            "hold_rising_ps": {
              "rise": 879.53,
              "fall": 917.18
            }
          },
          "uio_in[3]": {
            "setup_rising_ps": {
              "rise": -799.42,
              "fall": -812.7
            },
            "hold_rising_ps": {
              "rise": 878.6,
              "fall": 916.34
            }
          },
          "uio_in[2]": {
            "setup_rising_ps": {
              "rise": -799.16,
              "fall": -812.57
            },
            "hold_rising_ps": {
              "rise": 878.41,
              "fall": 916.27
            }
          },
          "uio_in[1]": {
            "setup_rising_ps": {
              "rise": -766.49,
              "fall": -784.47
            },
            "hold_rising_ps": {
              "rise": 846.37,
              "fall": 888.35
            }
          },
          "uio_in[0]": {
            "setup_rising_ps": {
              "rise": -771.77,
              "fall": -788.96
            },
            "hold_rising_ps": {
              "rise": 851.1,
              "fall": 892.39
            }
          }
        }
      },
      "fast": {
        "corner_name": "nom_fast_1p32V_m40C",
        "pvt": "1.32 V, -40 \u00b0C (FF)",
        "fmax_mhz": 181.4148,
        "setup_clock_skew_ps": 399.61,
        "hold_clock_skew_ps": -252.05,
        "power_mw": {
          "sequential": 17.765,
          "combinational": 0.454,
          "clock": 10.37,
          "macro": 0.873,
          "total": 29.462
        },
        "clk": {
          "cap_pf": 0.2319,
          "min_clock_tree_path_ps": {
            "rise": 660.75,
            "fall": 603.76
          },
          "max_clock_tree_path_ps": {
            "rise": 752.16,
            "fall": 732.82
          }
        },
        "input_worst_setup_rising_ps": -292.05,
        "input_worst_hold_rising_ps": 653.06,
        "bus_skew_0p039pf": {
          "uo_out": {
            "count": 8,
            "rise_min_ps": 903.87,
            "rise_max_ps": 969.35,
            "rise_skew_ps": 65.48,
            "fall_min_ps": 892.84,
            "fall_max_ps": 951.51,
            "fall_skew_ps": 58.67
          },
          "uio_out": {
            "count": 8,
            "rise_min_ps": 915.03,
            "rise_max_ps": 978.18,
            "rise_skew_ps": 63.15,
            "fall_min_ps": 904.07,
            "fall_max_ps": 960.85,
            "fall_skew_ps": 56.78
          },
          "uio_oe": {
            "count": 8,
            "rise_min_ps": 903.89,
            "rise_max_ps": 965.84,
            "rise_skew_ps": 61.95,
            "fall_min_ps": 892.43,
            "fall_max_ps": 946.94,
            "fall_skew_ps": 54.51
          },
          "all_24_outputs": {
            "count": 24,
            "rise_min_ps": 903.87,
            "rise_max_ps": 978.18,
            "rise_skew_ps": 74.31,
            "fall_min_ps": 892.43,
            "fall_max_ps": 960.85,
            "fall_skew_ps": 68.42
          }
        },
        "bus_skew_0p108pf": {
          "uo_out": {
            "count": 8,
            "rise_min_ps": 1025.36,
            "rise_max_ps": 1090.84,
            "rise_skew_ps": 65.48,
            "fall_min_ps": 994.92,
            "fall_max_ps": 1053.58,
            "fall_skew_ps": 58.66
          },
          "uio_out": {
            "count": 8,
            "rise_min_ps": 1036.52,
            "rise_max_ps": 1099.67,
            "rise_skew_ps": 63.15,
            "fall_min_ps": 1006.15,
            "fall_max_ps": 1062.93,
            "fall_skew_ps": 56.78
          },
          "uio_oe": {
            "count": 8,
            "rise_min_ps": 1025.38,
            "rise_max_ps": 1087.33,
            "rise_skew_ps": 61.95,
            "fall_min_ps": 994.51,
            "fall_max_ps": 1049.02,
            "fall_skew_ps": 54.51
          },
          "all_24_outputs": {
            "count": 24,
            "rise_min_ps": 1025.36,
            "rise_max_ps": 1099.67,
            "rise_skew_ps": 74.31,
            "fall_min_ps": 994.51,
            "fall_max_ps": 1062.93,
            "fall_skew_ps": 68.42
          }
        },
        "outputs": {
          "uio_oe[7]": {
            "cap_pf": 0.2401,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 956.54,
              "cell_fall_ps": 937.14,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1078.03,
              "cell_fall_ps": 1039.22,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_oe[6]": {
            "cap_pf": 0.2329,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 965.84,
              "cell_fall_ps": 946.94,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1087.33,
              "cell_fall_ps": 1049.02,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_oe[5]": {
            "cap_pf": 0.192,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 956.41,
              "cell_fall_ps": 939.76,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1077.9,
              "cell_fall_ps": 1041.83,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_oe[4]": {
            "cap_pf": 0.1683,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 959.02,
              "cell_fall_ps": 943.04,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1080.52,
              "cell_fall_ps": 1045.11,
              "rise_slew_ps": 284.29,
              "fall_slew_ps": 227.59
            }
          },
          "uio_oe[3]": {
            "cap_pf": 0.0018,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 915.51,
              "cell_fall_ps": 904.55,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1037.0,
              "cell_fall_ps": 1006.63,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_oe[2]": {
            "cap_pf": 0.001,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 915.5,
              "cell_fall_ps": 904.54,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1036.99,
              "cell_fall_ps": 1006.62,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_oe[1]": {
            "cap_pf": 0.0432,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 904.3,
              "cell_fall_ps": 892.79,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1025.79,
              "cell_fall_ps": 994.87,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_oe[0]": {
            "cap_pf": 0.0324,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 903.89,
              "cell_fall_ps": 892.43,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1025.38,
              "cell_fall_ps": 994.51,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_out[7]": {
            "cap_pf": 0.2393,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 978.18,
              "cell_fall_ps": 960.85,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1099.67,
              "cell_fall_ps": 1062.93,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_out[6]": {
            "cap_pf": 0.252,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 970.84,
              "cell_fall_ps": 952.16,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1092.33,
              "cell_fall_ps": 1054.24,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_out[5]": {
            "cap_pf": 0.1563,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 959.65,
              "cell_fall_ps": 944.18,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1081.14,
              "cell_fall_ps": 1046.26,
              "rise_slew_ps": 284.28,
              "fall_slew_ps": 227.59
            }
          },
          "uio_out[4]": {
            "cap_pf": 0.0011,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 916.69,
              "cell_fall_ps": 905.73,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1038.18,
              "cell_fall_ps": 1007.81,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_out[3]": {
            "cap_pf": 0.002,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 916.7,
              "cell_fall_ps": 905.74,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1038.19,
              "cell_fall_ps": 1007.81,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_out[2]": {
            "cap_pf": 0.0021,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 916.53,
              "cell_fall_ps": 905.56,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1038.02,
              "cell_fall_ps": 1007.64,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_out[1]": {
            "cap_pf": 0.0012,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 915.23,
              "cell_fall_ps": 904.27,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1036.72,
              "cell_fall_ps": 1006.35,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uio_out[0]": {
            "cap_pf": 0.0012,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 915.03,
              "cell_fall_ps": 904.07,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1036.52,
              "cell_fall_ps": 1006.15,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uo_out[7]": {
            "cap_pf": 0.1558,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 928.82,
              "cell_fall_ps": 913.11,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1050.32,
              "cell_fall_ps": 1015.19,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uo_out[6]": {
            "cap_pf": 0.1896,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 931.08,
              "cell_fall_ps": 914.78,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1052.57,
              "cell_fall_ps": 1016.86,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uo_out[5]": {
            "cap_pf": 0.2359,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 969.35,
              "cell_fall_ps": 951.51,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1090.84,
              "cell_fall_ps": 1053.58,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uo_out[4]": {
            "cap_pf": 0.1044,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 950.71,
              "cell_fall_ps": 937.52,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1072.2,
              "cell_fall_ps": 1039.6,
              "rise_slew_ps": 284.28,
              "fall_slew_ps": 227.59
            }
          },
          "uo_out[3]": {
            "cap_pf": 0.0135,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 905.27,
              "cell_fall_ps": 894.21,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1026.76,
              "cell_fall_ps": 996.29,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uo_out[2]": {
            "cap_pf": 0.0008,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 915.81,
              "cell_fall_ps": 904.84,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1037.3,
              "cell_fall_ps": 1006.92,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uo_out[1]": {
            "cap_pf": 0.0115,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 903.87,
              "cell_fall_ps": 892.84,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1025.36,
              "cell_fall_ps": 994.92,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          },
          "uo_out[0]": {
            "cap_pf": 0.0132,
            "loads_pf": [
              0.001,
              0.0234,
              0.039,
              0.0648,
              0.108,
              0.18,
              0.3
            ],
            "load_0p039pf": {
              "cell_rise_ps": 913.75,
              "cell_fall_ps": 902.65,
              "rise_slew_ps": 106.48,
              "fall_slew_ps": 85.78
            },
            "load_0p108pf": {
              "cell_rise_ps": 1035.24,
              "cell_fall_ps": 1004.73,
              "rise_slew_ps": 284.27,
              "fall_slew_ps": 227.59
            }
          }
        },
        "inputs": {
          "ui_in[7]": {
            "setup_rising_ps": {
              "rise": -550.08,
              "fall": -568.27
            },
            "hold_rising_ps": {
              "rise": 605.06,
              "fall": 635.57
            }
          },
          "ui_in[6]": {
            "setup_rising_ps": {
              "rise": -569.02,
              "fall": -585.48
            },
            "hold_rising_ps": {
              "rise": 624.22,
              "fall": 653.06
            }
          },
          "ui_in[5]": {
            "setup_rising_ps": {
              "rise": -568.86,
              "fall": -585.29
            },
            "hold_rising_ps": {
              "rise": 624.13,
              "fall": 652.94
            }
          },
          "ui_in[4]": {
            "setup_rising_ps": {
              "rise": -545.14,
              "fall": -564.13
            },
            "hold_rising_ps": {
              "rise": 600.38,
              "fall": 631.68
            }
          },
          "ui_in[3]": {
            "setup_rising_ps": {
              "rise": -566.36,
              "fall": -583.04
            },
            "hold_rising_ps": {
              "rise": 621.67,
              "fall": 650.71
            }
          },
          "ui_in[2]": {
            "setup_rising_ps": {
              "rise": -337.01,
              "fall": -385.72
            },
            "hold_rising_ps": {
              "rise": 493.37,
              "fall": 534.74
            }
          },
          "ui_in[1]": {
            "setup_rising_ps": {
              "rise": -292.05,
              "fall": -340.2
            },
            "hold_rising_ps": {
              "rise": 468.66,
              "fall": 508.44
            }
          },
          "ui_in[0]": {
            "setup_rising_ps": {
              "rise": -417.73,
              "fall": -416.98
            },
            "hold_rising_ps": {
              "rise": 491.04,
              "fall": 522.93
            }
          },
          "uio_in[7]": {
            "setup_rising_ps": {
              "rise": -568.11,
              "fall": -584.6
            },
            "hold_rising_ps": {
              "rise": 623.26,
              "fall": 652.13
            }
          },
          "uio_in[6]": {
            "setup_rising_ps": {
              "rise": -568.68,
              "fall": -585.09
            },
            "hold_rising_ps": {
              "rise": 623.82,
              "fall": 652.61
            }
          },
          "uio_in[5]": {
            "setup_rising_ps": {
              "rise": -535.0,
              "fall": -555.15
            },
            "hold_rising_ps": {
              "rise": 590.23,
              "fall": 622.64
            }
          },
          "uio_in[4]": {
            "setup_rising_ps": {
              "rise": -568.71,
              "fall": -585.18
            },
            "hold_rising_ps": {
              "rise": 623.92,
              "fall": 652.77
            }
          },
          "uio_in[3]": {
            "setup_rising_ps": {
              "rise": -568.03,
              "fall": -584.55
            },
            "hold_rising_ps": {
              "rise": 623.2,
              "fall": 652.09
            }
          },
          "uio_in[2]": {
            "setup_rising_ps": {
              "rise": -568.02,
              "fall": -584.61
            },
            "hold_rising_ps": {
              "rise": 623.26,
              "fall": 652.22
            }
          },
          "uio_in[1]": {
            "setup_rising_ps": {
              "rise": -544.95,
              "fall": -563.91
            },
            "hold_rising_ps": {
              "rise": 600.07,
              "fall": 631.33
            }
          },
          "uio_in[0]": {
            "setup_rising_ps": {
              "rise": -546.94,
              "fall": -565.49
            },
            "hold_rising_ps": {
              "rise": 601.36,
              "fall": 632.22
            }
          }
        }
      }
    },
    "drand_challenge": {
      "round": 6778070,
      "timestamp_utc": "2027-01-01T03:12:00+00:00",
      "randomness": "8f43616e028feb63ec7da68c31dded522f6ff9d35219ff347d156a97277f6195",
      "novel_synth_results": {
        "seeds_tested": 16,
        "clean_ok": 8,
        "clean_total": 8,
        "jitter_1c_ok": 8,
        "jitter_1c_total": 8,
        "period_within_1c": 16,
        "valid_reply_ok": 16,
        "glitch_reject_ok": 16,
        "zero_jitter_hotswap_ok": 16,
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
        "chip_5lane_hotswap": "META_RESULT cs_high=1 t1_before=12 t1_after=20 p2_samples=36 p2_bad=0 p3_samples=36 p3_bad=0",
        "bench_wall_s": 0.064,
        "all_passed": true
      },
      "drawn_protocols": [
        {
          "firmware": "usb_ls_rx",
          "passed": true
        },
        {
          "firmware": "eth_10base_t_icmp_tx",
          "passed": true
        },
        {
          "firmware": "uart_tx",
          "passed": true
        },
        {
          "firmware": "modbus_rtu_tx",
          "passed": true
        },
        {
          "firmware": "deglitch_rx",
          "passed": true
        }
      ],
      "all_passed": true
    }
  },
  "firmwares": [
    {
      "id": "ami_t1_4state_tx",
      "flagship": true,
      "category": "High-Speed / Line Code",
      "description": "4-state Mealy T1 Bipolar AMI LUT16=0x3CAA",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 11,
      "detail": "LUT16=0x3CAA exact",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "11/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: ami_t1_4state_tx\n; 4-state Mealy T1 Bipolar AMI LUT16=0x3CAA\n; Words: 11 / 256\n\npin_oe_byte 0x003                      ; 000: 60010003\nmovi r0, 0x0aa                         ; 001: 100000aa\nmovh r0, 0x3c                          ; 002: 1901003c\nlut_cfg r0                             ; 003: d1000000\npull r0                                ; 004: 1b000000\nmovi r3, 0x008                         ; 005: 40000008\nshf_out 0 msb line                     ; 006: a0000003\nmov r2, line                           ; 007: 3d000000\npush r2                                ; 008: 73000000\ndjnz 6 dly=1                           ; 009: 80010806\nhalt                                   ; 010: f0000000\n"
    },
    {
      "id": "can_node_od",
      "flagship": true,
      "category": "Automotive / Industrial",
      "description": "HW Open-Drain CAN 2.0A + HW CRC-15 0x4599",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 41,
      "detail": "CRC-15=0x183b od_vios=0",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "41/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: can_node_od\n; HW Open-Drain CAN 2.0A + HW CRC-15 0x4599\n; Words: 41 / 256\n\nod_cfg 0x01                            ; 000: d0000005\npin_oe 0, 1                            ; 001: 60000008\npin_out 0, 1 dly=3                     ; 002: 50001808\ncrc_cfg 15, 0                          ; 003: c000003b\nmovi r0, 0x099                         ; 004: 10000099\nmovh r0, 0x45                          ; 005: 19010045\ncrc_poly_lo r0                         ; 006: c1000000\ncrc_seed_lo 0x000                      ; 007: c0000002\npin_out 0, 0 dly=3                     ; 008: 50001800\ncrc_step 0                             ; 009: c0010003\nmovi r2, 0x003                         ; 010: 30000003\npull r0                                ; 011: 1b000000\nmovi r3, 0x008                         ; 012: 40000008\nshf_out 0 msb crc                      ; 013: a0000005\ndjnz 13 dly=2                          ; 014: 8001100d\nmovi r1, 0x001                         ; 015: 20000001\nmov r0, r2                             ; 016: 13000000\nsub r2                                 ; 017: 36000000\nifnz jmp 11 dly=1                      ; 018: 80c0080b\nmov r0, crc                            ; 019: 1c000000\nmovi r3, 0x007                         ; 020: 40000007\nshr r0                                 ; 021: 19000000\ndjnz 21 dly=1                          ; 022: 80010815\nmovi r3, 0x007                         ; 023: 40000007\nshf_out 0 msb                          ; 024: a0000001\ndjnz 24 dly=2                          ; 025: 80011018\nmov r0, crc                            ; 026: 1c000000\nmovi r3, 0x008                         ; 027: 40000008\nshf_out 0 msb                          ; 028: a0000001\ndjnz 28 dly=2                          ; 029: 8001101c\nmovi r3, 0x00a                         ; 030: 4000000a\npin_out 0, 1                           ; 031: 50000008\ndjnz 31 dly=2                          ; 032: 8001101f\nmov r2, crc                            ; 033: 3c000000\npush r2                                ; 034: 73000000\nmov r0, r2                             ; 035: 13000000\nmovi r3, 0x008                         ; 036: 40000008\nshr r0                                 ; 037: 19000000\ndjnz 37 dly=1                          ; 038: 80010825\npush r0                                ; 039: 71000000\nhalt                                   ; 040: f0000000\n"
    },
    {
      "id": "deglitch_rx",
      "flagship": true,
      "category": "Mealy4 / Meta-Lane",
      "description": "0-bubble 1w loop Maj3 LUT16=0xAAE8",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 9,
      "detail": "0x07 exact",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "9/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: deglitch_rx\n; 0-bubble 1w loop Maj3 LUT16=0xAAE8\n; Words: 9 / 256\n\nmovi r0, 0x0e8                         ; 000: 100000e8\nmovh r0, 0xaa                          ; 001: 190100aa\nlut_cfg r0                             ; 002: d1000000\nmovi r0, 0x000                         ; 003: 10000000\nmovi r3, 0x008                         ; 004: 40000008\nloop 6, r3                             ; 005: e400000c\nshf_in 0 msb line                      ; 006: b0000003\npush r0                                ; 007: 71000000\nhalt                                   ; 008: f0000000\n"
    },
    {
      "id": "dshot600_tx",
      "flagship": true,
      "category": "LED / Motor / Audio",
      "description": "Real 60 MHz 38c/75c T0H/T1H (600 kbps)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 29,
      "detail": "T0H=38c T1H=75c",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "29/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: dshot600_tx\n; Real 60 MHz 38c/75c T0H/T1H (600 kbps)\n; Words: 29 / 256\n\npin_oe 0, 1                            ; 000: 60000008\npin_out 0, 0                           ; 001: 50000000\npull r0                                ; 002: 1b000000\nmovi r3, 0x008                         ; 003: 40000008\nshl r0                                 ; 004: 19000001\ndjnz 4 dly=1                           ; 005: 80010804\npull r1                                ; 006: 2b000000\nadd r0                                 ; 007: 15000000\nmovi r3, 0x010                         ; 008: 40000010\nmov r2, r0                             ; 009: 31000000\nmovi r0, 0x000                         ; 010: 10000000\nmovh r0, 0x80                          ; 011: 19010080\nmov r1, r0                             ; 012: 21000000\nmov r0, r2                             ; 013: 13000000\nand r0                                 ; 014: 18000000\nifnz jmp 20 dly=1                      ; 015: 80c00814\npin_out 0, 1 dly=18                    ; 016: 50009008\npin_out 0, 1 dly=18                    ; 017: 50009008\npin_out 0, 0 dly=30                    ; 018: 5000f000\njmp 24 dly=1                           ; 019: 80000818\npin_out 0, 1 dly=24                    ; 020: 5000c008\npin_out 0, 1 dly=24                    ; 021: 5000c008\npin_out 0, 1 dly=24                    ; 022: 5000c008\npin_out 0, 0 dly=24                    ; 023: 5000c000\nmov r0, r2                             ; 024: 13000000\nshl r0                                 ; 025: 19000001\ndjnz 9 dly=1                           ; 026: 80010809\npin_out 0, 0 dly=10                    ; 027: 50005000\nhalt                                   ; 028: f0000000\n"
    },
    {
      "id": "eth_10base_t_icmp_tx",
      "flagship": true,
      "category": "High-Speed / Line Code",
      "description": "0-jitter 10 Mbps Manchester ICMP + IEEE CRC-32",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 82,
      "detail": "ICMP echo request tcpdump OK",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "82/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: eth_10base_t_icmp_tx\n; 0-jitter 10 Mbps Manchester ICMP + IEEE CRC-32\n; Words: 82 / 256\n\npin_oe_byte 0x001                      ; 000: 60010001\ncrc_cfg 32, 1                          ; 001: c00000ff\nmovi r0, 0x020                         ; 002: 10000020\nmovh r0, 0x83                          ; 003: 19010083\ncrc_poly_lo r0                         ; 004: c1000000\nmovi r0, 0x0b8                         ; 005: 100000b8\nmovh r0, 0xed                          ; 006: 190100ed\ncrc_poly_hi r0                         ; 007: c1000001\nmovi r0, 0x0ff                         ; 008: 100000ff\nmovh r0, 0xff                          ; 009: 190100ff\ncrc_seed_lo r0                         ; 010: c1000002\ncrc_seed_hi r0                         ; 011: c1010002\nmovi r1, 0x001                         ; 012: 20000001\nmovi r2, 0x03c                         ; 013: 3000003c\npull r0                                ; 014: 1b000000\nmovi r3, 0x01f                         ; 015: 4000001f\nloop 20, r3                            ; 016: e4000028\npin_out 0, 0 dly=2                     ; 017: 50001000\npin_out 0, 1 dly=2                     ; 018: 50001008\npin_out 0, 1 dly=2                     ; 019: 50001008\npin_out 0, 0 dly=2                     ; 020: 50001000\npin_out 0, 0 dly=2                     ; 021: 50001000\npin_out 0, 1 dly=2                     ; 022: 50001008\npin_out 0, 0 dly=2                     ; 023: 50001000\npin_out 0, 1 dly=1                     ; 024: 50000808\nloop 57, r2                            ; 025: e3000072\npin_out 0, xor                         ; 026: 57000000\ncrc_step r0 dly=1                      ; 027: c1010803\npin_out 0, r0                          ; 028: 51000000\nshr r0 dly=1                           ; 029: 19000800\npin_out 0, xor                         ; 030: 57000000\ncrc_step r0 dly=1                      ; 031: c1010803\npin_out 0, r0                          ; 032: 51000000\nshr r0 dly=1                           ; 033: 19000800\npin_out 0, xor                         ; 034: 57000000\ncrc_step r0 dly=1                      ; 035: c1010803\npin_out 0, r0                          ; 036: 51000000\nshr r0 dly=1                           ; 037: 19000800\npin_out 0, xor                         ; 038: 57000000\ncrc_step r0 dly=1                      ; 039: c1010803\npin_out 0, r0                          ; 040: 51000000\nshr r0 dly=1                           ; 041: 19000800\npin_out 0, xor                         ; 042: 57000000\ncrc_step r0 dly=1                      ; 043: c1010803\npin_out 0, r0                          ; 044: 51000000\nshr r0 dly=1                           ; 045: 19000800\npin_out 0, xor                         ; 046: 57000000\ncrc_step r0 dly=1                      ; 047: c1010803\npin_out 0, r0                          ; 048: 51000000\nshr r0 dly=1                           ; 049: 19000800\npin_out 0, xor                         ; 050: 57000000\ncrc_step r0 dly=1                      ; 051: c1010803\npin_out 0, r0                          ; 052: 51000000\nshr r0 dly=1                           ; 053: 19000800\npin_out 0, xor                         ; 054: 57000000\ncrc_step r0 dly=1                      ; 055: c1010803\npin_out 0, r0                          ; 056: 51000000\npull_nb r0 dly=1                       ; 057: 1b000802\nmovi r0, 0x0ff                         ; 058: 100000ff\nmovh r0, 0xff                          ; 059: 190100ff\nmov r1, r0                             ; 060: 21000000\nmov r0, crc                            ; 061: 1c000000\nxor r0                                 ; 062: 17000000\nmovi r1, 0x001                         ; 063: 20000001\nmovi r3, 0x010                         ; 064: 40000010\nloop 68, r3                            ; 065: e4000088\npin_out 0, xor dly=2                   ; 066: 57001000\npin_out 0, r0 dly=1                    ; 067: 51000800\nshr r0                                 ; 068: 19000000\nmovi r0, 0x0ff                         ; 069: 100000ff\nmovh r0, 0xff                          ; 070: 190100ff\nmov r1, r0                             ; 071: 21000000\ntta dst=r0 src=crc imm=0x001           ; 072: 1c000001\nxor r0                                 ; 073: 17000000\nmovi r1, 0x001                         ; 074: 20000001\nmovi r3, 0x010                         ; 075: 40000010\nloop 79, r3                            ; 076: e400009e\npin_out 0, xor dly=2                   ; 077: 57001000\npin_out 0, r0 dly=1                    ; 078: 51000800\nshr r0                                 ; 079: 19000000\npin_out 0, 0 dly=6                     ; 080: 50003000\nhalt                                   ; 081: f0000000\n"
    },
    {
      "id": "eth_10base_t_rx",
      "flagship": true,
      "category": "High-Speed / Line Code",
      "description": "10 Mbps Manchester RX + IEEE CRC-32",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 43,
      "detail": "CRC-32=0x7C9CA35A",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "43/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: eth_10base_t_rx\n; 10 Mbps Manchester RX + IEEE CRC-32\n; Words: 43 / 256\n\ncrc_cfg 32, 1                          ; 000: c00000ff\nmovi r0, 0x020                         ; 001: 10000020\nmovh r0, 0x83                          ; 002: 19010083\ncrc_poly_lo r0                         ; 003: c1000000\nmovi r0, 0x0b8                         ; 004: 100000b8\nmovh r0, 0xed                          ; 005: 190100ed\ncrc_poly_hi r0                         ; 006: c1000001\nmovi r0, 0x0ff                         ; 007: 100000ff\nmovh r0, 0xff                          ; 008: 190100ff\ncrc_seed_lo r0                         ; 009: c1000002\ncrc_seed_hi r0                         ; 010: c1010002\nmovi r2, 0x004                         ; 011: 30000004\nmovi r0, 0x000                         ; 012: 10000000\nwait_edge 0, 2 dly=1                   ; 013: 90000810\nloop 24, r2                            ; 014: e3000030\nshf_in 0 msb crc dly=5                 ; 015: b0002805\nshf_in 0 msb crc dly=5                 ; 016: b0002805\nshf_in 0 msb crc dly=5                 ; 017: b0002805\nshf_in 0 msb crc dly=5                 ; 018: b0002805\nshf_in 0 msb crc dly=5                 ; 019: b0002805\nshf_in 0 msb crc dly=5                 ; 020: b0002805\nshf_in 0 msb crc dly=5                 ; 021: b0002805\nshf_in 0 msb crc                       ; 022: b0000005\npush r0 dly=3                          ; 023: 71001800\nmovi r0, 0x000                         ; 024: 10000000\nmovi r0, 0x0ff                         ; 025: 100000ff\nmovh r0, 0xff                          ; 026: 190100ff\nmov r1, r0                             ; 027: 21000000\nmov r0, crc                            ; 028: 1c000000\nxor r0                                 ; 029: 17000000\npush r0                                ; 030: 71000000\nmovi r3, 0x008                         ; 031: 40000008\nshr r0                                 ; 032: 19000000\ndjnz 32 dly=1                          ; 033: 80010820\npush r0                                ; 034: 71000000\ntta dst=r0 src=crc imm=0x001           ; 035: 1c000001\nxor r0                                 ; 036: 17000000\npush r0                                ; 037: 71000000\nmovi r3, 0x008                         ; 038: 40000008\nshr r0                                 ; 039: 19000000\ndjnz 39 dly=1                          ; 040: 80010827\npush r0                                ; 041: 71000000\nhalt                                   ; 042: f0000000\n"
    },
    {
      "id": "eth_10base_t_tx",
      "flagship": true,
      "category": "High-Speed / Line Code",
      "description": "0-jitter 6c/bit 10 Mbps Manchester UDP + IEEE CRC-32",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 82,
      "detail": "",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "82/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: eth_10base_t_tx\n; 0-jitter 6c/bit 10 Mbps Manchester UDP + IEEE CRC-32\n; Words: 82 / 256\n\npin_oe_byte 0x001                      ; 000: 60010001\ncrc_cfg 32, 1                          ; 001: c00000ff\nmovi r0, 0x020                         ; 002: 10000020\nmovh r0, 0x83                          ; 003: 19010083\ncrc_poly_lo r0                         ; 004: c1000000\nmovi r0, 0x0b8                         ; 005: 100000b8\nmovh r0, 0xed                          ; 006: 190100ed\ncrc_poly_hi r0                         ; 007: c1000001\nmovi r0, 0x0ff                         ; 008: 100000ff\nmovh r0, 0xff                          ; 009: 190100ff\ncrc_seed_lo r0                         ; 010: c1000002\ncrc_seed_hi r0                         ; 011: c1010002\nmovi r1, 0x001                         ; 012: 20000001\nmovi r2, 0x03c                         ; 013: 3000003c\npull r0                                ; 014: 1b000000\nmovi r3, 0x01f                         ; 015: 4000001f\nloop 20, r3                            ; 016: e4000028\npin_out 0, 0 dly=2                     ; 017: 50001000\npin_out 0, 1 dly=2                     ; 018: 50001008\npin_out 0, 1 dly=2                     ; 019: 50001008\npin_out 0, 0 dly=2                     ; 020: 50001000\npin_out 0, 0 dly=2                     ; 021: 50001000\npin_out 0, 1 dly=2                     ; 022: 50001008\npin_out 0, 0 dly=2                     ; 023: 50001000\npin_out 0, 1 dly=1                     ; 024: 50000808\nloop 57, r2                            ; 025: e3000072\npin_out 0, xor                         ; 026: 57000000\ncrc_step r0 dly=1                      ; 027: c1010803\npin_out 0, r0                          ; 028: 51000000\nshr r0 dly=1                           ; 029: 19000800\npin_out 0, xor                         ; 030: 57000000\ncrc_step r0 dly=1                      ; 031: c1010803\npin_out 0, r0                          ; 032: 51000000\nshr r0 dly=1                           ; 033: 19000800\npin_out 0, xor                         ; 034: 57000000\ncrc_step r0 dly=1                      ; 035: c1010803\npin_out 0, r0                          ; 036: 51000000\nshr r0 dly=1                           ; 037: 19000800\npin_out 0, xor                         ; 038: 57000000\ncrc_step r0 dly=1                      ; 039: c1010803\npin_out 0, r0                          ; 040: 51000000\nshr r0 dly=1                           ; 041: 19000800\npin_out 0, xor                         ; 042: 57000000\ncrc_step r0 dly=1                      ; 043: c1010803\npin_out 0, r0                          ; 044: 51000000\nshr r0 dly=1                           ; 045: 19000800\npin_out 0, xor                         ; 046: 57000000\ncrc_step r0 dly=1                      ; 047: c1010803\npin_out 0, r0                          ; 048: 51000000\nshr r0 dly=1                           ; 049: 19000800\npin_out 0, xor                         ; 050: 57000000\ncrc_step r0 dly=1                      ; 051: c1010803\npin_out 0, r0                          ; 052: 51000000\nshr r0 dly=1                           ; 053: 19000800\npin_out 0, xor                         ; 054: 57000000\ncrc_step r0 dly=1                      ; 055: c1010803\npin_out 0, r0                          ; 056: 51000000\npull_nb r0 dly=1                       ; 057: 1b000802\nmovi r0, 0x0ff                         ; 058: 100000ff\nmovh r0, 0xff                          ; 059: 190100ff\nmov r1, r0                             ; 060: 21000000\nmov r0, crc                            ; 061: 1c000000\nxor r0                                 ; 062: 17000000\nmovi r1, 0x001                         ; 063: 20000001\nmovi r3, 0x010                         ; 064: 40000010\nloop 68, r3                            ; 065: e4000088\npin_out 0, xor dly=2                   ; 066: 57001000\npin_out 0, r0 dly=1                    ; 067: 51000800\nshr r0                                 ; 068: 19000000\nmovi r0, 0x0ff                         ; 069: 100000ff\nmovh r0, 0xff                          ; 070: 190100ff\nmov r1, r0                             ; 071: 21000000\ntta dst=r0 src=crc imm=0x001           ; 072: 1c000001\nxor r0                                 ; 073: 17000000\nmovi r1, 0x001                         ; 074: 20000001\nmovi r3, 0x010                         ; 075: 40000010\nloop 79, r3                            ; 076: e400009e\npin_out 0, xor dly=2                   ; 077: 57001000\npin_out 0, r0 dly=1                    ; 078: 51000800\nshr r0                                 ; 079: 19000000\npin_out 0, 0 dly=6                     ; 080: 50003000\nhalt                                   ; 081: f0000000\n"
    },
    {
      "id": "i2c_master_od",
      "flagship": true,
      "category": "Core Serial",
      "description": "HW Open-Drain START+addr+ACK+data+ACK+STOP",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 31,
      "detail": "addr=0x42 data=0x9B od_vios=0",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "31/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: i2c_master_od\n; HW Open-Drain START+addr+ACK+data+ACK+STOP\n; Words: 31 / 256\n\nod_cfg 0x03                            ; 000: d000000d\npin_oe_byte 0x003                      ; 001: 60010003\npin_out_byte 0x003 dly=3               ; 002: 50011803\npin_out_byte 0x002 dly=3               ; 003: 50011802\npin_out_byte 0x000 dly=3               ; 004: 50011800\npull r0                                ; 005: 1b000000\nmovi r3, 0x008                         ; 006: 40000008\nshf_out 0 msb dly=3                    ; 007: a0001801\npin_out 1, 1 dly=3                     ; 008: 50001809\npin_out 1, 0 dly=3                     ; 009: 50001801\ndjnz 7 dly=1                           ; 010: 80010807\npin_out_byte 0x001 dly=3               ; 011: 50011801\npin_out 1, 1 dly=3                     ; 012: 50001809\npin_in r2, 0                           ; 013: 3a000000\npush r2                                ; 014: 73000000\npin_out 1, 0 dly=3                     ; 015: 50001801\npull r0                                ; 016: 1b000000\nmovi r3, 0x008                         ; 017: 40000008\nshf_out 0 msb dly=3                    ; 018: a0001801\npin_out 1, 1 dly=3                     ; 019: 50001809\npin_out 1, 0 dly=3                     ; 020: 50001801\ndjnz 18 dly=1                          ; 021: 80010812\npin_out_byte 0x001 dly=3               ; 022: 50011801\npin_out 1, 1 dly=3                     ; 023: 50001809\npin_in r2, 0                           ; 024: 3a000000\npush r2                                ; 025: 73000000\npin_out 1, 0 dly=3                     ; 026: 50001801\npin_out_byte 0x000 dly=3               ; 027: 50011800\npin_out_byte 0x002 dly=3               ; 028: 50011802\npin_out_byte 0x003 dly=3               ; 029: 50011803\nhalt                                   ; 030: f0000000\n"
    },
    {
      "id": "i2c_slave_od",
      "flagship": true,
      "category": "Core Serial",
      "description": "HW OD START detect + addr ACK + data RX",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 33,
      "detail": "addr=0x84 data=0x5E ack=0,0 od_vios=0",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "33/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: i2c_slave_od\n; HW OD START detect + addr ACK + data RX\n; Words: 33 / 256\n\nod_cfg 0x03                            ; 000: d000000d\npin_oe_byte 0x003                      ; 001: 60010003\npin_out_byte 0x003                     ; 002: 50010003\nwait_edge 0, 1                         ; 003: 90000008\npin_in r0, 1                           ; 004: 1a000001\nmovi r1, 0x001                         ; 005: 20000001\nand r0                                 ; 006: 18000000\nifz jmp 3 dly=1                        ; 007: 80800803\nmovi r0, 0x000                         ; 008: 10000000\nmovi r3, 0x008                         ; 009: 40000008\nwait_edge 1, 0                         ; 010: 90000001\nshf_in 0 msb                           ; 011: b0000001\ndjnz 10 dly=1                          ; 012: 8001080a\npush r0                                ; 013: 71000000\nmovi r1, 0x084                         ; 014: 20000084\nxor r0                                 ; 015: 17000000\nwait_edge 1, 1                         ; 016: 90000009\nifz pin_out 0, 0                       ; 017: 50800000\nwait_edge 1, 0                         ; 018: 90000001\nwait_edge 1, 1                         ; 019: 90000009\npin_out 0, 1                           ; 020: 50000008\nmovi r0, 0x000                         ; 021: 10000000\nmovi r3, 0x008                         ; 022: 40000008\nwait_edge 1, 0                         ; 023: 90000001\nshf_in 0 msb                           ; 024: b0000001\ndjnz 23 dly=1                          ; 025: 80010817\npush r0                                ; 026: 71000000\nwait_edge 1, 1                         ; 027: 90000009\npin_out 0, 0                           ; 028: 50000000\nwait_edge 1, 0                         ; 029: 90000001\nwait_edge 1, 1                         ; 030: 90000009\npin_out 0, 1                           ; 031: 50000008\nhalt                                   ; 032: f0000000\n"
    },
    {
      "id": "i2s_audio_tx",
      "flagship": true,
      "category": "LED / Motor / Audio",
      "description": "Stereo I2S BCLK+LRCLK+16b L/R PCM TX",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 24,
      "detail": "L=0x1234 R=0xABCD",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "24/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: i2s_audio_tx\n; Stereo I2S BCLK+LRCLK+16b L/R PCM TX\n; Words: 24 / 256\n\npin_oe_byte 0x007                      ; 000: 60010007\npin_out_byte 0x000                     ; 001: 50010000\npull r0                                ; 002: 1b000000\nmovi r3, 0x008                         ; 003: 40000008\nshf_out 0 msb side=0x0 dly=3           ; 004: a0201801\npin_out 1, 1 dly=3                     ; 005: 50001809\ndjnz 4 dly=1                           ; 006: 80010804\npull r0                                ; 007: 1b000000\nmovi r3, 0x008                         ; 008: 40000008\nshf_out 0 msb side=0x0 dly=3           ; 009: a0201801\npin_out 1, 1 dly=3                     ; 010: 50001809\ndjnz 9 dly=1                           ; 011: 80010809\npull r0                                ; 012: 1b000000\nmovi r3, 0x008                         ; 013: 40000008\nshf_out 0 msb side=0x4 dly=3           ; 014: a0281801\npin_out 1, 1 dly=3                     ; 015: 50001809\ndjnz 14 dly=1                          ; 016: 8001080e\npull r0                                ; 017: 1b000000\nmovi r3, 0x008                         ; 018: 40000008\nshf_out 0 msb side=0x4 dly=3           ; 019: a0281801\npin_out 1, 1 dly=3                     ; 020: 50001809\ndjnz 19 dly=1                          ; 021: 80010813\npin_out_byte 0x000                     ; 022: 50010000\nhalt                                   ; 023: f0000000\n"
    },
    {
      "id": "jtag_tap_shift",
      "flagship": true,
      "category": "Debug / HID",
      "description": "IEEE 1149.1 TAP walk + TDI/TDO shift",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 36,
      "detail": "TDI=0xB3 TDO=0x4E",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "36/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: jtag_tap_shift\n; IEEE 1149.1 TAP walk + TDI/TDO shift\n; Words: 36 / 256\n\npin_oe_byte 0x007                      ; 000: 60010007\npin_out_byte 0x000                     ; 001: 50010000\npin_out_byte 0x004 dly=3               ; 002: 50011804\npin_out_byte 0x006 dly=3               ; 003: 50011806\npin_out_byte 0x004 dly=3               ; 004: 50011804\npin_out_byte 0x006 dly=3               ; 005: 50011806\npin_out_byte 0x004 dly=3               ; 006: 50011804\npin_out_byte 0x006 dly=3               ; 007: 50011806\npin_out_byte 0x004 dly=3               ; 008: 50011804\npin_out_byte 0x006 dly=3               ; 009: 50011806\npin_out_byte 0x004 dly=3               ; 010: 50011804\npin_out_byte 0x006 dly=3               ; 011: 50011806\npin_out_byte 0x000 dly=3               ; 012: 50011800\npin_out_byte 0x002 dly=3               ; 013: 50011802\npin_out_byte 0x004 dly=3               ; 014: 50011804\npin_out_byte 0x006 dly=3               ; 015: 50011806\npin_out_byte 0x000 dly=3               ; 016: 50011800\npin_out_byte 0x002 dly=3               ; 017: 50011802\npin_out_byte 0x000 dly=3               ; 018: 50011800\npin_out_byte 0x002 dly=3               ; 019: 50011802\npull r0                                ; 020: 1b000000\nmovi r2, 0x000                         ; 021: 30000000\nmovi r3, 0x008                         ; 022: 40000008\nshf_out 0 side=0x0 dly=3               ; 023: a0201800\npin_out 1, 1 dly=3                     ; 024: 50001809\npin_out 1, 1 dly=3                     ; 025: 50001809\npin_in r1, 3                           ; 026: 2a000003\npush r1                                ; 027: 72000000\ndjnz 23 dly=1                          ; 028: 80010817\npin_out_byte 0x004 dly=3               ; 029: 50011804\npin_out_byte 0x006 dly=3               ; 030: 50011806\npin_out_byte 0x004 dly=3               ; 031: 50011804\npin_out_byte 0x006 dly=3               ; 032: 50011806\npin_out_byte 0x000 dly=3               ; 033: 50011800\npin_out_byte 0x002 dly=3               ; 034: 50011802\nhalt                                   ; 035: f0000000\n"
    },
    {
      "id": "meta_self_synth",
      "flagship": true,
      "category": "Mealy4 / Meta-Lane",
      "description": "Zero-Host Meta-Lane DMA rewrite T=12c->20c",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 32,
      "detail": "META_RESULT cs_high=1 t1_before=12 t1_after=20 p2_samples=36 p2_bad=0 p3_samples=36 p3_bad=0",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "32/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: meta_self_synth\n; Zero-Host Meta-Lane DMA rewrite T=12c->20c\n; Words: 32 / 256\n\nmovi r0, 0x040                         ; 000: 10000040\nmovh r0, 0x10                          ; 001: 19010010\nxbar_send 5, r0                        ; 002: 7100000d\nmovi r0, 0x100                         ; 003: 10000100\nxbar_send 5, r0                        ; 004: 7100000d\nmovi r0, 0x001                         ; 005: 10000001\nxbar_send 6, r0                        ; 006: 7100000e\nmovi r0, 0x001                         ; 007: 10000001\nmovh r0, 0x60                          ; 008: 19010060\nxbar_send 7, r0                        ; 009: 7100000f\nmovi r0, 0x008                         ; 010: 10000008\nmovh r0, 0x48                          ; 011: 19010048\nxbar_send 6, r0                        ; 012: 7100000e\nmovi r0, 0x000                         ; 013: 10000000\nmovh r0, 0x50                          ; 014: 19010050\nxbar_send 7, r0                        ; 015: 7100000f\nmovi r0, 0x001                         ; 016: 10000001\nmovh r0, 0x48                          ; 017: 19010048\nxbar_send 6, r0                        ; 018: 7100000e\nmovi r0, 0x020                         ; 019: 10000020\nmovh r0, 0x80                          ; 020: 19010080\nxbar_send 7, r0                        ; 021: 7100000f\nmovi r0, 0x002                         ; 022: 10000002\nmovh r0, 0x20                          ; 023: 19010020\nxbar_send 5, r0                        ; 024: 7100000d\nmovi r0, 0x000                         ; 025: 10000000\nmovh r0, 0x20                          ; 026: 19010020\nxbar_send 5, r0                        ; 027: 7100000d\nmovi r0, 0x002                         ; 028: 10000002\nmovh r0, 0x10                          ; 029: 19010010\nxbar_send 5, r0                        ; 030: 7100000d\nhalt                                   ; 031: f0000000\n"
    },
    {
      "id": "mlt3_100basetx_tx",
      "flagship": true,
      "category": "High-Speed / Line Code",
      "description": "4-state Mealy MLT-3 LUT16=0x7866",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 11,
      "detail": "phases=[1,2,3,0,1,2,3,0]",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "11/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: mlt3_100basetx_tx\n; 4-state Mealy MLT-3 LUT16=0x7866\n; Words: 11 / 256\n\npin_oe_byte 0x003                      ; 000: 60010003\nmovi r0, 0x066                         ; 001: 10000066\nmovh r0, 0x78                          ; 002: 19010078\nlut_cfg r0                             ; 003: d1000000\npull r0                                ; 004: 1b000000\nmovi r3, 0x008                         ; 005: 40000008\nshf_out 0 msb line                     ; 006: a0000003\nmov r2, line                           ; 007: 3d000000\npush r2                                ; 008: 73000000\ndjnz 6 dly=1                           ; 009: 80010806\nhalt                                   ; 010: f0000000\n"
    },
    {
      "id": "modbus_rtu_rx",
      "flagship": true,
      "category": "Automotive / Industrial",
      "description": "8N1 RX + native reflected CRC-16/0xA001 (12c/bit)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 30,
      "detail": "CRC-16=0x0bc4",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "30/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: modbus_rtu_rx\n; 8N1 RX + native reflected CRC-16/0xA001 (12c/bit)\n; Words: 30 / 256\n\ncrc_cfg 16, 1                          ; 000: c00000bf\nmovi r0, 0x001                         ; 001: 10000001\nmovh r0, 0xa0                          ; 002: 190100a0\ncrc_poly_lo r0                         ; 003: c1000000\nmovi r0, 0x0ff                         ; 004: 100000ff\nmovh r0, 0xff                          ; 005: 190100ff\ncrc_seed_lo r0                         ; 006: c1000002\nmovi r2, 0x006                         ; 007: 30000006\nwait_edge 0, 1 dly=16                  ; 008: 90008008\nmovi r0, 0x000                         ; 009: 10000000\nmovi r3, 0x007                         ; 010: 40000007\nshf_in 0 crc                           ; 011: b0000004\ndjnz 11 dly=10                         ; 012: 8001500b\nshf_in 0 crc                           ; 013: b0000004\nmovi r3, 0x008                         ; 014: 40000008\nloop 16, r3                            ; 015: e4000020\nshr r0                                 ; 016: 19000000\npush r0                                ; 017: 71000000\nmovi r1, 0x001                         ; 018: 20000001\nmov r0, r2                             ; 019: 13000000\nsub r2                                 ; 020: 36000000\nifnz jmp 8 dly=1                       ; 021: 80c00808\nmov r2, crc                            ; 022: 3c000000\npush r2                                ; 023: 73000000\nmov r0, r2                             ; 024: 13000000\nmovi r3, 0x008                         ; 025: 40000008\nshr r0                                 ; 026: 19000000\ndjnz 26 dly=1                          ; 027: 8001081a\npush r0                                ; 028: 71000000\nhalt                                   ; 029: f0000000\n"
    },
    {
      "id": "modbus_rtu_tx",
      "flagship": true,
      "category": "Automotive / Industrial",
      "description": "Native reflected CRC-16/0xA001 = 0x0bc4",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 39,
      "detail": "CRC-16=0x0bc4",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "39/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: modbus_rtu_tx\n; Native reflected CRC-16/0xA001 = 0x0bc4\n; Words: 39 / 256\n\npin_oe 0, 1                            ; 000: 60000008\npin_out 0, 1 dly=3                     ; 001: 50001808\ncrc_cfg 16, 1                          ; 002: c00000bf\nmovi r0, 0x001                         ; 003: 10000001\nmovh r0, 0xa0                          ; 004: 190100a0\ncrc_poly_lo r0                         ; 005: c1000000\nmovi r0, 0x0ff                         ; 006: 100000ff\nmovh r0, 0xff                          ; 007: 190100ff\ncrc_seed_lo r0                         ; 008: c1000002\nmovi r1, 0x001                         ; 009: 20000001\nmov r0, stat                           ; 010: 1f000000\nand r0                                 ; 011: 18000000\nifnz jmp 20 dly=1                      ; 012: 80c00814\npull r0                                ; 013: 1b000000\nmovi r3, 0x008                         ; 014: 40000008\npin_out 0, 0 dly=3                     ; 015: 50001800\nshf_out 0 crc                          ; 016: a0000004\ndjnz 16 dly=2                          ; 017: 80011010\npin_out 0, 1 dly=3                     ; 018: 50001808\njmp 9 dly=1                            ; 019: 80000809\nmov r2, crc                            ; 020: 3c000000\nmov r0, r2                             ; 021: 13000000\nmovi r3, 0x008                         ; 022: 40000008\npin_out 0, 0 dly=3                     ; 023: 50001800\nshf_out 0                              ; 024: a0000000\ndjnz 24 dly=2                          ; 025: 80011018\npin_out 0, 1 dly=3                     ; 026: 50001808\npush r2                                ; 027: 73000000\nmov r0, r2                             ; 028: 13000000\nmovi r3, 0x008                         ; 029: 40000008\nshr r0                                 ; 030: 19000000\ndjnz 30 dly=1                          ; 031: 8001081e\npush r0                                ; 032: 71000000\nmovi r3, 0x008                         ; 033: 40000008\npin_out 0, 0 dly=3                     ; 034: 50001800\nshf_out 0                              ; 035: a0000000\ndjnz 35 dly=2                          ; 036: 80011023\npin_out 0, 1 dly=3                     ; 037: 50001808\nhalt                                   ; 038: f0000000\n"
    },
    {
      "id": "onewire_tx",
      "flagship": true,
      "category": "Core Serial",
      "description": "HW OD slots + native reflected CRC-8/0x8C",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 27,
      "detail": "CRC-8=0x82 od_vios=0",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "27/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: onewire_tx\n; HW OD slots + native reflected CRC-8/0x8C\n; Words: 27 / 256\n\nod_cfg 0x01                            ; 000: d0000005\npin_oe 0, 1                            ; 001: 60000008\npin_out 0, 1 dly=4                     ; 002: 50002008\ncrc_cfg 8, 1                           ; 003: c000009f\ncrc_poly_lo 0x08c                      ; 004: c0000230\ncrc_seed_lo 0x000                      ; 005: c0000002\npin_out 0, 0 dly=23                    ; 006: 5000b800\npin_out 0, 1 dly=15                    ; 007: 50007808\nmovi r2, 0x002                         ; 008: 30000002\npull r0                                ; 009: 1b000000\nmovi r3, 0x008                         ; 010: 40000008\npin_out 0, 0 dly=3                     ; 011: 50001800\nshf_out 0 crc dly=11                   ; 012: a0005804\npin_out 0, 1 dly=3                     ; 013: 50001808\ndjnz 11 dly=1                          ; 014: 8001080b\nmovi r1, 0x001                         ; 015: 20000001\nmov r0, r2                             ; 016: 13000000\nsub r2                                 ; 017: 36000000\nifnz jmp 9 dly=1                       ; 018: 80c00809\nmov r0, crc                            ; 019: 1c000000\npush r0                                ; 020: 71000000\nmovi r3, 0x008                         ; 021: 40000008\npin_out 0, 0 dly=3                     ; 022: 50001800\nshf_out 0 dly=11                       ; 023: a0005800\npin_out 0, 1 dly=3                     ; 024: 50001808\ndjnz 22 dly=1                          ; 025: 80010816\nhalt                                   ; 026: f0000000\n"
    },
    {
      "id": "ps2_kbd_tx",
      "flagship": true,
      "category": "Debug / HID",
      "description": "HW OD 11-bit frame + HW odd parity",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 23,
      "detail": "scan=0x1C par=0 od_vios=0",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "23/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: ps2_kbd_tx\n; HW OD 11-bit frame + HW odd parity\n; Words: 23 / 256\n\npin_out_byte 0x003                     ; 000: 50010003\nod_cfg 0x03                            ; 001: d000000d\npin_oe_byte 0x003 dly=3                ; 002: 60011803\npull r0                                ; 003: 1b000000\npin_out 0, 0 dly=3                     ; 004: 50001800\npin_out 1, 0 dly=3                     ; 005: 50001801\npin_out 1, 1 dly=3                     ; 006: 50001809\ncrc_cfg 1, 0                           ; 007: c0000003\ncrc_poly_lo 0x001                      ; 008: c0000004\ncrc_seed_lo 0x001                      ; 009: c0000006\nmovi r3, 0x008                         ; 010: 40000008\nshf_out 0 crc dly=3                    ; 011: a0001804\npin_out 1, 0 dly=3                     ; 012: 50001801\npin_out 1, 1 dly=3                     ; 013: 50001809\ndjnz 11 dly=1                          ; 014: 8001080b\nmov r0, crc                            ; 015: 1c000000\npin_out 0, r0 dly=3                    ; 016: 51001800\npin_out 1, 0 dly=3                     ; 017: 50001801\npin_out 1, 1 dly=3                     ; 018: 50001809\npin_out 0, 1 dly=3                     ; 019: 50001808\npin_out 1, 0 dly=3                     ; 020: 50001801\npin_out 1, 1 dly=3                     ; 021: 50001809\nhalt                                   ; 022: f0000000\n"
    },
    {
      "id": "qspi_tx",
      "flagship": true,
      "category": "Core Serial",
      "description": "4-bit nibble-wide quad SPI TX",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 22,
      "detail": "nibs=[A,5,3,C]",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "22/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: qspi_tx\n; 4-bit nibble-wide quad SPI TX\n; Words: 22 / 256\n\npin_oe_byte 0x03f                      ; 000: 6001003f\npin_out_byte 0x020                     ; 001: 50010020\nmovi r2, 0x002                         ; 002: 30000002\npin_out 5, 0 dly=3                     ; 003: 50001805\npull r0                                ; 004: 1b000000\nmov r1, r0                             ; 005: 21000000\nmovi r3, 0x004                         ; 006: 40000004\nshr r0                                 ; 007: 19000000\ndjnz 7 dly=1                           ; 008: 80010807\npin_out_byte r0 dly=3                  ; 009: 51011800\npin_out 4, 1 dly=3                     ; 010: 5000180c\nmov r0, r1                             ; 011: 12000000\nmovi r1, 0x00f                         ; 012: 2000000f\nand r0                                 ; 013: 18000000\npin_out_byte r0 dly=3                  ; 014: 51011800\npin_out 4, 1 dly=3                     ; 015: 5000180c\nmovi r1, 0x001                         ; 016: 20000001\nmov r0, r2                             ; 017: 13000000\nsub r2                                 ; 018: 36000000\nifnz jmp 4 dly=1                       ; 019: 80c00804\npin_out_byte 0x020                     ; 020: 50010020\nhalt                                   ; 021: f0000000\n"
    },
    {
      "id": "spi_master_m0",
      "flagship": true,
      "category": "Core Serial",
      "description": "Mode 0 MSB-first 1-reg full-duplex TX+RX",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 13,
      "detail": "MOSI=0xA5 MISO=0x3C",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "13/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: spi_master_m0\n; Mode 0 MSB-first 1-reg full-duplex TX+RX\n; Words: 13 / 256\n\npin_oe_byte 0x007                      ; 000: 60010007\npin_out_byte 0x004                     ; 001: 50010004\npull r0                                ; 002: 1b000000\nmovi r3, 0x008                         ; 003: 40000008\nnop side=0x0 dly=3                     ; 004: 00201800\nshf_out 0 msb side=0x0 dly=3           ; 005: a0201801\npin_out 1, 1 dly=3                     ; 006: 50001809\npin_in r1, 3                           ; 007: 2a000003\nadd r0                                 ; 008: 15000000\ndjnz 5 dly=1                           ; 009: 80010805\npin_out_byte 0x004                     ; 010: 50010004\npush r0                                ; 011: 71000000\nhalt                                   ; 012: f0000000\n"
    },
    {
      "id": "spi_master_m3",
      "flagship": true,
      "category": "Core Serial",
      "description": "Mode 3 (CPOL=1 CPHA=1) full-duplex TX+RX",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 13,
      "detail": "MOSI=0x96 MISO=0x5A",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "13/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: spi_master_m3\n; Mode 3 (CPOL=1 CPHA=1) full-duplex TX+RX\n; Words: 13 / 256\n\npin_oe_byte 0x007                      ; 000: 60010007\npin_out_byte 0x006                     ; 001: 50010006\npull r0                                ; 002: 1b000000\nmovi r3, 0x008                         ; 003: 40000008\npin_out_byte 0x002 dly=3               ; 004: 50011802\nshf_out 0 msb side=0x0 dly=3           ; 005: a0201801\npin_out 1, 1 dly=3                     ; 006: 50001809\npin_in r1, 3                           ; 007: 2a000003\nadd r0                                 ; 008: 15000000\ndjnz 5 dly=1                           ; 009: 80010805\npin_out_byte 0x006                     ; 010: 50010006\npush r0                                ; 011: 71000000\nhalt                                   ; 012: f0000000\n"
    },
    {
      "id": "spi_slave_m0",
      "flagship": true,
      "category": "Core Serial",
      "description": "External SCK/CS_N full-duplex slave",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 13,
      "detail": "MOSI=0x3A MISO=0xC3",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "13/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: spi_slave_m0\n; External SCK/CS_N full-duplex slave\n; Words: 13 / 256\n\npin_oe 3, 1                            ; 000: 6000000b\npull r0                                ; 001: 1b000000\nwait_pin 2, 0                          ; 002: 90000102\nmovi r3, 0x008                         ; 003: 40000008\nshf_out 3 msb                          ; 004: a0000031\nwait_edge 1, 0                         ; 005: 90000001\npin_in r1, 0                           ; 006: 2a000000\nadd r0                                 ; 007: 15000000\nwait_edge 1, 1                         ; 008: 90000009\ndjnz 4 dly=1                           ; 009: 80010804\npush r0                                ; 010: 71000000\npin_oe 3, 0                            ; 011: 60000003\nhalt                                   ; 012: f0000000\n"
    },
    {
      "id": "spi_to_uart_bridge",
      "flagship": true,
      "category": "Core Serial",
      "description": "Multi-lane XBAR->UART live bridge",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 14,
      "detail": "decoded=BRG7",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "14/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: spi_to_uart_bridge\n; Multi-lane XBAR->UART live bridge\n; Words: 14 / 256\n\npin_oe 0, 1                            ; 000: 60000008\npin_out 0, 1 dly=9                     ; 001: 50004808\nmovi r2, 0x004                         ; 002: 30000004\nxbar_recv r0                           ; 003: 1b000001\nmovi r3, 0x008                         ; 004: 40000008\npin_out 0, 0 dly=9                     ; 005: 50004800\nshf_out 0                              ; 006: a0000000\ndjnz 6 dly=8                           ; 007: 80014006\npin_out 0, 1 dly=9                     ; 008: 50004808\nmovi r1, 0x001                         ; 009: 20000001\nmov r0, r2                             ; 010: 13000000\nsub r2                                 ; 011: 36000000\nifnz jmp 3 dly=1                       ; 012: 80c00803\nhalt                                   ; 013: f0000000\n"
    },
    {
      "id": "swd_dp_read",
      "flagship": true,
      "category": "Debug / HID",
      "description": "ARM SWD request + turnaround + ACK + data",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 41,
      "detail": "hdr=0xA5 ACK=OK data=0x5678",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "41/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: swd_dp_read\n; ARM SWD request + turnaround + ACK + data\n; Words: 41 / 256\n\npin_oe_byte 0x003                      ; 000: 60010003\npin_out_byte 0x000                     ; 001: 50010000\npull r0                                ; 002: 1b000000\nmovi r3, 0x008                         ; 003: 40000008\nshf_out 0 side=0x0 dly=3               ; 004: a0201800\npin_out 1, 1 dly=3                     ; 005: 50001809\ndjnz 4 dly=1                           ; 006: 80010804\npin_oe 0, 0                            ; 007: 60000000\npin_out 1, 0 dly=3                     ; 008: 50001801\npin_out 1, 1 dly=3                     ; 009: 50001809\nmovi r0, 0x000                         ; 010: 10000000\nmovi r3, 0x003                         ; 011: 40000003\npin_out 1, 0 dly=3                     ; 012: 50001801\nshf_in 0                               ; 013: b0000000\npin_out 1, 1 dly=3                     ; 014: 50001809\ndjnz 12 dly=1                          ; 015: 8001080c\nmovi r3, 0x00d                         ; 016: 4000000d\nshr r0                                 ; 017: 19000000\ndjnz 17 dly=1                          ; 018: 80010811\npush r0                                ; 019: 71000000\nmovi r0, 0x000                         ; 020: 10000000\nmovi r3, 0x008                         ; 021: 40000008\npin_out 1, 0 dly=3                     ; 022: 50001801\nshf_in 0                               ; 023: b0000000\npin_out 1, 1 dly=3                     ; 024: 50001809\ndjnz 22 dly=1                          ; 025: 80010816\nmovi r3, 0x008                         ; 026: 40000008\nshr r0                                 ; 027: 19000000\ndjnz 27 dly=1                          ; 028: 8001081b\npush r0                                ; 029: 71000000\nmovi r0, 0x000                         ; 030: 10000000\nmovi r3, 0x008                         ; 031: 40000008\npin_out 1, 0 dly=3                     ; 032: 50001801\nshf_in 0                               ; 033: b0000000\npin_out 1, 1 dly=3                     ; 034: 50001809\ndjnz 32 dly=1                          ; 035: 80010820\nmovi r3, 0x008                         ; 036: 40000008\nshr r0                                 ; 037: 19000000\ndjnz 37 dly=1                          ; 038: 80010825\npush r0                                ; 039: 71000000\nhalt                                   ; 040: f0000000\n"
    },
    {
      "id": "uart_rx",
      "flagship": true,
      "category": "Core Serial",
      "description": "8N1 LSB-first start-edge + mid-bit RX (12c/bit)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 16,
      "detail": "decoded=Chr7",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "16/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: uart_rx\n; 8N1 LSB-first start-edge + mid-bit RX (12c/bit)\n; Words: 16 / 256\n\nmovi r2, 0x004                         ; 000: 30000004\nwait_edge 0, 1 dly=16                  ; 001: 90008008\nmovi r0, 0x000                         ; 002: 10000000\nmovi r3, 0x007                         ; 003: 40000007\nshf_in 0                               ; 004: b0000000\ndjnz 4 dly=10                          ; 005: 80015004\nshf_in 0                               ; 006: b0000000\nmovi r3, 0x008                         ; 007: 40000008\nloop 9, r3                             ; 008: e4000012\nshr r0                                 ; 009: 19000000\npush r0                                ; 010: 71000000\nmovi r1, 0x001                         ; 011: 20000001\nmov r0, r2                             ; 012: 13000000\nsub r2                                 ; 013: 36000000\nifnz jmp 1 dly=1                       ; 014: 80c00801\nhalt                                   ; 015: f0000000\n"
    },
    {
      "id": "uart_tx",
      "flagship": true,
      "category": "Core Serial",
      "description": "8N1 TX FIFO stream (exact 10c/bit)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 13,
      "detail": "10B exact 10c/bit",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "13/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: uart_tx\n; 8N1 TX FIFO stream (exact 10c/bit)\n; Words: 13 / 256\n\npin_oe 0, 1                            ; 000: 60000008\npin_out 0, 1 dly=9                     ; 001: 50004808\npull r0                                ; 002: 1b000000\nmovi r3, 0x008                         ; 003: 40000008\npin_out 0, 0 dly=9                     ; 004: 50004800\nshf_out 0                              ; 005: a0000000\ndjnz 5 dly=8                           ; 006: 80014005\npin_out 0, 1 dly=9                     ; 007: 50004808\nmovi r1, 0x001                         ; 008: 20000001\nmov r0, stat                           ; 009: 1f000000\nand r0                                 ; 010: 18000000\nifz jmp 2 dly=1                        ; 011: 80800802\nhalt                                   ; 012: f0000000\n"
    },
    {
      "id": "usb_ls_rx",
      "flagship": true,
      "category": "High-Speed / Line Code",
      "description": "NRZI decode + SE0 EOP check",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 20,
      "detail": "decoded=0xB4 SE0=1",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "20/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: usb_ls_rx\n; NRZI decode + SE0 EOP check\n; Words: 20 / 256\n\nwait_edge 0, 2 dly=1                   ; 000: 90000810\nmovi r0, 0x000                         ; 001: 10000000\nmovi r3, 0x008                         ; 002: 40000008\nshf_in 0                               ; 003: b0000000\ndjnz 3 dly=4                           ; 004: 80012003\nmovi r3, 0x008                         ; 005: 40000008\nshr r0                                 ; 006: 19000000\ndjnz 6 dly=1                           ; 007: 80010806\nmov r1, r0                             ; 008: 21000000\nshl r0                                 ; 009: 19000001\nxor r0                                 ; 010: 17000000\nmovi r1, 0x0ff                         ; 011: 200000ff\nxor r0                                 ; 012: 17000000\nand r0                                 ; 013: 18000000\npush r0                                ; 014: 71000000\npin_in_byte r0                         ; 015: 1a010000\nmovi r1, 0x003                         ; 016: 20000003\nand r0                                 ; 017: 18000000\npush r0                                ; 018: 71000000\nhalt                                   ; 019: f0000000\n"
    },
    {
      "id": "usb_ls_tx",
      "flagship": true,
      "category": "High-Speed / Line Code",
      "description": "NRZI 0x0009 + RLC bit-stuff + SE0 EOP",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 17,
      "detail": "NRZI+RLC_hit+SE0",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "17/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: usb_ls_tx\n; NRZI 0x0009 + RLC bit-stuff + SE0 EOP\n; Words: 17 / 256\n\npin_oe_byte 0x003                      ; 000: 60010003\nlut_cfg 0x009 init1                    ; 001: d0010024\nrlc_cfg 1 1 6                          ; 002: d000007a\npin_out_byte 0x002 dly=3               ; 003: 50011802\npull r0                                ; 004: 1b000000\nmovi r3, 0x008                         ; 005: 40000008\nshf_out 0 line                         ; 006: a0000002\ndjnz 6 dly=2                           ; 007: 80011006\nmovi r1, 0x001                         ; 008: 20000001\nmov r0, stat                           ; 009: 1f000000\nand r0                                 ; 010: 18000000\nifz jmp 4 dly=1                        ; 011: 80800804\npin_out_byte 0x000 dly=3               ; 012: 50011800\npin_out_byte 0x000 dly=3               ; 013: 50011800\npin_out_byte 0x002 dly=3               ; 014: 50011802\npush line                              ; 015: 7d000000\nhalt                                   ; 016: f0000000\n"
    },
    {
      "id": "ws2812b_tx",
      "flagship": true,
      "category": "LED / Motor / Audio",
      "description": "Real 60 MHz 24c/48c T0H/T1H (800 kHz)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 24,
      "detail": "T0H=24c T1H=48c",
      "timings": [
        {
          "name": "sram_fit",
          "spec": "24/256 words (verified Verilated RTL)"
        }
      ],
      "asm": "; Chronos-7 TTA Flagship: ws2812b_tx\n; Real 60 MHz 24c/48c T0H/T1H (800 kHz)\n; Words: 24 / 256\n\npin_oe 0, 1                            ; 000: 60000008\npin_out 0, 0                           ; 001: 50000000\nmovi r1, 0x001                         ; 002: 20000001\nmov r0, stat                           ; 003: 1f000000\nand r0                                 ; 004: 18000000\nifnz jmp 22 dly=1                      ; 005: 80c00816\npull r0                                ; 006: 1b000000\nmovi r3, 0x008                         ; 007: 40000008\nmov r2, r0                             ; 008: 31000000\nmovi r1, 0x080                         ; 009: 20000080\nand r0                                 ; 010: 18000000\nifnz jmp 15 dly=1                      ; 011: 80c0080f\npin_out 0, 1 dly=23                    ; 012: 5000b808\npin_out 0, 0 dly=25                    ; 013: 5000c800\njmp 18 dly=1                           ; 014: 80000812\npin_out 0, 1 dly=23                    ; 015: 5000b808\npin_out 0, 1 dly=23                    ; 016: 5000b808\npin_out 0, 0 dly=26                    ; 017: 5000d000\nmov r0, r2                             ; 018: 13000000\nshl r0                                 ; 019: 19000001\ndjnz 8 dly=1                           ; 020: 80010808\njmp 2 dly=1                            ; 021: 80000802\npin_out 0, 0 dly=31                    ; 022: 5000f800\nhalt                                   ; 023: f0000000\n"
    }
  ]
};
