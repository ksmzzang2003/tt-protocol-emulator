#!/usr/bin/env bash
# Native ARM64 environment for Chronos (Tiny Tapeout x Jane Street Protocol Emulator)
_CHRONOS_SRC="${BASH_SOURCE[0]:-$0}"
export CHRONOS_ROOT="$(cd "$(dirname "$_CHRONOS_SRC")" && pwd)"
export OSS_CAD_ROOT="$CHRONOS_ROOT/.tools/oss-cad-suite"
export PDK_ROOT="$CHRONOS_ROOT/.tools/IHP-Open-PDK"
export PDK="ihp-sg13cmos5l"

export LEAN_BIN="$HOME/.elan/toolchains/leanprover--lean4---v4.38.0-rc1/bin"
export PLUPLU="/Users/suminkim/lean_kernel_arena/baselines/pluplu/build/pluplu-clang"
export AITP="/Users/suminkim/lean_kernel_arena/baselines/aitp-binary/target/arena-build/aitp"

export YOSYS="$OSS_CAD_ROOT/bin/yosys"
export VERILATOR="$OSS_CAD_ROOT/bin/verilator"
export SBY="$OSS_CAD_ROOT/bin/sby"
export EQY="$OSS_CAD_ROOT/bin/eqy"
export BITWUZLA="$OSS_CAD_ROOT/bin/bitwuzla"
export RIC3="$CHRONOS_ROOT/.tools/bin/rIC3"
if [ -x "$OSS_CAD_ROOT/bin/rIC3" ]; then
  export RIC3="$OSS_CAD_ROOT/bin/rIC3"
fi

export PATH="$CHRONOS_ROOT/.tools/bin:$OSS_CAD_ROOT/bin:$LEAN_BIN:$HOME/.cargo/bin:$PATH"
