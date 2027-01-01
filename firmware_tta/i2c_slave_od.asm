; Chronos-7 TTA Flagship: i2c_slave_od
; HW OD START detect + addr ACK + data RX
; Words: 33 / 256

od_cfg 0x03                            ; 000: d000000d
pin_oe_byte 0x003                      ; 001: 60010003
pin_out_byte 0x003                     ; 002: 50010003
wait_edge 0, 1                         ; 003: 90000008
pin_in r0, 1                           ; 004: 1a000001
movi r1, 0x001                         ; 005: 20000001
and r0                                 ; 006: 18000000
ifz jmp 3 dly=1                        ; 007: 80800803
movi r0, 0x000                         ; 008: 10000000
movi r3, 0x008                         ; 009: 40000008
wait_edge 1, 0                         ; 010: 90000001
shf_in 0 msb                           ; 011: b0000001
djnz 10 dly=1                          ; 012: 8001080a
push r0                                ; 013: 71000000
movi r1, 0x084                         ; 014: 20000084
xor r0                                 ; 015: 17000000
wait_edge 1, 1                         ; 016: 90000009
ifz pin_out 0, 0                       ; 017: 50800000
wait_edge 1, 0                         ; 018: 90000001
wait_edge 1, 1                         ; 019: 90000009
pin_out 0, 1                           ; 020: 50000008
movi r0, 0x000                         ; 021: 10000000
movi r3, 0x008                         ; 022: 40000008
wait_edge 1, 0                         ; 023: 90000001
shf_in 0 msb                           ; 024: b0000001
djnz 23 dly=1                          ; 025: 80010817
push r0                                ; 026: 71000000
wait_edge 1, 1                         ; 027: 90000009
pin_out 0, 0                           ; 028: 50000000
wait_edge 1, 0                         ; 029: 90000001
wait_edge 1, 1                         ; 030: 90000009
pin_out 0, 1                           ; 031: 50000008
halt                                   ; 032: f0000000
