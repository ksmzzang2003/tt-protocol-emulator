; Chronos-7 TTA Flagship: deglitch_rx
; 0-bubble 1w loop Maj3 LUT16=0xAAE8
; Words: 9 / 256

movi r0, 0x0e8                         ; 000: 100000e8
movh r0, 0xaa                          ; 001: 190100aa
lut_cfg r0                             ; 002: d1000000
movi r0, 0x000                         ; 003: 10000000
movi r3, 0x008                         ; 004: 40000008
loop 6, r3                             ; 005: e400000c
shf_in 0 msb line                      ; 006: b0000003
push r0                                ; 007: 71000000
halt                                   ; 008: f0000000
