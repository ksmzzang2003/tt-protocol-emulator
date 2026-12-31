; PROFIBUS-DP Fieldbus TX — RS-485 8E1 (even parity) + DE transceiver enable
; Pin 0: TXD, Pin 1: DE (active high while transmitting). 40 cyc/bit exact @ 60 MHz.
.lane 0
.clock_hz 60000000

    pin_set 0x01 [7]           ; idle high, DE=0
pb_next:
    btx_ne pb_send
    pin_set 0x01
    halt
pb_send:
    pull
    mov r3, osr                ; compute even parity in r2
    movl r2, 0
    movl r1, 8
pb_par:
    mov r0, r3
    andi r0, 1
    xor r2, r0
    movl r0, 1
    shr r3, r0
    djnz r1, pb_par
    ; Assert DE=1, Start bit=0 (40c exact)
    .timing_begin profibus_dp_bit exact=40
    pin_set 0x02 [19]          ; TXD=0, DE=1
    nop          [19]
    .timing_end profibus_dp_bit
    ; 8 data bits LSB-first (40c each)
    movl r1, 8
    loop_set r1, pb_dend
    shift_out 1, 0 [19]
pb_dend:
    nop            [19]
    ; Even parity bit (40c)
    andi r2, 1
    bnz pb_p1
    pin_set 0x02 [19]
    nop          [19]
    jmp pb_stop
pb_p1:
    pin_set 0x03 [19]
    nop          [19]
pb_stop:
    pin_set 0x03 [19]          ; stop=1, DE=1
    nop          [19]
    jmp pb_next
