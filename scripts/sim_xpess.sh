#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/env.sh"

FORCE="${FORCE_VERIFY:-0}"
for arg in "$@"; do
  case "$arg" in
    --force) FORCE="1" ;;
  esac
done

OUT="$ROOT/build/xpess_lane"
STAMP="$OUT/build.sha256"
BIN="$OUT/obj/Vchronos_lane"
mkdir -p "$OUT"

INPUTS=(
  "$ROOT/test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v"
  "$ROOT/test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v"
  "$ROOT/src/chronos_isa_defs.svh"
  "$ROOT/src/chronos_fifo.sv"
  "$ROOT/src/chronos_crc32.sv"
  "$ROOT/src/chronos_line_unit.sv"
  "$ROOT/src/chronos_lane.sv"
  "$ROOT/scripts/sim_xpess.sh"
)

DIGEST="$(shasum -a 256 "${INPUTS[@]}" | shasum -a 256 | awk '{print $1}')"

if [ "$FORCE" != "1" ] && [ -x "$BIN" ] && [ -f "$STAMP" ] && [ "$(cat "$STAMP")" = "$DIGEST" ]; then
  echo "CACHED [sim_xpess build] reusing $BIN"
else
  cat > "$OUT/xpess_main.cpp" <<'CPP'
#include "Vchronos_lane.h"
#include "verilated.h"
#include <cassert>
#include <cstdint>
#include <cstdio>

static inline void tick(Vchronos_lane& top) {
    top.clk = 0; top.eval();
    top.clk = 1; top.eval();
}

int main() {
    VerilatedContext ctx;
    Vchronos_lane top(&ctx);
    top.rst_n = 0; top.lane_rst = 0; top.run_en = 0; top.global_cyc = 0;
    top.host_sram_we = 0; top.host_sram_re = 0; top.host_sram_addr = 0; top.host_sram_din = 0;
    top.host_tx_we = 0; top.host_tx_din = 0; top.host_rx_re = 0;
    top.evt_in = 0; top.xbar_in_valid = 0; top.xbar_in_data = 0; top.pin_in = 0;
    for (int i = 0; i < 6; ++i) tick(top);

    top.rst_n = 1;
    const uint32_t prog[4] = {
        (9u<<28)|(2u<<25)|3u,
        (1u<<28)|(3u<<25)|8u,
        (1u<<28)|(3u<<25)|0u,
        (15u<<28)
    };
    for (int i = 0; i < 4; ++i) {
        top.host_sram_we = 1; top.host_sram_addr = i; top.host_sram_din = prog[i];
        tick(top);
    }
    top.host_sram_we = 0;
    top.run_en = 1;
    for (int c = 0; c < 20; ++c) {
        tick(top);
        assert(((top.od_mask_out & top.pin_out & top.pin_oe) == 0) && "X-pess open-drain violation!");
        if (top.halted) break;
    }
    assert(top.halted && "X-pess lane did not halt!");
    uint64_t rng = 0x123456789ABCDEF0ULL;
    top.rst_n = 0; tick(top); tick(top); top.rst_n = 1;
    for (int i = 0; i < 256; ++i) {
        rng ^= rng >> 12; rng ^= rng << 25; rng ^= rng >> 27;
        top.run_en = 0; top.host_sram_we = 1; top.host_sram_addr = i;
        top.host_sram_din = (uint32_t)((rng & 0xF) == 15 ? 0 : rng);
        tick(top);
    }
    top.host_sram_we = 0; top.run_en = 1;
    for (int c = 0; c < 50000; ++c) {
        rng ^= rng >> 12; rng ^= rng << 25; rng ^= rng >> 27;
        top.pin_in = rng & 0xFF;
        top.evt_in = (rng >> 8) & 0xFF;
        top.global_cyc = c & 0xFFFF;
        tick(top);
        assert(((top.od_mask_out & top.pin_out & top.pin_oe) == 0) && "X-pess fuzz OD violation!");
    }
    std::printf("OK   [sim_xpess] --x-assign unique --x-initial unique --assert PASS (50k cycles)\n");
    return 0;
}
CPP

  "$VERILATOR" --cc --exe --build -j 0 --O2 --no-timing \
    --x-assign unique --x-initial unique --assert \
    -DSIM -DFUNCTIONAL -I"$ROOT/src" \
    -Wno-STMTDLY -Wno-TIMESCALEMOD -Wno-UNUSEDSIGNAL -Wno-UNDRIVEN -Wno-PINCONNECTEMPTY -Wno-DECLFILENAME -Wno-UNUSEDPARAM \
    --top-module chronos_lane \
    --Mdir "$OUT/obj" \
    -CFLAGS "-std=c++20 -O2" \
    "$ROOT/test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v" \
    "$ROOT/test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v" \
    "$ROOT/src/chronos_fifo.sv" \
    "$ROOT/src/chronos_crc32.sv" \
    "$ROOT/src/chronos_line_unit.sv" \
    "$ROOT/src/chronos_lane.sv" \
    "$OUT/xpess_main.cpp" > "$OUT/build.log" 2>&1
  echo "$DIGEST" > "$STAMP"
fi

"$BIN"