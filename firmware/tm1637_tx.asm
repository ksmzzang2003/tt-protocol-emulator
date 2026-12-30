; TM1637 2-Wire Open-Drain LED Display TX — Start + Bytes (LSB-First) + ACK + Stop
; Pin 0: DIO (OD), Pin 1: CLK (OD). TX FIFO: [cmd/data bytes...]
.lane 3
.clock_hz 60000000

    cfg_od 0x03
    pin_set 0x03 [15]
    ; START: DIO low while CLK high
    pin_set 0x02 [15]
    pin_set 0x00 [15]

tm_next:
    btx_ne tm_have
    jmp tm_stop
tm_have:
    pull
    movl r1, 8
tm_bl:
    shift_peek r0, 0           ; LSB-first!
    andi r0, 1
    bnz tm_hi
    .timing_begin tm1637_bit exact=40
    pin_set 0x00 [9]           ; DIO=0, CLK=0
    pin_set 0x02 [19]          ; DIO=0, CLK=1
    pin_set 0x00 [9]           ; DIO=0, CLK=0 -> 40 cyc exact
    .timing_end tm1637_bit
    jmp tm_adv
tm_hi:
    pin_set 0x01 [9]           ; DIO=1, CLK=0
    pin_set 0x03 [19]          ; DIO=1, CLK=1
    pin_set 0x01 [9]           ; DIO=1, CLK=0
tm_adv:
    mov r0, osr
    movl r2, 1
    shr r0, r2
    mov osr, r0
    djnz r1, tm_bl
    ; 9th ACK clock
    pin_set 0x01 [9]
    pin_set 0x03 [19]
    pin_set 0x01 [9]
    jmp tm_next

tm_stop:
    pin_set 0x00 [15]
    pin_set 0x02 [15]
    pin_set 0x03 [15]
    halt
