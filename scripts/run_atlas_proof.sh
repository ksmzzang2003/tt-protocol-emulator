#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

WORK="$ROOT/build/atlas"
rm -rf "$WORK"
mkdir -p "$WORK"

cat > "$WORK/tb_line_atlas.cpp" <<'CPP'
#include "Vchronos_line_unit.h"
#include "verilated.h"
#include <chrono>
#include <cstdint>
#include <cstdio>

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    auto t0 = std::chrono::steady_clock::now();
    Vchronos_line_unit dut;

    // 1. Exhaustive 524,288-state 4-state Mealy LUT16 proof:
    //    all 65,536 LUT16s x state_hi(0..1) x prev(0..1) x in_bit(0..1)
    uint64_t lut_checks = 0;
    dut.rlc_en = 0; dut.rlc_target = 0; dut.rlc_thresh = 0; dut.rlc_cnt = 0; dut.rlc_hit = 0;
    for (uint32_t lut = 0; lut < 65536; ++lut) {
        dut.lut16 = static_cast<uint16_t>(lut);
        uint8_t mealy4 = (lut & 0xFFF0U) != 0;
        for (uint8_t shi = 0; shi < 2; ++shi) {
            for (uint8_t prev = 0; prev < 2; ++prev) {
                for (uint8_t inb = 0; inb < 2; ++inb) {
                    dut.state_hi = shi;
                    dut.prev_state = prev;
                    dut.in_bit = inb;
                    dut.eval();
                    uint8_t idx = static_cast<uint8_t>(((mealy4 ? shi : 0) << 2) | (prev << 1) | inb);
                    uint8_t exp_out = static_cast<uint8_t>((lut >> idx) & 1U);
                    uint8_t exp_s1 = mealy4 ? static_cast<uint8_t>((lut >> (8 + idx)) & 1U) : 0;
                    if (dut.out_bit != exp_out || dut.next_prev != exp_out || dut.next_state_hi != exp_s1) {
                        std::fprintf(stderr, "FAIL LUT16=0x%04x s1=%u prev=%u in=%u got=%u/%u/%u exp=%u/%u\n",
                                     lut, shi, prev, inb, dut.out_bit, dut.next_prev, dut.next_state_hi, exp_out, exp_s1);
                        return 1;
                    }
                    lut_checks++;
                }
            }
        }
    }

    // 2. Exhaustive RLC proof across all (rlc_en, target, thresh, cnt, hit, in_bit)
    //    Repeat across 128 diverse LUT patterns (128 * 2*2*8*8*2*2 = 65,536 states!)
    uint64_t rlc_checks = 0;
    for (uint32_t l_i = 0; l_i < 128; ++l_i) {
        dut.lut16 = static_cast<uint16_t>((l_i * 0x9E37U) & 0xFFFFU);
        dut.prev_state = l_i & 1U;
        for (uint8_t en = 0; en < 2; ++en) {
            for (uint8_t tgt = 0; tgt < 2; ++tgt) {
                for (uint8_t thr = 0; thr < 8; ++thr) {
                    for (uint8_t cnt = 0; cnt < 8; ++cnt) {
                        for (uint8_t hit = 0; hit < 2; ++hit) {
                            for (uint8_t inb = 0; inb < 2; ++inb) {
                                dut.rlc_en = en;
                                dut.rlc_target = tgt;
                                dut.rlc_thresh = thr;
                                dut.rlc_cnt = cnt;
                                dut.rlc_hit = hit;
                                dut.in_bit = inb;
                                dut.eval();
                                uint8_t match = (inb == tgt);
                                uint8_t inc = (cnt == 7) ? 7 : (cnt + 1);
                                uint8_t exp_cnt = !en ? cnt : (match ? inc : 0);
                                uint8_t exp_hit = !en ? hit : ((hit || (match && inc >= thr)) ? 1 : 0);
                                if (dut.next_rlc_cnt != exp_cnt || dut.next_rlc_hit != exp_hit) {
                                    std::fprintf(stderr, "FAIL RLC en=%u tgt=%u thr=%u cnt=%u hit=%u in=%u\n",
                                                 en, tgt, thr, cnt, hit, inb);
                                    return 1;
                                }
                                rlc_checks++;
                            }
                        }
                    }
                }
            }
        }
    }

    double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
    std::printf("{\"lut_states\":%llu,\"rlc_states\":%llu,\"mismatches\":0,\"ms\":%.2f}\n",
                static_cast<unsigned long long>(lut_checks),
                static_cast<unsigned long long>(rlc_checks), ms);
    return 0;
}
CPP

cat > "$WORK/tb_crc_atlas.cpp" <<'CPP'
#include "Vchronos_crc32.h"
#include "verilated.h"
#include <chrono>
#include <cstdint>
#include <cstdio>
#include <vector>

struct StdCrc { const char* name; uint8_t width; uint32_t poly; uint32_t seed; uint8_t reflect; };

static uint32_t ref_step(uint32_t lfsr, uint32_t poly, uint8_t width_m1, uint8_t reflect, uint8_t in_bit) {
    uint32_t mask = (width_m1 == 31) ? 0xFFFFFFFFU : ((1U << (width_m1 + 1)) - 1U);
    if (reflect) {
        uint32_t fb = (lfsr ^ in_bit) & 1U;
        uint32_t sh = (lfsr & mask) >> 1;
        return fb ? (sh ^ (poly & mask)) : sh;
    } else {
        uint32_t msb = (lfsr >> width_m1) & 1U;
        uint32_t fb = msb ^ (in_bit & 1U);
        uint32_t sh = (lfsr << 1) & mask;
        return fb ? (sh ^ (poly & mask)) : sh;
    }
}

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    auto t0 = std::chrono::steady_clock::now();
    Vchronos_crc32 dut;

    // 1. All 16 canonical industry CRCs (BOTH MSB-first & reflected LSB-first!) over 8-byte vector
    const StdCrc stds[] = {
        {"Parity-1",           1,  0x00000001U, 0x00000000U, 0},
        {"CRC-4/ITU",          4,  0x00000003U, 0x00000000U, 0},
        {"CRC-5/USB",          5,  0x00000005U, 0x0000001FU, 0},
        {"CRC-7/SD",           7,  0x00000009U, 0x00000000U, 0},
        {"CRC-8/SMBus",        8,  0x00000007U, 0x00000000U, 0},
        {"CRC-8/DVB-S2",       8,  0x000000D5U, 0x00000000U, 0},
        {"CRC-8/Maxim-Refl",   8,  0x0000008CU, 0x00000000U, 1},
        {"CRC-15/CAN",         15, 0x00004599U, 0x00000000U, 0},
        {"CRC-16/CCITT",       16, 0x00001021U, 0x0000FFFFU, 0},
        {"CRC-16/Modbus-Refl", 16, 0x0000A001U, 0x0000FFFFU, 1},
        {"CRC-16/USB",         16, 0x00008005U, 0x00000000U, 0},
        {"CRC-24/BLE",         24, 0x0000065BU, 0x00555555U, 0},
        {"CRC-32/IEEE",        32, 0x04C11DB7U, 0xFFFFFFFFU, 0},
        {"CRC-32/IEEE-Refl",   32, 0xEDB88320U, 0xFFFFFFFFU, 1},
        {"CRC-32C/Castagn",    32, 0x1EDC6F41U, 0xFFFFFFFFU, 0},
        {"CRC-32C/Refl",       32, 0x82F63B78U, 0xFFFFFFFFU, 1},
    };
    const uint8_t msg[8] = {0x40, 0x00, 0xC3, 0x5A, 0xA5, 0xFF, 0x01, 0x7E};
    uint64_t bit_steps = 0;
    for (const auto& s : stds) {
        uint8_t wm1 = s.width - 1;
        uint32_t hw = s.seed, sw = s.seed;
        for (int i = 0; i < 8; ++i) {
            for (int k = 0; k < 8; ++k) {
                uint8_t ib = s.reflect ? ((msg[i] >> k) & 1U) : ((msg[i] >> (7 - k)) & 1U);
                dut.lfsr_in = hw; dut.poly = s.poly; dut.width_m1 = wm1; dut.reflect = s.reflect; dut.in_bit = ib; dut.eval();
                hw = dut.lfsr_out;
                sw = ref_step(sw, s.poly, wm1, s.reflect, ib);
                if (hw != sw) {
                    std::fprintf(stderr, "FAIL CRC %s got=0x%08x exp=0x%08x\n", s.name, hw, sw);
                    return 1;
                }
                bit_steps++;
            }
        }
    }

    // 2. 1,024 deterministic GF(2) polynomials across ALL 32 widths (1..32) x BOTH reflect modes x 32 steps
    uint64_t rng = 0x517CC1B727220A95ULL;
    auto next_u32 = [&]() {
        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
        return static_cast<uint32_t>(rng >> 32);
    };
    uint32_t polys_tested = 0;
    for (uint32_t p = 0; p < 1024; ++p) {
        uint8_t wm1 = static_cast<uint8_t>(p % 32);
        uint8_t refl = static_cast<uint8_t>((p / 32) & 1U);
        uint32_t poly = next_u32() | 1U;
        uint32_t hw = next_u32();
        uint32_t sw = hw;
        uint32_t mask = (wm1 == 31) ? 0xFFFFFFFFU : ((1U << (wm1 + 1)) - 1U);
        hw &= mask; sw &= mask;
        for (int s = 0; s < 32; ++s) {
            uint8_t ib = static_cast<uint8_t>(next_u32() & 1U);
            dut.lfsr_in = hw; dut.poly = poly; dut.width_m1 = wm1; dut.reflect = refl; dut.in_bit = ib; dut.eval();
            hw = dut.lfsr_out;
            sw = ref_step(sw, poly, wm1, refl, ib);
            if (hw != sw) {
                std::fprintf(stderr, "FAIL RAND CRC w=%u refl=%u poly=0x%08x got=0x%08x exp=0x%08x\n", wm1+1, refl, poly, hw, sw);
                return 1;
            }
            bit_steps++;
        }
        polys_tested++;
    }

    double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
    std::printf("{\"canonical_stds\":16,\"random_polys\":%u,\"widths_covered\":32,\"reflect_modes\":2,\"total_bit_steps\":%llu,\"mismatches\":0,\"ms\":%.2f}\n",
                polys_tested, static_cast<unsigned long long>(bit_steps), ms);
    return 0;
}
CPP

verilator --cc --exe --build -j 0 --Mdir "$WORK/obj_line" \
  --top-module chronos_line_unit --no-timing -O3 \
  -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM -Wno-DECLFILENAME \
  "$ROOT/src/chronos_line_unit.sv" "$WORK/tb_line_atlas.cpp" > "$WORK/line.log" 2>&1

verilator --cc --exe --build -j 0 --Mdir "$WORK/obj_crc" \
  --top-module chronos_crc32 --no-timing -O3 \
  -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM -Wno-DECLFILENAME \
  "$ROOT/src/chronos_crc32.sv" "$WORK/tb_crc_atlas.cpp" > "$WORK/crc.log" 2>&1

LINE_JSON="$("$WORK/obj_line/Vchronos_line_unit")"
CRC_JSON="$("$WORK/obj_crc/Vchronos_crc32")"

python3 - "$ROOT/docs/results/atlas_proof_report.json" "$LINE_JSON" "$CRC_JSON" <<'PY'
import json, pathlib, sys
out = pathlib.Path(sys.argv[1])
line = json.loads(sys.argv[2])
crc = json.loads(sys.argv[3])
rep = {
    "line_unit_atlas": line,
    "crc32_atlas": crc,
    "total_checks": line["lut_states"] + line["rlc_states"] + crc["total_bit_steps"],
    "total_mismatches": line["mismatches"] + crc["mismatches"],
    "all_passed": (line["mismatches"] == 0 and crc["mismatches"] == 0),
}
out.parent.mkdir(parents=True, exist_ok=True)
out.write_text(json.dumps(rep, indent=2) + "\n")
print(f"OK [atlas_proof] LUT16={line['lut_states']:,} RLC={line['rlc_states']:,} (0 err, {line['ms']:.1f}ms) | "
      f"CRC={crc['canonical_stds']} std + {crc['random_polys']} polys x 32 widths ({crc['total_bit_steps']:,} steps, 0 err, {crc['ms']:.1f}ms)")
PY
