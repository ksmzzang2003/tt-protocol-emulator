; JEDEC SPI Flash Read (0x03) — CS_N + 0x03 + 24-bit Addr + N-byte RX Stream
; Pin 0: MOSI, Pin 1 (side-set): SCLK, Pin 2: MISO, Pin 3: CS_N (active low)
; TX FIFO: [addr2] [addr1] [addr0] [n_bytes]
.lane 4
.clock_hz 60000000

    pin_set 0x08 [7]           ; CS_N high
    pin_set 0x00 [3]           ; assert CS_N low
    ; Opcode 0x03
    osr_imm 0x03
    call sf_tx_byte
    ; 24-bit address
    movl r3, 3
sf_addr:
    pull
    call sf_tx_byte
    djnz r3, sf_addr
    ; Read N bytes
    pull_rd r3
    bnz sf_rd_loop
    movl r3, 2
sf_rd_loop:
    clr_isr
    movl r1, 8
    loop_set r1, sf_rx_end
    nop            side 0x0 [1]
sf_rx_end:
    shift_in 1, 1, 2 side 0x1 [1]
    push
    djnz r3, sf_rd_loop
    pin_set 0x08
    halt

sf_tx_byte:
    movl r1, 8
    loop_set r1, sf_tx_end
    .timing_begin spi_flash_bit exact=4
    shift_out 1, 1 side 0x0 [1]
sf_tx_end:
    nop            side 0x1 [1]
    .timing_end spi_flash_bit
    ret
