; Chronos-7 TTA Flagship: ps2_kbd_tx
; HW OD 11-bit frame + HW odd parity
; Words: 23 / 256

pin_out_byte 0x003                     ; 000: 50010003
od_cfg 0x03                            ; 001: d000000d
pin_oe_byte 0x003 dly=3                ; 002: 60011803
pull r0                                ; 003: 1b000000
pin_out 0, 0 dly=3                     ; 004: 50001800
pin_out 1, 0 dly=3                     ; 005: 50001801
pin_out 1, 1 dly=3                     ; 006: 50001809
crc_cfg 1, 0                           ; 007: c0000003
crc_poly_lo 0x001                      ; 008: c0000004
crc_seed_lo 0x001                      ; 009: c0000006
movi r3, 0x008                         ; 010: 40000008
shf_out 0 crc dly=3                    ; 011: a0001804
pin_out 1, 0 dly=3                     ; 012: 50001801
pin_out 1, 1 dly=3                     ; 013: 50001809
djnz 11 dly=1                          ; 014: 8001080b
mov r0, crc                            ; 015: 1c000000
pin_out 0, r0 dly=3                    ; 016: 51001800
pin_out 1, 0 dly=3                     ; 017: 50001801
pin_out 1, 1 dly=3                     ; 018: 50001809
pin_out 0, 1 dly=3                     ; 019: 50001808
pin_out 1, 0 dly=3                     ; 020: 50001801
pin_out 1, 1 dly=3                     ; 021: 50001809
halt                                   ; 022: f0000000
