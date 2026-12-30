; MIL-STD-1553B Bus Controller TX — 3-Bit Command Sync + 16-Bit Diff Manchester + Odd Parity
; Pin 0/1: Differential TXP/TXN (1 Mbps @ 60 MHz = 60 cyc/bit, 30 cyc/half-bit exact!)
; TX FIFO: [word_hi] [word_lo]
.lane 0
.clock_hz 60000000

    pin_set 0x00 [5]
    ; 3-bit Command Sync: HIGH 1.5 bits (90c), LOW 1.5 bits (90c)
    .timing_begin mil1553_sync_hi exact=90
    pin_set 0x01 [29]
    nop          [29]
    nop          [29]
    .timing_end mil1553_sync_hi
    pin_set 0x02 [29]
    nop          [29]
    nop          [29]

    ; Compute odd parity across 16-bit word using 1-bit GF(2) LFSR!
    movl r0, 1
    crc_poly_lo r0
    crc_seed_lo r0
    crc_cfg 1, 0

    movl r3, 2
m15_byte:
    pull
    movl r1, 8
m15_bit:
    shift_peek r0, 1
    crc_step r0
    andi r0, 1
    bnz m15_one
    ; Logical 0: LOW->HIGH Manchester
    .timing_begin mil1553_half exact=30
    pin_set 0x02 [29]
    .timing_end mil1553_half
    pin_set 0x01 [29]
    jmp m15_adv
m15_one:
    ; Logical 1: HIGH->LOW Manchester
    pin_set 0x01 [29]
    pin_set 0x02 [29]
m15_adv:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, m15_bit
    djnz r3, m15_byte

    ; Odd parity bit
    crc_rd_lo r0
    andi r0, 1
    bnz m15_p1
    pin_set 0x02 [29]
    pin_set 0x01 [29]
    jmp m15_done
m15_p1:
    pin_set 0x01 [29]
    pin_set 0x02 [29]
m15_done:
    pin_set 0x00
    halt
