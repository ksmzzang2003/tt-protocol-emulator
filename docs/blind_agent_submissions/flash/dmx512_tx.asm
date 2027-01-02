; dmx512_tx — DMX512 transmitter on Lane 0 (pin 0 = TX, push-pull, idle HIGH)
; Sends 5 bytes from TX FIFO in 8N2 format at 10 cycles/bit.

start:
    pin_out 0, 1            ; 1c: preset pin 0 HIGH before enabling output
    pin_oe_byte 0x01 dly=4  ; 5c: enable push-pull on pin 0, idle HIGH (>= 4c)

    ; BREAK: drive pin 0 LOW for 96 cycles (>= 88c required)
    pin_out 0, 0 dly=14     ; 15c LOW
    movi r3, 8              ; 1c LOW
brk_lp:
    djnz brk_lp dly=9       ; 8 * 10c = 80c LOW (total BREAK = 96c)

    ; MAB (Mark After Break): drive pin 0 HIGH for 12 cycles (>= 8c required)
    pin_out 0, 1 dly=9      ; 10c HIGH
    movi r3, 5              ; 1c HIGH (5 bytes to transmit)

    ; Send 5 bytes in 8N2 @ 10 cycles/bit
byte_lp:
    pull r0                 ; 1c HIGH (12th cycle of MAB, or 20th cycle of prev stop bits)
    pin_out 0, 0 dly=9      ; 10c LOW: start bit
    shf_out 0 lsb dly=9     ; 10c: data bit 0
    shf_out 0 lsb dly=9     ; 10c: data bit 1
    shf_out 0 lsb dly=9     ; 10c: data bit 2
    shf_out 0 lsb dly=9     ; 10c: data bit 3
    shf_out 0 lsb dly=9     ; 10c: data bit 4
    shf_out 0 lsb dly=9     ; 10c: data bit 5
    shf_out 0 lsb dly=9     ; 10c: data bit 6
    shf_out 0 lsb dly=9     ; 10c: data bit 7
    pin_out 0, 1 dly=16     ; 17c HIGH: stop bits (part 1)
    djnz byte_lp dly=1      ; 2c HIGH: stop bits (part 2); + 1c pull/nop = 20c total

    nop                     ; 1c HIGH: 20th cycle of final byte's 2 stop bits
    halt                    ; hold pin 0 HIGH and halt
