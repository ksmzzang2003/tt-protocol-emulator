; Chronos-7 TTA Flagship: modbus_rtu_rx
; 8N1 RX + native reflected CRC-16/0xA001 (12c/bit)
; Words: 30 / 256

crc_cfg 16, 1                          ; 000: c00000bf
movi r0, 0x001                         ; 001: 10000001
movh r0, 0xa0                          ; 002: 190100a0
crc_poly_lo r0                         ; 003: c1000000
movi r0, 0x0ff                         ; 004: 100000ff
movh r0, 0xff                          ; 005: 190100ff
crc_seed_lo r0                         ; 006: c1000002
movi r2, 0x006                         ; 007: 30000006
wait_edge 0, 1 dly=16                  ; 008: 90008008
movi r0, 0x000                         ; 009: 10000000
movi r3, 0x007                         ; 010: 40000007
shf_in 0 crc                           ; 011: b0000004
djnz 11 dly=10                         ; 012: 8001500b
shf_in 0 crc                           ; 013: b0000004
movi r3, 0x008                         ; 014: 40000008
loop 16, r3                            ; 015: e4000020
shr r0                                 ; 016: 19000000
push r0                                ; 017: 71000000
movi r1, 0x001                         ; 018: 20000001
mov r0, r2                             ; 019: 13000000
sub r2                                 ; 020: 36000000
ifnz jmp 8 dly=1                       ; 021: 80c00808
mov r2, crc                            ; 022: 3c000000
push r2                                ; 023: 73000000
mov r0, r2                             ; 024: 13000000
movi r3, 0x008                         ; 025: 40000008
shr r0                                 ; 026: 19000000
djnz 26 dly=1                          ; 027: 8001081a
push r0                                ; 028: 71000000
halt                                   ; 029: f0000000
