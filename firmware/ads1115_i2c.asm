; ADS1115 I2C 16-Bit ADC Config Write — Strictly Open-Drain (SDA/SCL)
; Pin 0: SDA (OD), Pin 1: SCL (OD). TX FIFO: [addr, ptr, msb, lsb].
.lane 1
.clock_hz 60000000

    cfg_od 0x03
    pin_set 0x03 [11]
    ; START
    pin_set 0x02 [11]
    pin_set 0x00 [11]
ad_n:
    btx_ne ad_g
    ; STOP
    pin_set 0x00 [11]
    pin_set 0x02 [11]
    pin_set 0x03 [11]
    halt
ad_g:
    pull
    movl r1, 8
ad_b:
    shift_peek r0, 1
    andi r0, 1
    bnz ad_hi
    .timing_begin ads1115_scl exact=24
    pin_set 0x00 [5]
    pin_set 0x02 [11]
    pin_set 0x00 [5]
    .timing_end ads1115_scl
    jmp ad_a
ad_hi:
    pin_set 0x01 [5]
    pin_set 0x03 [11]
    pin_set 0x01 [5]
ad_a:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, ad_b
    ; ACK clock
    pin_set 0x01 [5]
    pin_set 0x03 [11]
    pin_set 0x01 [5]
    jmp ad_n
