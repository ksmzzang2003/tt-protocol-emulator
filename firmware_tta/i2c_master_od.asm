; Chronos-7 TTA Flagship: i2c_master_od
; HW Open-Drain START+addr+ACK+data+ACK+STOP
; Words: 31 / 256

od_cfg 0x03                            ; 000: d000000d
pin_oe_byte 0x003                      ; 001: 60010003
pin_out_byte 0x003 dly=3               ; 002: 50011803
pin_out_byte 0x002 dly=3               ; 003: 50011802
pin_out_byte 0x000 dly=3               ; 004: 50011800
pull r0                                ; 005: 1b000000
movi r3, 0x008                         ; 006: 40000008
shf_out 0 msb dly=3                    ; 007: a0001801
pin_out 1, 1 dly=3                     ; 008: 50001809
pin_out 1, 0 dly=3                     ; 009: 50001801
djnz 7 dly=1                           ; 010: 80010807
pin_out_byte 0x001 dly=3               ; 011: 50011801
pin_out 1, 1 dly=3                     ; 012: 50001809
pin_in r2, 0                           ; 013: 3a000000
push r2                                ; 014: 73000000
pin_out 1, 0 dly=3                     ; 015: 50001801
pull r0                                ; 016: 1b000000
movi r3, 0x008                         ; 017: 40000008
shf_out 0 msb dly=3                    ; 018: a0001801
pin_out 1, 1 dly=3                     ; 019: 50001809
pin_out 1, 0 dly=3                     ; 020: 50001801
djnz 18 dly=1                          ; 021: 80010812
pin_out_byte 0x001 dly=3               ; 022: 50011801
pin_out 1, 1 dly=3                     ; 023: 50001809
pin_in r2, 0                           ; 024: 3a000000
push r2                                ; 025: 73000000
pin_out 1, 0 dly=3                     ; 026: 50001801
pin_out_byte 0x000 dly=3               ; 027: 50011800
pin_out_byte 0x002 dly=3               ; 028: 50011802
pin_out_byte 0x003 dly=3               ; 029: 50011803
halt                                   ; 030: f0000000
