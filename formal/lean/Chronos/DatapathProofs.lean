/-!
# Chronos-5.1 Datapath Formal Proofs (Universal CRC Algebra + Line-Code LUT16 + RLC)

Matches `src/chronos_crc32.sv` (both MSB-first `reflect=false` and LSB-first reflected
`reflect=true`) and `src/chronos_line_unit.sv` bit-for-bit.
Zero `sorry`, zero `native_decide`, zero custom axioms.
-/

namespace Chronos.DatapathProofs

/-- Width mask `(1 << width) - 1` (supports 1..32-bit GF(2) CRCs). -/
def widthMask (width : Nat) : Nat := (1 <<< width) - 1

/-- Single-bit step of the universal programmable 1..32-bit GF(2) CRC/LFSR engine
(`src/chronos_crc32.sv`). Handles both MSB-first (`reflect = false`) and reflected
LSB-first (`reflect = true`, e.g., Modbus RTU `0xA001`, Maxim 1-Wire `0x8C`, IEEE `0xEDB88320`). -/
def crcStep (width : Nat) (poly : Nat) (reflect : Bool) (lfsr inBit : Nat) : Nat :=
  let m := widthMask width
  let pm := poly &&& m
  let ib := inBit &&& 1
  if reflect then
    let lm := lfsr &&& m
    let fb := (lfsr &&& 1) ^^^ ib
    let sh := lm >>> 1
    if fb == 1 then sh ^^^ pm else sh
  else
    let msb := (lfsr >>> (width - 1)) &&& 1
    let fb := msb ^^^ ib
    let sh := (lfsr <<< 1) &&& m
    if fb == 1 then sh ^^^ pm else sh

/-- Process a stream of bits (head first) through `crcStep`. -/
def crcSteps (width poly : Nat) (reflect : Bool) (lfsr : Nat) : List Nat → Nat
  | [] => lfsr
  | b :: rest => crcSteps width poly reflect (crcStep width poly reflect lfsr b) rest

/-- Streaming composition theorem: feeding `xs ++ ys` equals feeding `xs` then `ys`. -/
theorem crcSteps_append (width poly : Nat) (reflect : Bool) (lfsr : Nat)
    (xs ys : List Nat) :
    crcSteps width poly reflect lfsr (xs ++ ys) =
      crcSteps width poly reflect (crcSteps width poly reflect lfsr xs) ys := by
  induction xs generalizing lfsr with
  | nil => rfl
  | cons b rest ih =>
    simp [crcSteps, ih]

/-- Feed a byte LSB-first (for reflected standards like Modbus RTU `0xA001` / Maxim 1-Wire). -/
def byteBitsLsb (b : Nat) : List Nat :=
  [b &&& 1, (b >>> 1) &&& 1, (b >>> 2) &&& 1, (b >>> 3) &&& 1,
   (b >>> 4) &&& 1, (b >>> 5) &&& 1, (b >>> 6) &&& 1, (b >>> 7) &&& 1]

/-- Feed a byte MSB-first (for MSB-first standards like SD CRC-7 / SMBus CRC-8 / CAN CRC-15). -/
def byteBitsMsb (b : Nat) : List Nat :=
  [(b >>> 7) &&& 1, (b >>> 6) &&& 1, (b >>> 5) &&& 1, (b >>> 4) &&& 1,
   (b >>> 3) &&& 1, (b >>> 2) &&& 1, (b >>> 1) &&& 1, b &&& 1]

def crcBytesLsb (width poly seed : Nat) (bs : List Nat) : Nat :=
  crcSteps width poly true seed (bs.flatMap byteBitsLsb)

def crcBytesMsb (width poly seed : Nat) (bs : List Nat) : Nat :=
  crcSteps width poly false seed (bs.flatMap byteBitsMsb)

/-- Machine-checked canonical hardware CRC vectors (matching `src/chronos_crc32.sv`!). -/
theorem modbus_crc16_reflected_vec :
    crcBytesLsb 16 0xA001 0xFFFF [0x01, 0x03] = 0x2140 := by decide

theorem modbus_crc16_read_holding_vec :
    crcSteps 16 0xA001 true
      (crcSteps 16 0xA001 true
        (crcSteps 16 0xA001 true 0xFFFF (byteBitsLsb 0x01 ++ byteBitsLsb 0x03))
        (byteBitsLsb 0x00 ++ byteBitsLsb 0x00))
      (byteBitsLsb 0x00 ++ byteBitsLsb 0x02) = 0x0BC4 := by
  have h1 : crcSteps 16 0xA001 true 0xFFFF (byteBitsLsb 0x01 ++ byteBitsLsb 0x03) = 0x2140 := by decide
  rw [h1]
  have h2 : crcSteps 16 0xA001 true 0x2140 (byteBitsLsb 0x00 ++ byteBitsLsb 0x00) = 0xD8F1 := by decide
  rw [h2]; decide

theorem sd_cmd0_crc7_vec :
    (((crcSteps 7 0x09 false
        (crcSteps 7 0x09 false
          (crcSteps 7 0x09 false 0x00 (byteBitsMsb 0x40 ++ byteBitsMsb 0x00))
          (byteBitsMsb 0x00))
        (byteBitsMsb 0x00 ++ byteBitsMsb 0x00)) <<< 1) ||| 1) = 0x95 := by
  have h0 : crcSteps 7 0x09 false 0x00 (byteBitsMsb 0x40 ++ byteBitsMsb 0x00) = 0x6D := by
    have : crcSteps 7 0x09 false 0x00 (byteBitsMsb 0x40) = 0x64 := by decide
    rw [crcSteps_append, this]; decide
  have h1 : crcSteps 7 0x09 false 0x6D (byteBitsMsb 0x00) = 0x66 := by decide
  rw [h0, h1]; decide

theorem smbus_crc8_vec :
    crcSteps 8 0x07 false
      (crcSteps 8 0x07 false 0x00 (byteBitsMsb 0x50 ++ byteBitsMsb 0x01))
      (byteBitsMsb 0xAA) = 0x6E := by
  have h1 : crcSteps 8 0x07 false 0x00 (byteBitsMsb 0x50 ++ byteBitsMsb 0x01) = 0x0B := by decide
  rw [h1]; decide

theorem usb_crc5_token_vec :
    crcSteps 5 0x05 false 0x1F [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] = 0x17 := by decide

theorem crcStep_zero_stable_msb (width poly : Nat) :
    crcStep width poly false 0 0 = 0 := by
  simp [crcStep]

theorem crcStep_zero_stable_refl (width poly : Nat) :
    crcStep width poly true 0 0 = 0 := by
  simp [crcStep]

theorem crcStep_width1_msb_exact (poly : Nat) (lfsr inBit : Bool) :
    crcStep 1 poly false (if lfsr then 1 else 0) (if inBit then 1 else 0) =
      if (lfsr != inBit) then (poly &&& 1) else 0 := by
  cases lfsr <;> cases inBit <;> simp [crcStep, widthMask]

-- =========================================================================
-- Line-Code LUT16 + Sticky Run-Length Counter (`src/chronos_line_unit.sv`)
-- =========================================================================

structure LineState where
  prev   : Bool
  rlcCnt : Nat
  rlcHit : Bool
  deriving Repr, DecidableEq

/-- Exact mirror of `src/chronos_line_unit.sv`. -/
def lineUnitStep (lut16 : Nat) (rlcEn rlcTarget : Bool) (rlcThresh : Nat)
    (s : LineState) (inBit : Bool) : Bool × LineState :=
  let idx := (if s.prev then 2 else 0) + (if inBit then 1 else 0)
  let outBit := ((lut16 >>> idx) &&& 1) == 1
  let isMatch := inBit == rlcTarget
  let incCnt := if s.rlcCnt == 7 then 7 else s.rlcCnt + 1
  let nextCnt := if !rlcEn then s.rlcCnt else if isMatch then incCnt else 0
  let nextHit := if !rlcEn then s.rlcHit else (s.rlcHit || (isMatch && (incCnt >= rlcThresh)))
  (outBit, { prev := outBit, rlcCnt := nextCnt, rlcHit := nextHit })

theorem lut16_nrz_identity (rlcEn rlcTarget : Bool) (rlcThresh : Nat)
    (s : LineState) (inBit : Bool) :
    (lineUnitStep 0x000A rlcEn rlcTarget rlcThresh s inBit).1 = inBit := by
  cases hp : s.prev <;> cases inBit <;> simp [lineUnitStep, hp]

theorem lut16_nrzi_spec (rlcEn rlcTarget : Bool) (rlcThresh : Nat)
    (s : LineState) (inBit : Bool) :
    (lineUnitStep 0x0009 rlcEn rlcTarget rlcThresh s inBit).1 =
      (if inBit then s.prev else !s.prev) := by
  cases hp : s.prev <;> cases inBit <;> simp [lineUnitStep, hp]

theorem rlc_sticky_monotone (lut16 : Nat) (rlcEn rlcTarget : Bool) (rlcThresh : Nat)
    (s : LineState) (inBit : Bool) (h : s.rlcHit = true) :
    (lineUnitStep lut16 rlcEn rlcTarget rlcThresh s inBit).2.rlcHit = true := by
  simp [lineUnitStep, h]

theorem rlc_saturates_at_7 (lut16 : Nat) (rlcTarget : Bool) (rlcThresh : Nat)
    (s : LineState) (h : s.rlcCnt = 7) :
    (lineUnitStep lut16 true rlcTarget rlcThresh s rlcTarget).2.rlcCnt = 7 := by
  simp [lineUnitStep, h]

theorem rlc_resets_on_mismatch (lut16 : Nat) (rlcTarget : Bool) (rlcThresh : Nat)
    (s : LineState) :
    (lineUnitStep lut16 true rlcTarget rlcThresh s (!rlcTarget)).2.rlcCnt = 0 := by
  cases rlcTarget <;> simp [lineUnitStep]

/-- Inductive stickiness over any arbitrary input bit stream. -/
def runLineTrace (lut16 : Nat) (rlcEn rlcTarget : Bool) (rlcThresh : Nat)
    (s : LineState) : List Bool → LineState
  | [] => s
  | b :: rest =>
    runLineTrace lut16 rlcEn rlcTarget rlcThresh
      (lineUnitStep lut16 rlcEn rlcTarget rlcThresh s b).2 rest

theorem rlc_sticky_all_traces (lut16 : Nat) (rlcEn rlcTarget : Bool) (rlcThresh : Nat)
    (s : LineState) (bits : List Bool) (h : s.rlcHit = true) :
    (runLineTrace lut16 rlcEn rlcTarget rlcThresh s bits).rlcHit = true := by
  induction bits generalizing s with
  | nil => exact h
  | cons b rest ih =>
    exact ih _ (rlc_sticky_monotone lut16 rlcEn rlcTarget rlcThresh s b h)

-- =========================================================================
-- Chronos-6 4-State Universal Mealy LUT16 (`src/chronos_line_unit.sv`)
-- =========================================================================

structure LineState4 where
  stateHi : Bool
  prev    : Bool
  rlcCnt  : Nat
  rlcHit  : Bool
  deriving Repr, DecidableEq

/-- Exact bit-for-bit mirror of Chronos-6 `src/chronos_line_unit.sv`. -/
def lineUnit4Step (lut16 : Nat) (rlcEn rlcTarget : Bool) (rlcThresh : Nat)
    (s : LineState4) (inBit : Bool) : Bool × LineState4 :=
  let mealy4En := (lut16 >>> 4) &&& 0xFFF != 0
  let sHiEff := if mealy4En then s.stateHi else false
  let idx := (if sHiEff then 4 else 0) + (if s.prev then 2 else 0) + (if inBit then 1 else 0)
  let outBit := ((lut16 >>> idx) &&& 1) == 1
  let nextStateHi := if mealy4En then (((lut16 >>> (8 + idx)) &&& 1) == 1) else false
  let isMatch := inBit == rlcTarget
  let incCnt := if s.rlcCnt == 7 then 7 else s.rlcCnt + 1
  let nextCnt := if !rlcEn then s.rlcCnt else if isMatch then incCnt else 0
  let nextHit := if !rlcEn then s.rlcHit else (s.rlcHit || (isMatch && (incCnt >= rlcThresh)))
  (outBit, { stateHi := nextStateHi, prev := outBit, rlcCnt := nextCnt, rlcHit := nextHit })

/-- Backward compatibility: any legacy 2-state LUT (`lut16[15:4] == 0`) strictly forces
`nextStateHi = false` and matches `lineUnitStep` identically. -/
theorem lineUnit4_legacy_compat (lut16 : Nat) (hleg : (lut16 >>> 4) &&& 0xFFF = 0)
    (rlcEn rlcTarget : Bool) (rlcThresh : Nat) (s : LineState4) (inBit : Bool) :
    let r4 := lineUnit4Step lut16 rlcEn rlcTarget rlcThresh s inBit
    let r2 := lineUnitStep lut16 rlcEn rlcTarget rlcThresh
                { prev := s.prev, rlcCnt := s.rlcCnt, rlcHit := s.rlcHit } inBit
    r4.2.stateHi = false ∧
    r4.1 = r2.1 ∧
    r4.2.prev = r2.2.prev ∧
    r4.2.rlcCnt = r2.2.rlcCnt ∧
    r4.2.rlcHit = r2.2.rlcHit := by
  simp [lineUnit4Step, lineUnitStep, hleg]

/-- MLT-3 (`16'h7866`): hold phase on `0`, advance `(stateHi, prev) + 1 mod 4` on `1`. -/
theorem lut16_mlt3_spec (sHi prev inBit rlcEn rlcTarget : Bool) (rlcThresh rlcCnt : Nat) (rlcHit : Bool) :
    let r := lineUnit4Step 0x7866 rlcEn rlcTarget rlcThresh ⟨sHi, prev, rlcCnt, rlcHit⟩ inBit
    let curPhase := (if sHi then 2 else 0) + (if prev then 1 else 0)
    let nxtPhase := (if r.2.stateHi then 2 else 0) + (if r.2.prev then 1 else 0)
    nxtPhase = (if inBit then (curPhase + 1) % 4 else curPhase) := by
  cases sHi <;> cases prev <;> cases inBit <;> simp [lineUnit4Step]

/-- Bipolar AMI (`16'h3CAA`): `out = inBit`, `nextStateHi = xor stateHi prev`. -/
theorem lut16_ami_spec (sHi prev inBit rlcEn rlcTarget : Bool) (rlcThresh rlcCnt : Nat) (rlcHit : Bool) :
    let r := lineUnit4Step 0x3CAA rlcEn rlcTarget rlcThresh ⟨sHi, prev, rlcCnt, rlcHit⟩ inBit
    r.1 = inBit ∧ r.2.stateHi = xor sHi prev := by
  cases sHi <;> cases prev <;> cases inBit <;> simp [lineUnit4Step]

/-- 3-tap majority deglitcher (`16'hAAE8`): `out = maj3(stateHi, prev, inBit)`, `nextStateHi = inBit`. -/
theorem lut16_maj3_deglitch_spec (sHi prev inBit rlcEn rlcTarget : Bool) (rlcThresh rlcCnt : Nat) (rlcHit : Bool) :
    let r := lineUnit4Step 0xAAE8 rlcEn rlcTarget rlcThresh ⟨sHi, prev, rlcCnt, rlcHit⟩ inBit
    r.1 = ((sHi && prev) || (sHi && inBit) || (prev && inBit)) ∧ r.2.stateHi = inBit := by
  cases sHi <;> cases prev <;> cases inBit <;> simp [lineUnit4Step]

/-- Universal 1-bit glitch rejection: from steady state `(v, v)`, feeding `[v, !v, v]`
through `16'hAAE8` emits clean `[v, v, v]` and returns to steady state `(v, v)`. -/
theorem deglitch_rejects_single_glitch (v : Bool) (rlcEn rlcTarget : Bool) (rlcThresh rlcCnt : Nat) (rlcHit : Bool) :
    let s0 : LineState4 := ⟨v, v, rlcCnt, rlcHit⟩
    let r1 := lineUnit4Step 0xAAE8 rlcEn rlcTarget rlcThresh s0 v
    let r2 := lineUnit4Step 0xAAE8 rlcEn rlcTarget rlcThresh r1.2 (!v)
    let r3 := lineUnit4Step 0xAAE8 rlcEn rlcTarget rlcThresh r2.2 v
    r1.1 = v ∧ r2.1 = v ∧ r3.1 = v ∧ r3.2.stateHi = v ∧ r3.2.prev = v := by
  cases v <;> simp [lineUnit4Step]

end Chronos.DatapathProofs
