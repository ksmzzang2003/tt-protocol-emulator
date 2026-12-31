import Chronos.Semantics
import Chronos.Timing

/-!
# Chronos-5.1 Branching Protocol Timing, Glitch-Trap Safety & 5-Lane Non-Interference

Extends `Timing.lean` beyond straight-line snippets to:
1. Data-dependent branching protocol ASTs (`ite`, `loop`, `trap`) proving **zero
   data-dependent timing jitter across all bit values `b : Bool` and frame lengths `n`**.
2. Branching fail-safe glitch rejection (`w < thresh → trapped = true → Hi-Z`).
3. 5-lane concurrent **Live Hot-Swap Non-Interference** (`Fin 5 → LaneState`):
   resetting/reloading lane `k` leaves EVERY peer lane `j ≠ k` bit-identical!
Zero `sorry`, zero `native_decide`, zero custom axioms.
-/

namespace Chronos.BranchingProtocol

open Chronos.Semantics
open Chronos.Timing

/-- Structured branching protocol AST with data-dependent branches and fail-safe trap. -/
inductive BranchProg where
  | straight (p : Program)
  | seq      (a b : BranchProg)
  | ite      (cond : Bool) (tBranch fBranch : BranchProg)
  | loopN    (n : Nat) (body : BranchProg)
  | trap     (code : Nat)
  deriving Repr

/-- Worst-case / exact cycle evaluation of a branching protocol program. -/
def evalCycles : BranchProg → Nat
  | .straight p => execCycles p
  | .seq a b => evalCycles a + evalCycles b
  | .ite c t f => if c then evalCycles t else evalCycles f
  | .loopN n body => n * evalCycles body
  | .trap _ => 1

/-- Universal balanced-branch theorem: if both arms take `target` cycles, then execution
takes EXACTLY `target` cycles independent of the data bit `b`! -/
theorem branch_balanced_timing (b : Bool) (t f : BranchProg) (target : Nat)
    (ht : evalCycles t = target) (hf : evalCycles f = target) :
    evalCycles (.ite b t f) = target := by
  cases b <;> simp [evalCycles, ht, hf]

/-- Zero-jitter byte/frame theorem over ANY list of data bits! -/
def emitBits (bitCell : Bool → BranchProg) : List Bool → BranchProg
  | [] => .straight []
  | b :: rest => .seq (bitCell b) (emitBits bitCell rest)

theorem emitBits_constant_time (bitCell : Bool → BranchProg) (target : Nat)
    (h : ∀ b : Bool, evalCycles (bitCell b) = target) (bits : List Bool) :
    evalCycles (emitBits bitCell bits) = bits.length * target := by
  induction bits with
  | nil => simp [emitBits, evalCycles, execCycles]
  | cons b rest ih =>
    simp [emitBits, evalCycles, h b, ih, Nat.succ_mul, Nat.add_comm]

-- Concrete branching protocol encodings with universal ∀ b data-independent timing proofs!

def ws2812bCell (b : Bool) : BranchProg :=
  .ite b
    (.straight [{ op := .opPinOp, delay := 29 }, { op := .opNopWait, delay := 17 },
                { op := .opPinOp, delay := 26 }])   -- T1H=48 + T1L=27 = 75c
    (.straight [{ op := .opPinOp, delay := 23 }, { op := .opPinOp, delay := 29 },
                { op := .opNopWait, delay := 20 }]) -- T0H=24 + T0L=51 = 75c

theorem ws2812b_bit_exact_forall (b : Bool) : evalCycles (ws2812bCell b) = 75 := by
  apply branch_balanced_timing <;> decide

theorem ws2812b_rgb_24bit_exact (bits : List Bool) (hlen : bits.length = 24) :
    evalCycles (emitBits ws2812bCell bits) = 1800 := by
  rw [emitBits_constant_time ws2812bCell 75 ws2812b_bit_exact_forall, hlen]

def dshot600Cell (b : Bool) : BranchProg :=
  .ite b
    (.straight [{ op := .opPinOp, delay := 29 }, { op := .opNopWait, delay := 29 },
                { op := .opNopWait, delay := 14 }, { op := .opPinOp, delay := 24 }]) -- 75+25=100c
    (.straight [{ op := .opPinOp, delay := 29 }, { op := .opNopWait, delay := 7 },
                { op := .opPinOp, delay := 29 }, { op := .opNopWait, delay := 31 }]) -- 38+62=100c

theorem dshot600_bit_exact_forall (b : Bool) : evalCycles (dshot600Cell b) = 100 := by
  apply branch_balanced_timing <;> decide

theorem dshot600_frame_16bit_exact (bits : List Bool) (hlen : bits.length = 16) :
    evalCycles (emitBits dshot600Cell bits) = 1600 := by
  rw [emitBits_constant_time dshot600Cell 100 dshot600_bit_exact_forall, hlen]

def manchesterCell (h : Nat) (b : Bool) : BranchProg :=
  .ite b
    (.straight [{ op := .opPinOp, delay := h - 1 }, { op := .opPinOp, delay := h - 1 }])
    (.straight [{ op := .opPinOp, delay := h - 1 }, { op := .opPinOp, delay := h - 1 }])

theorem manchester_bit_exact_forall (h : Nat) (hp : 0 < h) (b : Bool) :
    evalCycles (manchesterCell h b) = 2 * h := by
  apply branch_balanced_timing <;> (simp [evalCycles, execCycles, TimedInstr.cycles]; omega)

/-- Branching glitch-guard fail-safe safety theorem: for ANY pulse width `w < thresh`,
the synthesized responder traps immediately and forces pins strictly Hi-Z (`OpenDrainSafe`). -/
def glitchGuard (w thresh : Nat) (p : PinState) : Bool × PinState :=
  if w < thresh then (true, trapPinDisengage true p)
  else (false, p)

theorem trap_on_glitch_safe (w thresh : Nat) (odMask : Bool) (p : PinState)
    (hw : w < thresh) :
    (glitchGuard w thresh p).1 = true ∧
    (glitchGuard w thresh p).2 = { out := false, oe := false } ∧
    (glitchGuard w thresh p).2.OpenDrainSafe odMask := by
  refine ⟨by simp [glitchGuard, hw], by simp [glitchGuard, hw, trap_disengages_pins], ?_⟩
  simp [glitchGuard, hw]
  exact trap_disengage_openDrainSafe odMask p

-- =========================================================================
-- 5-Lane Concurrent Live Hot-Swap Non-Interference Theorem
-- =========================================================================

abbrev Chip5 := Fin 5 → LaneState

/-- Atomic live hot-swap action targeting ONLY lane `target`:
replaces `target`'s state with `newLaneState` while leaving all other lanes untouched. -/
def hotSwapLane (chip : Chip5) (target : Fin 5) (newLaneState : LaneState) : Chip5 :=
  fun j => if j == target then newLaneState else chip j

/-- Step all 5 lanes independently for one clock cycle. -/
def stepChip5 (inputs : Fin 5 → Bool × Bool) (chip : Chip5) : Chip5 :=
  fun j => stepLane (inputs j).1 (inputs j).2 (chip j)

/-- Non-interference theorem: hot-swapping lane `target` leaves EVERY peer lane `j ≠ target`
100% state-identical before AND after any cycle step (0-cycle jitter proof!). -/
theorem hotswap_lane_noninterference (chip : Chip5) (target j : Fin 5)
    (newLaneState : LaneState) (hneq : j ≠ target) :
    hotSwapLane chip target newLaneState j = chip j := by
  have hb : (j == target) = false := beq_false_of_ne hneq
  simp [hotSwapLane, hb]

theorem hotswap_step_noninterference (inputs : Fin 5 → Bool × Bool)
    (chip : Chip5) (target j : Fin 5) (newLaneState : LaneState) (hneq : j ≠ target) :
    stepChip5 inputs (hotSwapLane chip target newLaneState) j =
      stepChip5 inputs chip j := by
  simp [stepChip5, hotswap_lane_noninterference chip target j newLaneState hneq]

/-- Inductive multi-cycle 0-jitter theorem over ANY arbitrary trace of external pin events! -/
def runChip5 : List (Fin 5 → Bool × Bool) → Chip5 → Chip5
  | [], chip => chip
  | inp :: rest, chip => runChip5 rest (stepChip5 inp chip)

theorem hotswap_multicycle_noninterference (trace : List (Fin 5 → Bool × Bool))
    (chip : Chip5) (target j : Fin 5) (newLaneState : LaneState) (hneq : j ≠ target) :
    runChip5 trace (hotSwapLane chip target newLaneState) j = runChip5 trace chip j := by
  induction trace generalizing chip newLaneState with
  | nil =>
    exact hotswap_lane_noninterference chip target j newLaneState hneq
  | cons inp rest ih =>
    simp only [runChip5]
    have hstep :
        stepChip5 inp (hotSwapLane chip target newLaneState) =
          hotSwapLane (stepChip5 inp chip) target (stepLane (inp target).1 (inp target).2 newLaneState) := by
      funext k
      by_cases hk : k = target
      · subst hk; simp [stepChip5, hotSwapLane]
      · simp [stepChip5, hotSwapLane, beq_false_of_ne hk]
    rw [hstep]
    exact ih (stepChip5 inp chip) _

end Chronos.BranchingProtocol
