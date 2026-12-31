; FlySky i-BUS RC Telemetry TX — 8N1 + 16-bit Inverted Additive Checksum
; Pin 0: TX (idle high). Appends (0xFFFF - sum) little-endian 16-bit checksum.
.lane 2
.clock_hz 60000000

    pin_set 1 [7]
    movl r2, 0xFF
    movh r2, 0xFF
ib_n:
    btx_ne ib_g
    ; Append 2-byte checksum
    mov osr, r2
    call ib_tx
    movl r0, 8
    shr r2, r0
    mov osr, r2
    call ib_tx
    pin_set 1
    halt
ib_g:
    pull
    mov r0, osr
    sub r2, r0
    call ib_tx
    jmp ib_n
ib_tx:
    .timing_begin ibus_bit exact=20
    pin_set 0 [19]
    .timing_end ibus_bit
    movl r1, 8
    loop_set r1, ib_e
    shift_out 1, 0 [9]
ib_e:
    nop [9]
    pin_set 1 [19]
    ret
