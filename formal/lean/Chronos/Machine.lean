import Chronos.ISADefs
import Chronos.Semantics

/-!
# Chronos-6 Executable 32-Bit ISA Machine & Meta-Lane Non-Interference

Models a 4-lane Chronos-6 ASIC with full 32-bit instruction decoding
(`Chronos.Semantics.unpackFields`) covering all 16 major opcodes, global
open-drain clamping, fail-safe trap Hi-Z, and the autonomous on-chip Meta-Lane
DMA controller (`src/chronos_host_spi.sv`).

Zero `sorry`, zero `native_decide`, zero custom axioms.
-/

namespace Chronos.Machine

open Chronos.ISADefs
open Chronos.Semantics

def regGet (regs : List Nat) (i : Nat) : Nat :=
  regs.getD i 0

def regSet (regs : List Nat) (i v : Nat) : List Nat :=
  regs.set i (v % 65536)

structure MachineLane where
  pc      : Nat
  sram    : List Nat
  regs    : List Nat
  odMask  : Bool
  pinOut  : Bool
  pinOe   : Bool
  running : Bool
  trapped : Bool
  deriving Repr, DecidableEq

/-- Global open-drain + fail-safe trap safety invariant for one lane. -/
def MachineLane.OpenDrainSafe (l : MachineLane) : Prop :=
  l.odMask = true → !(l.pinOut && l.pinOe) = true

/-- Clamp a pin write `(out, oe)` through the hardware open-drain & trap guard. -/
def clampPin (odMask trapped out oe : Bool) : Bool × Bool :=
  if trapped then (false, false)
  else if odMask then (false, oe && !out)
  else (out, oe)

theorem clampPin_openDrainSafe (odMask trapped out oe : Bool) :
    let (co, ce) := clampPin odMask trapped out oe
    odMask = true → !(co && ce) = true := by
  cases trapped <;> cases odMask <;> simp [clampPin]

/-- Execute one 32-bit instruction word on a single lane (covers all 16 opcodes). -/
def execInstr (l : MachineLane) (w : Nat) : MachineLane :=
  let ins := unpackFields w
  let rdVal := regGet l.regs ins.rd
  let rsVal := regGet l.regs ins.rs
  let base :=
    match ins.op with
    | .opNopWait =>
      { l with pc := (l.pc + 1) % 256 }
    | .opPinOp =>
      let (co, ce) :=
        if ins.sub == 0 then clampPin l.odMask l.trapped ((ins.imm9 &&& 1) == 1) l.pinOe
        else if ins.sub == 1 then clampPin l.odMask l.trapped l.pinOut ((ins.imm9 &&& 1) == 1)
        else (l.pinOut, l.pinOe)
      { l with pc := (l.pc + 1) % 256, pinOut := co, pinOe := ce }
    | .opShiftOut =>
      let (co, ce) := clampPin l.odMask l.trapped ((regGet l.regs 4 &&& 1) == 1) l.pinOe
      { l with pc := (l.pc + 1) % 256, pinOut := co, pinOe := ce }
    | .opShiftIn =>
      { l with pc := (l.pc + 1) % 256 }
    | .opFifoOp =>
      { l with pc := (l.pc + 1) % 256 }
    | .opAluR =>
      let v :=
        match ins.sub with
        | 0 => (rdVal + rsVal) % 65536
        | 1 => (rdVal + 65536 - rsVal) % 65536
        | 2 => rdVal &&& rsVal
        | 3 => rdVal ||| rsVal
        | 4 => rdVal ^^^ rsVal
        | 5 => (rdVal <<< (rsVal % 16)) % 65536
        | 6 => rdVal >>> (rsVal % 16)
        | _ => rdVal
      { l with pc := (l.pc + 1) % 256, regs := regSet l.regs ins.rd v }
    | .opAluI =>
      let imm := ins.imm9
      let v :=
        match ins.sub with
        | 0 => imm % 65536                                  -- MOVL
        | 1 => ((rdVal &&& 0xFF) ||| ((imm &&& 0xFF) <<< 8)) % 65536 -- MOVH
        | 2 => (rdVal + imm) % 65536                        -- ADDI
        | 3 => (rdVal + 65536 - imm) % 65536                -- SUBI
        | 4 => rdVal &&& imm                                -- ANDI
        | 5 => rdVal ||| imm                                -- ORI
        | 6 => rdVal ^^^ imm                                -- XORI
        | _ => rdVal                                        -- CMPI
      { l with pc := (l.pc + 1) % 256, regs := regSet l.regs ins.rd v }
    | .opMov =>
      { l with pc := (l.pc + 1) % 256, regs := regSet l.regs ins.rd rsVal }
    | .opCrcOp =>
      { l with pc := (l.pc + 1) % 256 }
    | .opCfgLane =>
      let newOd := if ins.sub == 2 then ((ins.imm9 &&& 1) == 1) else l.odMask
      let (co, ce) := clampPin newOd l.trapped l.pinOut l.pinOe
      { l with pc := (l.pc + 1) % 256, odMask := newOd, pinOut := co, pinOe := ce }
    | .opLoopSet =>
      { l with pc := (l.pc + 1) % 256 }
    | .opJmp =>
      { l with pc := ins.imm9 % 256 }
    | .opBrCond =>
      let taken := if ins.sub == 0 then rdVal == 0 else rdVal != 0
      { l with pc := if taken then ins.imm9 % 256 else (l.pc + 1) % 256 }
    | .opEvtOp =>
      { l with pc := (l.pc + 1) % 256 }
    | .opNcoOp =>
      { l with pc := (l.pc + 1) % 256 }
    | .opHaltTrap =>
      if ins.sub == 1 then
        { l with running := false, trapped := true, pinOut := false, pinOe := false }
      else
        { l with running := false }
  -- Apply optional side-set through the exact same hardware clamp
  if base.trapped then
    { base with pinOut := false, pinOe := false }
  else if ins.sideEn then
    let (so, se) := clampPin base.odMask false ((ins.sideVal &&& 1) == 1) base.pinOe
    { base with pinOut := so, pinOe := se }
  else
    base

/-- Fetch-and-step one lane (strictly stutters when halted or trapped). -/
def stepLaneMachine (l : MachineLane) : MachineLane :=
  if !l.running || l.trapped then
    if l.trapped then { l with pinOut := false, pinOe := false } else l
  else
    execInstr l (l.sram.getD l.pc 0)

/-- Execute a straight-line sequence of encoded 32-bit instruction words (for SuperOpt proofs). -/
def execSeq (l : MachineLane) : List Nat → MachineLane
  | [] => l
  | w :: rest => execSeq (execInstr l w) rest

/-- Halted lanes never mutate `pc`, `regs`, or pins. -/
theorem stepMachine_halted_stutters (l : MachineLane)
    (hh : l.running = false) (ht : l.trapped = false) :
    stepLaneMachine l = l := by
  simp [stepLaneMachine, hh, ht]

/-- Trapped lanes strictly force Hi-Z (`pinOut = false, pinOe = false`). -/
theorem stepMachine_trap_forces_hiz (l : MachineLane) (ht : l.trapped = true) :
    (stepLaneMachine l).pinOut = false ∧ (stepLaneMachine l).pinOe = false := by
  simp [stepLaneMachine, ht]

private theorem clampPin_od_fst_or_snd (odMask trapped out oe : Bool) (h : odMask = true) :
    (clampPin odMask trapped out oe).1 = false ∨ (clampPin odMask trapped out oe).2 = false := by
  cases trapped <;> simp [clampPin, h]

private theorem clampPin_safe (odMask trapped out oe : Bool) (h : odMask = true) :
    !((clampPin odMask trapped out oe).1 && (clampPin odMask trapped out oe).2) = true := by
  cases trapped <;> simp [clampPin, h]

private theorem applySideSet_preserves_od (ins : InstrWord) (b : MachineLane)
    (hb : b.OpenDrainSafe) :
    (if b.trapped then { b with pinOut := false, pinOe := false }
     else if ins.sideEn then
       let (so, se) := clampPin b.odMask false ((ins.sideVal &&& 1) == 1) b.pinOe
       { b with pinOut := so, pinOe := se }
     else b).OpenDrainSafe := by
  cases hbt : b.trapped
  · cases hse : ins.sideEn
    · simpa [MachineLane.OpenDrainSafe, hbt, hse] using hb
    · intro hod
      dsimp only at hod ⊢
      exact clampPin_safe b.odMask false ((ins.sideVal &&& 1) == 1) b.pinOe hod
  · intro _; simp

private theorem execInstr_preserves_openDrainSafe (l : MachineLane) (w : Nat) (hsafe : l.OpenDrainSafe) :
    (execInstr l w).OpenDrainSafe := by
  unfold execInstr
  apply applySideSet_preserves_od
  cases hop : (unpackFields w).op
  · exact hsafe
  · by_cases hs0 : (unpackFields w).sub == 0
    · intro hod; simp only [hs0, ↓reduceIte]; exact clampPin_safe l.odMask l.trapped _ _ hod
    · by_cases hs1 : (unpackFields w).sub == 1
      · intro hod; simp only [hs0, hs1, Bool.false_eq_true, ↓reduceIte]; exact clampPin_safe l.odMask l.trapped _ _ hod
      · simpa [MachineLane.OpenDrainSafe, hs0, hs1] using hsafe
  · intro hod; exact clampPin_safe l.odMask l.trapped _ _ hod
  · exact hsafe
  · exact hsafe
  · exact hsafe
  · exact hsafe
  · exact hsafe
  · exact hsafe
  · intro hod; dsimp only at hod ⊢; exact clampPin_safe _ l.trapped _ _ hod
  · exact hsafe
  · exact hsafe
  · exact hsafe
  · exact hsafe
  · exact hsafe
  · by_cases hs1 : (unpackFields w).sub == 1
    · intro _; simp [hs1]
    · simpa [MachineLane.OpenDrainSafe, hs1] using hsafe

/-- Single-step execution preserves global open-drain safety for ALL 16 opcodes and ALL 32-bit words. -/
theorem stepMachine_preserves_openDrainSafe (l : MachineLane) (hsafe : l.OpenDrainSafe) :
    (stepLaneMachine l).OpenDrainSafe := by
  unfold stepLaneMachine
  cases hr : l.running <;> cases ht : l.trapped
  · simpa [MachineLane.OpenDrainSafe] using hsafe
  · intro _; simp
  · exact execInstr_preserves_openDrainSafe l (l.sram.getD l.pc 0) hsafe
  · intro _; simp

-- =========================================================================
-- Autonomous On-Chip Meta-Lane DMA Model (`src/chronos_host_spi.sv`)
-- =========================================================================

structure MetaCmd where
  hostCsActive : Bool
  metaValid    : Bool
  metaPort     : Nat   -- 0=CTRL, 1=META_LO, 2=META_HI_COMMIT
  metaLane     : Nat   -- target lane (0..3)
  metaAddr     : Nat   -- target SRAM word address (0..255)
  metaWord     : Nat   -- full 32-bit word to commit
  deriving Repr, DecidableEq

/-- Exact hardware rule from `src/chronos_host_spi.sv`:
    Meta-Lane SRAM commit succeeds ONLY when `!hostCsActive && metaValid && metaPort == 2
    && target lane is strictly halted (!running)`. -/
def applyMetaSramWrite (lanes : List MachineLane) (cmd : MetaCmd) : List MachineLane :=
  if cmd.hostCsActive || !cmd.metaValid || cmd.metaPort != 2 then
    lanes
  else
    lanes.mapIdx (fun idx l =>
      if idx == cmd.metaLane && !l.running then
        { l with sram := l.sram.set cmd.metaAddr cmd.metaWord }
      else
        l)

/-- Non-interference: a Meta-Lane SRAM write targeting `cmd.metaLane` leaves every
peer lane `j ≠ cmd.metaLane` bit-for-bit identical (`pc`, `regs`, `pins`, `running`, `sram`). -/
theorem meta_hotswap_peer_noninterference (lanes : List MachineLane) (cmd : MetaCmd)
    (j : Nat) (hj : j < lanes.length) (hne : j ≠ cmd.metaLane) :
    (applyMetaSramWrite lanes cmd).getD j lanes[j] = lanes[j] := by
  unfold applyMetaSramWrite
  by_cases hg : (cmd.hostCsActive || !cmd.metaValid || cmd.metaPort != 2) = true
  · simp [hg, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hj]
  · simp [hg, List.getD_eq_getElem?_getD, List.getElem?_mapIdx, List.getElem?_eq_getElem hj, hne]

/-- Safety: a Meta-Lane SRAM write NEVER modifies a running lane's SRAM, and NEVER
fires while Host SPI `CS_N` is asserted (`hostCsActive = true`). -/
theorem meta_hotswap_running_protected (lanes : List MachineLane) (cmd : MetaCmd)
    (j : Nat) (hj : j < lanes.length)
    (hprot : cmd.hostCsActive = true ∨ lanes[j].running = true) :
    (applyMetaSramWrite lanes cmd).getD j lanes[j] = lanes[j] := by
  unfold applyMetaSramWrite
  rcases hprot with hcs | hrun
  · simp [hcs, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hj]
  · by_cases hg : (cmd.hostCsActive || !cmd.metaValid || cmd.metaPort != 2) = true
    · simp [hg, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hj]
    · simp [hg, List.getD_eq_getElem?_getD, List.getElem?_mapIdx, List.getElem?_eq_getElem hj, hrun]

end Chronos.Machine
