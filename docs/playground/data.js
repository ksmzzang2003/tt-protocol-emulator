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
    "gl_tests": "9/9 PASS (44,551 cycles in 0.473s)",
    "harden_wall_time": "16m17s"
  },
  "benchmarks": {
    "lean_theorems": 76,
    "lean_chronos_min": 33,
    "lean_chronos_exec": 43,
    "lean_decls": 68728,
    "lean_pluplu_ms": 266.6,
    "lean_aitp_ms": 568.8,
    "sby_suites": 16,
    "sby_tasks": 42,
    "eqy_passed": "8/8",
    "flagship_count": 28,
    "blind_agent_count": 10,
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
        "wall_s": 0.0148,
        "mismatches": 0
      },
      "mutant_sweep_64": {
        "killed": 64,
        "total": 64,
        "wall_ms": 0.0298
      },
      "mutant_campaign_2560": {
        "killed": 2560,
        "total": 2560,
        "wall_ms": 0.0366
      },
      "dynamic_swar": {
        "lane_cycles": 614400000,
        "wall_s": 0.0416,
        "gcycles_per_s": 14.753,
        "speedup_vs_5l_iverilog_lane": 33037.6,
        "speedup_vs_1l_iverilog": 17948.0,
        "speedup_vs_5l_iverilog_chip": 165191.5
      },
      "compiled_swar": {
        "lane_cycles": 614400000,
        "wall_s": 0.0301,
        "gcycles_per_s": 20.384,
        "speedup_vs_5l_iverilog_lane": 45646.3,
        "speedup_vs_1l_iverilog": 24797.8,
        "speedup_vs_5l_iverilog_chip": 228236.8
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
      "bench_wall_s": 0.3203,
      "all_passed": true
    },
    "atlas_proof": {
      "line_unit_atlas": {
        "lut_states": 524288,
        "rlc_states": 131072,
        "mismatches": 0,
        "ms": 32.32
      },
      "crc32_atlas": {
        "canonical_stds": 16,
        "random_polys": 1024,
        "widths_covered": 32,
        "reflect_modes": 2,
        "total_bit_steps": 33792,
        "mismatches": 0,
        "ms": 2.04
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
      "wall_s": 0.4731,
      "kcycles_per_s": 94.16,
      "meta_lane_cs_high": true,
      "meta_lane_peer_jitter_cycles": 0,
      "live_hotswap_peer_jitter_cycles": 0
    },
    "blind_agent_trial": {
      "isa_doc": "docs/isa_reference.md",
      "silicon_netlist": "tt_submission/tt_um_chronos.v",
      "isolation": "zero-tool, zero-repo-access subagents receiving docs/isa_reference.md + 1 protocol spec only; unedited Try-1 output",
      "summary_by_model": {
        "pro": {
          "total": 10,
          "asm_ok": 10,
          "rtl_ok": 10,
          "gl_ok": 10
        },
        "flash": {
          "total": 10,
          "asm_ok": 10,
          "rtl_ok": 8,
          "gl_ok": 8
        }
      },
      "summary_by_phase": {
        "A_flash": {
          "total": 6,
          "asm_ok": 6,
          "rtl_ok": 4,
          "gl_ok": 4
        },
        "A_pro": {
          "total": 6,
          "asm_ok": 6,
          "rtl_ok": 6,
          "gl_ok": 6
        },
        "B_flash": {
          "total": 4,
          "asm_ok": 4,
          "rtl_ok": 4,
          "gl_ok": 4
        },
        "B_pro": {
          "total": 4,
          "asm_ok": 4,
          "rtl_ok": 4,
          "gl_ok": 4
        }
      },
      "results": [
        {
          "phase": "A",
          "model": "pro",
          "protocol": "wiegand26_tx",
          "words": 84,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "26/26 pulses exact (0x0B42468, 0 collisions)"
        },
        {
          "phase": "A",
          "model": "pro",
          "protocol": "dmx512_tx",
          "words": 21,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "BREAK=96c MAB=12c 5B 8N2 exact [00, FF, 80, 40, 01]"
        },
        {
          "phase": "A",
          "model": "pro",
          "protocol": "nec_ir_tx",
          "words": 99,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "lead=64c/32c 32b exact [55, AA, 13, EC]"
        },
        {
          "phase": "A",
          "model": "pro",
          "protocol": "sent_j2716_tx",
          "words": 118,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "sync=112c nibbles=[5, 10, 3, 15]"
        },
        {
          "phase": "A",
          "model": "pro",
          "protocol": "hdlc_stuff_tx",
          "words": 215,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "0x7E..0x7E unstuffed=[FF, 3E] stuffed_zeros=2"
        },
        {
          "phase": "A",
          "model": "pro",
          "protocol": "dht22_sensor_od",
          "words": 54,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "presence=20c/20c 16b exact [A5, 3C] od_vios=0"
        },
        {
          "phase": "B",
          "model": "pro",
          "protocol": "sensirion_crc8_tx",
          "words": 37,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "sync=16c 24b MSB exact [BE, EF, CRC8=92]"
        },
        {
          "phase": "B",
          "model": "pro",
          "protocol": "biphase_mark_rx",
          "words": 253,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "BMC 16b RX FIFO exact [A5, 5E]"
        },
        {
          "phase": "B",
          "model": "pro",
          "protocol": "ssi_encoder_rx",
          "words": 55,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "SSI 16 CLK pulses + RX FIFO exact [D4, 2B]"
        },
        {
          "phase": "B",
          "model": "pro",
          "protocol": "microwire_duplex_slave",
          "words": 38,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "full-duplex MISO=[5A, C3] + RX=[CA, FE] exact"
        },
        {
          "phase": "A",
          "model": "flash",
          "protocol": "wiegand26_tx",
          "words": 64,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "26/26 pulses exact (0x0B42468, 0 collisions)"
        },
        {
          "phase": "A",
          "model": "flash",
          "protocol": "dmx512_tx",
          "words": 21,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "BREAK=96c MAB=12c 5B 8N2 exact [00, FF, 80, 40, 01]"
        },
        {
          "phase": "A",
          "model": "flash",
          "protocol": "nec_ir_tx",
          "words": 47,
          "asm_ok": true,
          "rtl_ok": false,
          "gl_ok": false,
          "detail": "RTL_ERR: bytes mismatch got=[A9, 01, EB, 01] exp=[55, AA, 13, EC] | GL_ERR: bytes mismatch got=[A9, 01, EB, 01] exp=[55, AA, 13, EC]"
        },
        {
          "phase": "A",
          "model": "flash",
          "protocol": "sent_j2716_tx",
          "words": 45,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "sync=112c nibbles=[5, 10, 3, 15]"
        },
        {
          "phase": "A",
          "model": "flash",
          "protocol": "hdlc_stuff_tx",
          "words": 197,
          "asm_ok": true,
          "rtl_ok": false,
          "gl_ok": false,
          "detail": "RTL_ERR: payload mismatch got=[7B, 01] exp=[FF, 3E] | GL_ERR: payload mismatch got=[7B, 01] exp=[FF, 3E]"
        },
        {
          "phase": "A",
          "model": "flash",
          "protocol": "dht22_sensor_od",
          "words": 48,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "presence=20c/20c 16b exact [A5, 3C] od_vios=0"
        },
        {
          "phase": "B",
          "model": "flash",
          "protocol": "sensirion_crc8_tx",
          "words": 25,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "sync=16c 24b MSB exact [BE, EF, CRC8=92]"
        },
        {
          "phase": "B",
          "model": "flash",
          "protocol": "biphase_mark_rx",
          "words": 33,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "BMC 16b RX FIFO exact [A5, 5E]"
        },
        {
          "phase": "B",
          "model": "flash",
          "protocol": "ssi_encoder_rx",
          "words": 18,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "SSI 16 CLK pulses + RX FIFO exact [D4, 2B]"
        },
        {
          "phase": "B",
          "model": "flash",
          "protocol": "microwire_duplex_slave",
          "words": 38,
          "asm_ok": true,
          "rtl_ok": true,
          "gl_ok": true,
          "detail": "full-duplex MISO=[5A, C3] + RX=[CA, FE] exact"
        }
      ]
    },
    "silicon_pvt_physics": {
      "tool": "OpenSTA 3.1.0",
      "netlist": "tt_submission/tt_um_chronos.v",
      "parasitics": "tt_submission/tt_um_chronos.nom.spef",
      "base_sdc": "runs/wokwi/58-openroad-stapostpnr/nom_slow_1p08V_125C/resolved.sdc",
      "all_1p2v_corners_pass_60mhz": true,
      "all_6_corners_pass_60mhz": false,
      "pvt_6corner_sweep": [
        {
          "corner": "slow_1p08V_125C",
          "voltage_v": 1.08,
          "temp_c": 125,
          "fmax_mhz": 75.48,
          "setup_wns_13p5ns_ns": 0.251,
          "setup_wns_60mhz_ns": 3.4176,
          "hold_wns_ns": 0.2877,
          "pass_60mhz": true,
          "power_at_13p5ns": {
            "internal_mw": 15.7,
            "switching_mw": 3.08,
            "leakage_mw": 0.0332,
            "total_mw": 18.8
          },
          "sram_rail_note": "exact_1p2v_rail"
        },
        {
          "corner": "typ_1p20V_25C",
          "voltage_v": 1.2,
          "temp_c": 25,
          "fmax_mhz": 119.96,
          "setup_wns_13p5ns_ns": 5.164,
          "setup_wns_60mhz_ns": 8.3306,
          "hold_wns_ns": 0.1568,
          "pass_60mhz": true,
          "power_at_13p5ns": {
            "internal_mw": 19.7,
            "switching_mw": 3.96,
            "leakage_mw": 0.0308,
            "total_mw": 23.7
          },
          "sram_rail_note": "exact_1p2v_rail"
        },
        {
          "corner": "fast_1p32V_m40C",
          "voltage_v": 1.32,
          "temp_c": -40,
          "fmax_mhz": 181.42,
          "setup_wns_13p5ns_ns": 7.9878,
          "setup_wns_60mhz_ns": 11.1544,
          "hold_wns_ns": 0.0852,
          "pass_60mhz": true,
          "power_at_13p5ns": {
            "internal_mw": 24.3,
            "switching_mw": 5.01,
            "leakage_mw": 0.106,
            "total_mw": 29.5
          },
          "sram_rail_note": "exact_1p2v_rail"
        },
        {
          "corner": "slow_1p35V_125C",
          "voltage_v": 1.35,
          "temp_c": 125,
          "fmax_mhz": 117.35,
          "setup_wns_13p5ns_ns": 4.9785,
          "setup_wns_60mhz_ns": 8.1452,
          "hold_wns_ns": -0.0755,
          "pass_60mhz": false,
          "power_at_13p5ns": {
            "internal_mw": 24.5,
            "switching_mw": 5.03,
            "leakage_mw": 0.0676,
            "total_mw": 29.6
          },
          "sram_rail_note": "SRAM macro lib characterized at 1.08/1.20/1.32V; shows logic-path headroom"
        },
        {
          "corner": "typ_1p50V_25C",
          "voltage_v": 1.5,
          "temp_c": 25,
          "fmax_mhz": 178.98,
          "setup_wns_13p5ns_ns": 7.9128,
          "setup_wns_60mhz_ns": 11.0795,
          "hold_wns_ns": -0.0158,
          "pass_60mhz": false,
          "power_at_13p5ns": {
            "internal_mw": 30.6,
            "switching_mw": 6.47,
            "leakage_mw": 0.122,
            "total_mw": 37.2
          },
          "sram_rail_note": "SRAM macro lib characterized at 1.08/1.20/1.32V; shows logic-path headroom"
        },
        {
          "corner": "fast_1p65V_m40C",
          "voltage_v": 1.65,
          "temp_c": -40,
          "fmax_mhz": 248.55,
          "setup_wns_13p5ns_ns": 9.4766,
          "setup_wns_60mhz_ns": 12.6433,
          "hold_wns_ns": -0.0059,
          "pass_60mhz": false,
          "power_at_13p5ns": {
            "internal_mw": 37.8,
            "switching_mw": 8.21,
            "leakage_mw": 0.428,
            "total_mw": 46.4
          },
          "sram_rail_note": "SRAM macro lib characterized at 1.08/1.20/1.32V; shows logic-path headroom"
        }
      ],
      "ocv_thermal_gradient_sweep": [
        {
          "derate_pct": 0,
          "early_factor": 1.0,
          "late_factor": 1.0,
          "ss_setup_wns_60mhz_ns": 4.1085,
          "ss_hold_wns_ns": 0.3396,
          "ff_hold_wns_ns": 0.1065,
          "ss_effective_fmax_mhz": 79.63,
          "pass_60mhz": true
        },
        {
          "derate_pct": 5,
          "early_factor": 0.95,
          "late_factor": 1.05,
          "ss_setup_wns_60mhz_ns": 3.4176,
          "ss_hold_wns_ns": 0.2877,
          "ff_hold_wns_ns": 0.0852,
          "ss_effective_fmax_mhz": 75.48,
          "pass_60mhz": true
        },
        {
          "derate_pct": 10,
          "early_factor": 0.9,
          "late_factor": 1.1,
          "ss_setup_wns_60mhz_ns": 2.7268,
          "ss_hold_wns_ns": 0.086,
          "ff_hold_wns_ns": 0.0518,
          "ss_effective_fmax_mhz": 71.74,
          "pass_60mhz": true
        },
        {
          "derate_pct": 15,
          "early_factor": 0.85,
          "late_factor": 1.15,
          "ss_setup_wns_60mhz_ns": 2.0359,
          "ss_hold_wns_ns": -0.1422,
          "ff_hold_wns_ns": -0.0477,
          "ss_effective_fmax_mhz": 68.35,
          "pass_60mhz": false
        }
      ],
      "clock_jitter_supply_droop_sweep": {
        "corner": "slow_1p08V_125C",
        "period_ns": 16.666667,
        "ocv_derate_pct": 5,
        "negative_control_found": true,
        "points": [
          {
            "uncertainty_ns": 0.25,
            "setup_wns_60mhz_ns": 3.4176,
            "pass_60mhz": true
          },
          {
            "uncertainty_ns": 0.5,
            "setup_wns_60mhz_ns": 3.1676,
            "pass_60mhz": true
          },
          {
            "uncertainty_ns": 1.0,
            "setup_wns_60mhz_ns": 2.6676,
            "pass_60mhz": true
          },
          {
            "uncertainty_ns": 2.0,
            "setup_wns_60mhz_ns": 1.6676,
            "pass_60mhz": true
          },
          {
            "uncertainty_ns": 3.0,
            "setup_wns_60mhz_ns": 0.6676,
            "pass_60mhz": true
          },
          {
            "uncertainty_ns": 3.5,
            "setup_wns_60mhz_ns": 0.1676,
            "pass_60mhz": true
          },
          {
            "uncertainty_ns": 4.0,
            "setup_wns_60mhz_ns": -0.3324,
            "pass_60mhz": false
          }
        ]
      },
      "pcb_capacitive_load_sweep": {
        "scope_note": "Tests digital core macro output buffers via set_load on uo_out[*]/uio_out[*]; on fabricated Tiny Tapeout silicon, external PCB loads sit behind the TT mux/IO pad ring.",
        "slow_1p08V_125C": [
          {
            "load_pf": 0.006,
            "worst_output_arrival_ns": 3.1591,
            "worst_rise_slew_ns": 1.6418,
            "worst_fall_slew_ns": 1.3533,
            "setup_wns_60mhz_ns": 3.4176,
            "pass_60mhz": true
          },
          {
            "load_pf": 0.039,
            "worst_output_arrival_ns": 3.1591,
            "worst_rise_slew_ns": 1.6418,
            "worst_fall_slew_ns": 1.3533,
            "setup_wns_60mhz_ns": 3.4176,
            "pass_60mhz": true
          },
          {
            "load_pf": 0.108,
            "worst_output_arrival_ns": 3.1591,
            "worst_rise_slew_ns": 1.6418,
            "worst_fall_slew_ns": 1.3533,
            "setup_wns_60mhz_ns": 3.4176,
            "pass_60mhz": true
          },
          {
            "load_pf": 0.5,
            "worst_output_arrival_ns": 4.1938,
            "worst_rise_slew_ns": 3.1133,
            "worst_fall_slew_ns": 2.4905,
            "setup_wns_60mhz_ns": 3.4176,
            "pass_60mhz": true
          },
          {
            "load_pf": 2.0,
            "worst_output_arrival_ns": 11.0049,
            "worst_rise_slew_ns": 12.4114,
            "worst_fall_slew_ns": 9.9266,
            "setup_wns_60mhz_ns": 2.7118,
            "pass_60mhz": true
          },
          {
            "load_pf": 10.0,
            "worst_output_arrival_ns": 47.3307,
            "worst_rise_slew_ns": 62.0014,
            "worst_fall_slew_ns": 49.5856,
            "setup_wns_60mhz_ns": -33.6141,
            "pass_60mhz": false
          },
          {
            "load_pf": 30.0,
            "worst_output_arrival_ns": 138.1454,
            "worst_rise_slew_ns": 185.9764,
            "worst_fall_slew_ns": 148.7329,
            "setup_wns_60mhz_ns": -124.4288,
            "pass_60mhz": false
          }
        ],
        "typ_1p20V_25C": [
          {
            "load_pf": 0.006,
            "worst_output_arrival_ns": 2.0754,
            "worst_rise_slew_ns": 1.0819,
            "worst_fall_slew_ns": 0.8461,
            "setup_wns_60mhz_ns": 8.3306,
            "pass_60mhz": true
          },
          {
            "load_pf": 0.039,
            "worst_output_arrival_ns": 2.0754,
            "worst_rise_slew_ns": 1.0819,
            "worst_fall_slew_ns": 0.8461,
            "setup_wns_60mhz_ns": 8.3306,
            "pass_60mhz": true
          },
          {
            "load_pf": 0.108,
            "worst_output_arrival_ns": 2.0754,
            "worst_rise_slew_ns": 1.0819,
            "worst_fall_slew_ns": 0.8461,
            "setup_wns_60mhz_ns": 8.3306,
            "pass_60mhz": true
          },
          {
            "load_pf": 0.5,
            "worst_output_arrival_ns": 2.7269,
            "worst_rise_slew_ns": 2.0173,
            "worst_fall_slew_ns": 1.5051,
            "setup_wns_60mhz_ns": 8.3306,
            "pass_60mhz": true
          },
          {
            "load_pf": 2.0,
            "worst_output_arrival_ns": 7.0835,
            "worst_rise_slew_ns": 8.0431,
            "worst_fall_slew_ns": 5.9963,
            "setup_wns_60mhz_ns": 6.6332,
            "pass_60mhz": true
          },
          {
            "load_pf": 10.0,
            "worst_output_arrival_ns": 30.3182,
            "worst_rise_slew_ns": 40.1808,
            "worst_fall_slew_ns": 29.9496,
            "setup_wns_60mhz_ns": -16.6015,
            "pass_60mhz": false
          },
          {
            "load_pf": 30.0,
            "worst_output_arrival_ns": 88.405,
            "worst_rise_slew_ns": 120.5252,
            "worst_fall_slew_ns": 89.8328,
            "setup_wns_60mhz_ns": -74.6884,
            "pass_60mhz": false
          }
        ]
      },
      "synchronizer_mtbf_physics": {
        "f_clk_hz": 60000000.0,
        "f_data_hz": 10000000.0,
        "dfrbpq_1_setup_mid_slew_ns": 0.2852,
        "dfrbpq_1_hold_mid_slew_ns": -0.107,
        "dfrbpq_1_tw_lib_ns": 0.3922,
        "tw_conservative_used_ns": 0.3922,
        "tau_sweep_ps": [
          40,
          80,
          120,
          180
        ],
        "note": "t_res is the post-RCX worst slack across all 19 stage-1 sync FFs (_38804_, _38808_, _38809_, _38874_.._38889_) at 60 MHz with +/-5% OCV and 0.25 ns setup uncertainty already deducted.",
        "corners": [
          {
            "corner": "slow_1p08V_125C",
            "worst_t_res_ns": 10.7907,
            "worst_startpoint": "_38809_/Q",
            "worst_endpoint": "_38840_/D",
            "log10_mtbf_years_at_tw_250ps": {
              "tau_40ps": 104.29,
              "tau_80ps": 45.71,
              "tau_120ps": 26.18,
              "tau_180ps": 13.16
            }
          },
          {
            "corner": "typ_1p20V_25C",
            "worst_t_res_ns": 12.9187,
            "worst_startpoint": "_38809_/Q",
            "worst_endpoint": "_38840_/D",
            "log10_mtbf_years_at_tw_250ps": {
              "tau_40ps": 127.39,
              "tau_80ps": 57.26,
              "tau_120ps": 33.88,
              "tau_180ps": 18.3
            }
          },
          {
            "corner": "fast_1p32V_m40C",
            "worst_t_res_ns": 14.1073,
            "worst_startpoint": "_38809_/Q",
            "worst_endpoint": "_38840_/D",
            "log10_mtbf_years_at_tw_250ps": {
              "tau_40ps": 140.3,
              "tau_80ps": 63.71,
              "tau_120ps": 38.19,
              "tau_180ps": 21.17
            }
          }
        ]
      }
    },
    "sdf_3corner_report": {
      "simulator": "Icarus Verilog 13.0 (-gspecify)",
      "sdf_scope": "iverilog 13.0 -gspecify: all 26,185 stdcell instances / post-RCX IOPATH arcs across Slow/Typ/Fast PVT corners (escaped g_lane instances alpha-renamed in scratch copy; 65,271 top-level INTERCONNECT lines omitted for vvp speed and 5 SRAM macro cells omitted due to bit-indexed A_DOUT[k] SDF parser limit \u2014 all INTERCONNECT RC, SRAM A_CLK->A_DOUT, and $setuphold/$recrem verified exhaustively by OpenSTA 3.1.0 on tt_um_chronos.nom.spef)",
      "escaped_instances_renamed_in_netlist": 560,
      "all_passed": true,
      "pvt_delay_ordering_verified": true,
      "wall_total_s": 138.55,
      "runs": [
        {
          "tag": "slow_60mhz",
          "corner": "nom_slow_1p08V_125C",
          "delay_triplet": "-Tmax",
          "period_ns": 16.6667,
          "freq_mhz": 60.0,
          "sram_ok": true,
          "phase4_ok": true,
          "uart_ok": true,
          "i2c_ok": true,
          "i2c_addr": "0x42",
          "i2c_data": "0x9b",
          "od_vios": 0,
          "x_glitches": 0,
          "tco_rise_min_ps": 1430.0,
          "tco_rise_max_ps": 1430.0,
          "tco_fall_min_ps": 1420.0,
          "tco_fall_max_ps": 1420.0,
          "rise_edges": 10,
          "fall_edges": 9,
          "sdf_errors": 0,
          "sdf_escaped_instances_renamed": 0,
          "interconnect_lines_omitted_for_vvp_speed": 65271,
          "sram_cell_blocks_omitted_for_ivl_syntax": 5,
          "wall_s": 138.3,
          "pass": true
        },
        {
          "tag": "typ_60mhz",
          "corner": "nom_typ_1p20V_25C",
          "delay_triplet": "-Ttyp",
          "period_ns": 16.6667,
          "freq_mhz": 60.0,
          "sram_ok": true,
          "phase4_ok": true,
          "uart_ok": true,
          "i2c_ok": true,
          "i2c_addr": "0x42",
          "i2c_data": "0x9b",
          "od_vios": 0,
          "x_glitches": 0,
          "tco_rise_min_ps": 890.0,
          "tco_rise_max_ps": 890.0,
          "tco_fall_min_ps": 890.0,
          "tco_fall_max_ps": 890.0,
          "rise_edges": 10,
          "fall_edges": 9,
          "sdf_errors": 0,
          "sdf_escaped_instances_renamed": 0,
          "interconnect_lines_omitted_for_vvp_speed": 65271,
          "sram_cell_blocks_omitted_for_ivl_syntax": 5,
          "wall_s": 137.96,
          "pass": true
        },
        {
          "tag": "fast_60mhz",
          "corner": "nom_fast_1p32V_m40C",
          "delay_triplet": "-Tmin",
          "period_ns": 16.6667,
          "freq_mhz": 60.0,
          "sram_ok": true,
          "phase4_ok": true,
          "uart_ok": true,
          "i2c_ok": true,
          "i2c_addr": "0x42",
          "i2c_data": "0x9b",
          "od_vios": 0,
          "x_glitches": 0,
          "tco_rise_min_ps": 580.0,
          "tco_rise_max_ps": 580.0,
          "tco_fall_min_ps": 580.0,
          "tco_fall_max_ps": 580.0,
          "rise_edges": 10,
          "fall_edges": 9,
          "sdf_errors": 0,
          "sdf_escaped_instances_renamed": 0,
          "interconnect_lines_omitted_for_vvp_speed": 65271,
          "sram_cell_blocks_omitted_for_ivl_syntax": 5,
          "wall_s": 137.41,
          "pass": true
        },
        {
          "tag": "slow_74p1mhz",
          "corner": "nom_slow_1p08V_125C",
          "delay_triplet": "-Tmax",
          "period_ns": 13.5,
          "freq_mhz": 74.07,
          "sram_ok": true,
          "phase4_ok": true,
          "uart_ok": true,
          "i2c_ok": true,
          "i2c_addr": "0x42",
          "i2c_data": "0x9b",
          "od_vios": 0,
          "x_glitches": 0,
          "tco_rise_min_ps": 1430.0,
          "tco_rise_max_ps": 1430.0,
          "tco_fall_min_ps": 1420.0,
          "tco_fall_max_ps": 1420.0,
          "rise_edges": 10,
          "fall_edges": 9,
          "sdf_errors": 0,
          "sdf_escaped_instances_renamed": 0,
          "interconnect_lines_omitted_for_vvp_speed": 65271,
          "sram_cell_blocks_omitted_for_ivl_syntax": 5,
          "wall_s": 137.92,
          "pass": true
        }
      ]
    },
    "phys_channel_report": {
      "netlist": "tt_submission/tt_um_chronos.v",
      "tests_passed": 7,
      "tests_total": 7,
      "negative_controls_passed": 3,
      "total_gl_cycles": 1232458,
      "wall_s": 8.8666,
      "kcycles_per_s": 139.0,
      "T1_thermal_osc_drift": {
        "pass": true,
        "drifts_pct": [
          -2,
          -1,
          0,
          1,
          2
        ],
        "bytes_tested": 80,
        "errors": 0,
        "neg_ctrl_7pct_errors": 4,
        "neg_ctrl_detected": true
      },
      "T2_analog_rc_i2c": {
        "pass": true,
        "rc_2k2_50pf": true,
        "rc_4k7_150pf": true,
        "rc_10k_400pf": true,
        "stretch_120c": true,
        "od_contention": 0,
        "neg_ctrl_10k_2nf_max_v": 0.648,
        "neg_ctrl_detected": true
      },
      "T3_async_jitter_meta": {
        "pass": true,
        "phases_passed": 16,
        "phases_total": 16,
        "jitter_ns": 1.5,
        "meta_aperture_ps": 150,
        "meta_events_injected": 60
      },
      "T4_emi_deglitch_maj3": {
        "pass": true,
        "cal_offset_cyc": 1,
        "single_cycle_spikes_rejected": 256,
        "neg_ctrl_3c_pulse_hex": "0x1C"
      },
      "T5_cat5_noisy_10baset": {
        "pass": true,
        "tau_ns": 12.0,
        "ppm_offset": 100,
        "jitter_ns": 2.0,
        "udp_fcs": "0x19C7F82F",
        "icmp_fcs": "0xF5919C2F",
        "pcap": "/Users/suminkim/tt-protocol-emulator/docs/results/chronos7_phys_10baset.pcap",
        "tcpdump_verified": true,
        "python_rfc_checksums_ok": true,
        "tcpdump_summary": [
          "07:13:20.000000 02:43:54:54:41:01 > ff:ff:ff:ff:ff:ff, ethertype IPv4 (0x0800), length 60: (tos 0x0, ttl 64, id 4660, offset 0, flags [none], proto UDP (17), length 40)",
          "10.0.0.1.12345 > 10.0.0.2.9000: [no cksum] UDP, length 12",
          "10.0.0.7 > 10.0.0.1: ICMP echo request, id 4660, seq 1, length 26"
        ]
      },
      "T6_5lane_full_load_soak": {
        "pass": true,
        "soak_cycles": 300000,
        "meta_cs_high": true,
        "meta_l1_periods_after": 14,
        "meta_l1_bad": 0,
        "l4_periods": 25041,
        "l4_bad": 0,
        "uart_bytes_decoded": 256,
        "uart_errors": 0,
        "od_contention": 0
      },
      "T7_brownout_reset_trap": {
        "pass": true,
        "async_cuts_passed": 16,
        "async_cuts_total": 16,
        "trap_hiz_ok": true,
        "trap_code": "0xE2"
      }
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
    },
    {
      "id": "blind_biphase_mark_rx",
      "flagship": false,
      "category": "Blind Agent Try-1 (Zero-Tool)",
      "description": "Phase B unseen protocol written blind (tool_calls=0, unedited Try-1)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 253,
      "detail": "BMC 16b RX FIFO exact [A5, 5E]",
      "timings": [
        {
          "name": "post_pnr_gl",
          "spec": "253/256 words (Try-1 GL PASS, Phase B)"
        }
      ],
      "asm": "pin_oe_byte 0x00\nmovi r2, 0\nwait_edge 0, 0 dly=2\npin_in r3, 0 dly=7\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_1 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_1 dly=1\nz_1:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_1:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_2 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_2 dly=1\nz_2:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_2:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_3 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_3 dly=1\nz_3:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_3:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_4 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_4 dly=1\nz_4:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_4:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_5 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_5 dly=1\nz_5:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_5:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_6 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_6 dly=1\nz_6:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_6:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_7 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_7 dly=1\nz_7:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_7:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_8 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_8 dly=1\nz_8:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_8:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\npush r2\nifz jmp z_9 dly=1\npin_in r3, 0\nmovi r2, 0x80\njmp s2_9 dly=4\nz_9:\npin_in r3, 0\nmovi r2, 0 dly=5\ns2_9:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_10 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_10 dly=1\nz_10:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_10:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_11 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_11 dly=1\nz_11:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_11:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_12 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_12 dly=1\nz_12:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_12:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_13 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_13 dly=1\nz_13:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_13:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_14 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_14 dly=1\nz_14:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_14:\npin_in r0, 0\nmov r1, r3\nxor r0\nwait_edge 0, 2\nifz jmp z_15 dly=1\npin_in r3, 0\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\nmov r2, r0\njmp s2_15 dly=1\nz_15:\npin_in r3, 0\nmov r0, r2\nshr r0\nmov r2, r0 dly=4\ns2_15:\npin_in r0, 0\nmov r1, r3\nxor r0\nifz jmp z_fin dly=1\nmovi r0, 0x100\nmov r1, r2\nadd r0\nshr r0\npush r0\nhalt\nz_fin:\nmov r0, r2\nshr r0\npush r0\nhalt\n"
    },
    {
      "id": "blind_dht22_sensor_od",
      "flagship": false,
      "category": "Blind Agent Try-1 (Zero-Tool)",
      "description": "Phase A unseen protocol written blind (tool_calls=0, unedited Try-1)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 54,
      "detail": "presence=20c/20c 16b exact [A5, 3C] od_vios=0",
      "timings": [
        {
          "name": "post_pnr_gl",
          "spec": "54/256 words (Try-1 GL PASS, Phase A)"
        }
      ],
      "asm": "; dht22_sensor_od - Chronos-7 Lane 0 open-drain DHT22 sensor responder\n; pin 0 = DATA (od_cfg 0x01, pin_oe_byte 0x01; 1 = Hi-Z HIGH, 0 = pull LOW)\n\nod_cfg 0x01\npin_out 0, 1\npin_oe_byte 0x01\n\nwait_pin 0, 1\nwait_pin 0, 0\npull r0\nwait_pin 0, 1\n\npin_out 0, 0 dly=19\npin_out 0, 1 dly=18\nmovi r3, 8\n\nb0_loop:\npin_out 0, 0 dly=4\nmov r2, r0\nmovi r1, 0x80\nand r0\nifnz jmp b0_one dly=1\n\npin_out 0, 1 dly=2\nmov r0, r2\nmov r1, r0\nadd r0\ndjnz b0_loop dly=1\npin_out 0, 0\npull r0\nmovi r3, 8\njmp b1_test dly=1\n\nb0_one:\npin_out 0, 1 dly=18\nmov r0, r2\nmov r1, r0\nadd r0\ndjnz b0_loop dly=1\npin_out 0, 0\npull r0\nmovi r3, 8\njmp b1_test dly=1\n\nb1_loop:\npin_out 0, 0 dly=4\nb1_test:\nmov r2, r0\nmovi r1, 0x80\nand r0\nifnz jmp b1_one dly=1\n\npin_out 0, 1 dly=2\nmov r0, r2\nmov r1, r0\nadd r0\ndjnz b1_loop dly=1\npin_out 0, 0 dly=9\npin_out 0, 1\nhalt\n\nb1_one:\npin_out 0, 1 dly=18\nmov r0, r2\nmov r1, r0\nadd r0\ndjnz b1_loop dly=1\npin_out 0, 0 dly=9\npin_out 0, 1\nhalt\n"
    },
    {
      "id": "blind_dmx512_tx",
      "flagship": false,
      "category": "Blind Agent Try-1 (Zero-Tool)",
      "description": "Phase A unseen protocol written blind (tool_calls=0, unedited Try-1)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 21,
      "detail": "BREAK=96c MAB=12c 5B 8N2 exact [00, FF, 80, 40, 01]",
      "timings": [
        {
          "name": "post_pnr_gl",
          "spec": "21/256 words (Try-1 GL PASS, Phase A)"
        }
      ],
      "asm": "; dmx512_tx - Lane 0 push-pull DMX512 transmitter (8N2, 10c/bit)\n  pin_out 0, 1           ; 1c: preset pin 0 HIGH before enabling OE\n  pin_oe_byte 0x01 dly=4 ; 5c: enable push-pull on pin 0, drive HIGH\n  movi r3, 5             ; 1c: 5 bytes to transmit (6c active HIGH >= 4c)\n\n  ; BREAK: 96 cycles LOW (>= 88c required)\n  pin_out 0, 0 dly=31    ; 32c LOW\n  nop dly=31             ; 32c LOW (64c)\n  nop dly=31             ; 32c LOW (96c)\n\n  ; MAB: 12 cycles HIGH (>= 8c required)\n  pin_out 0, 1 dly=10    ; 11c HIGH (+1c pull r0 below = 12c)\n\nbyte_lp:\n  pull r0                ; 1c HIGH (completes 12c MAB for b0, 20c stop for b1..b4)\n  pin_out 0, 0 dly=9     ; 10c LOW  (start bit)\n  shf_out 0 lsb dly=9    ; 10c (data bit 0)\n  shf_out 0 lsb dly=9    ; 10c (data bit 1)\n  shf_out 0 lsb dly=9    ; 10c (data bit 2)\n  shf_out 0 lsb dly=9    ; 10c (data bit 3)\n  shf_out 0 lsb dly=9    ; 10c (data bit 4)\n  shf_out 0 lsb dly=9    ; 10c (data bit 5)\n  shf_out 0 lsb dly=9    ; 10c (data bit 6)\n  shf_out 0 lsb dly=9    ; 10c (data bit 7)\n  pin_out 0, 1 dly=15    ; 16c HIGH (2 stop bits = 16 + 3 + 1 = 20c)\n  djnz byte_lp dly=2     ; 3c HIGH (dly>=1: 3c taken or not taken)\n\n  nop                    ; 1c HIGH (completes 20c stop bits for b4)\n  halt                   ; hold pin 0 HIGH\n"
    },
    {
      "id": "blind_hdlc_stuff_tx",
      "flagship": false,
      "category": "Blind Agent Try-1 (Zero-Tool)",
      "description": "Phase A unseen protocol written blind (tool_calls=0, unedited Try-1)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 215,
      "detail": "0x7E..0x7E unstuffed=[FF, 3E] stuffed_zeros=2",
      "timings": [
        {
          "name": "post_pnr_gl",
          "spec": "215/256 words (Try-1 GL PASS, Phase A)"
        }
      ],
      "asm": "; hdlc_stuff_tx - Lane 0 HDLC framing with 5-ones zero-bit stuffing (8 cycles/bit, LSB-first)\n; Total instructions: 215 words (limit 256)\n\npin_out 0, 1\npin_oe_byte 0x01\npull r2\npull r0\nmovi r3, 8\nshl8_lp:\n  mov r1, r0\n  add r0\n  djnz shl8_lp dly=1\nmov r1, r2\nadd r0\nmovi r1, 1\nmovi r3, 5\n\n; Opening flag 0x7E = 0,1,1,1,1,1,1,0 (unstuffed, 8c/bit)\npin_out 0, 0 dly=7\npin_out 0, 1 dly=23\npin_out 0, 1 dly=23\npin_out 0, 0 dly=2\n\n; Payload b0[0..7] then b1[0..7] (LSB-first, bit-stuffed, 8c/bit)\nbit_0:\n  mov r2, r0\n  and r0\n  ifz jmp b0_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_1 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_1 dly=1\nb0_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_1:\n  mov r2, r0\n  and r0\n  ifz jmp b1_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_2 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_2 dly=1\nb1_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_2:\n  mov r2, r0\n  and r0\n  ifz jmp b2_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_3 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_3 dly=1\nb2_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_3:\n  mov r2, r0\n  and r0\n  ifz jmp b3_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_4 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_4 dly=1\nb3_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_4:\n  mov r2, r0\n  and r0\n  ifz jmp b4_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_5 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_5 dly=1\nb4_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_5:\n  mov r2, r0\n  and r0\n  ifz jmp b5_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_6 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_6 dly=1\nb5_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_6:\n  mov r2, r0\n  and r0\n  ifz jmp b6_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_7 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_7 dly=1\nb6_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_7:\n  mov r2, r0\n  and r0\n  ifz jmp b7_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_8 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_8 dly=1\nb7_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_8:\n  mov r2, r0\n  and r0\n  ifz jmp b8_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_9 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_9 dly=1\nb8_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_9:\n  mov r2, r0\n  and r0\n  ifz jmp b9_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_10 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_10 dly=1\nb9_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_10:\n  mov r2, r0\n  and r0\n  ifz jmp b10_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_11 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_11 dly=1\nb10_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_11:\n  mov r2, r0\n  and r0\n  ifz jmp b11_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_12 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_12 dly=1\nb11_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_12:\n  mov r2, r0\n  and r0\n  ifz jmp b12_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_13 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_13 dly=1\nb12_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_13:\n  mov r2, r0\n  and r0\n  ifz jmp b13_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_14 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_14 dly=1\nb13_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_14:\n  mov r2, r0\n  and r0\n  ifz jmp b14_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz bit_15 dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp bit_15 dly=1\nb14_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\nbit_15:\n  mov r2, r0\n  and r0\n  ifz jmp b15_zero dly=1\n  mov r0, r2\n  shf_out 0 lsb\n  djnz close_flag dly=1\n  movi r3, 5 dly=4\n  pin_out 0, 0\n  jmp close_flag dly=1\nb15_zero:\n  mov r0, r2\n  shf_out 0 lsb\n  movi r3, 5 dly=1\n\n; Closing flag 0x7E = 0,1,1,1,1,1,1,0 (unstuffed, 8c/bit), return HIGH and halt\nclose_flag:\n  nop dly=4\n  pin_out 0, 0 dly=7\n  pin_out 0, 1 dly=23\n  pin_out 0, 1 dly=23\n  pin_out 0, 0 dly=7\n  pin_out 0, 1 dly=3\n  halt\n"
    },
    {
      "id": "blind_microwire_duplex_slave",
      "flagship": false,
      "category": "Blind Agent Try-1 (Zero-Tool)",
      "description": "Phase B unseen protocol written blind (tool_calls=0, unedited Try-1)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 38,
      "detail": "full-duplex MISO=[5A, C3] + RX=[CA, FE] exact",
      "timings": [
        {
          "name": "post_pnr_gl",
          "spec": "38/256 words (Try-1 GL PASS, Phase B)"
        }
      ],
      "asm": "pin_oe_byte 0x01\n\n; Byte 0\npull r0\nshf_out 0 msb\nmov r2, r0\nmovi r0, 0\nmovi r3, 7\nb0_lp:\n  wait_edge 1, 0\n  shf_in 2 msb\n  mov r1, r0\n  mov r0, r2\n  wait_edge 1, 1\n  shf_out 0 msb\n  mov r2, r0\n  mov r0, r1\n  djnz b0_lp dly=1\nwait_edge 1, 0\nshf_in 2 msb\nwait_edge 1, 1\npush r0\n\n; Byte 1\npull r0\nshf_out 0 msb\nmov r2, r0\nmovi r0, 0\nmovi r3, 7\nb1_lp:\n  wait_edge 1, 0\n  shf_in 2 msb\n  mov r1, r0\n  mov r0, r2\n  wait_edge 1, 1\n  shf_out 0 msb\n  mov r2, r0\n  mov r0, r1\n  djnz b1_lp dly=1\nwait_edge 1, 0\nshf_in 2 msb\nwait_edge 1, 1\npush r0\nhalt\n"
    },
    {
      "id": "blind_nec_ir_tx",
      "flagship": false,
      "category": "Blind Agent Try-1 (Zero-Tool)",
      "description": "Phase A unseen protocol written blind (tool_calls=0, unedited Try-1)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 99,
      "detail": "lead=64c/32c 32b exact [55, AA, 13, EC]",
      "timings": [
        {
          "name": "post_pnr_gl",
          "spec": "99/256 words (Try-1 GL PASS, Phase A)"
        }
      ],
      "asm": "; nec_ir_tx - Lane 0 push-pull NEC IR transmitter (LSB-first per byte)\n; r0: ALU scratch, r1: bitmask, r2: current byte, r3: djnz loop counter\n; Timing: lead mark 64c, lead space 32c, bit mark 6c,\n;         bit 0 space 6c, bit 1 space 18c, trailing stop mark 6c\n\n  pin_oe_byte 0x01          ; push-pull pin 0 TX, idle LOW\n  pull r2                   ; wait for byte 0 (pin 0 stays 0)\n  movi r1, 1                ; mask = 0x01 (LSB first)\n  movi r3, 7                ; loop bits 0..6 (bit 7 handled right after)\n\n  ; Lead mark: pin 0 = 1 for 64 cycles (32 + 32)\n  pin_out 0, 1 dly=31       ; 32c HIGH\n  nop dly=31                ; 32c HIGH -> total 64c\n\n  ; Lead space: pin 0 = 0 for 32 cycles\n  pin_out 0, 0 dly=31       ; 32c LOW\n\n; --- Byte 0 ---\nb0_lp:\n  pin_out 0, 1              ; c0 (1c) mark start\n  mov r0, r2                ; c1 (1c)\n  and r0                    ; c2 (1c) r0 = byte & mask, updates flag_z\n  ifz jmp b0_z dly=1        ; c3-c4 (2c) taken or not taken\n  mov r0, r1                ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=11       ; c6-c17 (12c) bit 1 space\n  jmp b0_next dly=1         ; c18-c19 (2c)\nb0_z:\n  mov r0, r1                ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=1        ; c6-c7 (2c) bit 0 space\nb0_next:\n  add r1                    ; +1c (z: c8, o: c20) r1 <<= 1\n  djnz b0_lp dly=2          ; +3c (z: 6c space, o: 18c space)\n\n  pin_out 0, 1              ; c0 (1c) bit 7 mark start\n  mov r0, r2                ; c1 (1c)\n  and r0                    ; c2 (1c) test bit 7 (r1 == 128)\n  ifz jmp b0_b7_z dly=1     ; c3-c4 (2c)\n  nop                       ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=12       ; c6-c18 (13c) bit 1 space\n  jmp b0_b7_prep dly=1      ; c19-c20 (2c)\nb0_b7_z:\n  nop                       ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=2        ; c6-c8 (3c) bit 0 space\nb0_b7_prep:\n  pull r2                   ; +1c (z: c9, o: c21) fetch byte 1\n  movi r1, 1                ; +1c (z: c10, o: c22)\n  movi r3, 7                ; +1c (z: c11, o: c23) -> z: 6c, o: 18c space\n\n; --- Byte 1 ---\nb1_lp:\n  pin_out 0, 1              ; c0 (1c) mark start\n  mov r0, r2                ; c1 (1c)\n  and r0                    ; c2 (1c)\n  ifz jmp b1_z dly=1        ; c3-c4 (2c)\n  mov r0, r1                ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=11       ; c6-c17 (12c)\n  jmp b1_next dly=1         ; c18-c19 (2c)\nb1_z:\n  mov r0, r1                ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=1        ; c6-c7 (2c)\nb1_next:\n  add r1                    ; +1c r1 <<= 1\n  djnz b1_lp dly=2          ; +3c -> z: 6c, o: 18c space\n\n  pin_out 0, 1              ; c0 (1c) bit 7 mark start\n  mov r0, r2                ; c1 (1c)\n  and r0                    ; c2 (1c) test bit 7 (r1 == 128)\n  ifz jmp b1_b7_z dly=1     ; c3-c4 (2c)\n  nop                       ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=12       ; c6-c18 (13c)\n  jmp b1_b7_prep dly=1      ; c19-c20 (2c)\nb1_b7_z:\n  nop                       ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=2        ; c6-c8 (3c)\nb1_b7_prep:\n  pull r2                   ; +1c fetch byte 2\n  movi r1, 1                ; +1c\n  movi r3, 7                ; +1c -> z: 6c, o: 18c space\n\n; --- Byte 2 ---\nb2_lp:\n  pin_out 0, 1              ; c0 (1c) mark start\n  mov r0, r2                ; c1 (1c)\n  and r0                    ; c2 (1c)\n  ifz jmp b2_z dly=1        ; c3-c4 (2c)\n  mov r0, r1                ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=11       ; c6-c17 (12c)\n  jmp b2_next dly=1         ; c18-c19 (2c)\nb2_z:\n  mov r0, r1                ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=1        ; c6-c7 (2c)\nb2_next:\n  add r1                    ; +1c r1 <<= 1\n  djnz b2_lp dly=2          ; +3c -> z: 6c, o: 18c space\n\n  pin_out 0, 1              ; c0 (1c) bit 7 mark start\n  mov r0, r2                ; c1 (1c)\n  and r0                    ; c2 (1c) test bit 7 (r1 == 128)\n  ifz jmp b2_b7_z dly=1     ; c3-c4 (2c)\n  nop                       ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=12       ; c6-c18 (13c)\n  jmp b2_b7_prep dly=1      ; c19-c20 (2c)\nb2_b7_z:\n  nop                       ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=2        ; c6-c8 (3c)\nb2_b7_prep:\n  pull r2                   ; +1c fetch byte 3\n  movi r1, 1                ; +1c\n  movi r3, 7                ; +1c -> z: 6c, o: 18c space\n\n; --- Byte 3 ---\nb3_lp:\n  pin_out 0, 1              ; c0 (1c) mark start\n  mov r0, r2                ; c1 (1c)\n  and r0                    ; c2 (1c)\n  ifz jmp b3_z dly=1        ; c3-c4 (2c)\n  mov r0, r1                ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=11       ; c6-c17 (12c)\n  jmp b3_next dly=1         ; c18-c19 (2c)\nb3_z:\n  mov r0, r1                ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=1        ; c6-c7 (2c)\nb3_next:\n  add r1                    ; +1c r1 <<= 1\n  djnz b3_lp dly=2          ; +3c -> z: 6c, o: 18c space\n\n  pin_out 0, 1              ; c0 (1c) bit 7 mark start\n  mov r0, r2                ; c1 (1c)\n  and r0                    ; c2 (1c) test bit 7 (r1 == 128)\n  ifz jmp b3_b7_z dly=1     ; c3-c4 (2c)\n  nop                       ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=15       ; c6-c21 (16c) bit 1 space\n  jmp stop_mark dly=1       ; c22-c23 (2c) -> total 18c\nb3_b7_z:\n  nop                       ; c5 (1c) -> mark = 6c\n  pin_out 0, 0 dly=5        ; c6-c11 (6c) bit 0 space\n\nstop_mark:\n  pin_out 0, 1 dly=5        ; 6c trailing stop mark\n  pin_out 0, 0              ; return pin 0 LOW\n  halt\n"
    },
    {
      "id": "blind_sensirion_crc8_tx",
      "flagship": false,
      "category": "Blind Agent Try-1 (Zero-Tool)",
      "description": "Phase B unseen protocol written blind (tool_calls=0, unedited Try-1)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 37,
      "detail": "sync=16c 24b MSB exact [BE, EF, CRC8=92]",
      "timings": [
        {
          "name": "post_pnr_gl",
          "spec": "37/256 words (Try-1 GL PASS, Phase B)"
        }
      ],
      "asm": "pin_out 0, 1              ; pre-set pin 0 HIGH before enabling output\npin_oe_byte 0x01          ; push-pull drive on pin 0 (idle HIGH: 1c)\npin_out 0, 1 dly=1        ; hold idle HIGH (total 3c)\ncrc_cfg 8, 0              ; CRC-8, non-reflected (total 4c)\ncrc_poly_lo 0x31          ; polynomial 0x31 (total 5c)\ncrc_seed_lo 0xFF          ; seed 0x000000FF (total 6c)\npull r0                   ; load b0 (total 7c+ idle HIGH)\npull r1                   ; load b1 (total 8c+ idle HIGH)\n\npin_out 0, 0 dly=15       ; 16-cycle LOW sync header\n\n; Shift out b0 MSB-first at exact 8 cycles/bit with CRC stepping\nshf_out 0 msb crc dly=7   ; b0[7]: 8c\nshf_out 0 msb crc dly=7   ; b0[6]: 8c\nshf_out 0 msb crc dly=7   ; b0[5]: 8c\nshf_out 0 msb crc dly=7   ; b0[4]: 8c\nshf_out 0 msb crc dly=7   ; b0[3]: 8c\nshf_out 0 msb crc dly=7   ; b0[2]: 8c\nshf_out 0 msb crc dly=7   ; b0[1]: 8c\nshf_out 0 msb crc dly=6   ; b0[0]: 7c\nmov r0, r1                ; b0[0]: +1c = 8c; load b1 into r0\n\n; Shift out b1 MSB-first at exact 8 cycles/bit with CRC stepping\nshf_out 0 msb crc dly=7   ; b1[7]: 8c\nshf_out 0 msb crc dly=7   ; b1[6]: 8c\nshf_out 0 msb crc dly=7   ; b1[5]: 8c\nshf_out 0 msb crc dly=7   ; b1[4]: 8c\nshf_out 0 msb crc dly=7   ; b1[3]: 8c\nshf_out 0 msb crc dly=7   ; b1[2]: 8c\nshf_out 0 msb crc dly=7   ; b1[1]: 8c\nshf_out 0 msb crc dly=6   ; b1[0]: 7c\nmov r0, crc               ; b1[0]: +1c = 8c; load CRC-8 into r0\n\n; Shift out CRC-8 MSB-first at exact 8 cycles/bit\nshf_out 0 msb dly=7       ; crc[7]: 8c\nshf_out 0 msb dly=7       ; crc[6]: 8c\nshf_out 0 msb dly=7       ; crc[5]: 8c\nshf_out 0 msb dly=7       ; crc[4]: 8c\nshf_out 0 msb dly=7       ; crc[3]: 8c\nshf_out 0 msb dly=7       ; crc[2]: 8c\nshf_out 0 msb dly=7       ; crc[1]: 8c\nshf_out 0 msb dly=7       ; crc[0]: 8c\n\npin_out 0, 1 dly=7        ; return pin 0 to idle HIGH (8c >= 4c)\nhalt\n"
    },
    {
      "id": "blind_sent_j2716_tx",
      "flagship": false,
      "category": "Blind Agent Try-1 (Zero-Tool)",
      "description": "Phase A unseen protocol written blind (tool_calls=0, unedited Try-1)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 118,
      "detail": "sync=112c nibbles=[5, 10, 3, 15]",
      "timings": [
        {
          "name": "post_pnr_gl",
          "spec": "118/256 words (Try-1 GL PASS, Phase A)"
        }
      ],
      "asm": "; sent_j2716_tx - Lane 0 push-pull SENT (SAE J2716) transmitter\n; pin 0 = TX (push-pull, pin_oe_byte 0x01, idle HIGH)\n; Pre-pulls all 4 nibbles into r2 (n1 | n2<<4) and r3 (n3 | n4<<4) while idle HIGH\n; Zero dly=0 branches, zero side= dependencies, zero shl/shr/movh/loop dependencies\n\n; --- Setup push-pull idle HIGH (>= 4c; total 32c actively driven HIGH) ---\npin_out 0, 1\npin_oe_byte 0x01\n\n; --- Pull & pack n1 (r2[3:0]) and n2 (r2[7:4]) ---\npull r0\nmovi r1, 0x0F\nand r2\npull r0\nmovi r1, 0x0F\nand r0\nmov r1, r0\nadd r0\nmov r1, r0\nadd r0\nmov r1, r0\nadd r0\nmov r1, r0\nadd r0\nmov r1, r2\nadd r2\n\n; --- Pull & pack n3 (r3[3:0]) and n4 (r3[7:4]) ---\npull r0\nmovi r1, 0x0F\nand r3\npull r0\nmovi r1, 0x0F\nand r0\nmov r1, r0\nadd r0\nmov r1, r0\nadd r0\nmov r1, r0\nadd r0\nmov r1, r0\nadd r0\nmov r1, r3\nadd r3\n\n; --- Pulse 0 (Sync/Calibration): 10c LOW + 102c HIGH = 112c ---\npin_out 0, 0 dly=9\npin_out 0, 1 dly=31\nnop dly=31\nnop dly=31\nnop dly=5\n\n; --- Pulse 1 (n1 = r2[3:0]): 10c LOW + (14 + 2*n1)c HIGH = 2*(12 + n1)c ---\npin_out 0, 0 dly=4\nmov r0, r2\nmovi r1, 0x01\nand r1\nifz jmp p1_b0c dly=1\npin_out 0, 1 dly=1\np1_b0c:\npin_out 0, 1 dly=1\nmovi r1, 0x02\nand r1\nifz jmp p1_b1c dly=1\nnop dly=3\np1_b1c:\nmovi r1, 0x04\nand r1\nifz jmp p1_b2c dly=1\nnop dly=7\np1_b2c:\nmovi r1, 0x08\nand r1\nifz jmp p1_b3c dly=1\nnop dly=15\np1_b3c:\n\n; --- Pulse 2 (n2 = r2[7:4]): 10c LOW + (14 + 2*n2)c HIGH = 2*(12 + n2)c ---\npin_out 0, 0 dly=4\nmov r0, r2\nmovi r1, 0x10\nand r1\nifz jmp p2_b0c dly=1\npin_out 0, 1 dly=1\np2_b0c:\npin_out 0, 1 dly=1\nmovi r1, 0x20\nand r1\nifz jmp p2_b1c dly=1\nnop dly=3\np2_b1c:\nmovi r1, 0x40\nand r1\nifz jmp p2_b2c dly=1\nnop dly=7\np2_b2c:\nmovi r1, 0x80\nand r1\nifz jmp p2_b3c dly=1\nnop dly=15\np2_b3c:\n\n; --- Pulse 3 (n3 = r3[3:0]): 10c LOW + (14 + 2*n3)c HIGH = 2*(12 + n3)c ---\npin_out 0, 0 dly=4\nmov r0, r3\nmovi r1, 0x01\nand r1\nifz jmp p3_b0c dly=1\npin_out 0, 1 dly=1\np3_b0c:\npin_out 0, 1 dly=1\nmovi r1, 0x02\nand r1\nifz jmp p3_b1c dly=1\nnop dly=3\np3_b1c:\nmovi r1, 0x04\nand r1\nifz jmp p3_b2c dly=1\nnop dly=7\np3_b2c:\nmovi r1, 0x08\nand r1\nifz jmp p3_b3c dly=1\nnop dly=15\np3_b3c:\n\n; --- Pulse 4 (n4 = r3[7:4]): 10c LOW + (14 + 2*n4)c HIGH = 2*(12 + n4)c ---\npin_out 0, 0 dly=4\nmov r0, r3\nmovi r1, 0x10\nand r1\nifz jmp p4_b0c dly=1\npin_out 0, 1 dly=1\np4_b0c:\npin_out 0, 1 dly=1\nmovi r1, 0x20\nand r1\nifz jmp p4_b1c dly=1\nnop dly=3\np4_b1c:\nmovi r1, 0x40\nand r1\nifz jmp p4_b2c dly=1\nnop dly=7\np4_b2c:\nmovi r1, 0x80\nand r1\nifz jmp p4_b3c dly=1\nnop dly=15\np4_b3c:\n\n; --- End-of-frame marker: 10c LOW, then drive HIGH and halt ---\npin_out 0, 0 dly=9\npin_out 0, 1\nhalt\n"
    },
    {
      "id": "blind_ssi_encoder_rx",
      "flagship": false,
      "category": "Blind Agent Try-1 (Zero-Tool)",
      "description": "Phase B unseen protocol written blind (tool_calls=0, unedited Try-1)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 55,
      "detail": "SSI 16 CLK pulses + RX FIFO exact [D4, 2B]",
      "timings": [
        {
          "name": "post_pnr_gl",
          "spec": "55/256 words (Try-1 GL PASS, Phase B)"
        }
      ],
      "asm": "; Setup: pre-set CLK (pin 1) HIGH before enabling OE, hold >= 8c\npin_out 1, 1\npin_oe_byte 0x02\nnop dly=8              ; 1 + 9 = 10c CLK=1 idle\n\n; Byte 0 (MSB first: bits 0..7)\n; bit 0 (b0[7])\npin_out 1, 0 dly=9     ; 10c LOW (1st falling edge latches encoder)\npin_out 1, 1 dly=8     ; 9c HIGH (cycles 0..8)\nshf_in 0 msb           ; 1c HIGH (cycle 9 -> 9c after CLK=1)\n; bit 1 (b0[6])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n; bit 2 (b0[5])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n; bit 3 (b0[4])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n; bit 4 (b0[3])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n; bit 5 (b0[2])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n; bit 6 (b0[1])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n; bit 7 (b0[0])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n\n; Byte 1 (MSB first: bits 8..15); push b0 during pulse 8 LOW\n; bit 8 (b1[7])\npin_out 1, 0 dly=8     ; 9c LOW\npush r0                ; 1c LOW (total 10c LOW; pushes b0)\npin_out 1, 1 dly=8     ; 9c HIGH (cycles 0..8)\nshf_in 0 msb           ; 1c HIGH (cycle 9 -> 9c after CLK=1)\n; bit 9 (b1[6])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n; bit 10 (b1[5])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n; bit 11 (b1[4])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n; bit 12 (b1[3])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n; bit 13 (b1[2])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n; bit 14 (b1[1])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n; bit 15 (b1[0])\npin_out 1, 0 dly=9\npin_out 1, 1 dly=8\nshf_in 0 msb\n\n; Push b1, hold CLK=1 >= 8c, and halt\npush r0                ; 1c HIGH (pushes b1)\nnop dly=8              ; 9c HIGH (1 + 9 = 10c idle HIGH after pulse 15)\nhalt\n"
    },
    {
      "id": "blind_wiegand26_tx",
      "flagship": false,
      "category": "Blind Agent Try-1 (Zero-Tool)",
      "description": "Phase A unseen protocol written blind (tool_calls=0, unedited Try-1)",
      "lane": 0,
      "clock_hz": 60000000,
      "instr_count": 84,
      "detail": "26/26 pulses exact (0x0B42468, 0 collisions)",
      "timings": [
        {
          "name": "post_pnr_gl",
          "spec": "84/256 words (Try-1 GL PASS, Phase A)"
        }
      ],
      "asm": "; wiegand26_tx - Lane 0 (pin 0 = D0, pin 1 = D1), push-pull, idle HIGH\n; Transmits top 26 bits MSB-first from TX FIFO bytes (b0, b1, b2, b3[7:6])\n; Pulse width: 6c LOW on D0 (bit 0) or D1 (bit 1); inter-pulse idle: 12c HIGH/HIGH\n\n    pin_out_byte 0x03         ; preload D0=1, D1=1 before enabling OE (no 0,0 glitch)\n    pin_oe_byte 0x03 dly=3    ; enable pins 0,1 push-pull, hold idle HIGH (4c)\n\n    ; --- Byte 0 (bits 7..1 looped, bit 0 peeled) ---\n    pull r0                   ; 1c (blocks safely while D0=1, D1=1 if empty)\n    movi r3, 7                ; 1c\nb0_lp:\n    mov r1, r0                ; 1c (idle 7/12 on repeat)\n    add r2                    ; 1c: r2 = (r0 + r1) = r0 << 1 (idle 8/12)\n    movi r1, 128              ; 1c: mask 0x80 for bit 7 (idle 9/12)\n    and r0                    ; 1c: flag_z = (bit == 0) (idle 10/12)\n    ifz jmp b0_bit0 dly=1     ; 2c: taken or not taken (idle 11..12/12)\n    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0\n    pin_out_byte 0x03         ; 1c: idle 1/12\n    jmp b0_after dly=1        ; 2c: idle 2..3/12\nb0_bit0:\n    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1\n    pin_out_byte 0x03 dly=2   ; 3c: idle 1..3/12\nb0_after:\n    mov r0, r2                ; 1c: idle 4/12\n    djnz b0_lp dly=1          ; 2c: idle 5..6/12 (runs 7 times)\n    movi r1, 128 dly=2        ; 3c: bit 0 of b0 already in r0[7] (idle 7..9/12)\n    and r0                    ; 1c: idle 10/12\n    ifz jmp b0l_bit0 dly=1    ; 2c: idle 11..12/12\n    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0\n    pin_out_byte 0x03 dly=1   ; 2c: idle 1..2/12\n    jmp b0l_after dly=1       ; 2c: idle 3..4/12\nb0l_bit0:\n    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1\n    pin_out_byte 0x03 dly=3   ; 4c: idle 1..4/12\nb0l_after:\n\n    ; --- Byte 1 (bits 7..1 looped, bit 0 peeled) ---\n    pull r0                   ; 1c: idle 5/12\n    movi r3, 7                ; 1c: idle 6/12\nb1_lp:\n    mov r1, r0                ; 1c: idle 7/12\n    add r2                    ; 1c: idle 8/12\n    movi r1, 128              ; 1c: idle 9/12\n    and r0                    ; 1c: idle 10/12\n    ifz jmp b1_bit0 dly=1     ; 2c: idle 11..12/12\n    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0\n    pin_out_byte 0x03         ; 1c: idle 1/12\n    jmp b1_after dly=1        ; 2c: idle 2..3/12\nb1_bit0:\n    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1\n    pin_out_byte 0x03 dly=2   ; 3c: idle 1..3/12\nb1_after:\n    mov r0, r2                ; 1c: idle 4/12\n    djnz b1_lp dly=1          ; 2c: idle 5..6/12 (runs 7 times)\n    movi r1, 128 dly=2        ; 3c: bit 0 of b1 already in r0[7] (idle 7..9/12)\n    and r0                    ; 1c: idle 10/12\n    ifz jmp b1l_bit0 dly=1    ; 2c: idle 11..12/12\n    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0\n    pin_out_byte 0x03 dly=1   ; 2c: idle 1..2/12\n    jmp b1l_after dly=1       ; 2c: idle 3..4/12\nb1l_bit0:\n    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1\n    pin_out_byte 0x03 dly=3   ; 4c: idle 1..4/12\nb1l_after:\n\n    ; --- Byte 2 (bits 7..1 looped, bit 0 peeled) ---\n    pull r0                   ; 1c: idle 5/12\n    movi r3, 7                ; 1c: idle 6/12\nb2_lp:\n    mov r1, r0                ; 1c: idle 7/12\n    add r2                    ; 1c: idle 8/12\n    movi r1, 128              ; 1c: idle 9/12\n    and r0                    ; 1c: idle 10/12\n    ifz jmp b2_bit0 dly=1     ; 2c: idle 11..12/12\n    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0\n    pin_out_byte 0x03         ; 1c: idle 1/12\n    jmp b2_after dly=1        ; 2c: idle 2..3/12\nb2_bit0:\n    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1\n    pin_out_byte 0x03 dly=2   ; 3c: idle 1..3/12\nb2_after:\n    mov r0, r2                ; 1c: idle 4/12\n    djnz b2_lp dly=1          ; 2c: idle 5..6/12 (runs 7 times)\n    movi r1, 128 dly=2        ; 3c: bit 0 of b2 already in r0[7] (idle 7..9/12)\n    and r0                    ; 1c: idle 10/12\n    ifz jmp b2l_bit0 dly=1    ; 2c: idle 11..12/12\n    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0\n    pin_out_byte 0x03 dly=1   ; 2c: idle 1..2/12\n    jmp b2l_after dly=1       ; 2c: idle 3..4/12\nb2l_bit0:\n    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1\n    pin_out_byte 0x03 dly=3   ; 4c: idle 1..4/12\nb2l_after:\n\n    ; --- Byte 3 (top 2 bits only: bit 7, then bit 6) ---\n    pull r0                   ; 1c: idle 5/12\n    movi r3, 2                ; 1c: idle 6/12\nb3_lp:\n    mov r1, r0                ; 1c: idle 7/12\n    add r2                    ; 1c: idle 8/12\n    movi r1, 128              ; 1c: idle 9/12\n    and r0                    ; 1c: idle 10/12\n    ifz jmp b3_bit0 dly=1     ; 2c: idle 11..12/12\n    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0\n    pin_out_byte 0x03         ; 1c: idle 1/12\n    jmp b3_after dly=1        ; 2c: idle 2..3/12\nb3_bit0:\n    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1\n    pin_out_byte 0x03 dly=2   ; 3c: idle 1..3/12\nb3_after:\n    mov r0, r2                ; 1c: idle 4/12\n    djnz b3_lp dly=1          ; 2c: idle 5..6/12 (runs 2 times)\n\n    pin_out_byte 0x03 dly=5   ; 6c: trailing idle HIGH/HIGH (total 12c)\n    halt\n"
    }
  ]
};
