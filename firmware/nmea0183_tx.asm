; NMEA 0183 Marine GPS Sentence TX — 8N1 with XOR Checksum appended
; Pin 0: TX (idle high). Streams TX FIFO bytes then appends XOR checksum byte.
.lane 0
.clock_hz 60000000

    pin_set 1 [7]
    movl r2, 0                 ; running XOR checksum
nm_n:
    btx_ne nm_g
    ; Append computed XOR checksum byte
    mov osr, r2
    call nm_tx
    pin_set 1
    halt
nm_g:
    pull
    mov r0, osr
    xor r2, r0
    call nm_tx
    jmp nm_n
nm_tx:
    .timing_begin nmea0183_bit exact=20
    pin_set 0 [19]
    .timing_end nmea0183_bit
    movl r1, 8
    loop_set r1, nm_e
    shift_out 1, 0 [9]
nm_e:
    nop [9]
    pin_set 1 [19]
    ret
