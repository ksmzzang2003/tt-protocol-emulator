; Chronos-7 TTA Flagship: uart_tx
; 8N1 TX FIFO stream (exact 10c/bit)
; Words: 13 / 256

pin_oe 0, 1                            ; 000: 60000008
pin_out 0, 1 dly=9                     ; 001: 50004808
pull r0                                ; 002: 1b000000
movi r3, 0x008                         ; 003: 40000008
pin_out 0, 0 dly=9                     ; 004: 50004800
shf_out 0                              ; 005: a0000000
djnz 5 dly=8                           ; 006: 80014005
pin_out 0, 1 dly=9                     ; 007: 50004808
movi r1, 0x001                         ; 008: 20000001
mov r0, stat                           ; 009: 1f000000
and r0                                 ; 010: 18000000
ifz jmp 2 dly=1                        ; 011: 80800802
halt                                   ; 012: f0000000
