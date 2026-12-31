import Chronos.ISADefs
import Chronos.Semantics
import Chronos.Timing

namespace Chronos.Architecture

open Chronos.ISADefs
open Chronos.Semantics
open Chronos.Timing

-- =========================================================================
-- 1. 5-Lane Chip State & Arbitrary-Trace Hot-Swap Peer Isolation
-- =========================================================================

/-- Abstract 5-lane chip state indexed by `Fin 5`. -/
structure ChipState where
  lanes    : Fin 5 → LaneState
  runMask  : Fin 5 → Bool
  sramWord : Fin 5 → Nat → Nat

/-- Host hot-swap operation: updates lane `target` ONLY when halted/stopped (`!runMask target`). -/
def hotSwap (c : ChipState) (target : Fin 5) (newLane : LaneState) (addr word : Nat) : ChipState :=
  if c.runMask target then c
  else
    { c with
      lanes    := fun i => if i = target then newLane else c.lanes i
      sramWord := fun i a => if i = target ∧ a = addr then word else c.sramWord i a }

/-- Step all 5 lanes simultaneously using per-lane command pairs. -/
def stepChip (cmds : Fin 5 → Bool × Bool) (c : ChipState) : ChipState :=
  { c with
    lanes := fun i =>
      if c.runMask i then stepLane (cmds i).1 (cmds i).2 (c.lanes i) else c.lanes i }

/-- Run an arbitrary finite trace of 5-lane command vectors. -/
def runChipTrace : List (Fin 5 → Bool × Bool) → ChipState → ChipState
  | [], c => c
  | cmds :: rest, c => runChipTrace rest (stepChip cmds c)

theorem hotSwap_preserves_peer_lane (c : ChipState) (target peer : Fin 5)
    (hne : peer ≠ target) (newLane : LaneState) (addr word : Nat) :
    (hotSwap c target newLane addr word).lanes peer = c.lanes peer := by
  unfold hotSwap
  by_cases hrun : c.runMask target <;> simp [hrun, hne]

theorem hotSwap_preserves_peer_pin (c : ChipState) (target peer : Fin 5)
    (hne : peer ≠ target) (newLane : LaneState) (addr word : Nat) :
    ((hotSwap c target newLane addr word).lanes peer).pin = (c.lanes peer).pin := by
  rw [hotSwap_preserves_peer_lane c target peer hne newLane addr word]

theorem hotSwap_preserves_peer_running (c : ChipState) (target peer : Fin 5)
    (newLane : LaneState) (addr word : Nat) :
    (hotSwap c target newLane addr word).runMask peer = c.runMask peer := by
  unfold hotSwap
  by_cases hrun : c.runMask target <;> simp [hrun]

theorem hotSwap_preserves_peer_sram (c : ChipState) (target peer : Fin 5)
    (hne : peer ≠ target) (newLane : LaneState) (addr word qaddr : Nat) :
    (hotSwap c target newLane addr word).sramWord peer qaddr = c.sramWord peer qaddr := by
  unfold hotSwap
  by_cases hrun : c.runMask target <;> simp [hrun, hne]

theorem hotSwap_updates_target_only (c : ChipState) (target : Fin 5)
    (hstop : c.runMask target = false) (newLane : LaneState) (addr word : Nat) :
    (hotSwap c target newLane addr word).lanes target = newLane := by
  simp [hotSwap, hstop]

theorem stepChip_preserves_peer_on_hotSwap (c : ChipState) (target peer : Fin 5)
    (hne : peer ≠ target) (newLane : LaneState) (addr word : Nat)
    (cmds : Fin 5 → Bool × Bool) :
    (stepChip cmds (hotSwap c target newLane addr word)).lanes peer =
    (stepChip cmds c).lanes peer := by
  show (if (hotSwap c target newLane addr word).runMask peer then
          stepLane (cmds peer).1 (cmds peer).2 ((hotSwap c target newLane addr word).lanes peer)
        else (hotSwap c target newLane addr word).lanes peer) =
       (if c.runMask peer then stepLane (cmds peer).1 (cmds peer).2 (c.lanes peer) else c.lanes peer)
  rw [hotSwap_preserves_peer_running, hotSwap_preserves_peer_lane c target peer hne]

theorem stepChip_preserves_runMask (cmds : Fin 5 → Bool × Bool) (c : ChipState) :
    (stepChip cmds c).runMask = c.runMask := rfl

theorem runChipTrace_preserves_peer_on_hotSwap (trace : List (Fin 5 → Bool × Bool))
    (c1 c2 : ChipState) (peer : Fin 5)
    (hlane : c1.lanes peer = c2.lanes peer)
    (hrun  : c1.runMask peer = c2.runMask peer) :
    (runChipTrace trace c1).lanes peer = (runChipTrace trace c2).lanes peer := by
  induction trace generalizing c1 c2 with
  | nil => exact hlane
  | cons cmds rest ih =>
    apply ih
    · unfold stepChip
      simp only [hrun, hlane]
    · exact hrun

theorem hotSwap_trace_peer_exact_eq (trace : List (Fin 5 → Bool × Bool))
    (c : ChipState) (target peer : Fin 5) (hne : peer ≠ target)
    (newLane : LaneState) (addr word : Nat) :
    (runChipTrace trace (hotSwap c target newLane addr word)).lanes peer =
    (runChipTrace trace c).lanes peer :=
  runChipTrace_preserves_peer_on_hotSwap trace _ _ peer
    (hotSwap_preserves_peer_lane c target peer hne newLane addr word)
    (hotSwap_preserves_peer_running c target peer newLane addr word)

theorem hotSwap_preserves_peer_openDrainSafe (c : ChipState) (target peer : Fin 5)
    (hne : peer ≠ target) (newLane : LaneState) (addr word : Nat)
    (hsafe : (c.lanes peer).pin.OpenDrainSafe (c.lanes peer).odMask) :
    ((hotSwap c target newLane addr word).lanes peer).pin.OpenDrainSafe
      ((hotSwap c target newLane addr word).lanes peer).odMask := by
  rw [hotSwap_preserves_peer_lane c target peer hne]
  exact hsafe

-- =========================================================================
-- 2. All 16 Major Opcode Round-Trips & Decoded Field Bounds
-- =========================================================================

theorem opcode_roundtrip_0  : Opcode.decodeNat Opcode.opNopWait.toNat  = .opNopWait  := rfl
theorem opcode_roundtrip_1  : Opcode.decodeNat Opcode.opPinOp.toNat    = .opPinOp    := rfl
theorem opcode_roundtrip_2  : Opcode.decodeNat Opcode.opShiftOut.toNat = .opShiftOut := rfl
theorem opcode_roundtrip_3  : Opcode.decodeNat Opcode.opShiftIn.toNat  = .opShiftIn  := rfl
theorem opcode_roundtrip_4  : Opcode.decodeNat Opcode.opFifoOp.toNat   = .opFifoOp   := rfl
theorem opcode_roundtrip_5  : Opcode.decodeNat Opcode.opAluR.toNat     = .opAluR     := rfl
theorem opcode_roundtrip_6  : Opcode.decodeNat Opcode.opAluI.toNat     = .opAluI     := rfl
theorem opcode_roundtrip_7  : Opcode.decodeNat Opcode.opMov.toNat      = .opMov      := rfl
theorem opcode_roundtrip_8  : Opcode.decodeNat Opcode.opCrcOp.toNat    = .opCrcOp    := rfl
theorem opcode_roundtrip_9  : Opcode.decodeNat Opcode.opCfgLane.toNat  = .opCfgLane  := rfl
theorem opcode_roundtrip_10 : Opcode.decodeNat Opcode.opLoopSet.toNat  = .opLoopSet  := rfl
theorem opcode_roundtrip_11 : Opcode.decodeNat Opcode.opJmp.toNat      = .opJmp      := rfl
theorem opcode_roundtrip_12 : Opcode.decodeNat Opcode.opBrCond.toNat   = .opBrCond   := rfl
theorem opcode_roundtrip_13 : Opcode.decodeNat Opcode.opEvtOp.toNat    = .opEvtOp    := rfl
theorem opcode_roundtrip_14 : Opcode.decodeNat Opcode.opNcoOp.toNat    = .opNcoOp    := rfl
theorem opcode_roundtrip_15 : Opcode.decodeNat Opcode.opHaltTrap.toNat = .opHaltTrap := rfl

theorem sub_field_bounded     (w : Nat) : (unpackFields w).sub < 8      := Nat.mod_lt _ (by decide)
theorem rd_field_bounded      (w : Nat) : (unpackFields w).rd < 8       := Nat.mod_lt _ (by decide)
theorem rs_field_bounded      (w : Nat) : (unpackFields w).rs < 8       := Nat.mod_lt _ (by decide)
theorem sideVal_field_bounded (w : Nat) : (unpackFields w).sideVal < 16 := Nat.mod_lt _ (by decide)
theorem delay_field_bounded   (w : Nat) : (unpackFields w).delay < 32   := Nat.mod_lt _ (by decide)
theorem imm9_field_bounded    (w : Nat) : (unpackFields w).imm9 < 512   := Nat.mod_lt _ (by decide)

theorem unpackFields_wellFormed (w : Nat) : (unpackFields w).WellFormed :=
  ⟨sub_field_bounded w, rd_field_bounded w, rs_field_bounded w,
   sideVal_field_bounded w, delay_field_bounded w, imm9_field_bounded w⟩

-- =========================================================================
-- 3. Universal GF(2) CRC Single-Bit Step + Multi-Bit Protocol Proofs
-- =========================================================================

/-- Exact mirror of `src/chronos_crc32.sv` single-bit GF(2) LFSR step. -/
def crcStep (lfsr poly width : Nat) (inBit : Bool) : Nat :=
  let m := 2 ^ width
  let msb := (lfsr / (2 ^ (width - 1))) % 2 == 1
  let fb := xor msb inBit
  let shifted := (lfsr * 2) % m
  let polyM := poly % m
  if fb then (shifted ^^^ polyM) % m else shifted

/-- Multi-bit MSB-first CRC fold over a list of input bits. -/
def crcBits (poly width : Nat) : Nat → List Bool → Nat
  | lfsr, [] => lfsr % (2 ^ width)
  | lfsr, b :: rest => crcBits poly width (crcStep lfsr poly width b) rest

private theorem two_pow_pos (n : Nat) : 0 < 2 ^ n := by
  induction n with
  | zero => decide
  | succ k ih =>
    rw [Nat.pow_succ]
    omega

theorem crcStep_lt_pow2 (lfsr poly width : Nat) (inBit : Bool) :
    crcStep lfsr poly width inBit < 2 ^ width := by
  unfold crcStep
  have hm : 0 < 2 ^ width := two_pow_pos width
  by_cases hfb : xor ((lfsr / 2 ^ (width - 1)) % 2 == 1) inBit = true
  · simp [hfb, Nat.mod_lt _ hm]
  · simp [hfb, Nat.mod_lt _ hm]

theorem crcBits_lt_pow2 (poly width lfsr : Nat) (bits : List Bool) :
    crcBits poly width lfsr bits < 2 ^ width := by
  induction bits generalizing lfsr with
  | nil => exact Nat.mod_lt _ (two_pow_pos width)
  | cons b rest ih => exact ih (crcStep lfsr poly width b)

theorem crcStep_zero_fb_shifts (lfsr poly width : Nat) (inBit : Bool)
    (hfb : xor ((lfsr / 2 ^ (width - 1)) % 2 == 1) inBit = false) :
    crcStep lfsr poly width inBit = (lfsr * 2) % (2 ^ width) := by
  simp [crcStep, hfb]

theorem crcStep_one_fb_xors_poly (lfsr poly width : Nat) (inBit : Bool)
    (hfb : xor ((lfsr / 2 ^ (width - 1)) % 2 == 1) inBit = true) :
    crcStep lfsr poly width inBit = (((lfsr * 2) % (2 ^ width)) ^^^ (poly % (2 ^ width))) % (2 ^ width) := by
  simp [crcStep, hfb]

theorem crcStep_width_0_zero (lfsr poly : Nat) (inBit : Bool) :
    crcStep lfsr poly 0 inBit = 0 := by
  have h := crcStep_lt_pow2 lfsr poly 0 inBit
  omega

-- Protocol-specific width masking invariants (matching all active Chronos protocols)
theorem crc_parity1_masked  (l p : Nat) (b : Bool) : crcStep l p 1  b < 2^1  := crcStep_lt_pow2 l p 1  b
theorem crc4_sent_masked    (l p : Nat) (b : Bool) : crcStep l p 4  b < 2^4  := crcStep_lt_pow2 l p 4  b
theorem crc5_usb_masked     (l p : Nat) (b : Bool) : crcStep l p 5  b < 2^5  := crcStep_lt_pow2 l p 5  b
theorem crc7_sd_masked      (l p : Nat) (b : Bool) : crcStep l p 7  b < 2^7  := crcStep_lt_pow2 l p 7  b
theorem crc8_maxim_masked   (l p : Nat) (b : Bool) : crcStep l p 8  b < 2^8  := crcStep_lt_pow2 l p 8  b
theorem crc8_dvbs2_masked   (l p : Nat) (b : Bool) : crcStep l p 8  b < 2^8  := crcStep_lt_pow2 l p 8  b
theorem crc15_can_masked    (l p : Nat) (b : Bool) : crcStep l p 15 b < 2^15 := crcStep_lt_pow2 l p 15 b
theorem crc16_modbus_masked (l p : Nat) (b : Bool) : crcStep l p 16 b < 2^16 := crcStep_lt_pow2 l p 16 b
theorem crc16_usb_masked    (l p : Nat) (b : Bool) : crcStep l p 16 b < 2^16 := crcStep_lt_pow2 l p 16 b
theorem crc32_ieee_masked   (l p : Nat) (b : Bool) : crcStep l p 32 b < 2^32 := crcStep_lt_pow2 l p 32 b

-- Concrete multi-bit protocol vector proofs (zero `native_decide`, pure kernel `decide`!)
theorem crc_parity1_step_true  : crcStep 0 1 1 true  = 1 := by decide
theorem crc_parity1_step_false : crcStep 1 1 1 true  = 0 := by decide
theorem crc4_sent_vec  : crcBits 0x0D 4 0x05 [false, false, false, true] = 0x0E := by decide
theorem crc5_usb_vec   : crcBits 0x05 5 0x1F [true, false, true, false]  = 0x01 := by decide
theorem crc7_sd_vec    : crcBits 0x09 7 0x00 [false, true, false, false, false, false, false, false] = 0x64 := by decide
theorem crc8_maxim_vec : crcBits 0x31 8 0x00 [false, false, true, true, false, false, true, true] = 0x96 := by decide
theorem crc8_dvbs2_vec : crcBits 0xD5 8 0x00 [true, false, true, false, false, true, false, true] = 0x60 := by decide
theorem crc15_can_vec  : crcBits 0x4599 15 0x0000 [true, false, true, false] = 0x3AAC := by decide
theorem crc16_modbus_vec : crcBits 0x8005 16 0xFFFF [true, false, false, false, false, false, false, false] = 0x7E01 := by decide
theorem crc16_usb_vec    : crcBits 0x8005 16 0xFFFF [false, true, false, true, true, false, true, false] = 0xFCDE := by decide
theorem crc32_ieee_zero_in_zero_lfsr : crcBits 0x04C11DB7 32 0 [false, false, false, false] = 0 := by decide
theorem crc32_ieee_single_one : crcStep 0 0x04C11DB7 32 true = 0x04C11DB7 := by decide

-- =========================================================================
-- 4. Programmable LUT16 Line-Coder & Sticky Run-Length Counter (RLC)
-- =========================================================================

/-- Exact mirror of `src/chronos_line_unit.sv` 16-bit LUT16 lookup. -/
def lut16Eval (lut : Nat) (prev inBit : Bool) : Bool :=
  let idx := (if prev then 2 else 0) + (if inBit then 1 else 0)
  ((lut / (2 ^ idx)) % 2) == 1

theorem lut16_nrz_identity (prev inBit : Bool) :
    lut16Eval 0x000A prev inBit = inBit := by
  cases prev <;> cases inBit <;> decide

theorem lut16_nrzi_toggle (prev inBit : Bool) :
    lut16Eval 0x0009 prev inBit = (if inBit then prev else !prev) := by
  cases prev <;> cases inBit <;> decide

theorem lut16_nrz_inv (prev inBit : Bool) :
    lut16Eval 0x0005 prev inBit = !inBit := by
  cases prev <;> cases inBit <;> decide

theorem lut16_const_zero (prev inBit : Bool) :
    lut16Eval 0x0000 prev inBit = false := by
  cases prev <;> cases inBit <;> decide

theorem lut16_const_one (prev inBit : Bool) :
    lut16Eval 0xFFFF prev inBit = true := by
  cases prev <;> cases inBit <;> decide

theorem lut16_toggle_always (prev inBit : Bool) :
    lut16Eval 0x0003 prev inBit = !prev := by
  cases prev <;> cases inBit <;> decide

theorem lut16_hold_always (prev inBit : Bool) :
    lut16Eval 0x000C prev inBit = prev := by
  cases prev <;> cases inBit <;> decide

/-- Exact mirror of sticky Run-Length Counter (RLC) update in `src/chronos_line_unit.sv`. -/
def rlcNextCnt (en target inBit : Bool) (cnt : Nat) : Nat :=
  if !en then cnt
  else if inBit == target then (if cnt >= 7 then 7 else cnt + 1)
  else 0

def rlcNextHit (en target inBit : Bool) (thresh cnt : Nat) (hit : Bool) : Bool :=
  if !en then hit
  else hit || ((inBit == target) && ((if cnt >= 7 then 7 else cnt + 1) >= thresh))

/-- Run RLC across an arbitrary stream of input bits. -/
def rlcTraceHit (en target : Bool) (thresh : Nat) : Nat → Bool → List Bool → Bool
  | _, hit, [] => hit
  | cnt, hit, b :: rest =>
    rlcTraceHit en target thresh (rlcNextCnt en target b cnt) (rlcNextHit en target b thresh cnt hit) rest

theorem rlc_saturates_at_7 (target inBit : Bool) (hm : inBit = target) :
    rlcNextCnt true target inBit 7 = 7 := by
  simp [rlcNextCnt, hm]

theorem rlc_cnt_bounded_le_7 (en target inBit : Bool) (cnt : Nat) (hc : cnt ≤ 7) :
    rlcNextCnt en target inBit cnt ≤ 7 := by
  unfold rlcNextCnt
  cases en
  · simpa using hc
  · by_cases hm : (inBit == target) = true
    · simp only [Bool.not_true, Bool.false_eq_true, ↓reduceIte, hm]
      split <;> omega
    · simp [hm]

theorem rlc_hit_sticky (en target inBit : Bool) (thresh cnt : Nat) :
    rlcNextHit en target inBit thresh cnt true = true := by
  unfold rlcNextHit
  cases en <;> simp

theorem rlcTrace_hit_stays_sticky (en target : Bool) (thresh cnt : Nat) (bits : List Bool) :
    rlcTraceHit en target thresh cnt true bits = true := by
  induction bits generalizing cnt with
  | nil => rfl
  | cons b rest ih =>
    simp only [rlcTraceHit, rlc_hit_sticky]
    exact ih (rlcNextCnt en target b cnt)

theorem rlc_miss_resets_cnt (target inBit : Bool) (hnm : inBit ≠ target) (cnt : Nat) :
    rlcNextCnt true target inBit cnt = 0 := by
  have hb : (inBit == target) = false := by
    cases inBit <;> cases target <;> simp_all
  simp [rlcNextCnt, hb]

theorem rlc_disabled_holds_cnt (target inBit : Bool) (cnt : Nat) :
    rlcNextCnt false target inBit cnt = cnt := by
  simp [rlcNextCnt]

theorem rlc_disabled_holds_hit (target inBit : Bool) (thresh cnt : Nat) (hit : Bool) :
    rlcNextHit false target inBit thresh cnt hit = hit := by
  simp [rlcNextHit]

-- =========================================================================
-- 5. Pin Matrix Isolation, Reclaim Mode & Global Fail-Safe Clamp
-- =========================================================================

def spiCsMux   (reclaim ui0 : Bool) : Bool := if reclaim then true  else ui0
def spiSckMux  (reclaim ui1 : Bool) : Bool := if reclaim then false else ui1
def spiMosiMux (reclaim ui2 : Bool) : Bool := if reclaim then false else ui2

theorem reclaim_isolates_spi_cs   (ui0 : Bool) : spiCsMux   true ui0 = true  := rfl
theorem reclaim_isolates_spi_sck  (ui1 : Bool) : spiSckMux  true ui1 = false := rfl
theorem reclaim_isolates_spi_mosi (ui2 : Bool) : spiMosiMux true ui2 = false := rfl

theorem normal_mode_routes_spi_cs   (ui0 : Bool) : spiCsMux   false ui0 = ui0 := rfl
theorem normal_mode_routes_spi_sck  (ui1 : Bool) : spiSckMux  false ui1 = ui1 := rfl
theorem normal_mode_routes_spi_mosi (ui2 : Bool) : spiMosiMux false ui2 = ui2 := rfl

def globalOdClamp (odMask : Bool) (p : PinState) : PinState :=
  if odMask then { out := false, oe := p.oe && !p.out } else p

theorem global_od_clamp_safe (odMask : Bool) (p : PinState) :
    (globalOdClamp odMask p).OpenDrainSafe odMask := by
  intro hod
  simp [globalOdClamp, hod]

theorem trap_forces_hiz_all_pins (pins : Fin 8 → PinState) (k : Fin 8) :
    trapPinDisengage true (pins k) = { out := false, oe := false } := rfl

theorem trap_preserves_global_od_safe (odMask : Bool) (p : PinState) :
    (globalOdClamp odMask (trapPinDisengage true p)).OpenDrainSafe odMask :=
  global_od_clamp_safe odMask (trapPinDisengage true p)

def sramWriteAllowed (runMask req : Bool) : Bool := req && !runMask

theorem sram_write_gated_to_stopped_lane (req : Bool) :
    sramWriteAllowed true req = false := by
  simp [sramWriteAllowed]

-- =========================================================================
-- 6. 16-Bit Fractional NCO Accumulator Model
-- =========================================================================

def ncoNext (acc inc : Nat) : Nat := (acc + inc) % 65536
def ncoCarry (acc inc : Nat) : Bool := (acc + inc) >= 65536

theorem nco_acc_lt_65536 (acc inc : Nat) : ncoNext acc inc < 65536 :=
  Nat.mod_lt _ (by decide)

theorem nco_carry_iff_ge_65536 (acc inc : Nat) :
    ncoCarry acc inc = true ↔ acc + inc ≥ 65536 := by
  unfold ncoCarry
  simp

theorem nco_zero_inc_holds (acc : Nat) (h : acc < 65536) :
    ncoNext acc 0 = acc ∧ ncoCarry acc 0 = false := by
  constructor
  · simp [ncoNext, Nat.mod_eq_of_lt h]
  · unfold ncoCarry; simp; omega

-- =========================================================================
-- 7. 5-Lane Crossbar Fixed-Priority Arbitration Model
-- =========================================================================

/-- Fixed-priority lowest-lane selector matching `src/chronos_xbar.sv`. -/
def xbarWinner (h0 h1 h2 h3 h4 : Bool) : Option (Fin 5) :=
  if h0 then some 0
  else if h1 then some 1
  else if h2 then some 2
  else if h3 then some 3
  else if h4 then some 4
  else none

theorem xbar_win_valid_iff_any_hit (h0 h1 h2 h3 h4 : Bool) :
    (xbarWinner h0 h1 h2 h3 h4).isSome = (h0 || h1 || h2 || h3 || h4) := by
  cases h0 <;> cases h1 <;> cases h2 <;> cases h3 <;> cases h4 <;> rfl

theorem xbar_lowest_lane_wins (h1 h2 h3 h4 : Bool) :
    xbarWinner true h1 h2 h3 h4 = some 0 := rfl

theorem xbar_no_hit_invalid :
    xbarWinner false false false false false = none := rfl

-- =========================================================================
-- 8. Zero-Bubble Hardware Loop & Timing Composition
-- =========================================================================

theorem hwLoop_terminates_at_one (s : LaneState)
    (hact : s.loopActive = true)
    (hend : s.pc = s.loopEnd)
    (hcnt : s.loopCnt = 1) :
    nextPc s = ((s.pc + 1) % s.sramDepth.max 1, false, 0) := by
  simp [nextPc, hact, hend, hcnt]

theorem hwLoop_non_end_advances (s : LaneState)
    (hne : s.pc ≠ s.loopEnd) :
    nextPc s = ((s.pc + 1) % s.sramDepth.max 1, s.loopActive, s.loopCnt) := by
  have hb : (s.pc == s.loopEnd) = false := beq_false_of_ne hne
  simp [nextPc, hb]

theorem execCycles_delay_zero_is_one (op : Opcode) :
    execCycles [{ op, delay := 0 }] = 1 := by
  simp [execCycles, TimedInstr.cycles]

theorem withinBounds_refl (c : Nat) : WithinBounds c c c :=
  ⟨Nat.le_refl c, Nat.le_refl c⟩

theorem withinBounds_mono {c lo1 hi1 lo2 hi2 : Nat}
    (h : WithinBounds c lo1 hi1) (hlo : lo2 ≤ lo1) (hhi : hi1 ≤ hi2) :
    WithinBounds c lo2 hi2 :=
  ⟨Nat.le_trans hlo h.1, Nat.le_trans h.2 hhi⟩

theorem repeatProg_length (n : Nat) (p : Program) :
    (repeatProg n p).length = n * p.length := by
  induction n with
  | zero => simp [repeatProg]
  | succ k ih =>
    simp [repeatProg, List.length_append, ih, Nat.succ_mul, Nat.add_comm]

-- =========================================================================
-- 9. 256-Word Lane SRAM & Synchronous FWFT FIFO Safety (Trace Induction)
-- =========================================================================

theorem sramAddr_mod_256_bounded (a : Nat) : a % 256 < 256 :=
  Nat.mod_lt a (by decide)

def fifoNextCnt (depth cnt : Nat) (push pop : Bool) : Nat :=
  let doPush := push && (cnt < depth)
  let doPop  := pop  && (cnt > 0)
  match doPush, doPop with
  | true,  false => cnt + 1
  | false, true  => cnt - 1
  | _,     _     => cnt

def fifoTraceCnt (depth : Nat) : Nat → List (Bool × Bool) → Nat
  | cnt, [] => cnt
  | cnt, (push, pop) :: rest => fifoTraceCnt depth (fifoNextCnt depth cnt push pop) rest

theorem fifo_push_increments_bounded (depth cnt : Nat) (h : cnt < depth) :
    fifoNextCnt depth cnt true false = cnt + 1 ∧ cnt + 1 ≤ depth := by
  constructor
  · simp [fifoNextCnt, h]
  · omega

theorem fifo_pop_decrements_nonneg (depth cnt : Nat) (h : cnt > 0) :
    fifoNextCnt depth cnt false true = cnt - 1 := by
  simp [fifoNextCnt, h]

theorem fifo_sim_push_pop_preserves_count (depth cnt : Nat) (h1 : cnt > 0) (h2 : cnt < depth) :
    fifoNextCnt depth cnt true true = cnt := by
  simp [fifoNextCnt, h1, h2]

theorem fifo_full_blocks_push (depth : Nat) :
    fifoNextCnt depth depth true false = depth := by
  simp [fifoNextCnt]

theorem fifo_empty_blocks_pop (depth : Nat) :
    fifoNextCnt depth 0 false true = 0 := by
  simp [fifoNextCnt]

theorem fifo_full_empty_disjoint (depth cnt : Nat) (hd : depth > 0) :
    ¬ (cnt = 0 ∧ cnt = depth) := by
  omega

theorem fifoNextCnt_le_depth (depth cnt : Nat) (push pop : Bool) (h : cnt ≤ depth) :
    fifoNextCnt depth cnt push pop ≤ depth := by
  unfold fifoNextCnt
  cases push <;> cases pop
  · simpa using h
  · by_cases hgt : 0 < cnt <;> simp [hgt] <;> omega
  · by_cases hlt : cnt < depth <;> simp [hlt] <;> omega
  · by_cases hlt : cnt < depth <;> by_cases hgt : 0 < cnt <;> simp [hlt, hgt] <;> omega

theorem fifoTrace_count_le_depth (depth cnt : Nat) (ops : List (Bool × Bool)) (h : cnt ≤ depth) :
    fifoTraceCnt depth cnt ops ≤ depth := by
  induction ops generalizing cnt with
  | nil => exact h
  | cons op rest ih =>
    exact ih (fifoNextCnt depth cnt op.1 op.2) (fifoNextCnt_le_depth depth cnt op.1 op.2 h)

end Chronos.Architecture
