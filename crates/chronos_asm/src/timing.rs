//! Static cycle-cost and timing bound verifier + Lean 4 certificate emitter.
//!
//! Zero-Bubble Direct-SRAM Architecture:
//! Every non-blocking instruction — including `JMP`, `CALL`, `RET`, `BR_COND`
//! (taken OR fall-through), and `LOOP_SET` wrap — executes in exactly `1 + delay` cycles.

use crate::AssembledProgram;
use isa_spec::Instruction;

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct TimingResult {
    pub name: String,
    pub min_cycles: u32,
    pub max_cycles: u32,
}

/// Static single-instruction cycle bounds (min, max) for Zero-Bubble Direct-SRAM execution.
pub fn instr_cycles(word: u32) -> (u32, u32) {
    let ins = Instruction::decode(word);
    let c = 1 + ins.delay as u32;
    (c, c)
}

/// Verify all `.timing_begin` / `.timing_end` regions in an assembled program.
pub fn verify_timings(prog: &AssembledProgram) -> Result<Vec<TimingResult>, String> {
    let mut results = Vec::new();
    for ann in &prog.timings {
        let mut min_c = 0u32;
        let mut max_c = 0u32;
        for &w in &prog.words[ann.start_pc..ann.end_pc] {
            let (lo, hi) = instr_cycles(w);
            min_c += lo;
            max_c += hi;
        }
        if let Some(exact) = ann.exact_req {
            if min_c != exact || max_c != exact {
                return Err(format!(
                    "timing '{}' failed exact={exact}: got [{min_c}, {max_c}]",
                    ann.name
                ));
            }
        }
        if let Some(lo) = ann.min_req {
            if min_c < lo {
                return Err(format!(
                    "timing '{}' failed min={lo}: got min={min_c}",
                    ann.name
                ));
            }
        }
        if let Some(hi) = ann.max_req {
            if max_c > hi {
                return Err(format!(
                    "timing '{}' failed max={hi}: got max={max_c}",
                    ann.name
                ));
            }
        }
        results.push(TimingResult {
            name: ann.name.clone(),
            min_cycles: min_c,
            max_cycles: max_c,
        });
    }
    Ok(results)
}

/// Emit a Lean 4 exact timing certificate snippet (zero `native_decide`, pure `decide`).
pub fn emit_lean_certificate(
    name: &str,
    prog: &AssembledProgram,
    start_pc: usize,
    end_pc: usize,
    target: u32,
) -> String {
    let mut s = emit_lean_program(name, prog, start_pc, end_pc);
    s.push_str(&format!(
        "theorem {name}_exact : execCycles {name} = {target} := by decide\n"
    ));
    s.push_str(&format!(
        "theorem {name}_zeroDrift : ZeroDriftBitLoop {name} {target} :=\n  zeroDrift_of_exact_body {name}_exact\n"
    ));
    s
}

/// Emit a Lean 4 bounded timing certificate snippet (zero `native_decide`, pure `decide`).
pub fn emit_lean_bounded_certificate(
    name: &str,
    prog: &AssembledProgram,
    start_pc: usize,
    end_pc: usize,
    min_req: u32,
    max_req: u32,
) -> String {
    let mut s = emit_lean_program(name, prog, start_pc, end_pc);
    s.push_str(&format!(
        "theorem {name}_bounds : WithinBounds (execCycles {name}) {min_req} {max_req} := by\n  unfold WithinBounds; decide\n"
    ));
    s
}

fn emit_lean_program(name: &str, prog: &AssembledProgram, start_pc: usize, end_pc: usize) -> String {
    let mut s = String::new();
    s.push_str(&format!("def {name} : Program :=\n  [ "));
    for (i, &w) in prog.words[start_pc..end_pc].iter().enumerate() {
        let ins = Instruction::decode(w);
        if i > 0 {
            s.push_str("\n  , ");
        }
        s.push_str(&format!("{{ op := .{}, delay := {} }}", ins.op.lean_name(), ins.delay));
    }
    s.push_str("\n  ]\n");
    s
}
