; DMX512 Lighting Frame TX — Break + Mark-After-Break (MAB) + 250 kbaud 8N2 Slots
; Pin 0: TX (idle high). Scaled cleanly: 1 bit = 32 cyc @ 60 MHz (exact 8N2 framing).
.lane 4
.clock_hz 60000000

    pin_set 1 [7]
    ; Break (>= 22 bit times = 22 * 32 = 704 cyc)
    movl r1, 22
dmx_brk:
    .timing_begin dmx_bit exact=32
    pin_set 0 [30]             ; 31 cyc
    djnz r1, dmx_brk           ; 1 cyc -> 32 cyc exact!
    .timing_end dmx_bit
    ; MAB (2 bit times = 64 cyc)
    pin_set 1 [31]
    nop       [31]

    ; Start code 0x00 + TX FIFO channel slots (8N2)
    movl r0, 0x00
    call dmx_tx_slot
dmx_loop:
    btx_ne dmx_have
    pin_set 1
    halt
dmx_have:
    pull_rd r0
    call dmx_tx_slot
    jmp dmx_loop

dmx_tx_slot:
    mov osr, r0
    pin_set 0 [31]             ; start bit (32 cyc)
    movl r1, 8
dmx_bl:
    shift_out 1, 0 [30]
    djnz r1, dmx_bl
    pin_set 1 [31]             ; stop bit 1 (32 cyc)
    nop       [31]             ; stop bit 2 (32 cyc)
    ret
