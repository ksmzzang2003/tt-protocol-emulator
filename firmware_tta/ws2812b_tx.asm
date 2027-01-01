; Chronos-7 TTA Flagship: ws2812b_tx
; Real 60 MHz 24c/48c T0H/T1H (800 kHz)
; Words: 24 / 256

pin_oe 0, 1                            ; 000: 60000008
pin_out 0, 0                           ; 001: 50000000
movi r1, 0x001                         ; 002: 20000001
mov r0, stat                           ; 003: 1f000000
and r0                                 ; 004: 18000000
ifnz jmp 22 dly=1                      ; 005: 80c00816
pull r0                                ; 006: 1b000000
movi r3, 0x008                         ; 007: 40000008
mov r2, r0                             ; 008: 31000000
movi r1, 0x080                         ; 009: 20000080
and r0                                 ; 010: 18000000
ifnz jmp 15 dly=1                      ; 011: 80c0080f
pin_out 0, 1 dly=23                    ; 012: 5000b808
pin_out 0, 0 dly=25                    ; 013: 5000c800
jmp 18 dly=1                           ; 014: 80000812
pin_out 0, 1 dly=23                    ; 015: 5000b808
pin_out 0, 1 dly=23                    ; 016: 5000b808
pin_out 0, 0 dly=26                    ; 017: 5000d000
mov r0, r2                             ; 018: 13000000
shl r0                                 ; 019: 19000001
djnz 8 dly=1                           ; 020: 80010808
jmp 2 dly=1                            ; 021: 80000802
pin_out 0, 0 dly=31                    ; 022: 5000f800
halt                                   ; 023: f0000000
