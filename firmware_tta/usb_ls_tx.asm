; Chronos-7 TTA Flagship: usb_ls_tx
; NRZI 0x0009 + RLC bit-stuff + SE0 EOP
; Words: 17 / 256

pin_oe_byte 0x003                      ; 000: 60010003
lut_cfg 0x009 init1                    ; 001: d0010024
rlc_cfg 1 1 6                          ; 002: d000007a
pin_out_byte 0x002 dly=3               ; 003: 50011802
pull r0                                ; 004: 1b000000
movi r3, 0x008                         ; 005: 40000008
shf_out 0 line                         ; 006: a0000002
djnz 6 dly=2                           ; 007: 80011006
movi r1, 0x001                         ; 008: 20000001
mov r0, stat                           ; 009: 1f000000
and r0                                 ; 010: 18000000
ifz jmp 4 dly=1                        ; 011: 80800804
pin_out_byte 0x000 dly=3               ; 012: 50011800
pin_out_byte 0x000 dly=3               ; 013: 50011800
pin_out_byte 0x002 dly=3               ; 014: 50011802
push line                              ; 015: 7d000000
halt                                   ; 016: f0000000
