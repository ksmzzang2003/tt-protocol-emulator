; Chronos-7 TTA Flagship: jtag_tap_shift
; IEEE 1149.1 TAP walk + TDI/TDO shift
; Words: 36 / 256

pin_oe_byte 0x007                      ; 000: 60010007
pin_out_byte 0x000                     ; 001: 50010000
pin_out_byte 0x004 dly=3               ; 002: 50011804
pin_out_byte 0x006 dly=3               ; 003: 50011806
pin_out_byte 0x004 dly=3               ; 004: 50011804
pin_out_byte 0x006 dly=3               ; 005: 50011806
pin_out_byte 0x004 dly=3               ; 006: 50011804
pin_out_byte 0x006 dly=3               ; 007: 50011806
pin_out_byte 0x004 dly=3               ; 008: 50011804
pin_out_byte 0x006 dly=3               ; 009: 50011806
pin_out_byte 0x004 dly=3               ; 010: 50011804
pin_out_byte 0x006 dly=3               ; 011: 50011806
pin_out_byte 0x000 dly=3               ; 012: 50011800
pin_out_byte 0x002 dly=3               ; 013: 50011802
pin_out_byte 0x004 dly=3               ; 014: 50011804
pin_out_byte 0x006 dly=3               ; 015: 50011806
pin_out_byte 0x000 dly=3               ; 016: 50011800
pin_out_byte 0x002 dly=3               ; 017: 50011802
pin_out_byte 0x000 dly=3               ; 018: 50011800
pin_out_byte 0x002 dly=3               ; 019: 50011802
pull r0                                ; 020: 1b000000
movi r2, 0x000                         ; 021: 30000000
movi r3, 0x008                         ; 022: 40000008
shf_out 0 side=0x0 dly=3               ; 023: a0201800
pin_out 1, 1 dly=3                     ; 024: 50001809
pin_out 1, 1 dly=3                     ; 025: 50001809
pin_in r1, 3                           ; 026: 2a000003
push r1                                ; 027: 72000000
djnz 23 dly=1                          ; 028: 80010817
pin_out_byte 0x004 dly=3               ; 029: 50011804
pin_out_byte 0x006 dly=3               ; 030: 50011806
pin_out_byte 0x004 dly=3               ; 031: 50011804
pin_out_byte 0x006 dly=3               ; 032: 50011806
pin_out_byte 0x000 dly=3               ; 033: 50011800
pin_out_byte 0x002 dly=3               ; 034: 50011802
halt                                   ; 035: f0000000
