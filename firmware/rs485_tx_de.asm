; RS-485 Half-Duplex TX with Automatic DE/RE Turnaround Envelope
; Pin 0: TXD (idle high), Pin 1: DE (high during frame, released cleanly after stop).
.lane 0
.clock_hz 60000000

    pin_set 0x01 [7]           ; TXD=1, DE=0
    pin_set 0x03 [15]          ; assert DE=1 lead-in
r4_next:
    btx_ne r4_go
    pin_set 0x03 [15]          ; stop hold before DE drop
    pin_set 0x01               ; release DE=0
    halt
r4_go:
    pull
    .timing_begin rs485_de_bit exact=20
    pin_set 0x02 [19]          ; start bit, DE=1
    .timing_end rs485_de_bit
    movl r1, 8
    loop_set r1, r4_end
    shift_out 1, 0 side 0x1 [9]
r4_end:
    nop            side 0x1 [9]
    pin_set 0x03 [19]          ; stop bit, DE=1
    jmp r4_next
