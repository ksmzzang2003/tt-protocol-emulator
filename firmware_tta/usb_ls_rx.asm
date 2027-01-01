; Chronos-7 TTA Flagship: usb_ls_rx
; NRZI decode + SE0 EOP check
; Words: 20 / 256

wait_edge 0, 2 dly=1                   ; 000: 90000810
movi r0, 0x000                         ; 001: 10000000
movi r3, 0x008                         ; 002: 40000008
shf_in 0                               ; 003: b0000000
djnz 3 dly=4                           ; 004: 80012003
movi r3, 0x008                         ; 005: 40000008
shr r0                                 ; 006: 19000000
djnz 6 dly=1                           ; 007: 80010806
mov r1, r0                             ; 008: 21000000
shl r0                                 ; 009: 19000001
xor r0                                 ; 010: 17000000
movi r1, 0x0ff                         ; 011: 200000ff
xor r0                                 ; 012: 17000000
and r0                                 ; 013: 18000000
push r0                                ; 014: 71000000
pin_in_byte r0                         ; 015: 1a010000
movi r1, 0x003                         ; 016: 20000003
and r0                                 ; 017: 18000000
push r0                                ; 018: 71000000
halt                                   ; 019: f0000000
