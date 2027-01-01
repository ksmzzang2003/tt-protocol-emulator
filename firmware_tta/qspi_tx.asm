; Chronos-7 TTA Flagship: qspi_tx
; 4-bit nibble-wide quad SPI TX
; Words: 22 / 256

pin_oe_byte 0x03f                      ; 000: 6001003f
pin_out_byte 0x020                     ; 001: 50010020
movi r2, 0x002                         ; 002: 30000002
pin_out 5, 0 dly=3                     ; 003: 50001805
pull r0                                ; 004: 1b000000
mov r1, r0                             ; 005: 21000000
movi r3, 0x004                         ; 006: 40000004
shr r0                                 ; 007: 19000000
djnz 7 dly=1                           ; 008: 80010807
pin_out_byte r0 dly=3                  ; 009: 51011800
pin_out 4, 1 dly=3                     ; 010: 5000180c
mov r0, r1                             ; 011: 12000000
movi r1, 0x00f                         ; 012: 2000000f
and r0                                 ; 013: 18000000
pin_out_byte r0 dly=3                  ; 014: 51011800
pin_out 4, 1 dly=3                     ; 015: 5000180c
movi r1, 0x001                         ; 016: 20000001
mov r0, r2                             ; 017: 13000000
sub r2                                 ; 018: 36000000
ifnz jmp 4 dly=1                       ; 019: 80c00804
pin_out_byte 0x020                     ; 020: 50010020
halt                                   ; 021: f0000000
