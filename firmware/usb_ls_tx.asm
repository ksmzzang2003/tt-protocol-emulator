; USB 1.1 Low-Speed TX — 1.5 Mbps @ 48 MHz (32 cycles/bit exact!)
; Pin 0: D+ | Pin 1: D- (zero-skew differential drive via pin_set_r!)
; LS J (idle) = 0b10 (0x02), K = 0b01 (0x01), SE0 = 0b00 (0x00).
; Hardware features: NRZI encoding, dynamic 6-ones bit-stuffing, inline USB CRC16
;   (poly=0x8005, seed=0xFFFF, MSB-shift == rev16(reflected 0xA001)!), 64-cyc SE0 EOP.
; Register packing:
;   r0 = scratch | r1 = bit counter | r2 = wire state (0x02=J, 0x01=K)
;   r3 = (ones_run << 4) | 1  (keeps r3[3:0] == 1 for 1-bit right shift of OSR!)
; TX FIFO: [PID] [DATA0] [DATA1] ... (streams all bytes until TX FIFO empty)
.lane 0
.clock_hz 48000000

    ; Initialize USB CRC16 (rev16(0xA001) = 0x8005, seed = 0xFFFF)
    movl r0, 0x05
    movh r0, 0x80
    crc_poly_lo r0
    movl r0, 0xFF
    movh r0, 0xFF
    crc_seed_lo r0
    crc_cfg 16, 0

    movl r2, 0x02              ; r2 = LS J idle
    pin_set_r r2 [15]
    movl r3, 1                 ; ones_run = 0, shift_amt = 1

    sync_dl 32                 ; align first SYNC bit deadline

    ; --- SYNC byte (0x80 LSB-first = KJKJKJKK, NO CRC16) ---
    osr_imm 0x80
    movl r1, 8
sync_loop:
    call tx_bit_nocrc
    djnz r1, sync_loop

    ; --- PID byte (NOT included in CRC16 per USB 1.1 §7.1.9) ---
    pull
    movl r1, 8
pid_loop:
    call tx_bit_nocrc
    djnz r1, pid_loop

    ; --- Optional DATA bytes (INCLUDED in CRC16!) ---
    btx_ne data_byte_loop
    jmp send_eop

data_byte_loop:
    pull
    movl r1, 8
data_bit_loop:
    call tx_bit_crc
    djnz r1, data_bit_loop
    btx_ne data_byte_loop

    ; --- Append inverted 16-bit USB CRC16 FCS (LSB-first on wire, WITH stuffing, NO CRC step) ---
    crc_rd_lo r0
    brev16 r0, r0
    movl r1, 0xFF
    movh r1, 0xFF
    xor  r0, r1
    mov  osr, r0
    movl r1, 16
fcs_loop:
    call tx_bit_nocrc
    djnz r1, fcs_loop

send_eop:
    wait_at
    .timing_begin usb_ls_eop_se0 exact=64
    pin_set 0x00 [31]          ; SE0 bit 1 (32 cyc)
    nop          [31]          ; SE0 bit 2 (32 cyc -> 64 cyc exact!)
    .timing_end usb_ls_eop_se0
    .timing_begin usb_ls_bit exact=32
    pin_set 0x02 [31]          ; return to J idle (32 cyc exact @ 48 MHz = 1.5 Mbps!)
    .timing_end usb_ls_bit
    halt

; --- Subroutine: transmit OSR[0] WITH CRC16 step & 6-ones bit-stuffing ---
tx_bit_crc:
    shift_peek r0, 0
    crc_step r0
    jmp tx_nrzi_common

; --- Subroutine: transmit OSR[0] WITHOUT CRC16 step & 6-ones bit-stuffing ---
tx_bit_nocrc:
    shift_peek r0, 0

tx_nrzi_common:
    ; r0 = data bit (0 or 1). Shift OSR right by 1 (uses r3[3:0] == 1).
    andi r0, 1
    bnz tx_is_one
    xori r2, 0x03              ; data 0 -> toggle J<->K
    movl r3, 1                 ; reset ones_run = 0 (keep shift_amt = 1)
    jmp tx_emit
tx_is_one:
    addi r3, 16                ; ones_run += 1 (keeps wire state)
tx_emit:
    wait_at
    pin_set_r r2               ; drive zero-skew differential D+/D- at EXACT deadline!
    add_dl 32
    mov  r0, osr
    shr  r0, r3                ; OSR >>= 1 (without touching pins!)
    mov  osr, r0

    ; If ones_run == 6 (r3 == 6*16 + 1 == 97), emit a stuffed '0' toggle right away!
    cmpi r3, 97
    bnz  tx_ret
    movl r3, 1                 ; reset ones_run = 0
    xori r2, 0x03              ; stuffed '0' toggles J<->K (NO CRC step!)
    wait_at
    pin_set_r r2
    add_dl 32
tx_ret:
    ret
