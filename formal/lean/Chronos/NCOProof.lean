-- Chronos-6 Fractional NCO Phase-Conservation & Accuracy Proofs
--
-- Exact 16-bit fractional accumulator matching `src/chronos_lane.sv`
-- (`nco_sum = {1'b0, nco_acc_q} + {1'b0, nco_inc_q}`, tick = carry bit `>= 65536`).
-- Zero `sorry`, zero `native_decide`, zero custom axioms.

namespace Chronos.NCOProof

def ncoMod : Nat := 65536

/-- One cycle of the 16-bit fractional NCO accumulator. -/
def ncoStep (inc acc : Nat) : Bool × Nat :=
  let sum := acc + inc
  (sum >= ncoMod, sum % ncoMod)

/-- Run the NCO for `steps` cycles starting from `acc`, returning `(totalTicks, accFinal)`. -/
def ncoRun (inc : Nat) : Nat → Nat → Nat × Nat
  | 0, acc => (0, acc)
  | n + 1, acc =>
    let (tick, acc') := ncoStep inc acc
    let (tRest, accF) := ncoRun inc n acc'
    ((if tick then 1 else 0) + tRest, accF)

/-- Accumulator remains strictly `< 65536` for any `steps` and `inc`. -/
theorem nco_acc_lt (inc steps acc0 : Nat) (h0 : acc0 < ncoMod) :
    (ncoRun inc steps acc0).2 < ncoMod := by
  induction steps generalizing acc0 with
  | zero => exact h0
  | succ n ih =>
    simp only [ncoRun, ncoStep]
    exact ih ((acc0 + inc) % ncoMod) (Nat.mod_lt _ (by decide))

private theorem ncoStep_conserve (inc acc : Nat) (hacc : acc < ncoMod) (hinc : inc < ncoMod) :
    acc + inc = (if (acc + inc >= ncoMod) then 1 else 0) * ncoMod + (acc + inc) % ncoMod := by
  unfold ncoMod at *
  by_cases h : acc + inc ≥ 65536
  · have hmod : (acc + inc) % 65536 = acc + inc - 65536 := by
      rw [Nat.mod_eq_sub_mod h, Nat.mod_eq_of_lt (by omega)]
    rw [ite_eq_left h, hmod]
    omega
  · have hmod : (acc + inc) % 65536 = acc + inc := Nat.mod_eq_of_lt (by omega)
    rw [ite_eq_right h, hmod]
    omega

/-- Exact phase conservation invariant over arbitrary trace length `steps`. -/
theorem nco_conservation (inc steps acc0 : Nat) (hacc : acc0 < ncoMod) (hinc : inc < ncoMod) :
    acc0 + steps * inc = (ncoRun inc steps acc0).1 * ncoMod + (ncoRun inc steps acc0).2 := by
  induction steps generalizing acc0 with
  | zero => simp [ncoRun]
  | succ n ih =>
    have hstep := ncoStep_conserve inc acc0 hacc hinc
    have hacc' : (acc0 + inc) % ncoMod < ncoMod := Nat.mod_lt _ (by decide)
    have hih := ih ((acc0 + inc) % ncoMod) hacc'
    have hmul : (n + 1) * inc = inc + n * inc := by
      rw [Nat.succ_mul, Nat.add_comm]
    unfold ncoRun ncoStep
    by_cases h : acc0 + inc ≥ ncoMod <;> simp [h, Nat.add_mul] at hstep ⊢ <;> omega

/-- Bounded phase error forever: starting from 0, generated tick count never drifts by >= 1 tick. -/
theorem nco_bounded_phase_error (inc steps : Nat) (hinc : inc < ncoMod) :
    let r := ncoRun inc steps 0
    r.1 * ncoMod ≤ steps * inc ∧ steps * inc < (r.1 + 1) * ncoMod := by
  have hc := nco_conservation inc steps 0 (by decide) hinc
  have hlt := nco_acc_lt inc steps 0 (by decide)
  rw [Nat.zero_add] at hc
  constructor
  · omega
  · have : ((ncoRun inc steps 0).1 + 1) * ncoMod = (ncoRun inc steps 0).1 * ncoMod + ncoMod := by
      rw [Nat.add_mul, Nat.one_mul]
    omega

-- =========================================================================
-- Concrete Fractional-NCO Baud Accuracy Certificates (ppm error bound)
-- For target rate `f_target` at clock `f_clk`:
--   `inc = round(f_target * 65536 / f_clk)`
--   Actual rate = `f_clk * inc / 65536`.
--   `|actual - target| * 1_000_000 < bound_ppm * target`
--   <=> `|f_clk * inc - f_target * 65536| * 1_000_000 < bound_ppm * f_target * 65536`
-- =========================================================================

def ncoWithinPpm (fClk fTarget inc boundPpm : Nat) : Bool :=
  let lhs := fClk * inc
  let rhs := fTarget * ncoMod
  let diff := if lhs >= rhs then lhs - rhs else rhs - lhs
  diff * 1000000 < boundPpm * rhs

-- 58.823529 MHz (exact 17.0 ns signoff corner, 10^9 / 17 Hz)
theorem nco_58m82_uart_115200 : ncoWithinPpm 58823529 115200 128 3000 = true := by decide
theorem nco_58m82_uart_921600 : ncoWithinPpm 58823529 921600 1027 500 = true := by decide
theorem nco_58m82_midi_31250  : ncoWithinPpm 58823529 31250  35  5500 = true := by decide
theorem nco_58m82_dmx_250000  : ncoWithinPpm 58823529 250000 279 2000 = true := by decide
theorem nco_58m82_can_1000000 : ncoWithinPpm 58823529 1000000 1114 200 = true := by decide

-- 60 MHz nominal (typical/fast silicon)
theorem nco_60m_uart_115200 : ncoWithinPpm 60000000 115200 126 1500 = true := by decide
theorem nco_60m_uart_921600 : ncoWithinPpm 60000000 921600 1007 500 = true := by decide
theorem nco_60m_midi_31250  : ncoWithinPpm 60000000 31250  34  4500 = true := by decide
theorem nco_60m_dmx_250000  : ncoWithinPpm 60000000 250000 273 500 = true := by decide
theorem nco_60m_can_1000000 : ncoWithinPpm 60000000 1000000 1092 300 = true := by decide

-- 48 MHz USB clock
theorem nco_48m_uart_115200 : ncoWithinPpm 48000000 115200 157 2000 = true := by decide
theorem nco_48m_uart_921600 : ncoWithinPpm 48000000 921600 1258 300 = true := by decide
theorem nco_48m_midi_31250  : ncoWithinPpm 48000000 31250  43  8000 = true := by decide
theorem nco_48m_dmx_250000  : ncoWithinPpm 48000000 250000 341 1000 = true := by decide
theorem nco_48m_can_1000000 : ncoWithinPpm 48000000 1000000 1365 300 = true := by decide

end Chronos.NCOProof
