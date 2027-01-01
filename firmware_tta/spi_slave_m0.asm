; Chronos-7 TTA Flagship: spi_slave_m0
; External SCK/CS_N full-duplex slave
; Words: 13 / 256

pin_oe 3, 1                            ; 000: 6000000b
pull r0                                ; 001: 1b000000
wait_pin 2, 0                          ; 002: 90000102
movi r3, 0x008                         ; 003: 40000008
shf_out 3 msb                          ; 004: a0000031
wait_edge 1, 0                         ; 005: 90000001
pin_in r1, 0                           ; 006: 2a000000
add r0                                 ; 007: 15000000
wait_edge 1, 1                         ; 008: 90000009
djnz 4 dly=1                           ; 009: 80010804
push r0                                ; 010: 71000000
pin_oe 3, 0                            ; 011: 60000003
halt                                   ; 012: f0000000
