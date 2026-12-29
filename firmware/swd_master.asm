; ARM Serial Wire Debug (SWD) Master — 7.5 MHz SWCLK @ 60 MHz (8 cyc/bit exact!)
; Pin 0: SWDIO (bidirectional) | Pin 1: SWCLK (side[0] = 0x1)
; Sends 8-bit DPIDR read request (0xA5) LSB-first, 1-cycle Hi-Z turnaround,
; reads 3-bit ACK (expects 0b001 = OK, else traps 0xD1), reads 32-bit DPIDR + parity
; into RX FIFO (4 bytes LSB-first + parity status byte 0x01=OK/0x00=BAD).
.lane 0
.clock_hz 60000000

    ; --- Drive 8-bit DPIDR read request (0xA5) LSB-first ---
    osr_imm 0xA5
    movl r1, 8
swd_req_loop:
    .timing_begin swd_bit exact=8
    shift_out 1, 0 side 0x0 [3] ; 4 cyc: SWCLK=0, drive SWDIO
    nop            side 0x1 [3] ; 4 cyc: SWCLK=1 (target samples) -> 8 cyc exact!
    .timing_end swd_bit
    djnz r1, swd_req_loop

    ; --- 1-cycle turnaround: release SWDIO to input ---
    pin_oe_bit 0, 0 side 0x0 [3]
    nop             side 0x1 [3]

    ; --- Read 3-bit ACK LSB-first (0b001 = OK) ---
    clr_isr
    movl r1, 3
swd_ack_loop:
    nop            side 0x0 [3]
    shift_in 1, 0, 0 side 0x1 [3]
    djnz r1, swd_ack_loop
    ; shift_in LSB-first puts 3 bits in isr[7:5] -> shift right 5!
    mov r0, isr
    movl r2, 5
    shr r0, r2
    cmpi r0, 0x01
    bnz swd_ack_err

    ; --- Read 32-bit DPIDR (4 bytes LSB-first) into RX FIFO ---
    movl r3, 4
swd_rd_byte:
    clr_isr
    movl r1, 8
swd_rd_bit:
    nop            side 0x0 [3]
    shift_in 1, 0, 0 side 0x1 [3]
    djnz r1, swd_rd_bit
    push
    djnz r3, swd_rd_byte

    ; --- Read 1 parity bit (target sends even parity) ---
    clr_isr
    nop            side 0x0 [3]
    shift_in 1, 0, 0 side 0x1 [3]
    mov r0, isr
    movl r2, 7
    shr r0, r2
    push_rs r0
    halt

swd_ack_err:
    trap 0xD1
