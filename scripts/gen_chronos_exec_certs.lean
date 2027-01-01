-- Proof-hint generator for formal/lean/ChronosExec/Certs.lean.
-- Invoked by scripts/gen_chronos_exec_certs.py (concatenated after ChronosExec/Model.lean).
-- The Lean 4 kernel independently verifies every generated chunk proof via `rfl`.
open ChronosExec

def stFields (s : St) : List (String × String) :=
  [ ("pc", toString s.pc), ("fetchPc", toString s.fetchPc), ("sramPc", toString s.sramPc),
    ("sramDout", toString s.sramDout), ("sramPend", toString s.sramPend), ("ir", toString s.ir),
    ("irV", toString s.irV), ("dly", toString s.dly), ("r0", toString s.r0), ("r1", toString s.r1),
    ("r2", toString s.r2), ("r3", toString s.r3), ("flagZ", toString s.flagZ), ("od", toString s.od),
    ("prevPin", toString s.prevPin), ("lastEdge", toString s.lastEdge), ("delta", toString s.delta),
    ("ncoAcc", toString s.ncoAcc), ("ncoInc", toString s.ncoInc), ("lfsr", toString s.lfsr),
    ("poly", toString s.poly), ("crcWm1", toString s.crcWm1), ("crcRefl", toString s.crcRefl),
    ("lut16", toString s.lut16), ("lineP", toString s.lineP), ("lineS1", toString s.lineS1),
    ("rlcEn", toString s.rlcEn), ("rlcTgt", toString s.rlcTgt), ("rlcThr", toString s.rlcThr),
    ("rlcCnt", toString s.rlcCnt), ("rlcHit", toString s.rlcHit), ("floopEn", toString s.floopEn),
    ("floopS", toString s.floopS), ("floopE", toString s.floopE), ("floopC", toString s.floopC),
    ("pinOut", toString s.pinOut), ("pinOe", toString s.pinOe), ("evtSet", toString s.evtSet),
    ("evtClr", toString s.evtClr), ("xbAck", toString s.xbAck), ("xbOutV", toString s.xbOutV),
    ("xbOutDst", toString s.xbOutDst), ("xbOutData", toString s.xbOutData), ("halted", toString s.halted),
    ("trapped", toString s.trapped), ("trapCode", toString s.trapCode),
    ("tx", "[" ++ String.intercalate ", " (s.tx.map toString) ++ "]"),
    ("rx", "[" ++ String.intercalate ", " (s.rx.map toString) ++ "]") ]

def diffExpr (prevName : String) (prev curr : St) : String :=
  let diffs := (stFields prev).zip (stFields curr) |>.filterMap fun ((k, pv), (_, cv)) =>
    if pv == cv then none else some s!"{k} := {cv}"
  if diffs.isEmpty then prevName
  else "{" ++ s!" {prevName} with " ++ String.intercalate ", " diffs ++ " }"

def parseNat (s : String) : Nat := s.toNat!

def packObs (pc po oe od fl tc : Nat) : Nat :=
  pc + (po <<< 8) + (oe <<< 16) + (od <<< 24) + (fl <<< 32) + (tc <<< 40)

def hexNat (n : Nat) : String :=
  "0x" ++ String.ofList (Nat.toDigits 16 n)

def genSession (name : String) (evs : List String) : String := Id.run do
  let mut sramMap : List (Nat × Nat) := []
  let mut txInit : List Nat := []
  let mut slots : Array Nat := #[]
  for line in evs do
    let ps := line.splitOn " "
    match ps with
    | ["R"] => pure ()
    | ["W", i, w] => sramMap := sramMap ++ [(parseNat i, parseNat w)]
    | ["P", b] => txInit := txInit ++ [parseNat b]
    | ["Q", rxB, pc, po, oe, od, fl, tc] =>
      let o := packObs (parseNat pc) (parseNat po) (parseNat oe) (parseNat od) (parseNat fl) (parseNat tc)
      slots := slots.push (1 ||| (parseNat rxB <<< 1) ||| (o <<< 61))
    | ["S", ua, pinIn, evtIn, gcyc, xbD, txb, pc, po, oe, od, fl, tc] =>
      let txbI := txb.toInt!
      let txbN := if txbI < 0 then 256 else txbI.toNat
      let o := packObs (parseNat pc) (parseNat po) (parseNat oe) (parseNat od) (parseNat fl) (parseNat tc)
      let sl := 0 ||| (parseNat ua <<< 1) ||| (parseNat pinIn <<< 4) ||| (parseNat evtIn <<< 12)
                ||| (parseNat gcyc <<< 20) ||| (parseNat xbD <<< 36) ||| (txbN <<< 52) ||| (o <<< 61)
      slots := slots.push sl
    | _ => pure ()
  let maxAddr := sramMap.foldl (fun m (i, _) => max m i) 0
  let sram := (List.range (maxAddr + 1)).map fun i =>
    match sramMap.find? (fun (j, _) => j == i) with | some (_, w) => w | none => 0
  let nEv := slots.size
  let runOne (s : St) (sl : Nat) : St :=
    let isQ := (sl &&& 1) == 1
    if isQ then { s with rx := s.rx.tail }
    else
      let ua := (sl >>> 1) &&& 7
      let pinIn := (sl >>> 4) &&& 255
      let evtIn := (sl >>> 12) &&& 255
      let gcyc := (sl >>> 20) &&& 65535
      let xbD := (sl >>> 36) &&& 65535
      let txb := (sl >>> 52) &&& 511
      let s0 := if Nat.blt txb 256 && Nat.blt s.tx.length fifoDepth then { s with tx := s.tx ++ [txb] } else s
      step sram s0 (bit ua 0) (bit ua 1) gcyc pinIn evtIn (bit ua 2) xbD
  let mut out : Array String := #[]
  if nEv <= 50 then
    out := out.push s!"theorem cert_{name} : replaySession Traces.t_{name} = true := by rfl"
    out := out.push ""
  else
    let numChunks := (nEv + 15) / 16
    out := out.push s!"-- session {name}"
    out := out.push s!"private def {name}_s0 : St := \{ tx := Traces.t_{name}.txInit }"
    let mut s : St := { tx := txInit }
    let mut idx := 0
    for ci in [0:numChunks] do
      let k := min 16 (nEv - idx)
      let mut cVal : Nat := 0
      let mut sNext := s
      for j in [0:k] do
        let sl := slots[idx + j]!
        cVal := cVal ||| (sl <<< (j * 112))
        sNext := runOne sNext sl
      out := out.push s!"private def {name}_s{ci+1} : St := {diffExpr "({} : St)" ({} : St) sNext}"
      out := out.push s!"private theorem {name}_h{ci} : checkChunk Traces.t_{name}.sram {k} {hexNat cVal} {name}_s{ci} = some {name}_s{ci+1} := by rfl"
      s := sNext
      idx := idx + k
    out := out.push s!"theorem cert_{name} : replaySession Traces.t_{name} = true := by"
    out := out.push s!"  dsimp only [replaySession, Traces.t_{name}]"
    for ci in [0:numChunks] do
      out := out.push s!"  refine checkChunks_chain {name}_h{ci} ?_"
    out := out.push s!"  rfl"
    out := out.push ""
  return String.intercalate "\n" out.toList

def main (args : List String) : IO Unit := do
  let (inPath, outPath) := match args with
    | [i, o] => (i, o)
    | _ => ("build/lean_traces/sessions.txt", "formal/lean/ChronosExec/Certs.lean")
  let txt ← IO.FS.readFile inPath
  let lines := txt.splitOn "\n"
  let mut curName := ""
  let mut curEvs : Array String := #[]
  let mut body : Array String := #[]
  body := body.push "-- ChronosExec.Certs: pure-kernel cycle-exact RTL replay certificates for all 28 flagship sessions."
  body := body.push "-- Auto-generated by scripts/gen_chronos_exec_certs.py; verified 100% by the Lean 4 kernel."
  body := body.push "-- Zero sorry, zero native_decide, zero bv_decide, zero maxRecDepth overrides, zero extra axioms."
  body := body.push "import ChronosExec.Model"
  body := body.push "import ChronosExec.Traces"
  body := body.push ""
  body := body.push "namespace ChronosExec"
  body := body.push ""
  body := body.push "private def slotMask : Nat := (1 <<< 112) - 1"
  body := body.push "private def obsMask : Nat := (1 <<< 48) - 1"
  body := body.push ""
  body := body.push "/-- Check and execute a single packed 112-bit event slot against state `s`. -/"
  body := body.push "def checkSlot (sram : List Nat) (s : St) (sl : Nat) : Option St :="
  body := body.push "  let isQ := (sl &&& 1) == 1"
  body := body.push "  let expObs := (sl >>> 61) &&& obsMask"
  body := body.push "  if isQ then"
  body := body.push "    let rxB := (sl >>> 1) &&& 255"
  body := body.push "    let modelRx := s.rx.headD 0"
  body := body.push "    let s' := { s with rx := s.rx.tail }"
  body := body.push "    if modelRx == rxB && obs s' == expObs then some s' else none"
  body := body.push "  else"
  body := body.push "    let ua := (sl >>> 1) &&& 7"
  body := body.push "    let pinIn := (sl >>> 4) &&& 255"
  body := body.push "    let evtIn := (sl >>> 12) &&& 255"
  body := body.push "    let gcyc := (sl >>> 20) &&& 65535"
  body := body.push "    let xbD := (sl >>> 36) &&& 65535"
  body := body.push "    let txb := (sl >>> 52) &&& 511"
  body := body.push "    let s0 := if Nat.blt txb 256 && Nat.blt s.tx.length fifoDepth then"
  body := body.push "                { s with tx := s.tx ++ [txb] }"
  body := body.push "              else s"
  body := body.push "    let s' := step sram s0 (bit ua 0) (bit ua 1) gcyc pinIn evtIn (bit ua 2) xbD"
  body := body.push "    if obs s' == expObs then some s' else none"
  body := body.push ""
  body := body.push "/-- Check up to `k` packed 112-bit slots inside a single chunk `Nat`. -/"
  body := body.push "def checkChunk (sram : List Nat) : Nat → Nat → St → Option St"
  body := body.push "  | 0, _, s => some s"
  body := body.push "  | k + 1, c, s =>"
  body := body.push "    match checkSlot sram s (c &&& slotMask) with"
  body := body.push "    | some s' => checkChunk sram k (c >>> 112) s'"
  body := body.push "    | none => none"
  body := body.push ""
  body := body.push "/-- Check a list of packed chunks with total event count `rem`. -/"
  body := body.push "def checkChunks (sram : List Nat) : Nat → List Nat → St → Option St"
  body := body.push "  | _, [], s => some s"
  body := body.push "  | rem, c :: cs, s =>"
  body := body.push "    let k := if Nat.ble 16 rem then 16 else rem"
  body := body.push "    match checkChunk sram k c s with"
  body := body.push "    | some s' => checkChunks sram (rem - k) cs s'"
  body := body.push "    | none => none"
  body := body.push ""
  body := body.push "private theorem checkChunks_chain {sram : List Nat} {rem c : Nat} {cs : List Nat} {s s' : St}"
  body := body.push "    (h1 : checkChunk sram (if Nat.ble 16 rem then 16 else rem) c s = some s')"
  body := body.push "    (h2 : (checkChunks sram (rem - (if Nat.ble 16 rem then 16 else rem)) cs s').isSome = true) :"
  body := body.push "    (checkChunks sram rem (c :: cs) s).isSome = true := by"
  body := body.push "  simp only [checkChunks, h1]; exact h2"
  body := body.push ""
  body := body.push "/-- Pure-kernel cycle-by-cycle replay of an entire Verilated RTL session. -/"
  body := body.push "def replaySession (t : Traces.SessionTrace) : Bool :="
  body := body.push "  let s0 : St := { tx := t.txInit }"
  body := body.push "  (checkChunks t.sram t.nEv t.chunks s0).isSome"
  body := body.push ""
  for l in lines do
    let lt := l.trimAscii.toString
    if lt.isEmpty then continue
    if lt.startsWith "SESSION " then
      curName := (lt.drop 8).toString
      curEvs := #[]
    else if lt == "END" then
      body := body.push (genSession curName curEvs.toList)
    else
      curEvs := curEvs.push lt
  body := body.push "theorem all_28_sessions_count : Traces.allSessions.length = 28 := by rfl"
  body := body.push ""
  body := body.push "end ChronosExec"
  IO.FS.writeFile outPath (String.intercalate "\n" body.toList ++ "\n")
  IO.println s!"Wrote {outPath}"
