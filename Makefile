SHELL := /usr/bin/env bash
ROOT  := $(CURDIR)

.PHONY: all codegen-check certgen-check test-rust lint-sv check-lean check-freeze bench-sim sim-lane-diff sim-chip sim-compliance interop external-wire synth-bench dsl-test mutation-test cdc-check drand-challenge blind-agent-eval atlas-proof fault-stress fpga-synth playground-data host-sdk-test host-sdk-silicon fast-ppa ppa-chip formal eqy eqy-postpnr harden harden-fast fast-drc precheck or-sta or-grt or-rsz sim-gl phys-sta sim-sdf sim-phys verify-all verify-fast verify-cold

all: verify-all

codegen-check:
	@cargo run --release --bin chronos_codegen -- --check

certgen-check:
	@cargo run --release --bin chronos_certgen -- --check

test-rust:
	@cargo test --workspace --exclude chronos_sim

lint-sv:
	@source ./env.sh && \
	  verilator --lint-only -Wall -Wno-PINCONNECTEMPTY -Wno-UNUSEDPARAM -Wno-UNUSEDSIGNAL -Wno-DECLFILENAME -Isrc \
	    src/chronos_sram_bb.v src/chronos_fifo.sv src/chronos_crc32.sv src/chronos_line_unit.sv \
	    src/chronos_tta_lane.sv src/chronos_xbar.sv src/chronos_host_spi.sv src/chronos_pin_matrix.sv \
	    src/tt_um_chronos.sv --top-module tt_um_chronos && \
	  verilator --lint-only -Wall -DSIM -DFUNCTIONAL -Wno-PINCONNECTEMPTY -Wno-UNUSEDPARAM -Wno-UNUSEDSIGNAL -Wno-DECLFILENAME -Wno-TIMESCALEMOD -Wno-UNDRIVEN -Isrc \
	    test/sram_model/RM_IHPSG13_1P_core_behavioral_bm_bist.v \
	    test/sram_model/RM_IHPSG13_1P_256x32_c2_bm_bist.v \
	    src/chronos_fifo.sv src/chronos_crc32.sv src/chronos_line_unit.sv \
	    src/chronos_tta_lane.sv src/chronos_xbar.sv src/chronos_host_spi.sv src/chronos_pin_matrix.sv \
	    src/tt_um_chronos.sv --top-module tt_um_chronos

check-freeze:
	@./scripts/check_hardware_freeze.sh

check-lean:
	@./scripts/check_lean.sh ChronosMin

bench-sim:
	@cargo run --release -p chronos_sim --bin chronos_sim

sim-lane-diff:
	@cargo run --release -p chronos_sim --bin chronos_lane_diff && ./scripts/sim_xpess.sh

sim-chip:
	@cargo run --release -p chronos_sim --bin chronos_chip_sim

sim-compliance:
	@cargo run --release -p chronos_sim --bin chronos_compliance

interop:
	@cargo run --release -p chronos_sim --bin chronos_interop

external-wire: interop
	@./scripts/verify_external_wire.sh

fpga-synth:
	@./scripts/synth_fpga_check.sh

synth-bench:
	@cargo run --release -p chronos_sim --bin chronos_synth_bench -- --seeds 64

dsl-test:
	@cargo test -p chronos_dsl

mutation-test:
	@./scripts/mutation_test.sh

cdc-check:
	@python3 scripts/cdc_check.py

drand-challenge:
	@python3 scripts/drand_blind_challenge.py

blind-agent-eval:
	@./scripts/run_blind_agent_eval.sh

playground-data:
	@python3 scripts/gen_playground_data.py

host-sdk-test:
	@python3 -m py_compile host/micropython/chronos.py host/micropython/examples/*.py && \
	  clang -Wall -Wextra -Werror host/c/test_host_sdk.c -o build/test_host_sdk && ./build/test_host_sdk

host-sdk-silicon:
	@./scripts/test_host_sdk_silicon.sh

atlas-proof:
	@./scripts/run_atlas_proof.sh

fault-stress:
	@cargo run --release -p chronos_sim --bin chronos_fault_stress

fast-ppa:
	@./scripts/fast_ppa.sh src/smoke_lane.sv smoke_lane 15000

ppa-chip:
	@./scripts/ppa_chip.sh 5000 speed

formal:
	@./scripts/run_sby_parallel.sh

eqy:
	@./scripts/eqy_chronos.sh

eqy-postpnr:
	@./scripts/verify_postpnr_equiv.sh

harden:
	@./scripts/harden_local.sh config && ./scripts/harden_local.sh harden

harden-fast:
	@./scripts/harden_local.sh fast-pnr

fast-drc:
	@./scripts/harden_local.sh fast-drc

or-sta:
	@./scripts/or_iter.sh sta

or-grt:
	@./scripts/or_iter.sh grt

or-rsz:
	@./scripts/or_iter.sh rsz

precheck:
	@./scripts/harden_local.sh precheck

sim-gl:
	@./scripts/sim_gl.sh

phys-sta:
	@./scripts/phys_sta_sweep.sh

sim-sdf:
	@./scripts/sim_sdf_3corner.sh

sim-phys:
	@./scripts/sim_phys_bench.sh

verify-fast:
	@./scripts/verify_fast.sh

verify-cold:
	@./scripts/verify_fast.sh --force

verify-all: verify-fast
