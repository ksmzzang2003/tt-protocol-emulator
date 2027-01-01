; Chronos-7 TTA Flagship: can_node_od
; HW Open-Drain CAN 2.0A + HW CRC-15 0x4599
; Words: 41 / 256

od_cfg 0x01                            ; 000: d0000005
pin_oe 0, 1                            ; 001: 60000008
pin_out 0, 1 dly=3                     ; 002: 50001808
crc_cfg 15, 0                          ; 003: c000003b
movi r0, 0x099                         ; 004: 10000099
movh r0, 0x45                          ; 005: 19010045
crc_poly_lo r0                         ; 006: c1000000
crc_seed_lo 0x000                      ; 007: c0000002
pin_out 0, 0 dly=3                     ; 008: 50001800
crc_step 0                             ; 009: c0010003
movi r2, 0x003                         ; 010: 30000003
pull r0                                ; 011: 1b000000
movi r3, 0x008                         ; 012: 40000008
shf_out 0 msb crc                      ; 013: a0000005
djnz 13 dly=2                          ; 014: 8001100d
movi r1, 0x001                         ; 015: 20000001
mov r0, r2                             ; 016: 13000000
sub r2                                 ; 017: 36000000
ifnz jmp 11 dly=1                      ; 018: 80c0080b
mov r0, crc                            ; 019: 1c000000
movi r3, 0x007                         ; 020: 40000007
shr r0                                 ; 021: 19000000
djnz 21 dly=1                          ; 022: 80010815
movi r3, 0x007                         ; 023: 40000007
shf_out 0 msb                          ; 024: a0000001
djnz 24 dly=2                          ; 025: 80011018
mov r0, crc                            ; 026: 1c000000
movi r3, 0x008                         ; 027: 40000008
shf_out 0 msb                          ; 028: a0000001
djnz 28 dly=2                          ; 029: 8001101c
movi r3, 0x00a                         ; 030: 4000000a
pin_out 0, 1                           ; 031: 50000008
djnz 31 dly=2                          ; 032: 8001101f
mov r2, crc                            ; 033: 3c000000
push r2                                ; 034: 73000000
mov r0, r2                             ; 035: 13000000
movi r3, 0x008                         ; 036: 40000008
shr r0                                 ; 037: 19000000
djnz 37 dly=1                          ; 038: 80010825
push r0                                ; 039: 71000000
halt                                   ; 040: f0000000
