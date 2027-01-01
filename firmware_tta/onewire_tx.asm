; Chronos-7 TTA Flagship: onewire_tx
; HW OD slots + native reflected CRC-8/0x8C
; Words: 27 / 256

od_cfg 0x01                            ; 000: d0000005
pin_oe 0, 1                            ; 001: 60000008
pin_out 0, 1 dly=4                     ; 002: 50002008
crc_cfg 8, 1                           ; 003: c000009f
crc_poly_lo 0x08c                      ; 004: c0000230
crc_seed_lo 0x000                      ; 005: c0000002
pin_out 0, 0 dly=23                    ; 006: 5000b800
pin_out 0, 1 dly=15                    ; 007: 50007808
movi r2, 0x002                         ; 008: 30000002
pull r0                                ; 009: 1b000000
movi r3, 0x008                         ; 010: 40000008
pin_out 0, 0 dly=3                     ; 011: 50001800
shf_out 0 crc dly=11                   ; 012: a0005804
pin_out 0, 1 dly=3                     ; 013: 50001808
djnz 11 dly=1                          ; 014: 8001080b
movi r1, 0x001                         ; 015: 20000001
mov r0, r2                             ; 016: 13000000
sub r2                                 ; 017: 36000000
ifnz jmp 9 dly=1                       ; 018: 80c00809
mov r0, crc                            ; 019: 1c000000
push r0                                ; 020: 71000000
movi r3, 0x008                         ; 021: 40000008
pin_out 0, 0 dly=3                     ; 022: 50001800
shf_out 0 dly=11                       ; 023: a0005800
pin_out 0, 1 dly=3                     ; 024: 50001808
djnz 22 dly=1                          ; 025: 80010816
halt                                   ; 026: f0000000
