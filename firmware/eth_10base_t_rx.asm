; 10BASE-T Ethernet Manchester RX — 10 Mbps @ 60 MHz (6 cyc/bit, ±1 cyc jitter tolerant!)
; Pin 2: RX input
; Locks onto SFD (0xD5) end '11', captures (payload_len + 4 FCS) bytes using edge-locked
; mid-bit sampling, computes inline IEEE 802.3 CRC32 (poly=0x04C11DB7, seed=0xFFFFFFFF),
; checks exact magic residue 0xC704DD7B (traps 0xE1 on corrupt FCS!).
; TX FIFO: [total_bytes_incl_fcs]
.lane 2
.clock_hz 60000000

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

    pull_rd r3                 ; total frame bytes (payload + 4 FCS bytes)

    ; Wait for SFD end: two consecutive '1' bits (0xD5 ends in 1,1 LSB-first)
    ; On mid-bit transition, rising edge = '1' (L->H), falling edge = '0' (H->L)!
sfd_wait0:
    wait_edge 2, 0             ; wait RISING mid-bit edge (bit == 1)
    nop [2]                    ; blank any inter-bit falling edge at cyc 3
    wait_edge 2, 2             ; wait next mid-bit edge (handles ±1 cyc jitter)
    bpin_lo 2, sfd_wait0       ; if falling (bit==0), keep waiting
    nop [1]                    ; blank inter-bit edge after SFD '11' -> straight into rx_byte!

    ; Synced! Receive r3 bytes (payload + 4 FCS bytes) LSB-first
rx_byte:
    clr_isr
    wait_edge 2, 2
    shift_in_crc 0, 2 [3]
    wait_edge 2, 2
    shift_in_crc 0, 2 [3]
    wait_edge 2, 2
    shift_in_crc 0, 2 [3]
    wait_edge 2, 2
    shift_in_crc 0, 2 [3]
    wait_edge 2, 2
    shift_in_crc 0, 2 [3]
    wait_edge 2, 2
    shift_in_crc 0, 2 [3]
    wait_edge 2, 2
    shift_in_crc 0, 2 [3]
    wait_edge 2, 2
    shift_in_crc 0, 2
    push                       ; 4-cyc blanking exact: [1] + push + djnz + clr_isr = 4 cyc!
    djnz r3, rx_byte

    ; Verify exact IEEE 802.3 CRC32 Magic Residue: 0xC704DD7B
    crc_rd_lo r0
    movl r1, 0x7B
    movh r1, 0xDD
    cmp r0, r1
    bnz crc_bad
    crc_rd_hi r0
    movl r1, 0x04
    movh r1, 0xC7
    cmp r0, r1
    bnz crc_bad
    movl r0, 0x01
    push_rs r0                 ; push 0x01 = CRC OK!
    halt

crc_bad:
    trap 0xE1
