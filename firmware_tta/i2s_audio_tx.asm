; Chronos-7 TTA Flagship: i2s_audio_tx
; Stereo I2S BCLK+LRCLK+16b L/R PCM TX
; Words: 24 / 256

pin_oe_byte 0x007                      ; 000: 60010007
pin_out_byte 0x000                     ; 001: 50010000
pull r0                                ; 002: 1b000000
movi r3, 0x008                         ; 003: 40000008
shf_out 0 msb side=0x0 dly=3           ; 004: a0201801
pin_out 1, 1 dly=3                     ; 005: 50001809
djnz 4 dly=1                           ; 006: 80010804
pull r0                                ; 007: 1b000000
movi r3, 0x008                         ; 008: 40000008
shf_out 0 msb side=0x0 dly=3           ; 009: a0201801
pin_out 1, 1 dly=3                     ; 010: 50001809
djnz 9 dly=1                           ; 011: 80010809
pull r0                                ; 012: 1b000000
movi r3, 0x008                         ; 013: 40000008
shf_out 0 msb side=0x4 dly=3           ; 014: a0281801
pin_out 1, 1 dly=3                     ; 015: 50001809
djnz 14 dly=1                          ; 016: 8001080e
pull r0                                ; 017: 1b000000
movi r3, 0x008                         ; 018: 40000008
shf_out 0 msb side=0x4 dly=3           ; 019: a0281801
pin_out 1, 1 dly=3                     ; 020: 50001809
djnz 19 dly=1                          ; 021: 80010813
pin_out_byte 0x000                     ; 022: 50010000
halt                                   ; 023: f0000000
