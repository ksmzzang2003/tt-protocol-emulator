; Chronos-7 TTA Flagship: modbus_rtu_tx
; Native reflected CRC-16/0xA001 = 0x0bc4
; Words: 39 / 256

pin_oe 0, 1                            ; 000: 60000008
pin_out 0, 1 dly=3                     ; 001: 50001808
crc_cfg 16, 1                          ; 002: c00000bf
movi r0, 0x001                         ; 003: 10000001
movh r0, 0xa0                          ; 004: 190100a0
crc_poly_lo r0                         ; 005: c1000000
movi r0, 0x0ff                         ; 006: 100000ff
movh r0, 0xff                          ; 007: 190100ff
crc_seed_lo r0                         ; 008: c1000002
movi r1, 0x001                         ; 009: 20000001
mov r0, stat                           ; 010: 1f000000
and r0                                 ; 011: 18000000
ifnz jmp 20 dly=1                      ; 012: 80c00814
pull r0                                ; 013: 1b000000
movi r3, 0x008                         ; 014: 40000008
pin_out 0, 0 dly=3                     ; 015: 50001800
shf_out 0 crc                          ; 016: a0000004
djnz 16 dly=2                          ; 017: 80011010
pin_out 0, 1 dly=3                     ; 018: 50001808
jmp 9 dly=1                            ; 019: 80000809
mov r2, crc                            ; 020: 3c000000
mov r0, r2                             ; 021: 13000000
movi r3, 0x008                         ; 022: 40000008
pin_out 0, 0 dly=3                     ; 023: 50001800
shf_out 0                              ; 024: a0000000
djnz 24 dly=2                          ; 025: 80011018
pin_out 0, 1 dly=3                     ; 026: 50001808
push r2                                ; 027: 73000000
mov r0, r2                             ; 028: 13000000
movi r3, 0x008                         ; 029: 40000008
shr r0                                 ; 030: 19000000
djnz 30 dly=1                          ; 031: 8001081e
push r0                                ; 032: 71000000
movi r3, 0x008                         ; 033: 40000008
pin_out 0, 0 dly=3                     ; 034: 50001800
shf_out 0                              ; 035: a0000000
djnz 35 dly=2                          ; 036: 80011023
pin_out 0, 1 dly=3                     ; 037: 50001808
halt                                   ; 038: f0000000
