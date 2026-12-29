; 10BASE-T Ethernet Manchester TX — 10 Mbps @ 60 MHz (6 cycles/bit = 3 cyc/half-bit exact!)
; Pin 0: TXP (IEEE 802.3 Manchester: 0 -> H->L, 1 -> L->H)
; Features:
;   - 7x 0x55 Preamble + 0xD5 SFD (NO CRC)
;   - Zero-gap payload bytes from TX FIFO (inline IEEE 802.3 CRC32: poly=0x04C11DB7, seed=0xFFFFFFFF)
;   - Zero-gap 3-cycle exact `crc_rd_hi r2; brev16 osr, r2` handoff to 32-bit FCS!
;   - TP_IDL high hold + 100 ns (6-cycle) Normal Link Pulse (NLP)
; TX FIFO: [payload_len (>=1)] [byte0] [byte1] ...
.lane 2
.clock_hz 60000000

    ; Configure IEEE 802.3 CRC32 (rev32(0xEDB88320) = 0x04C11DB7)
    movl r0, 0xB7
    movh r0, 0x1D
    crc_poly_lo r0
    movl r0, 0xC1
    movh r0, 0x04
    crc_poly_hi r0
    movl r0, 0xFF
    movh r0, 0xFF
    crc_seed_lo r0
    crc_seed_hi r0
    crc_cfg 32, 0

    ; Configure Line-Code LUT16 = 0x0005 (inverts bit: 0->1 first half, 1->0 first half)
    movl r0, 0x05
    cfg_lut r0

    ; Read payload byte count (r1 = payload_len)
    pull_rd r1

    ; --- 7 bytes Preamble (0x55) ---
    movl r3, 7
pre_byte:
    osr_imm 0x55
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1               ; 1 cyc + djnz (1) + osr_imm (1) = 3 cyc exact!
    djnz r3, pre_byte

    ; --- SFD (0xD5) ---
    osr_imm 0xD5
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [2]
    shift_out_lut 0, 0 [2]
    pin_toggle 1       [0]     ; 1 cyc
    pull                       ; 1 cyc (load first payload byte!)
    subi r1, 1                 ; 1 cyc (remaining bytes before last; len >= 2) -> 3 cyc exact!

    ; --- Payload bytes 0 .. len-2 (EXACT 48 cycles/byte, ZERO gap!) ---
payload_byte:
    .timing_begin eth_tx_bit exact=6
    shift_out_lut_crc 0, 0 [2] ; 3 cyc: 1st half = !bit, inline IEEE CRC32 step
    pin_toggle 1           [2] ; 3 cyc: 2nd half = bit -> 6 cyc/bit exact!
    .timing_end eth_tx_bit
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1               ; 1 cyc
    pull                       ; 1 cyc (loads next payload byte!)
    djnz r1, payload_byte      ; 1 cyc -> 3 cyc exact!

    ; --- Peeled last payload byte (EXACT 48 cycles, zero-gap handoff to FCS!) ---
last_payload_byte:
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2]
    pin_toggle 1           [2]
    shift_out_lut_crc 0, 0 [2] ; lfsr_q is NOW final IEEE 802.3 CRC32!
    pin_toggle 1               ; 1 cyc: 2nd half of last payload bit
    crc_rd_hi r2               ; 1 cyc: r2 = lfsr[31:16]
    brev16 osr, r2             ; 1 cyc: osr[0..15] = lfsr[31..16] = !FCS[0..15]!!

    ; --- FCS bits 0..15 (unrolled for ZERO-gap 6 cyc/bit exact!) ---
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1               ; 1 cyc
    crc_rd_lo r2               ; 1 cyc: r2 = lfsr[15:0]
    brev16 osr, r2             ; 1 cyc: osr[0..15] = lfsr[15..0] = !FCS[16..31]!

    ; --- FCS bits 16..31 (unrolled for ZERO-gap 6 cyc/bit exact!) ---
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]
    shift_out 1, 0 [2]
    pin_toggle 1   [2]

    ; --- TP_IDL (idle high >= 250 ns = 15 cyc) + 100 ns NLP (6 cyc exact) ---
    pin_set 0 [29]
    .timing_begin eth_nlp_pulse exact=6
    pin_set 1 [5]              ; 6 cycles exact @ 60 MHz = 100 ns NLP!
    .timing_end eth_nlp_pulse
    pin_set 0
    halt
