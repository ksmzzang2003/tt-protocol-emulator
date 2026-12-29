; IEEE 1149.1 JTAG TAP Master — 7.5 MHz TCK @ 60 MHz (8 cycles/bit exact!)
; Pin 0: TDI (out) | Pin 1: TCK (side[0]=0x1) | Pin 2: TMS (side[1]=0x2) | Pin 3: TDO (in)
; Sequences:
;   5x TMS=1 (Test-Logic-Reset) -> TMS=0 (Run-Test/Idle)
;   -> TMS=1,0,0 (Select-DR -> Capture-DR -> Shift-DR)
;   -> Shifts 32-bit IDCODE out of TDO LSB-first into RX FIFO (4 bytes)
;   -> Exit1-DR (TMS=1 on bit 31) -> Update-DR (TMS=1) -> Run-Test/Idle (TMS=0)
.lane 0
.clock_hz 60000000

    ; 5x TMS=1: force Test-Logic-Reset from any TAP state
    pin_set 0 side 0x2 [3]
    movl r1, 5
    loop_set r1, jtag_rst_end
    nop side 0x2 [3]           ; TCK=0, TMS=1
jtag_rst_end:
    nop side 0x3 [3]           ; TCK=1, TMS=1

    ; Run-Test/Idle (TMS=0)
    nop side 0x0 [3]
    nop side 0x1 [3]

    ; Select-DR-Scan (TMS=1)
    nop side 0x2 [3]
    nop side 0x3 [3]

    ; Capture-DR (TMS=0)
    nop side 0x0 [3]
    nop side 0x1 [3]

    ; Shift-DR (TMS=0)
    nop side 0x0 [3]
    nop side 0x1 [3]

    ; Shift 32-bit IDCODE (4 bytes LSB-first): bytes 0..2 with TMS=0
    movl r3, 3
jtag_rd_byte:
    clr_isr
    movl r1, 8
jtag_rd_bit:
    .timing_begin jtag_bit exact=8
    nop              side 0x0 [3] ; 4 cyc: TCK=0, TMS=0
    shift_in 1, 0, 3 side 0x1 [3] ; 4 cyc: TCK=1, sample TDO (pin 3) -> 8 cyc exact!
    .timing_end jtag_bit
    djnz r1, jtag_rd_bit
    push
    djnz r3, jtag_rd_byte

    ; Final byte (byte 3): bits 0..6 with TMS=0, bit 7 with TMS=1 (Exit1-DR per IEEE 1149.1!)
    clr_isr
    movl r1, 7
jtag_last_bits:
    nop              side 0x0 [3]
    shift_in 1, 0, 3 side 0x1 [3]
    djnz r1, jtag_last_bits
    nop              side 0x2 [3] ; TMS=1 on last shift bit -> Exit1-DR!
    shift_in 1, 0, 3 side 0x3 [3]
    push

    ; Update-DR (TMS=1)
    nop side 0x2 [3]
    nop side 0x3 [3]

    ; Run-Test/Idle (TMS=0)
    nop side 0x0 [3]
    nop side 0x1 [3]
    nop side 0x0
    halt
