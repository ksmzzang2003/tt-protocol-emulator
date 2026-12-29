; UART 8N1 Auto-Baud RX — tracks ±3% clock drift (58..62 cyc/bit @ 60 MHz)
; Pin 2: RX (dedicated input ui_in[3..6] on chip).
; Protocol: first byte MUST be 0x55 sync byte (measures exact bit period via start falling -> bit0 rising).
; Streams decoded bytes to RX FIFO until TX FIFO byte-count exhausted (or 4 bytes if TX empty).
.lane 0
.clock_hz 60000000

    pull_rd r3                 ; byte count from TX FIFO (0 -> default 4)
    bnz got_cnt
    movl r3, 4
got_cnt:
    ; Measure exact 1-bit period from 0x55 sync byte: start(0) falling -> bit0(1) rising
    wait_edge 2, 1             ; falling edge of start bit
    wait_edge 2, 0             ; rising edge of bit 0 -> edge_delta = 1 bit period!
    mov r0, edge_delta         ; r0 = T_bit (e.g. 58, 60, or 62 cycles)
    movl r2, 1
    mov r1, r0
    shr r1, r2                 ; r1 = T_bit / 2 (half-bit sample offset)
    ; Skip remainder of 0x55 (8 data bits + 0.5 stop bit) so we wait cleanly on stop bit!
    sync_dl 0
    add_dl_r r1
    movl r2, 8
    loop_set r2, sync_skip_end
sync_skip_end:
    add_dl_r r0
    wait_at                    ; now at midpoint of 0x55 stop bit (high!)

rx_byte_loop:
    clr_isr
    wait_edge 2, 1             ; falling edge of start bit of next data byte
    sync_dl 0                  ; deadline = now
    add_dl_r r1                ; deadline = start + T_bit/2 (mid start bit)
    add_dl_r r0                ; deadline = start + 1.5*T_bit (mid bit 0!)
    movl r2, 8
    loop_set r2, rx_bit_end
    wait_at
    shift_in 1, 0, 2           ; sample pin 2 LSB-first into ISR
rx_bit_end:
    add_dl_r r0                ; advance deadline by exactly T_bit
    push                       ; push decoded byte to RX FIFO
    wait_at                    ; wait until midpoint of stop bit
    djnz r3, rx_byte_loop
    halt
