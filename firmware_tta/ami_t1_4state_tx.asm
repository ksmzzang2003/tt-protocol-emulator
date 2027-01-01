; Chronos-7 TTA Flagship: ami_t1_4state_tx
; 4-state Mealy T1 Bipolar AMI LUT16=0x3CAA
; Words: 11 / 256

pin_oe_byte 0x003                      ; 000: 60010003
movi r0, 0x0aa                         ; 001: 100000aa
movh r0, 0x3c                          ; 002: 1901003c
lut_cfg r0                             ; 003: d1000000
pull r0                                ; 004: 1b000000
movi r3, 0x008                         ; 005: 40000008
shf_out 0 msb line                     ; 006: a0000003
mov r2, line                           ; 007: 3d000000
push r2                                ; 008: 73000000
djnz 6 dly=1                           ; 009: 80010806
halt                                   ; 010: f0000000
