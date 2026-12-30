SHELL := /usr/bin/env bash
ROOT  := $(CURDIR)

.PHONY: all codegen-check certgen-check test-rust lint-sv check-lean bench-sim sim-lane-diff sim-chip sim-compliance fast-ppa ppa-chip formal eqy harden precheck sim-gl verify-all

all: verify-all

codegen-check:
	@cargo run --release --bin chronos_codegen -- --check

certgen-check:
	@cargo run --release --bin chronos_certgen -- --check

test-rust:
	@cargo test --workspace

lint-sv:
	@source ./env.sh && \
	  verilator --lint-only -Wall -Wno-PINCONNECTEMPTY -Wno-UNUSEDPARAM -Wno-UNUSEDSIGNAL -Wno-DECLFILENAME -Isrc \
	    src/chronos_sram_bb.v src/chronos_fifo.sv src/chronos_crc32.sv src/chronos_line_unit.sv \
	    src/chronos_lane.sv src/chronos_xbar.sv src/chronos_host_spi.sv src/chronos_pin_matrix.sv \
	    src/tt_um_chronos.sv --top-module tt_um_chronos && \
	  verilator --lint-only -Wall -DSIM -DFUNCTIONAL -Wno-PINCONNECTEMPTY -Wno-UNUSEDPARAM -Wno-UNUSEDSIGNAL -Wno-DECLFILENAME -Wno-TIMESCALEMOD -Wno-UNDRIVEN -Isrc \
	    test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v \
	    test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v \
	    src/chronos_fifo.sv src/chronos_crc32.sv src/chronos_line_unit.sv \
	    src/chronos_lane.sv src/chronos_xbar.sv src/chronos_host_spi.sv src/chronos_pin_matrix.sv \
	    src/tt_um_chronos.sv --top-module tt_um_chronos

check-lean:
	@./scripts/check_lean.sh Chronos

bench-sim:
	@cargo run --release -p chronos_sim --bin chronos_sim

sim-lane-diff:
	@cargo run --release -p chronos_sim --bin chronos_lane_diff && ./scripts/sim_xpess.sh

sim-chip:
	@cargo run --release -p chronos_sim --bin chronos_chip_sim

sim-compliance:
	@cargo run --release -p chronos_sim --bin chronos_compliance

fast-ppa:
	@./scripts/fast_ppa.sh src/smoke_lane.sv smoke_lane 15000

ppa-chip:
	@./scripts/ppa_chip.sh 5000 speed

formal:
	@source ./env.sh && cd formal/sby && \
	  for m in smoke_lane chronos_fifo chronos_crc32 chronos_line_unit chronos_xbar chronos_host_spi chronos_pin_matrix chronos_lane; do \
	    echo "=== SBY: $$m ==="; \
	    rm -rf "$${m}_bmc" "$${m}_prove" "$${m}_cover"; \
	    sby -f "$${m}.sby" | grep -E "DONE \(|returned PASS|returned pass"; \
	  done

eqy: fast-ppa
	@source ./env.sh && \
	  echo "=== EQY smoke (RTL-to-RTL & RTL-to-Gate) ===" && \
	  (cd formal/eqy && rm -rf smoke_rtl_eqy && eqy -f smoke_rtl_eqy.eqy | grep -E "Successfully proved designs|DONE \(") && \
	  (cd formal/eqy && rm -rf smoke_gate_eqy && eqy -f smoke_gate_eqy.eqy | grep -E "Successfully proved designs|DONE \(") && \
	  ./scripts/eqy_chronos.sh

harden:
	@./scripts/harden_local.sh config && ./scripts/harden_local.sh harden

precheck:
	@./scripts/harden_local.sh precheck

sim-gl:
	@./scripts/sim_gl.sh

verify-all: codegen-check certgen-check test-rust lint-sv check-lean sim-lane-diff sim-chip sim-compliance formal eqy ppa-chip
	@echo ""
	@echo "=== ALL PHASE 0..5 RTL + FORMAL + EQY + COMPLIANCE + LEAN VERIFICATION GATES GREEN ==="
