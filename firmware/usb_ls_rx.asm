; USB 1.1 Low-Speed RX — 1.5 Mbps @ 48 MHz (32 cyc/bit, edge-locked ±1.5%+ drift!)
; Pin 0: D+ | Pin 1: D-
; Detects K start, skips SYNC (0x80 ending in KK), decodes NRZI, strips stuffed '0'
; after 6 consecutive '1's, detects SE0 EOP, verifies USB CRC16 magic residue (0x800D
; for MSB-shifting poly=0x8005 per USB 1.1 §8.3.5.2), pushes PID + DATA + CRC + status.
; Register packing:
;   r0 = scratch | r1 = bit counter | r2 = prev D+ | r3 = (ones_run << 4) | 1
.lane 0
.clock_hz 48000000

    movl r0, 0x05
    movh r0, 0x80
    crc_poly_lo r0
    movl r0, 0xFF
    movh r0, 0xFF
    crc_seed_lo r0
    crc_cfg 16, 0

    ; Wait for idle J (D+=0), then rising edge of first SYNC K bit (D+=1)
    wait_pin 0, 0
    wait_edge 0, 0
    sync_dl 48                 ; sample midpoint of 2nd SYNC bit (1.5 bit-times)

    ; Wait for SYNC end (two consecutive K bits: D+==1 twice in a row)
    movl r2, 1                 ; prev D+ = 1
sync_wait:
    wait_at
    pin_get r0, 0
    add_dl 32
    cmp r0, r2
    mov r2, r0
    bnz sync_wait

    ; Synced at midpoint of SYNC bit 7 (K) + ~4 cyc. Arm next edge window at prev_mid + 12.
    sync_dl 8

    ; First receive PID byte (8 bits, NOT fed into CRC16)
    clr_isr
    movl r3, 1                 ; ones_run = 0, shift_amt = 1
    movl r1, 8
pid_rx_loop:
    call rx_sample_and_shift
    djnz r1, pid_rx_loop
    push                       ; push PID byte

    ; Now receive DATA + 2-byte CRC16 until SE0 (D+==0 && D-==0)
rx_data_loop:
    clr_isr
    movl r1, 8
rx_data_bits:
    call rx_sample_and_shift
    crc_step r0                ; step CRC16 with unstuffed data bit in r0
    djnz r1, rx_data_bits
    push                       ; push decoded DATA / CRC byte
    jmp rx_data_loop

eop_done:
    ; Verify exact USB 1.1 CRC16 MSB-shifting magic residue: 0x800D
    crc_rd_lo r0
    movl r1, 0x0D
    movh r1, 0x80
    cmp r0, r1
    bnz usb_crc_bad
    movl r0, 0x01
    push_rs r0                 ; 0x01 = CRC16 OK!
    halt

usb_crc_bad:
    movl r0, 0x00
    push_rs r0                 ; 0x00 = CRC16 BAD!
    halt

; --- Edge-locked bit sampler: 2 polls x 6 cyc covering [prev_mid+12 .. prev_mid+24] ---
rx_sample_and_shift:
    wait_at                    ; enter at prev_mid + 12
    pin_get_all r0             ; poll 1 @ +12 (catches early edges!)
    andi r0, 0x03
    bz eop_done
    andi r0, 0x01
    cmp r0, r2
    bnz rx_edge_hit

    pin_get_all r0             ; poll 2 @ +18 (catches nominal +16 & late +17/+18!)
    andi r0, 0x03
    bz eop_done
    andi r0, 0x01
    cmp r0, r2
    bnz rx_edge_hit

    ; No transition in [+12..+24] -> exit at +24, shift 1 (7 cyc -> +31), +13 = +44 (exact 32c!)
    addi r3, 16
    mov  r0, isr
    shr  r0, r3
    ori  r0, 0x80
    mov  isr, r0

    ; If ones_run == 6 (r3 == 97), wait for stuffed '0' transition & re-center!
    cmpi r3, 97
    bnz rx_one_ret
    movl r3, 1
    sync_dl 13
    call rx_wait_stuff_edge
    movl r0, 1
    ret
rx_one_ret:
    sync_dl 13
    movl r0, 1
    ret

rx_edge_hit:
    ; Transition detected -> shift 0 (5 cyc), then re-center next window to t_edge + 28 (= next_mid + 12)!
    mov  r2, r0
    movl r3, 1
    mov  r0, isr
    shr  r0, r3
    mov  isr, r0
    sync_dl 18
    movl r0, 0
    ret

rx_wait_stuff_edge:
    wait_at
rx_stuff_poll:
    pin_get_all r0
    andi r0, 0x03
    bz eop_done
    andi r0, 0x01
    cmp r0, r2
    bz rx_stuff_poll
    mov r2, r0                 ; consume stuffed polarity
    sync_dl 26                 ; re-center next edge-poll window!
    ret
