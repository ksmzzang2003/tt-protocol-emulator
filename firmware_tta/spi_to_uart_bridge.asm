; Chronos-7 TTA Flagship: spi_to_uart_bridge
; Multi-lane XBAR->UART live bridge
; Words: 14 / 256

pin_oe 0, 1                            ; 000: 60000008
pin_out 0, 1 dly=9                     ; 001: 50004808
movi r2, 0x004                         ; 002: 30000004
xbar_recv r0                           ; 003: 1b000001
movi r3, 0x008                         ; 004: 40000008
pin_out 0, 0 dly=9                     ; 005: 50004800
shf_out 0                              ; 006: a0000000
djnz 6 dly=8                           ; 007: 80014006
pin_out 0, 1 dly=9                     ; 008: 50004808
movi r1, 0x001                         ; 009: 20000001
mov r0, r2                             ; 010: 13000000
sub r2                                 ; 011: 36000000
ifnz jmp 3 dly=1                       ; 012: 80c00803
halt                                   ; 013: f0000000
