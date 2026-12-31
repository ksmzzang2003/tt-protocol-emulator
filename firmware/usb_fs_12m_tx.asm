; USB 1.1 Full-Speed 12 Mb/s TX @ 48 MHz (4 cycles/bit exact!)
; Pin 0: D+ | Pin 1: D- (uses HW LUT16=0x0009 NRZI + sticky RLC 6-ones + inline CRC-16).
; TX FIFO: [PID] [DATA0] ... Emits NRZI stream + inline CRC-16 + 8-cycle SE0 EOP!
.lane 1
.clock_hz 48000000

    ; Configure HW NRZI Line-Code LUT (0x0009: toggle on 0, hold on 1) + RLC (6 ones)
    movl r0, 0x09
    cfg_lut r0
    cfg_rlc 6, 1, 1
    ; Configure USB CRC-16 (0x8005, seed=0xFFFF)
    movl r0, 0x05
    movh r0, 0x80
    crc_poly_lo r0
    movl r0, 0xFF
    movh r0, 0xFF
    crc_seed_lo r0
    crc_cfg 16, 0

    pin_set 0x02 [7]           ; FS idle J (D+=1, D-=0)
    ; SYNC byte 0x80 (4 cycles/bit exact @ 48 MHz = 12.000 Mb/s!)
    osr_imm 0x80
    movl r1, 8
    loop_set r1, ufs_sy
    .timing_begin usb_fs_12m_bit exact=4
    shift_out_lut_crc 0 [1]
ufs_sy:
    nop [1]
    .timing_end usb_fs_12m_bit

ufs_next:
    btx_ne ufs_go
    ; Emit exact 8-cycle SE0 EOP (2 bit-times @ 12 Mb/s) then return to J idle
    .timing_begin usb_fs_se0_eop exact=8
    pin_set 0x00 [7]
    .timing_end usb_fs_se0_eop
    pin_set 0x02 [3]
    halt

ufs_go:
    pull
    movl r1, 8
    loop_set r1, ufs_db
    shift_out_lut_crc 0 [1]
ufs_db:
    nop [1]
    jmp ufs_next
