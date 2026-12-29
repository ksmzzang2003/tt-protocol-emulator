; PS/2 Keyboard/Mouse Host RX — Strictly Open-Drain!
; Pin 0: DATA (OD) | Pin 1: CLK (OD)
; Receives 11-bit device-clocked frame on falling CLK edges:
;   [Start=0] [D0..D7 LSB-first] [Odd Parity] [Stop=1]
; Uses 1-bit hardware GF(2) CRC engine (width=1, poly=1, seed=1) for exact odd-parity check!
; Traps 0xB1 on parity error, 0xB2 on framing (start/stop) error.
; On any trap, Chronos-6 hardware automatically releases all pins to hi-Z!
.lane 0
.clock_hz 60000000

    cfg_od 0x03                ; pins 0 (DATA) & 1 (CLK) strictly open-drain!
    pin_set_bit 0, 1           ; release DATA
    pin_set_bit 1, 1           ; release CLK

    ; Configure 1-bit GF(2) parity checker (seed=1 -> residue 0 iff odd number of '1's!)
    movl r0, 0x01
    crc_poly_lo r0
    crc_seed_lo r0
    crc_cfg 1, 0

    ; Bit 0: Start bit (must be 0 on falling CLK edge)
    wait_edge 1, 1
    bpin_hi 0, ps2_frame_err

    ; Bits 1..8: 8 data bits LSB-first + inline hardware parity step
    clr_isr
    movl r1, 8
    loop_set r1, ps2_data_end
    wait_edge 1, 1
ps2_data_end:
    shift_in_crc 0, 0

    ; Bit 9: Odd parity bit (steps 1-bit CRC; valid odd parity leaves lfsr[0] == 0)
    wait_edge 1, 1
    pin_get r0, 0
    crc_step r0

    ; Bit 10: Stop bit (must be 1 on falling CLK edge)
    wait_edge 1, 1
    bpin_lo 0, ps2_frame_err

    ; Verify odd parity residue == 0
    crc_rd_lo r0
    andi r0, 1
    bnz ps2_parity_err

    ; Valid frame -> push scancode byte to RX FIFO!
    push
    halt

ps2_parity_err:
    trap 0xB1

ps2_frame_err:
    trap 0xB2

; Reusable open-drain host inhibit pulse helper (60 cyc cert)
ps2_inhibit:
    .timing_begin ps2_inhibit exact=60
    pin_set_bit 1, 0 [29]
    nop              [29]
    .timing_end ps2_inhibit
    pin_set_bit 1, 1
    ret
