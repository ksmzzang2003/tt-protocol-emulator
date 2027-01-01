; Chronos-7 TTA Flagship: spi_master_m3
; Mode 3 (CPOL=1 CPHA=1) full-duplex TX+RX
; Words: 13 / 256

pin_oe_byte 0x007                      ; 000: 60010007
pin_out_byte 0x006                     ; 001: 50010006
pull r0                                ; 002: 1b000000
movi r3, 0x008                         ; 003: 40000008
pin_out_byte 0x002 dly=3               ; 004: 50011802
shf_out 0 msb side=0x0 dly=3           ; 005: a0201801
pin_out 1, 1 dly=3                     ; 006: 50001809
pin_in r1, 3                           ; 007: 2a000003
add r0                                 ; 008: 15000000
djnz 5 dly=1                           ; 009: 80010805
pin_out_byte 0x006                     ; 010: 50010006
push r0                                ; 011: 71000000
halt                                   ; 012: f0000000
