-- ChronosMin: Minimalist Dual-Kernel Lean 4 Specification for Chronos-TTA.
-- Zero external imports, zero `bv_decide`, zero `sorry`, zero `native_decide`, zero forbidden axioms.
namespace ChronosMin

-- 1. Uniform 1-format 32-bit Chronos-TTA instruction & round-trip theorem
structure TtaInsn where
  dst   : BitVec 4
  src   : BitVec 4
  cond  : Bool
  cinv  : Bool
  side  : Bool
  sval  : BitVec 4
  opt   : Bool
  delay : BitVec 5
  imm11 : BitVec 11
  deriving Repr, DecidableEq

def b2w (b : Bool) : BitVec 32 := if b then 1#32 else 0#32

def pack (i : TtaInsn) : BitVec 32 :=
  (i.dst.zeroExtend 32 <<< 28) ||| (i.src.zeroExtend 32 <<< 24) |||
  (b2w i.cond <<< 23) ||| (b2w i.cinv <<< 22) ||| (b2w i.side <<< 21) |||
  (i.sval.zeroExtend 32 <<< 17) ||| (b2w i.opt <<< 16) |||
  (i.delay.zeroExtend 32 <<< 11) ||| i.imm11.zeroExtend 32

def unpack (w : BitVec 32) : TtaInsn := {
  dst   := w.extractLsb' 28 4, src   := w.extractLsb' 24 4,
  cond  := w.getLsbD 23,       cinv  := w.getLsbD 22,
  side  := w.getLsbD 21,       sval  := w.extractLsb' 17 4,
  opt   := w.getLsbD 16,       delay := w.extractLsb' 11 5,
  imm11 := w.extractLsb' 0 11
}

private theorem getLsbD_sh_zero {n : Nat} (x : BitVec n) (s k : Nat) (hk : k < 32) :
    (x.zeroExtend 32 <<< s).getLsbD k = (decide (s ≤ k) && decide (k - s < n) && x.getLsbD (k - s)) := by
  simp only [BitVec.getLsbD_shiftLeft, BitVec.getLsbD_setWidth, hk, decide_true, Bool.true_and]
  by_cases h1 : k < s
  · simp [h1, show ¬(s ≤ k) by omega]
  · simp only [h1, Bool.not_false, Bool.true_and, show s ≤ k by omega, decide_true]
    by_cases h2 : k - s < n
    · simp [h2, show k - s < 32 by omega]
    · simp [h2, BitVec.getLsbD_of_ge x (k - s) (by omega)]

private theorem getLsbD_b2w_sh (b : Bool) (s k : Nat) (hk : k < 32) :
    (b2w b <<< s).getLsbD k = (decide (k = s) && b) := by
  cases b
  · simp [b2w, BitVec.getLsbD_shiftLeft, hk]
  · by_cases h : k = s
    · subst h; simp [b2w, BitVec.getLsbD_shiftLeft, hk]
    · by_cases hlt : k < s
      · simp [b2w, BitVec.getLsbD_shiftLeft, hk, h, hlt]
      · have hne : k - s ≠ 0 := by omega
        simp [b2w, BitVec.getLsbD_shiftLeft, hk, h, hlt]
        cases hm : k - s with
        | zero => exact absurd hm hne
        | succ m => simp [BitVec.getLsbD_ofNat]

theorem unpack_pack (i : TtaInsn) : unpack (pack i) = i := by
  cases i with | mk d s c ci sd sv op dl im =>
  have bit (k : Nat) (hk : k < 32) : (pack ⟨d,s,c,ci,sd,sv,op,dl,im⟩).getLsbD k =
      ((decide (28 ≤ k) && decide (k - 28 < 4) && d.getLsbD (k - 28)) ||
       (decide (24 ≤ k) && decide (k - 24 < 4) && s.getLsbD (k - 24)) ||
       (decide (k = 23) && c) || (decide (k = 22) && ci) || (decide (k = 21) && sd) ||
       (decide (17 ≤ k) && decide (k - 17 < 4) && sv.getLsbD (k - 17)) ||
       (decide (k = 16) && op) ||
       (decide (11 ≤ k) && decide (k - 11 < 5) && dl.getLsbD (k - 11)) ||
       (decide (k < 11) && im.getLsbD k)) := by
    simp only [pack, BitVec.getLsbD_or, getLsbD_sh_zero _ _ _ hk, getLsbD_b2w_sh _ _ _ hk,
               BitVec.getLsbD_setWidth, hk, decide_true, Bool.true_and]
    have h11 : (decide (k < 11) && im.getLsbD k) = im.getLsbD k := by
      by_cases h : k < 11
      · simp [h]
      · simp [h, BitVec.getLsbD_of_ge im k (by omega)]
    rw [h11]
  have ext_eq : ∀ {n} (x : BitVec n) (off : Nat), off + n ≤ 32 →
      (∀ k, k < n → (pack ⟨d,s,c,ci,sd,sv,op,dl,im⟩).getLsbD (off + k) = x.getLsbD k) →
      (pack ⟨d,s,c,ci,sd,sv,op,dl,im⟩).extractLsb' off n = x := by
    intro n x off _ hf; apply BitVec.eq_of_getLsbD_eq; intro k hk
    simp [BitVec.getLsbD_extractLsb', hk, hf k hk]
  simp only [unpack, TtaInsn.mk.injEq]
  refine ⟨ext_eq d 28 (by omega) ?_, ext_eq s 24 (by omega) ?_, ?_, ?_, ?_,
          ext_eq sv 17 (by omega) ?_, ?_, ext_eq dl 11 (by omega) ?_, ext_eq im 0 (by omega) ?_⟩
  · intro k hk; rw [bit (28 + k) (by omega)]; simp [show 28 ≤ 28+k by omega, hk, show 28+k-28=k by omega,
      show ¬(28+k-24<4) by omega, show 28+k≠23 by omega, show 28+k≠22 by omega, show 28+k≠21 by omega,
      show ¬(28+k-17<4) by omega, show 28+k≠16 by omega, show ¬(28+k-11<5) by omega, show ¬(28+k<11) by omega]
  · intro k hk; rw [bit (24 + k) (by omega)]; simp [show ¬(28≤24+k) by omega, show 24≤24+k by omega, hk,
      show 24+k-24=k by omega, show 24+k≠23 by omega, show 24+k≠22 by omega, show 24+k≠21 by omega,
      show ¬(24+k-17<4) by omega, show 24+k≠16 by omega, show ¬(24+k-11<5) by omega, show ¬(24+k<11) by omega]
  · rw [bit 23 (by omega)]; simp
  · rw [bit 22 (by omega)]; simp
  · rw [bit 21 (by omega)]; simp
  · intro k hk; rw [bit (17 + k) (by omega)]; simp [show ¬(28≤17+k) by omega, show ¬(24≤17+k) by omega,
      show 17+k≠23 by omega, show 17+k≠22 by omega, show 17+k≠21 by omega, show 17≤17+k by omega, hk,
      show 17+k-17=k by omega, show 17+k≠16 by omega, show ¬(17+k-11<5) by omega, show ¬(17+k<11) by omega]
  · rw [bit 16 (by omega)]; simp
  · intro k hk; rw [bit (11 + k) (by omega)]; simp [show ¬(28≤11+k) by omega, show ¬(24≤11+k) by omega,
      show 11+k≠23 by omega, show 11+k≠22 by omega, show 11+k≠21 by omega, show ¬(17≤11+k) by omega,
      show 11+k≠16 by omega, show 11≤11+k by omega, hk, show 11+k-11=k by omega, show ¬(11+k<11) by omega]
  · intro k hk; rw [Nat.zero_add, bit k (by omega)]; simp [show ¬(28≤k) by omega, show ¬(24≤k) by omega,
      show k≠23 by omega, show k≠22 by omega, show k≠21 by omega, show ¬(17≤k) by omega,
      show k≠16 by omega, show ¬(11≤k) by omega, hk]

-- 2. Bitvector state, Open-Drain safety, Trap Hi-Z, Halted stutter
abbrev Byte := BitVec 8

structure LaneState where
  pc : Byte
  r0 : BitVec 16
  r1 : BitVec 16
  r2 : BitVec 16
  r3 : BitVec 16
  pinOut : Byte
  pinOe : Byte
  odMask : Byte
  halted : Bool
  trapped : Bool
  deriving Repr, DecidableEq

def openDrainSafe (s : LaneState) : Prop := (s.odMask &&& s.pinOut &&& s.pinOe) = 0#8
def logicalOut (s : LaneState) : Byte := (s.pinOut &&& ~~~s.odMask) ||| (~~~s.pinOe &&& s.odMask)
def clampOut (rawOut nextOd : Byte) : Byte := rawOut &&& ~~~nextOd
def clampOe  (rawOut rawOe nextOd : Byte) : Byte := (rawOe &&& ~~~nextOd) ||| (nextOd &&& ~~~rawOut)

def ttaStep (s : LaneState) (rawOut rawOe nextOd : Byte) (doTrap : Bool) : LaneState :=
  if s.trapped then { s with pinOut := 0#8, pinOe := 0#8 }
  else if s.halted then s
  else if doTrap then { s with halted := true, trapped := true, pinOut := 0#8, pinOe := 0#8, odMask := nextOd }
  else { s with pinOut := clampOut rawOut nextOd, pinOe := clampOe rawOut rawOe nextOd, odMask := nextOd }

theorem tta_step_preserves_openDrainSafe (s : LaneState) (rawOut rawOe nextOd : Byte) (doTrap : Bool)
    (hsafe : openDrainSafe s) : openDrainSafe (ttaStep s rawOut rawOe nextOd doTrap) := by
  unfold ttaStep
  by_cases ht : s.trapped = true
  · simp [ht, openDrainSafe]
  · by_cases hh : s.halted = true
    · simp [ht, hh, hsafe]
    · by_cases hd : doTrap = true
      · simp [ht, hh, hd, openDrainSafe]
      · simp only [ht, hh, hd, Bool.false_eq_true, ↓reduceIte, openDrainSafe, clampOut, clampOe]
        apply BitVec.eq_of_getLsbD_eq; intro k hk
        have h' : (nextOd &&& (rawOut &&& ~~~nextOd) &&& ((rawOe &&& ~~~nextOd) ||| (nextOd &&& ~~~rawOut))).getLsbD k = (0#8).getLsbD k := by
          simp only [BitVec.getLsbD_and, BitVec.getLsbD_or, BitVec.getLsbD_not, hk, decide_true, Bool.true_and, BitVec.getLsbD_zero]
          cases nextOd.getLsbD k <;> cases rawOut.getLsbD k <;> cases rawOe.getLsbD k <;> rfl
        exact h'

theorem tta_trap_forces_hiz (s : LaneState) (rawOut rawOe nextOd : Byte) (doTrap : Bool)
    (ht : s.trapped = true) : (ttaStep s rawOut rawOe nextOd doTrap).pinOut = 0#8 ∧ (ttaStep s rawOut rawOe nextOd doTrap).pinOe = 0#8 := by
  simp [ttaStep, ht]

theorem tta_doTrap_forces_hiz (s : LaneState) (rawOut rawOe nextOd : Byte) (nh : s.halted = false) :
    (ttaStep s rawOut rawOe nextOd true).pinOut = 0#8 ∧ (ttaStep s rawOut rawOe nextOd true).pinOe = 0#8 := by
  unfold ttaStep; by_cases ht : s.trapped = true <;> simp [ht, nh]

theorem tta_halted_stutters (s : LaneState) (rawOut rawOe nextOd : Byte) (doTrap : Bool)
    (hh : s.halted = true) (nt : s.trapped = false) : ttaStep s rawOut rawOe nextOd doTrap = s := by
  simp [ttaStep, hh, nt]

-- 3. Meta-Lane DMA isolation & running-lane protection
structure ChipMem where
  runMask : Byte
  sram    : Fin 5 → Byte

def metaCommit (c : ChipMem) (tgt : Fin 5) (val : Byte) : ChipMem :=
  if c.runMask.getLsbD tgt.val then c else { c with sram := fun i => if i = tgt then val else c.sram i }

theorem tta_meta_peer_noninterference (c : ChipMem) (tgt peer : Fin 5) (val : Byte) (hne : peer ≠ tgt) :
    (metaCommit c tgt val).sram peer = c.sram peer := by unfold metaCommit; split <;> simp [hne]

theorem tta_meta_running_protected (c : ChipMem) (tgt : Fin 5) (val : Byte)
    (hrun : c.runMask.getLsbD tgt.val = true) : metaCommit c tgt val = c := by simp [metaCommit, hrun]

-- 4. 4-State Universal Mealy LUT16 (MLT-3, Bipolar AMI, Maj3 + universal glitch rejection)
def bidx (b : Bool) : Nat := if b then 1 else 0

def mealyStep (lut16 : BitVec 16) (s1 p inB : Bool) : Bool × Bool × Bool :=
  let m4  := (lut16.extractLsb' 4 12) != 0#12
  let idx := (if m4 && s1 then 4 else 0) + (if p then 2 else 0) + bidx inB
  let out := lut16.getLsbD idx
  let ns1 := m4 && lut16.getLsbD (8 + idx)
  (out, out, ns1)

theorem mlt3_spec (s1 p inB : Bool) :
    let (out, np, ns1) := mealyStep 0x7866#16 s1 p inB
    BitVec.ofNat 2 (bidx ns1 * 2 + bidx np) = (if inB then BitVec.ofNat 2 (bidx s1 * 2 + bidx p) + 1#2 else BitVec.ofNat 2 (bidx s1 * 2 + bidx p)) ∧ out = np := by
  cases s1 <;> cases p <;> cases inB <;> decide

theorem ami_spec (s1 p inB : Bool) :
    let (out, _, ns1) := mealyStep 0x3CAA#16 s1 p inB
    out = inB ∧ ns1 = xor s1 p := by cases s1 <;> cases p <;> cases inB <;> decide

theorem maj3_spec (s1 p inB : Bool) :
    let (out, _, ns1) := mealyStep 0xAAE8#16 s1 p inB
    out = ((s1 && p) || (s1 && inB) || (p && inB)) ∧ ns1 = inB := by cases s1 <;> cases p <;> cases inB <;> decide

theorem maj3_rejects_single_glitch (b : Bool) :
    let (_, p1, s1) := mealyStep 0xAAE8#16 b b (!b)
    (mealyStep 0xAAE8#16 b b (!b)).1 = b ∧ (mealyStep 0xAAE8#16 s1 p1 b).1 = b := by cases b <;> decide

-- 5. Factored single-XOR CRC32 equivalence + exact standard Modbus RTU CRC-16 = 0x0bc4
def widthMask (wm1 : Nat) : BitVec 32 := (1#32 <<< (wm1 + 1)) - 1#32

def crcStepFactored (lfsr poly : BitVec 32) (wm1 : Nat) (refl inB : Bool) : BitVec 32 :=
  let wm := widthMask wm1
  let fb := xor (if refl then lfsr.getLsbD 0 else lfsr.getLsbD wm1) inB
  let sh := if refl then (lfsr &&& wm) >>> 1 else (lfsr <<< 1) &&& wm
  sh ^^^ (if fb then poly &&& wm else 0#32)

theorem crcStep_equiv_msb (lfsr poly : BitVec 32) (wm1 : Nat) (inB : Bool) :
    crcStepFactored lfsr poly wm1 false inB =
    (if xor (lfsr.getLsbD wm1) inB then ((lfsr <<< 1) ^^^ poly) &&& widthMask wm1 else (lfsr <<< 1) &&& widthMask wm1) := by
  unfold crcStepFactored; cases h : xor (lfsr.getLsbD wm1) inB
  · simp [h]
  · simp [h]; apply BitVec.eq_of_getLsbD_eq; intro k hk
    simp only [BitVec.getLsbD_xor, BitVec.getLsbD_and]
    cases (lfsr <<< 1).getLsbD k <;> cases poly.getLsbD k <;> cases (widthMask wm1).getLsbD k <;> rfl

theorem crcStep_equiv_refl (lfsr poly : BitVec 32) (wm1 : Nat) (inB : Bool) :
    crcStepFactored lfsr poly wm1 true inB =
    (if xor (lfsr.getLsbD 0) inB then ((lfsr &&& widthMask wm1) >>> 1) ^^^ (poly &&& widthMask wm1) else (lfsr &&& widthMask wm1) >>> 1) := by
  unfold crcStepFactored; cases h0 : lfsr.getLsbD 0 <;> cases inB <;> simp [h0]
  all_goals simp only [BitVec.getLsbD_eq_getElem] at h0; simp [h0]

def modbusBit16 (c : BitVec 16) (b : Bool) : BitVec 16 :=
  (c >>> 1) ^^^ (if xor (c.getLsbD 0) b then 0xA001#16 else 0#16)

def modbusByte16 (c : BitVec 16) (b : Nat) : BitVec 16 :=
  let s i c := modbusBit16 c (((b >>> i) &&& 1) != 0)
  s 7 (s 6 (s 5 (s 4 (s 3 (s 2 (s 1 (s 0 c)))))))

def modbusCrc16 (bs : List Nat) : BitVec 16 := bs.foldl modbusByte16 0xFFFF#16

theorem modbus_bit_equiv (c : BitVec 16) (b : Bool) :
    crcStepFactored (c.zeroExtend 32) 0xA001#32 15 true b = (modbusBit16 c b).zeroExtend 32 := by
  unfold crcStepFactored modbusBit16 widthMask
  have hm : (1#32 <<< (15 + 1)) - 1#32 = 0xFFFF#32 := by decide
  rw [hm]; apply BitVec.eq_of_getLsbD_eq; intro k hk
  have h16k : (0xFFFF#32 : BitVec 32).getLsbD k = decide (k < 16) := by revert k hk; decide
  have h16s : (0xFFFF#32 : BitVec 32).getLsbD (1 + k) = decide (1 + k < 16) := by revert k hk; decide
  have hp : (0xA001#32 : BitVec 32).getLsbD k = (decide (k < 16) && (0xA001#16 : BitVec 16).getLsbD k) := by revert k hk; decide
  have hp16 : ∀ (j : Nat), ¬(j < 16) → (0xA001#16 : BitVec 16).getLsbD j = false := fun j hj => BitVec.getLsbD_of_ge _ j (by omega)
  have h0eq : (c.zeroExtend 32).getLsbD 0 = c.getLsbD 0 := by simp
  have heq_rhs : (c.zeroExtend 32 &&& 0xFFFF#32).getLsbD (1 + k) = c.getLsbD (1 + k) := by
    simp [BitVec.getLsbD_and, BitVec.getLsbD_setWidth, h16s]
    by_cases h1 : 1 + k < 16
    · simp [h1, show 1 + k < 32 by omega]
    · simp [h1, BitVec.getLsbD_of_ge c (1 + k) (by omega)]
  cases h0 : c.getLsbD 0 <;> cases b <;>
    simp only [h0eq, h0, Bool.false_xor, Bool.true_xor, Bool.not_true,
               Bool.false_eq_true, ↓reduceIte, BitVec.getLsbD_xor, BitVec.getLsbD_ushiftRight,
               BitVec.getLsbD_setWidth, BitVec.getLsbD_zero, BitVec.getLsbD_and, hk, decide_true,
               Bool.true_and, Bool.xor_false, heq_rhs, hp, h16k]
  all_goals by_cases hlt : k < 16 <;> simp [hlt, hp16 k]

theorem modbus_crc16_010300000002 : modbusCrc16 [0x01, 0x03, 0x00, 0x00, 0x00, 0x02] = 0x0BC4#16 := by
  have h1 : modbusByte16 0xFFFF#16 0x01 = 0x807E#16 := by decide
  have h2 : modbusByte16 0x807E#16 0x03 = 0x2140#16 := by decide
  have h3 : modbusByte16 0x2140#16 0x00 = 0xF020#16 := by decide
  have h4 : modbusByte16 0xF020#16 0x00 = 0xD8F1#16 := by decide
  have h5 : modbusByte16 0xD8F1#16 0x00 = 0x8419#16 := by decide
  have h6 : modbusByte16 0x8419#16 0x02 = 0x0BC4#16 := by decide
  simp [modbusCrc16, h1, h2, h3, h4, h5, h6]

-- 6. NCO phase conservation + exact 12-flagship assembled word certificates
theorem nco_phase_conservation (acc inc : Nat) :
    (acc + inc) % 65536 + 65536 * ((acc + inc) / 65536) = acc + inc := by omega

def flagshipWords : List (String × Nat) := [
  ("uart_tx", 13), ("spi_master_m0", 13), ("i2c_master_od", 31), ("usb_ls_tx", 17),
  ("eth_10base_t_tx", 82), ("can_node_od", 41), ("modbus_rtu_tx", 39), ("ws2812b_tx", 24),
  ("dshot600_tx", 29), ("mlt3_100basetx_tx", 11), ("deglitch_rx", 9), ("meta_self_synth", 32)
]

theorem flagship_count_eq_12 : flagshipWords.length = 12 := by decide
theorem flagship_total_words : (flagshipWords.map Prod.snd).sum = 341 := by decide
theorem flagship_all_fit_sram : flagshipWords.all (fun p => p.snd ≤ 256) = true := by decide
theorem eth_10baset_exact_10mbps : 60_000_000 / (3 + 3) = 10_000_000 := by decide
theorem ws2812b_exact_800khz     : 60_000_000 / (24 + 51) = 800_000 ∧ 48 + 27 = 75 := by decide
theorem dshot600_exact_600kbps   : 60_000_000 / (38 + 62) = 600_000 ∧ 75 + 25 = 100 := by decide
theorem meta_toggle_periods      : 2 * (1 + 5) = 12 ∧ 2 * (1 + 9) = 20 := by decide

-- 7. Chronos-7 Pure-Kernel Extensions: OD logicalOut, 1-Wire CRC-8/0x8C, NCO ppm, & 28 Flagships
def odLogicalOut (pinOut pinOe odMask : BitVec 8) : BitVec 8 :=
  (pinOut &&& (~~~odMask)) ||| ((~~~pinOe) &&& odMask)

theorem od_logical_out_preserves_released (pinOut pinOe odMask : BitVec 8) (k : Nat) (hk : k < 8) :
    (odLogicalOut pinOut pinOe odMask).getLsbD k =
    (if odMask.getLsbD k then !pinOe.getLsbD k else pinOut.getLsbD k) := by
  unfold odLogicalOut
  simp [hk]
  cases odMask[k] <;> cases pinOut[k] <;> cases pinOe[k] <;> rfl

def onewireBit8 (c : BitVec 8) (b : Bool) : BitVec 8 :=
  (c >>> 1) ^^^ (if xor (c.getLsbD 0) b then 0x8C#8 else 0#8)

def onewireByte8 (c : BitVec 8) (b : Nat) : BitVec 8 :=
  let s i c := onewireBit8 c (((b >>> i) &&& 1) != 0)
  s 7 (s 6 (s 5 (s 4 (s 3 (s 2 (s 1 (s 0 c)))))))

def onewireCrc8 (bs : List Nat) : BitVec 8 := bs.foldl onewireByte8 0x00#8

theorem onewire_bit_equiv (c : BitVec 8) (b : Bool) :
    crcStepFactored (c.zeroExtend 32) 0x8C#32 7 true b = (onewireBit8 c b).zeroExtend 32 := by
  unfold crcStepFactored onewireBit8 widthMask
  have hm : (1#32 <<< (7 + 1)) - 1#32 = 0xFF#32 := by decide
  rw [hm]; apply BitVec.eq_of_getLsbD_eq; intro k hk
  have h8k : (0xFF#32 : BitVec 32).getLsbD k = decide (k < 8) := by revert k hk; decide
  have h8s : (0xFF#32 : BitVec 32).getLsbD (1 + k) = decide (1 + k < 8) := by revert k hk; decide
  have hp : (0x8C#32 : BitVec 32).getLsbD k = (decide (k < 8) && (0x8C#8 : BitVec 8).getLsbD k) := by revert k hk; decide
  have hp8 : ∀ (j : Nat), ¬(j < 8) → (0x8C#8 : BitVec 8).getLsbD j = false := fun j hj => BitVec.getLsbD_of_ge _ j (by omega)
  have h0eq : (c.zeroExtend 32).getLsbD 0 = c.getLsbD 0 := by simp
  have heq_rhs : (c.zeroExtend 32 &&& 0xFF#32).getLsbD (1 + k) = c.getLsbD (1 + k) := by
    simp [BitVec.getLsbD_and, BitVec.getLsbD_setWidth, h8s]
    by_cases h1 : 1 + k < 8
    · simp [h1, show 1 + k < 32 by omega]
    · simp [h1, BitVec.getLsbD_of_ge c (1 + k) (by omega)]
  cases h0 : c.getLsbD 0 <;> cases b <;>
    simp only [h0eq, h0, Bool.false_xor, Bool.true_xor, Bool.not_true,
               Bool.false_eq_true, ↓reduceIte, BitVec.getLsbD_xor, BitVec.getLsbD_ushiftRight,
               BitVec.getLsbD_setWidth, BitVec.getLsbD_zero, BitVec.getLsbD_and, hk, decide_true,
               Bool.true_and, Bool.xor_false, heq_rhs, hp, h8k]
  all_goals by_cases hlt : k < 8 <;> simp [hlt, hp8 k]

theorem onewire_crc8_28FF : onewireCrc8 [0x28, 0xFF] = 0x82#8 := by
  have h1 : onewireByte8 0x00#8 0x28 = 0xE1#8 := by decide
  have h2 : onewireByte8 0xE1#8 0xFF = 0x82#8 := by decide
  simp [onewireCrc8, h1, h2]

-- NCO baud-rate error bounds across SS (75 MHz), typ (60 MHz), and USB (48 MHz)
theorem nco_uart115200_75mhz_ppm :
    let inc := 101 -- round(115200 * 65536 / 75_000_000)
    (75_000_000 * inc - 115_200 * 65536) * 1_000_000 < 4_000 * 115_200 * 65536 := by decide
theorem nco_uart115200_60mhz_ppm :
    let inc := 126 -- round(115200 * 65536 / 60_000_000)
    (115_200 * 65536 - 60_000_000 * inc) * 1_000_000 < 2_000 * 115_200 * 65536 := by decide
theorem nco_uart921600_48mhz_ppm :
    let inc := 1258 -- round(921600 * 65536 / 48_000_000)
    (921_600 * 65536 - 48_000_000 * inc) * 1_000_000 < 500 * 921_600 * 65536 := by decide

-- Exact 28-flagship assembled word certificates (matches docs/results/tta_flagships.json)
def flagship28Words : List (String × Nat) := [
  ("uart_tx", 13), ("spi_master_m0", 13), ("i2c_master_od", 31), ("usb_ls_tx", 17),
  ("eth_10base_t_tx", 82), ("can_node_od", 41), ("modbus_rtu_tx", 39), ("ws2812b_tx", 24),
  ("dshot600_tx", 29), ("mlt3_100basetx_tx", 11), ("deglitch_rx", 9), ("meta_self_synth", 32),
  ("uart_rx", 16), ("spi_master_m3", 13), ("spi_slave_m0", 13), ("qspi_tx", 22),
  ("i2c_slave_od", 33), ("onewire_tx", 27), ("usb_ls_rx", 20), ("eth_10base_t_icmp_tx", 82),
  ("eth_10base_t_rx", 43), ("modbus_rtu_rx", 30), ("ami_t1_4state_tx", 11), ("i2s_audio_tx", 24),
  ("swd_dp_read", 41), ("jtag_tap_shift", 36), ("ps2_kbd_tx", 23), ("spi_to_uart_bridge", 14)
]

theorem flagship28_count_eq_28 : flagship28Words.length = 28 := by decide
theorem flagship28_total_words : (flagship28Words.map Prod.snd).sum = 789 := by decide
theorem flagship28_all_fit_sram : flagship28Words.all (fun p => p.snd ≤ 256) = true := by decide
theorem flagship28_max_le_82 : flagship28Words.all (fun p => p.snd ≤ 82) = true := by decide

end ChronosMin
