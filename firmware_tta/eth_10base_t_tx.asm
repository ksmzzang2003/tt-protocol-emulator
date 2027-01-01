; Chronos-7 TTA Flagship: eth_10base_t_tx
; 0-jitter 6c/bit 10 Mbps Manchester UDP + IEEE CRC-32
; Words: 82 / 256

pin_oe_byte 0x001                      ; 000: 60010001
crc_cfg 32, 1                          ; 001: c00000ff
movi r0, 0x020                         ; 002: 10000020
movh r0, 0x83                          ; 003: 19010083
crc_poly_lo r0                         ; 004: c1000000
movi r0, 0x0b8                         ; 005: 100000b8
movh r0, 0xed                          ; 006: 190100ed
crc_poly_hi r0                         ; 007: c1000001
movi r0, 0x0ff                         ; 008: 100000ff
movh r0, 0xff                          ; 009: 190100ff
crc_seed_lo r0                         ; 010: c1000002
crc_seed_hi r0                         ; 011: c1010002
movi r1, 0x001                         ; 012: 20000001
movi r2, 0x03c                         ; 013: 3000003c
pull r0                                ; 014: 1b000000
movi r3, 0x01f                         ; 015: 4000001f
loop 20, r3                            ; 016: e4000028
pin_out 0, 0 dly=2                     ; 017: 50001000
pin_out 0, 1 dly=2                     ; 018: 50001008
pin_out 0, 1 dly=2                     ; 019: 50001008
pin_out 0, 0 dly=2                     ; 020: 50001000
pin_out 0, 0 dly=2                     ; 021: 50001000
pin_out 0, 1 dly=2                     ; 022: 50001008
pin_out 0, 0 dly=2                     ; 023: 50001000
pin_out 0, 1 dly=1                     ; 024: 50000808
loop 57, r2                            ; 025: e3000072
pin_out 0, xor                         ; 026: 57000000
crc_step r0 dly=1                      ; 027: c1010803
pin_out 0, r0                          ; 028: 51000000
shr r0 dly=1                           ; 029: 19000800
pin_out 0, xor                         ; 030: 57000000
crc_step r0 dly=1                      ; 031: c1010803
pin_out 0, r0                          ; 032: 51000000
shr r0 dly=1                           ; 033: 19000800
pin_out 0, xor                         ; 034: 57000000
crc_step r0 dly=1                      ; 035: c1010803
pin_out 0, r0                          ; 036: 51000000
shr r0 dly=1                           ; 037: 19000800
pin_out 0, xor                         ; 038: 57000000
crc_step r0 dly=1                      ; 039: c1010803
pin_out 0, r0                          ; 040: 51000000
shr r0 dly=1                           ; 041: 19000800
pin_out 0, xor                         ; 042: 57000000
crc_step r0 dly=1                      ; 043: c1010803
pin_out 0, r0                          ; 044: 51000000
shr r0 dly=1                           ; 045: 19000800
pin_out 0, xor                         ; 046: 57000000
crc_step r0 dly=1                      ; 047: c1010803
pin_out 0, r0                          ; 048: 51000000
shr r0 dly=1                           ; 049: 19000800
pin_out 0, xor                         ; 050: 57000000
crc_step r0 dly=1                      ; 051: c1010803
pin_out 0, r0                          ; 052: 51000000
shr r0 dly=1                           ; 053: 19000800
pin_out 0, xor                         ; 054: 57000000
crc_step r0 dly=1                      ; 055: c1010803
pin_out 0, r0                          ; 056: 51000000
pull_nb r0 dly=1                       ; 057: 1b000802
movi r0, 0x0ff                         ; 058: 100000ff
movh r0, 0xff                          ; 059: 190100ff
mov r1, r0                             ; 060: 21000000
mov r0, crc                            ; 061: 1c000000
xor r0                                 ; 062: 17000000
movi r1, 0x001                         ; 063: 20000001
movi r3, 0x010                         ; 064: 40000010
loop 68, r3                            ; 065: e4000088
pin_out 0, xor dly=2                   ; 066: 57001000
pin_out 0, r0 dly=1                    ; 067: 51000800
shr r0                                 ; 068: 19000000
movi r0, 0x0ff                         ; 069: 100000ff
movh r0, 0xff                          ; 070: 190100ff
mov r1, r0                             ; 071: 21000000
tta dst=r0 src=crc imm=0x001           ; 072: 1c000001
xor r0                                 ; 073: 17000000
movi r1, 0x001                         ; 074: 20000001
movi r3, 0x010                         ; 075: 40000010
loop 79, r3                            ; 076: e400009e
pin_out 0, xor dly=2                   ; 077: 57001000
pin_out 0, r0 dly=1                    ; 078: 51000800
shr r0                                 ; 079: 19000000
pin_out 0, 0 dly=6                     ; 080: 50003000
halt                                   ; 081: f0000000
