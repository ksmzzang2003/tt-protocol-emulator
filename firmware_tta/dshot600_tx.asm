; Chronos-7 TTA Flagship: dshot600_tx
; Real 60 MHz 38c/75c T0H/T1H (600 kbps)
; Words: 29 / 256

pin_oe 0, 1                            ; 000: 60000008
pin_out 0, 0                           ; 001: 50000000
pull r0                                ; 002: 1b000000
movi r3, 0x008                         ; 003: 40000008
shl r0                                 ; 004: 19000001
djnz 4 dly=1                           ; 005: 80010804
pull r1                                ; 006: 2b000000
add r0                                 ; 007: 15000000
movi r3, 0x010                         ; 008: 40000010
mov r2, r0                             ; 009: 31000000
movi r0, 0x000                         ; 010: 10000000
movh r0, 0x80                          ; 011: 19010080
mov r1, r0                             ; 012: 21000000
mov r0, r2                             ; 013: 13000000
and r0                                 ; 014: 18000000
ifnz jmp 20 dly=1                      ; 015: 80c00814
pin_out 0, 1 dly=18                    ; 016: 50009008
pin_out 0, 1 dly=18                    ; 017: 50009008
pin_out 0, 0 dly=30                    ; 018: 5000f000
jmp 24 dly=1                           ; 019: 80000818
pin_out 0, 1 dly=24                    ; 020: 5000c008
pin_out 0, 1 dly=24                    ; 021: 5000c008
pin_out 0, 1 dly=24                    ; 022: 5000c008
pin_out 0, 0 dly=24                    ; 023: 5000c000
mov r0, r2                             ; 024: 13000000
shl r0                                 ; 025: 19000001
djnz 9 dly=1                           ; 026: 80010809
pin_out 0, 0 dly=10                    ; 027: 50005000
halt                                   ; 028: f0000000
