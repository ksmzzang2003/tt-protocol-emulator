; SD Card SPI-Mode 48-Bit Command TX + Inline Hardware CRC-7 (poly=0x09)
; Pin 0: MOSI, Pin 1 (side-set): SCLK (8 cyc/bit exact @ 60 MHz = 7.5 MHz!).
; TX FIFO: [cmd (0x40|idx)] [arg3] [arg2] [arg1] [arg0] -> appends (CRC7 << 1) | 1!
.lane 0
.clock_hz 60000000

    pin_set 0x01 [7]
    ; CRC-7: poly = x^7 + x^3 + 1 (0x09), seed = 0, width = 7
    movl r0, 0x09
    crc_poly_lo r0
    movl r0, 0x00
    crc_seed_lo r0
    crc_cfg 7, 0

    movl r3, 5
sd_cmd_loop:
    pull
    movl r1, 8
    loop_set r1, sd_bit_end
    .timing_begin sd_spi_bit exact=8
    shift_out_raw_crc 1 side 0x0 [3] ; 4 cyc: MSB out + inline CRC-7, SCLK=0
sd_bit_end:
    nop                 side 0x1 [3] ; 4 cyc: SCLK=1 -> 8 cyc/bit exact!
    .timing_end sd_spi_bit
    djnz r3, sd_cmd_loop

    ; Send trailer byte: (crc7 << 1) | 1
    crc_rd_lo r0
    add r0, r0
    ori r0, 1
    mov osr, r0
    push_rs r0                 ; expose computed CRC-7 trailer byte for easy check
    movl r1, 8
    loop_set r1, sd_crc_end
    shift_out 1, 1 side 0x0 [3]
sd_crc_end:
    nop            side 0x1 [3]
    pin_set 0x01
    halt
