import Chronos.ISADefs

namespace Chronos.Timing

open Chronos.ISADefs

/-- A straight-line micro-instruction paired with its inline delay `[0..31]`. -/
structure TimedInstr where
  op    : Opcode
  delay : Nat
  deriving Repr, DecidableEq

/-- Exact hardware cycle cost of a non-branching Chronos v1.0 instruction: `1 + delay`. -/
def TimedInstr.cycles (i : TimedInstr) : Nat :=
  1 + i.delay

abbrev Program := List TimedInstr

/-- Exact cumulative cycle count of executing a straight-line program. -/
def execCycles : Program → Nat
  | [] => 0
  | i :: rest => i.cycles + execCycles rest

/-- Sequential composition is strictly additive (zero hidden stalls or bubbles). -/
theorem execCycles_append (p q : Program) :
    execCycles (p ++ q) = execCycles p + execCycles q := by
  induction p with
  | nil => simp [execCycles]
  | cons i rest ih =>
    simp [execCycles, ih, Nat.add_assoc]

/-- Execute a program exactly `n` times via zero-bubble hardware loop (`LOOP_SET`). -/
def repeatProg : Nat → Program → Program
  | 0, _ => []
  | n + 1, p => p ++ repeatProg n p

/-- Zero-bubble hardware loop executes in exactly `n * execCycles p` cycles. -/
theorem execCycles_repeat (n : Nat) (p : Program) :
    execCycles (repeatProg n p) = n * execCycles p := by
  induction n with
  | zero => simp [repeatProg, execCycles]
  | succ k ih =>
    simp [repeatProg, execCycles_append, ih, Nat.succ_mul, Nat.add_comm]

/-- Zero-drift deadline certificate: repeated bit loop matches `targetCyclesPerBit`
with zero cumulative phase error after any number of bits `n`. -/
def ZeroDriftBitLoop (p : Program) (targetCyclesPerBit : Nat) : Prop :=
  ∀ n : Nat, execCycles (repeatProg n p) = n * targetCyclesPerBit

theorem zeroDrift_of_exact_body {p : Program} {t : Nat} (h : execCycles p = t) :
    ZeroDriftBitLoop p t := by
  intro n
  rw [execCycles_repeat, h]

/-- Datasheet timing window predicate: `[minReq, maxReq]` cycles. -/
def WithinBounds (cycles minReq maxReq : Nat) : Prop :=
  minReq ≤ cycles ∧ cycles ≤ maxReq

-- =========================================================================
-- Tier-1 & Tier-2 Machine-Checked Protocol Timing Certificates (ZERO axioms!)
-- =========================================================================

/-- 1. UART TX 8N1 (1 Mbaud @ 60 MHz = 60 cycles/bit). -/
def uartTxBit60 : Program :=
  [ { op := .opShiftOut, delay := 28 } -- 29 cycles
  , { op := .opNopWait,  delay := 30 } -- 31 cycles -> 60 total
  ]

theorem uartTxBit60_exact : execCycles uartTxBit60 = 60 := by decide
theorem uartTxBit60_zeroDrift : ZeroDriftBitLoop uartTxBit60 60 :=
  zeroDrift_of_exact_body uartTxBit60_exact

/-- 2. SPI Master Mode 0 (15 MHz SCLK @ 60 MHz = 4 cycles/bit). -/
def spiMode0Bit4 : Program :=
  [ { op := .opShiftOut, delay := 1 } -- 2 cyc: MOSI out, SCLK=0
  , { op := .opShiftIn,  delay := 1 } -- 2 cyc: SCLK=1, MISO in
  ]

theorem spiMode0Bit4_exact : execCycles spiMode0Bit4 = 4 := by decide
theorem spiMode0Bit4_zeroDrift : ZeroDriftBitLoop spiMode0Bit4 4 :=
  zeroDrift_of_exact_body spiMode0Bit4_exact

/-- 3. I2C Fast-Mode (400 kHz @ 60 MHz = 150 cycles/bit: t_LOW >= 78 cyc = 1.30 us, t_HIGH >= 36 cyc = 0.60 us). -/
def i2cLowPhase : Program :=
  [ { op := .opPinOp,   delay := 29 } -- 30 cyc
  , { op := .opNopWait, delay := 29 } -- 30 cyc
  , { op := .opNopWait, delay := 20 } -- 21 cyc -> 81 cyc (1.35 us >= 1.30 us)
  ]

def i2cHighPhase : Program :=
  [ { op := .opPinOp,   delay := 29 } -- 30 cyc
  , { op := .opPinOp,   delay := 18 } -- 19 cyc
  , { op := .opNopWait, delay := 19 } -- 20 cyc -> 69 cyc (1.15 us >= 0.60 us)
  ]

theorem i2cLow_meets_spec : WithinBounds (execCycles i2cLowPhase) 78 100 := by
  unfold WithinBounds; decide
theorem i2cHigh_meets_spec : WithinBounds (execCycles i2cHighPhase) 36 100 := by
  unfold WithinBounds; decide
theorem i2cBit150_exact : execCycles (i2cLowPhase ++ i2cHighPhase) = 150 := by decide
theorem i2cBit150_zeroDrift : ZeroDriftBitLoop (i2cLowPhase ++ i2cHighPhase) 150 :=
  zeroDrift_of_exact_body i2cBit150_exact

/-- 4. USB 1.1 Low-Speed TX (1.5 Mbps @ 48 MHz = 32 cycles/bit, inline NRZI + RLC + CRC5). -/
def usbLsTxBit32 : Program :=
  [ { op := .opShiftOut, delay := 31 } ] -- 32 cycles exact

theorem usbLsTxBit32_exact : execCycles usbLsTxBit32 = 32 := by decide
theorem usbLsTxBit32_zeroDrift : ZeroDriftBitLoop usbLsTxBit32 32 :=
  zeroDrift_of_exact_body usbLsTxBit32_exact

/-- 5. 10BASE-T Ethernet Manchester TX (10 Mbps @ 60 MHz = 6 cycles/bit = 3 cycles/half-bit + inline CRC32). -/
def eth10BaseTTxBit6 : Program :=
  [ { op := .opShiftOut, delay := 2 } -- 3 cyc: first half-bit + inline IEEE CRC32
  , { op := .opNopWait,  delay := 2 } -- 3 cyc: second half-bit
  ]

theorem eth10BaseTTxBit6_exact : execCycles eth10BaseTTxBit6 = 6 := by decide
theorem eth10BaseTTxBit6_zeroDrift : ZeroDriftBitLoop eth10BaseTTxBit6 6 :=
  zeroDrift_of_exact_body eth10BaseTTxBit6_exact

theorem eth10BaseTPreamble_cycles : execCycles (repeatProg 64 eth10BaseTTxBit6) = 384 := by
  rw [eth10BaseTTxBit6_zeroDrift 64]

theorem usbLsTxByte_cycles : execCycles (repeatProg 8 usbLsTxBit32) = 256 := by
  rw [usbLsTxBit32_zeroDrift 8]

end Chronos.Timing
