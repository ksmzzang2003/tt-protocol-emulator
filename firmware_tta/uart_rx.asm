; Chronos-7 TTA Flagship: uart_rx
; 8N1 LSB-first start-edge + mid-bit RX (12c/bit)
; Words: 16 / 256

movi r2, 0x004                         ; 000: 30000004
wait_edge 0, 1 dly=16                  ; 001: 90008008
movi r0, 0x000                         ; 002: 10000000
movi r3, 0x007                         ; 003: 40000007
shf_in 0                               ; 004: b0000000
djnz 4 dly=10                          ; 005: 80015004
shf_in 0                               ; 006: b0000000
movi r3, 0x008                         ; 007: 40000008
loop 9, r3                             ; 008: e4000012
shr r0                                 ; 009: 19000000
push r0                                ; 010: 71000000
movi r1, 0x001                         ; 011: 20000001
mov r0, r2                             ; 012: 13000000
sub r2                                 ; 013: 36000000
ifnz jmp 1 dly=1                       ; 014: 80c00801
halt                                   ; 015: f0000000
