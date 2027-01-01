; Chronos-7 TTA Flagship: swd_dp_read
; ARM SWD request + turnaround + ACK + data
; Words: 41 / 256

pin_oe_byte 0x003                      ; 000: 60010003
pin_out_byte 0x000                     ; 001: 50010000
pull r0                                ; 002: 1b000000
movi r3, 0x008                         ; 003: 40000008
shf_out 0 side=0x0 dly=3               ; 004: a0201800
pin_out 1, 1 dly=3                     ; 005: 50001809
djnz 4 dly=1                           ; 006: 80010804
pin_oe 0, 0                            ; 007: 60000000
pin_out 1, 0 dly=3                     ; 008: 50001801
pin_out 1, 1 dly=3                     ; 009: 50001809
movi r0, 0x000                         ; 010: 10000000
movi r3, 0x003                         ; 011: 40000003
pin_out 1, 0 dly=3                     ; 012: 50001801
shf_in 0                               ; 013: b0000000
pin_out 1, 1 dly=3                     ; 014: 50001809
djnz 12 dly=1                          ; 015: 8001080c
movi r3, 0x00d                         ; 016: 4000000d
shr r0                                 ; 017: 19000000
djnz 17 dly=1                          ; 018: 80010811
push r0                                ; 019: 71000000
movi r0, 0x000                         ; 020: 10000000
movi r3, 0x008                         ; 021: 40000008
pin_out 1, 0 dly=3                     ; 022: 50001801
shf_in 0                               ; 023: b0000000
pin_out 1, 1 dly=3                     ; 024: 50001809
djnz 22 dly=1                          ; 025: 80010816
movi r3, 0x008                         ; 026: 40000008
shr r0                                 ; 027: 19000000
djnz 27 dly=1                          ; 028: 8001081b
push r0                                ; 029: 71000000
movi r0, 0x000                         ; 030: 10000000
movi r3, 0x008                         ; 031: 40000008
pin_out 1, 0 dly=3                     ; 032: 50001801
shf_in 0                               ; 033: b0000000
pin_out 1, 1 dly=3                     ; 034: 50001809
djnz 32 dly=1                          ; 035: 80010820
movi r3, 0x008                         ; 036: 40000008
shr r0                                 ; 037: 19000000
djnz 37 dly=1                          ; 038: 80010825
push r0                                ; 039: 71000000
halt                                   ; 040: f0000000
