-- ChronosExec.Model: cycle-accurate, executable Lean 4 semantics of one Chronos-7 TTA lane
-- (`src/chronos_tta_lane.sv`, PIPE_IR=1 zero-bubble IF|EX prefetch), written over `Nat` so the
-- pure Lean kernel can evaluate it with GMP-accelerated arithmetic.
--
-- No imports beyond Lean core. No `sorry`, no `native_decide`, no `bv_decide`, no extra axioms.
-- Every flagship certificate in `ChronosExec.Certs` checks this model against a cycle-by-cycle
-- trace recorded from the Verilated RTL (`tta_verify`), then decodes protocol frames from the
-- model's own output.
namespace ChronosExec

/-- Bit `k` of `x`. -/
@[inline] def bit (x k : Nat) : Bool := ((x >>> k) &&& 1) == 1
@[inline] def b2n (b : Bool) : Nat := if b then 1 else 0
/-- Bitwise NOT on 8 bits. -/
@[inline] def not8 (x : Nat) : Nat := (x % 256) ^^^ 255
/-- Replace bit `k` (0..7) of byte `x` with `b`. -/
@[inline] def setBit8 (x k : Nat) (b : Bool) : Nat := (x &&& not8 (1 <<< k)) ||| (b2n b <<< k)
@[inline] def bxor (a b : Bool) : Bool := a != b

/-- Factored single-XOR CRC step (MSB-first or reflected, 1..32-bit), mirrors `crc32_step`. -/
def crcStep (lfsr poly wm1 : Nat) (refl inB : Bool) : Nat :=
  let wmask := if wm1 == 31 then 4294967295 else (1 <<< (wm1 + 1)) - 1
  let polyM := poly &&& wmask
  let lfsrM := lfsr &&& wmask
  let fb := bxor (if refl then bit lfsr 0 else bit lfsr wm1) inB
  let shifted := if refl then lfsrM >>> 1 else (lfsr <<< 1) &&& wmask
  if fb then shifted ^^^ polyM else shifted

/-- 4-state Mealy LUT16 line unit + run-length counter, mirrors `line_unit_step`. -/
def lineStep (lut16 : Nat) (s1 p inB rlcEn rlcTgt : Bool) (rlcThr rlcCnt : Nat) (rlcHit : Bool) :
    Bool × Bool × Bool × Nat × Bool :=
  let mealy4 := (lut16 >>> 4) != 0
  let idx := 4 * b2n (mealy4 && s1) + 2 * b2n p + b2n inB
  let out := bit lut16 idx
  let ns1 := mealy4 && bit lut16 (8 + idx)
  let (c, h) :=
    if !rlcEn then (rlcCnt, rlcHit)
    else if inB == rlcTgt then
      let inc := if rlcCnt == 7 then 7 else rlcCnt + 1
      (inc, rlcHit || Nat.ble rlcThr inc)
    else (0, rlcHit)
  (out, out, ns1, c, h)

structure St where
  pc : Nat := 0
  fetchPc : Nat := 0
  sramPc : Nat := 0
  sramDout : Nat := 0
  sramPend : Bool := false
  ir : Nat := 0
  irV : Bool := false
  dly : Nat := 0
  r0 : Nat := 0
  r1 : Nat := 0
  r2 : Nat := 0
  r3 : Nat := 0
  flagZ : Bool := false
  od : Nat := 0
  prevPin : Nat := 0
  lastEdge : Nat := 0
  delta : Nat := 0
  ncoAcc : Nat := 0
  ncoInc : Nat := 0
  lfsr : Nat := 4294967295
  poly : Nat := 0x04C11DB7
  crcWm1 : Nat := 31
  crcRefl : Bool := false
  lut16 : Nat := 10
  lineP : Bool := false
  lineS1 : Bool := false
  rlcEn : Bool := false
  rlcTgt : Bool := false
  rlcThr : Nat := 0
  rlcCnt : Nat := 0
  rlcHit : Bool := false
  floopEn : Bool := false
  floopS : Nat := 0
  floopE : Nat := 0
  floopC : Nat := 0
  pinOut : Nat := 0
  pinOe : Nat := 0
  evtSet : Nat := 0
  evtClr : Nat := 0
  xbAck : Bool := false
  xbOutV : Bool := false
  xbOutDst : Nat := 0
  xbOutData : Nat := 0
  halted : Bool := false
  trapped : Bool := false
  trapCode : Nat := 0
  tx : List Nat := []
  rx : List Nat := []

/-- Host hard reset (`rst_n` low). SRAM contents / `sramDout` are kept. -/
def hardReset (s : St) : St := { ({} : St) with sramDout := s.sramDout }

/-- Lane-local reset (`lane_rst`). -/
def laneReset (s : St) : St :=
  { s with pc := 0, fetchPc := 0, sramPc := 0, dly := 0, ir := 0, irV := false, sramPend := false,
           od := 0, lut16 := 10, prevPin := 0, lineP := false, lineS1 := false, rlcCnt := 0,
           rlcHit := false, floopEn := false, floopC := 0, pinOut := 0, pinOe := 0, evtSet := 0,
           evtClr := 0, xbAck := false, xbOutV := false, halted := false, trapped := false,
           trapCode := 0, tx := [], rx := [] }

def fifoDepth : Nat := 16

/-- Registered datapath update for one executed move (`do_move`), excluding pins/pipeline. -/
def applyMove (s : St) (dst src imm : Nat) (opt : Bool) (srcVal cfgVal ncoVal : Nat)
    (gcyc ncoSum : Nat) (shfInBit : Bool) (lnp lns1 : Bool) (lcnt : Nat) (lhit : Bool)
    (crcNext : Nat) (txEmpty rxFull : Bool) : St :=
  let waitMode := (imm >>> 8) &&& 3
  -- FIFO side effects
  let s := if src == 11 && !bit imm 0 && !txEmpty then { s with tx := s.tx.tail } else s
  let s := if src == 11 && bit imm 0 then { s with xbAck := true } else s
  let s := if dst == 7 && !bit imm 3 && !rxFull then { s with rx := s.rx ++ [srcVal % 256] } else s
  let lineUpd (s : St) : St :=
    if bit imm 1 then { s with lineP := lnp, lineS1 := lns1, rlcCnt := lcnt, rlcHit := lhit } else s
  let crcUpd (s : St) : St := if bit imm 2 then { s with lfsr := crcNext } else s
  if dst == 1 then { s with r0 := srcVal, flagZ := srcVal == 0 }
  else if dst == 2 then { s with r1 := srcVal, flagZ := srcVal == 0 }
  else if dst == 3 then { s with r2 := srcVal, flagZ := srcVal == 0 }
  else if dst == 4 then { s with r3 := srcVal, flagZ := srcVal == 0 }
  else if dst == 7 then
    (if bit imm 3 then { s with xbOutV := true, xbOutDst := imm &&& 7, xbOutData := srcVal } else s)
  else if dst == 8 then
    (if opt then { s with r3 := (s.r3 + 65535) % 65536, flagZ := s.r3 == 1 } else s)
  else if dst == 9 then
    (if waitMode == 0 then { s with delta := (gcyc + 65536 - s.lastEdge) % 65536, lastEdge := gcyc }
     else if waitMode == 3 && !opt then { s with ncoAcc := ncoSum % 65536 } else s)
  else if dst == 10 then
    crcUpd (lineUpd { s with r0 := if bit imm 0 then (s.r0 <<< 1) % 65536 else s.r0 >>> 1 })
  else if dst == 11 then
    crcUpd (lineUpd { s with r0 := if bit imm 0 then ((s.r0 <<< 1) % 65536) ||| b2n shfInBit
                                   else (b2n shfInBit <<< 15) ||| (s.r0 >>> 1) })
  else if dst == 12 then
    (match imm &&& 3 with
     | 0 => { s with poly := (s.poly &&& 0xFFFF0000) ||| cfgVal }
     | 1 => { s with poly := (s.poly &&& 0xFFFF) ||| (cfgVal <<< 16) }
     | 2 => if opt then { s with lfsr := (s.lfsr &&& 0xFFFF) ||| (cfgVal <<< 16) }
            else { s with lfsr := cfgVal }
     | _ => if opt then { s with lfsr := crcNext }
            else { s with crcWm1 := (imm >>> 2) &&& 31, crcRefl := bit imm 7 })
  else if dst == 13 then
    (match imm &&& 3 with
     | 0 => { s with lut16 := cfgVal, lineS1 := false, lineP := opt }
     | 1 => { s with od := cfgVal % 256 }
     | 2 => { s with rlcThr := cfgVal &&& 7, rlcTgt := bit cfgVal 3, rlcEn := bit cfgVal 4,
                     rlcCnt := 0, rlcHit := false, lineS1 := false }
     | _ => { s with evtSet := cfgVal % 256, evtClr := (cfgVal >>> 8) % 256 })
  else if dst == 14 then
    (if bit imm 0 then { s with ncoInc := ncoVal, ncoAcc := if opt then 0 else s.ncoAcc } else s)
  else if dst == 15 then
    (if bit imm 8 then { s with halted := true, trapped := true, trapCode := imm % 256,
                                pinOut := 0, pinOe := 0 }
     else { s with halted := true })
  else s

/-- One rising clock edge of a running lane (PIPE_IR=1), mirrors `TtaLane::step`. -/
def stepRun (sram : List Nat) (s : St) (gcyc pinIn evtIn : Nat) (xbV : Bool) (xbD : Nat) : St :=
  let w := s.ir
  let dst := (w >>> 28) &&& 15
  let src := (w >>> 24) &&& 15
  let cond := bit w 23
  let cinv := bit w 22
  let side := bit w 21
  let sval := (w >>> 17) &&& 15
  let opt := bit w 16
  let delay := (w >>> 11) &&& 31
  let imm := w &&& 2047
  let lo := imm &&& 7
  let shfIdx := (imm >>> 4) &&& 7
  let selPinLo := bit pinIn lo
  let selPpLo := bit s.prevPin lo
  let selShf := bit pinIn shfIdx
  let txEmpty := s.tx.isEmpty
  let txFull := Nat.ble fifoDepth s.tx.length
  let rxEmpty := s.rx.isEmpty
  let rxFull := Nat.ble fifoDepth s.rx.length
  let txDout := s.tx.headD 0
  let srcVal :=
    match src with
    | 0 => imm
    | 1 => s.r0
    | 2 => s.r1
    | 3 => s.r2
    | 4 => s.r3
    | 5 => (s.r0 + s.r1) % 65536
    | 6 => (s.r0 + 65536 - s.r1) % 65536
    | 7 => s.r0 ^^^ s.r1
    | 8 => s.r0 &&& s.r1
    | 9 => if opt then ((imm &&& 255) <<< 8) ||| (s.r0 &&& 255)
           else if bit imm 0 then (s.r0 <<< 1) % 65536 else s.r0 >>> 1
    | 10 => if opt then pinIn else b2n selPinLo
    | 11 => if bit imm 0 then xbD else txDout
    | 12 => if bit imm 0 then s.lfsr >>> 16 else s.lfsr &&& 65535
    | 13 => 32 * b2n s.lineP + 16 * b2n s.lineS1 + 8 * b2n s.rlcHit + s.rlcCnt
    | 14 => if bit imm 0 then s.delta else gcyc
    | _ => 16 * b2n xbV + 8 * b2n rxFull + 4 * b2n rxEmpty + 2 * b2n txFull + b2n txEmpty
  let shfOutBit := if bit imm 0 then bit s.r0 7 else bit s.r0 0
  let lineIn := if dst == 11 then selShf else shfOutBit
  let (lineOut, lnp, lns1, lcnt, lhit) :=
    lineStep s.lut16 s.lineS1 s.lineP lineIn s.rlcEn s.rlcTgt s.rlcThr s.rlcCnt s.rlcHit
  let cfgVal := if src == 0 then imm >>> 2 else srcVal
  let bitVal := if src == 0 then bit imm 3 else bit srcVal 0
  let ncoVal := if src == 0 then imm >>> 1 else srcVal
  let crcIn :=
    if dst == 12 then bit cfgVal 0
    else if dst == 11 then (if bit imm 1 then lineOut else selShf)
    else shfOutBit
  let crcNext := crcStep s.lfsr s.poly s.crcWm1 s.crcRefl crcIn
  let ncoSum := s.ncoAcc + s.ncoInc
  let dlDiff := (gcyc + 65536 - s.r0) % 65536
  let edgeMode := (imm >>> 3) &&& 3
  let edgeHit :=
    if edgeMode == 0 then !selPpLo && selPinLo
    else if edgeMode == 1 then selPpLo && !selPinLo
    else selPpLo != selPinLo
  let waitMode := (imm >>> 8) &&& 3
  let waitBlk := dst == 9 &&
    (if waitMode == 0 then !edgeHit
     else if waitMode == 1 then selPinLo != bit imm 3
     else if waitMode == 2 then (evtIn &&& (imm &&& 255)) == 0
     else if opt then bit dlDiff 15 else !bit ncoSum 16)
  let rxBlk := src == 11 && !bit imm 1 && (if bit imm 0 then !xbV else txEmpty)
  let active := s.irV
  let guardOk := !cond || (if cinv then !s.flagZ else s.flagZ)
  let execNow := active && s.dly == 0 && !(guardOk && (waitBlk || rxBlk))
  let doMove := execNow && guardOk
  let brTaken := doMove && dst == 8 && (!opt || s.r3 != 1)
  let brFast := brTaken && src == 0
  let loopCmd := doMove && dst == 14 && !bit imm 0 && Nat.blt 1 (srcVal % 256)
  let pcPlus1 := (s.pc + 1) % 256
  let loopEnd := (imm >>> 1) &&& 255
  let loop1w := loopCmd && loopEnd == pcPlus1
  let loop2w := loopCmd && loopEnd == (s.pc + 2) % 256
  let haltCmd := doMove && dst == 15
  let loadIr := !s.irV || execNow
  let sramIssue := !s.sramPend || loadIr || brFast
  let pipeAddr := if brFast then imm % 256 else if loop1w then pcPlus1 else s.fetchPc
  let nextDout := if sramIssue then sram.getD pipeAddr 0 else s.sramDout
  -- pins + open-drain clamp
  let shfDrv := if bit imm 1 then lineOut else shfOutBit
  let shfInBit := if bit imm 1 then lineOut else selShf
  let rawOut0 := (s.pinOut &&& not8 s.od) ||| (not8 s.pinOe &&& s.od)
  let rawOut1 := if doMove && side then (rawOut0 &&& 0xF0) ||| sval else rawOut0
  let rawOut2 := if doMove && dst == 5 then
      (if opt then srcVal % 256 else setBit8 rawOut1 lo bitVal) else rawOut1
  let rawOe := if doMove && dst == 6 then
      (if opt then srcVal % 256 else setBit8 s.pinOe lo bitVal) else s.pinOe
  let rawOut := if doMove && dst == 10 then setBit8 rawOut2 shfIdx shfDrv else rawOut2
  let nextOd := if doMove && dst == 13 && (imm &&& 3) == 1 then cfgVal % 256 else s.od
  let safeOut := rawOut &&& not8 nextOd
  let safeOe := (rawOe &&& not8 nextOd) ||| (nextOd &&& not8 rawOut)
  -- pipeline / fetch
  let oldPc := s.pc
  let oldFetch := s.fetchPc
  let seqNext := if s.floopEn && oldFetch == s.floopE then s.floopS else (oldFetch + 1) % 256
  let s0 := { s with prevPin := pinIn, sramDout := nextDout }
  let s1 : St :=
    if brFast then
      { s0 with irV := false, sramPend := true, sramPc := imm % 256, fetchPc := (imm + 1) % 256,
                pc := imm % 256 }
    else if brTaken then
      { s0 with irV := false, sramPend := false, fetchPc := srcVal % 256, pc := srcVal % 256 }
    else if haltCmd then
      { s0 with irV := false, sramPend := false }
    else if sramIssue then
      let a : St := if loadIr && s.sramPend then
          { s0 with ir := s.sramDout, irV := true, pc := s.sramPc } else s0
      let a := { a with sramPend := true, sramPc := pipeAddr }
      if loopCmd then
        let cnt := srcVal % 256
        let a := { a with floopS := pcPlus1, floopE := loopEnd }
        if loop1w then
          (if cnt == 2 then { a with floopEn := false, floopC := 0, fetchPc := (oldPc + 2) % 256 }
           else if cnt == 3 then { a with floopEn := false, floopC := 0, fetchPc := pcPlus1 }
           else { a with floopEn := true, floopC := cnt - 3, fetchPc := pcPlus1 })
        else if loop2w then
          (if cnt == 2 then { a with floopEn := false, floopC := 0, fetchPc := pcPlus1 }
           else { a with floopEn := true, floopC := cnt - 2, fetchPc := pcPlus1 })
        else { a with floopEn := true, floopC := cnt - 1, fetchPc := (oldFetch + 1) % 256 }
      else if s.floopEn && oldFetch == s.floopE then
        (if Nat.blt 1 s.floopC then { a with fetchPc := s.floopS, floopC := s.floopC - 1 }
         else { a with fetchPc := s.floopS, floopEn := false, floopC := 0 })
      else { a with fetchPc := seqNext }
    else s0
  -- execute stage
  if !active then s1
  else if s.dly != 0 then { s1 with dly := s.dly - 1 }
  else if execNow then
    let s2 := { s1 with dly := (if brFast then delay - 1 else if brTaken then delay - 2 else delay),
                        pinOut := safeOut, pinOe := safeOe }
    if doMove then
      applyMove s2 dst src imm opt srcVal cfgVal ncoVal gcyc ncoSum shfInBit lnp lns1 lcnt lhit
        crcNext txEmpty rxFull
    else s2
  else s1

/-- Full lane clock edge with control inputs, mirrors the top of `TtaLane::step`. -/
def step (sram : List Nat) (s : St) (runEn laneRst : Bool) (gcyc pinIn evtIn : Nat) (xbV : Bool)
    (xbD : Nat) : St :=
  if laneRst then laneReset s
  else
    let s := { s with evtSet := 0, evtClr := 0, xbAck := false, xbOutV := false }
    if s.trapped then { s with pinOut := 0, pinOe := 0, irV := false, sramPend := false }
    else if !runEn || s.halted then { s with irV := false, sramPend := false, fetchPc := s.pc }
    else stepRun sram s gcyc pinIn evtIn xbV xbD

/-- Host-visible response flags (`tta_lane_sim.cpp` `fill_resp`). -/
def flags (s : St) : Nat :=
  b2n s.halted + 2 * b2n s.trapped + 4 * b2n s.tx.isEmpty + 8 * b2n (Nat.ble fifoDepth s.tx.length)
  + 16 * b2n s.rx.isEmpty + 32 * b2n (Nat.ble fifoDepth s.rx.length) + 64 * b2n s.xbAck
  + 128 * b2n s.xbOutV

/-- 48-bit observation: `pc | pin_out<<8 | pin_oe<<16 | od<<24 | flags<<32 | trap<<40`. -/
def obs (s : St) : Nat :=
  s.pc + (s.pinOut <<< 8) + (s.pinOe <<< 16) + (s.od <<< 24) + (flags s <<< 32) + (s.trapCode <<< 40)

end ChronosExec
