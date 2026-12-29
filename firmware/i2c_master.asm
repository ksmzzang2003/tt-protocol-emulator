; I2C Fast-Mode Master (400 kHz @ 60 MHz) — Strictly Open-Drain!
; Pin 0: SDA (OD) | Pin 1: SCL (OD)
; Supports: slave clock stretching, multi-master arbitration loss (trap 0xA1),
;           ACK/NACK check (trap 0xA2), and clean START/STOP framing.
; TX FIFO format: [byte_count] [addr_rw] [data0] ...
.lane 0
.clock_hz 60000000

    cfg_od 0x03                ; pins 0 (SDA) & 1 (SCL) strictly open-drain!
    pin_set_bit 0, 1           ; release SDA high
    pin_set_bit 1, 1           ; release SCL high
    nop [15]

    pull_rd r3                 ; total bytes to transmit (incl. addr_rw)
    ; START condition: SDA low while SCL high, then SCL low
    pin_set_bit 0, 0 [29]
    nop              [10]
    pin_set_bit 1, 0 [29]

i2c_byte_loop:
    pull                       ; load next byte into OSR
    movl r1, 8
i2c_bit_loop:
    shift_peek r2, 1           ; r2 = MSB of OSR
    pin_set_bit 0, 1           ; default release SDA high (1)
    movl r0, 1
    and r2, r0
    bnz i2c_sda_hi
    pin_set_bit 0, 0           ; drive SDA low (0)
i2c_sda_hi:
    .timing_begin i2c_low min=78 max=100
    nop [29]
    nop [29]
    nop [20]                   ; 81 cyc low phase (>= 78 cyc = 1.30 us)
    .timing_end i2c_low
    pin_set_bit 1, 1           ; release SCL high
    wait_pin 1, 1              ; SLAVE CLOCK STRETCHING: wait until SCL truly high!
    nop [3]                    ; let pad + 2-cyc matrix round-trip settle for arb_check
    ; Multi-master arbitration check when releasing SDA high
    mov r0, r2
    and r0, r0
    bz i2c_skip_arb
    arb_check 0                ; if SDA pulled low externally -> ARB_LOSS!
    barb i2c_arb_lost
i2c_skip_arb:
    .timing_begin i2c_high min=36 max=100
    nop [29]
    nop [29]
    nop [8]                    ; 69 cyc high phase (>= 36 cyc = 0.60 us)
    .timing_end i2c_high
    pin_set_bit 1, 0           ; pull SCL low
    mov r0, osr
    add r0, r0                 ; shift OSR left by 1 without touching SDA pin!
    mov osr, r0
    djnz r1, i2c_bit_loop

    ; 9th bit: ACK slot
    pin_set_bit 0, 1           ; release SDA so slave can pull low for ACK
    nop [29]
    nop [29]
    pin_set_bit 1, 1           ; release SCL high
    wait_pin 1, 1              ; allow clock stretching on ACK bit
    nop [4]                    ; settle pad round-trip
    pin_get r2, 0              ; sample SDA ACK (0=ACK, 1=NACK)
    nop [29]
    pin_set_bit 1, 0           ; pull SCL low
    movl r0, 1
    and r2, r0
    bnz i2c_nack_stop

    djnz r3, i2c_byte_loop

    ; Clean STOP condition: SDA low -> SCL high -> SDA high
    pin_set_bit 0, 0 [29]
    pin_set_bit 1, 1 [29]
    wait_pin 1, 1
    nop [20]
    pin_set_bit 0, 1 [29]
    halt

i2c_nack_stop:
    pin_set_bit 0, 0 [29]
    pin_set_bit 1, 1 [29]
    wait_pin 1, 1
    nop [20]
    pin_set_bit 0, 1 [29]
    trap 0xA2

i2c_arb_lost:
    pin_set_bit 0, 1           ; release SDA immediately
    pin_set_bit 1, 1           ; release SCL immediately
    trap 0xA1
