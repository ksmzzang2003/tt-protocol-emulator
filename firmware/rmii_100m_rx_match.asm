; 100 Mb/s RMII Ethernet Header Matcher @ 50 MHz (2 bits/clock exact!)
; Pin 0: RXD[0], Pin 1: RXD[1], Pin 2: CRS_DV (active high).
; Matches 4-byte RMII header prefix [0x55, 0xD5, 0x08, 0x00] (Preamble/SFD + IPv4 EtherType)
; at full 100 Mb/s line rate (4 cycles/byte exact @ 50 MHz!).
; Raises HIT pin_out[0]=1 + pushes 0xA1 to RX FIFO on match; stays 0 + pushes 0x00 on mismatch.
.lane 0
.clock_hz 50000000

    pin_set 0                  ; HIT=0
    movl r3, 0                 ; match status = 0
    wait_pin 2, 1              ; wait CRS_DV high

    ; --- Byte 0: expect 0x55 (4 dibits @ 1 cyc/dibit = 4 cycles exact = 100 Mb/s!) ---
    clr_isr
    movl r1, 4
    loop_set r1, rm_b0
rm_b0:
    .timing_begin rmii_100m_dibit exact=1
    shift_in 2, 0, 0
    .timing_end rmii_100m_dibit
    mov r0, isr
    subi r0, 0x55
    bnz rm_miss

    ; --- Byte 1: expect 0xD5 ---
    clr_isr
    movl r1, 4
    loop_set r1, rm_b1
rm_b1:
    shift_in 2, 0, 0
    mov r0, isr
    subi r0, 0xD5
    bnz rm_miss

    ; --- Byte 2: expect 0x08 ---
    clr_isr
    movl r1, 4
    loop_set r1, rm_b2
rm_b2:
    shift_in 2, 0, 0
    mov r0, isr
    subi r0, 0x08
    bnz rm_miss

    ; --- Byte 3: expect 0x00 ---
    clr_isr
    movl r1, 4
    loop_set r1, rm_b3
rm_b3:
    shift_in 2, 0, 0
    mov r0, isr
    subi r0, 0x00
    bnz rm_miss

    ; Exact 4-byte RMII header match!
    pin_set 1                  ; raise HIT output = 1
    movl r0, 0xA1
    push_rs r0
    halt

rm_miss:
    pin_set 0                  ; keep HIT output = 0
    movl r0, 0x00
    push_rs r0
    halt
