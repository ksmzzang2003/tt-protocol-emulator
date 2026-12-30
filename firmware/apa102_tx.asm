; APA102 / DotStar 2-Wire RGB LED TX — 32b Start Frame + LED Frames + 32b End Frame
; Pin 0: MOSI/DATA, Pin 1 (side-set): SCLK (4 cyc/bit exact @ 60 MHz = 15 Mbps!)
; TX FIFO: [brightness] [blue] [green] [red]
.lane 2
.clock_hz 60000000

    pin_set 0x00 [3]
    ; 32-bit Start Frame (0x00000000)
    movl r3, 4
apa_st:
    osr_imm 0x00
    call apa_tx_byte
    djnz r3, apa_st

    ; Stream all LED bytes from TX FIFO
apa_data:
    btx_ne apa_have
    jmp apa_end
apa_have:
    pull
    call apa_tx_byte
    jmp apa_data

    ; 32-bit End Frame (0xFFFFFFFF)
apa_end:
    movl r3, 4
apa_el:
    osr_imm 0xFF
    call apa_tx_byte
    djnz r3, apa_el
    pin_set 0x00
    halt

apa_tx_byte:
    movl r1, 8
    loop_set r1, apa_bit_end
    .timing_begin apa102_bit exact=4
    shift_out 1, 1 side 0x0 [1] ; 2 cyc: data setup, CLK=0
apa_bit_end:
    nop            side 0x1 [1] ; 2 cyc: CLK=1 -> 4 cyc/bit exact (15 Mbps)!
    .timing_end apa102_bit
    ret
