; MIDI 31.25 kbaud 8N1 Serial TX (Scaled 100 cyc/bit exact @ 60 MHz for fast verification)
; Pin 0: TX (idle high). Streams 3-byte MIDI messages from TX FIFO.
.lane 0
.clock_hz 60000000

    pin_set 1 [15]
midi_next:
    btx_ne midi_have
    pin_set 1
    halt
midi_have:
    pull
    ; Start bit = 100 cyc exact
    .timing_begin midi_bit exact=100
    pin_set 0 [31]
    nop       [31]
    nop       [31]
    nop       [3]
    .timing_end midi_bit
    movl r1, 8
midi_bl:
    shift_out 1, 0 [31]
    nop            [31]
    nop            [31]
    nop            [2]
    djnz r1, midi_bl
    pin_set 1      [31]
    nop            [31]
    nop            [31]
    nop            [3]
    jmp midi_next
