; Chronos-7 TTA Flagship: eth_10base_t_rx
; 10 Mbps Manchester RX + IEEE CRC-32
; Words: 43 / 256

crc_cfg 32, 1                          ; 000: c00000ff
movi r0, 0x020                         ; 001: 10000020
movh r0, 0x83                          ; 002: 19010083
crc_poly_lo r0                         ; 003: c1000000
movi r0, 0x0b8                         ; 004: 100000b8
movh r0, 0xed                          ; 005: 190100ed
crc_poly_hi r0                         ; 006: c1000001
movi r0, 0x0ff                         ; 007: 100000ff
movh r0, 0xff                          ; 008: 190100ff
crc_seed_lo r0                         ; 009: c1000002
crc_seed_hi r0                         ; 010: c1010002
movi r2, 0x004                         ; 011: 30000004
movi r0, 0x000                         ; 012: 10000000
wait_edge 0, 2 dly=1                   ; 013: 90000810
loop 24, r2                            ; 014: e3000030
shf_in 0 msb crc dly=5                 ; 015: b0002805
shf_in 0 msb crc dly=5                 ; 016: b0002805
shf_in 0 msb crc dly=5                 ; 017: b0002805
shf_in 0 msb crc dly=5                 ; 018: b0002805
shf_in 0 msb crc dly=5                 ; 019: b0002805
shf_in 0 msb crc dly=5                 ; 020: b0002805
shf_in 0 msb crc dly=5                 ; 021: b0002805
shf_in 0 msb crc                       ; 022: b0000005
push r0 dly=3                          ; 023: 71001800
movi r0, 0x000                         ; 024: 10000000
movi r0, 0x0ff                         ; 025: 100000ff
movh r0, 0xff                          ; 026: 190100ff
mov r1, r0                             ; 027: 21000000
mov r0, crc                            ; 028: 1c000000
xor r0                                 ; 029: 17000000
push r0                                ; 030: 71000000
movi r3, 0x008                         ; 031: 40000008
shr r0                                 ; 032: 19000000
djnz 32 dly=1                          ; 033: 80010820
push r0                                ; 034: 71000000
tta dst=r0 src=crc imm=0x001           ; 035: 1c000001
xor r0                                 ; 036: 17000000
push r0                                ; 037: 71000000
movi r3, 0x008                         ; 038: 40000008
shr r0                                 ; 039: 19000000
djnz 39 dly=1                          ; 040: 80010827
push r0                                ; 041: 71000000
halt                                   ; 042: f0000000
