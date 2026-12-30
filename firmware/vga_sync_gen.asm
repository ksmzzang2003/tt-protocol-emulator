; VGA HSYNC/VSYNC Cycle-Exact Timing Generator (scaled 1:10 line timing for fast sim)
; Pin 0: HSYNC (active low), Pin 1: VSYNC (active low)
; TX FIFO: number of scanlines (0 -> 4)
.lane 0
.clock_hz 60000000

    pin_set 0x03
    pull_rd r3
    bnz vga_ok
    movl r3, 4
vga_ok:
vga_line:
    ; Front porch (16c), HSYNC pulse (32c), Back porch (16c), Active (64c)
    pin_set 0x03 [15]          ; front porch
    .timing_begin vga_hsync exact=32
    pin_set 0x02 [31]          ; HSYNC low 32 cyc exact
    .timing_end vga_hsync
    pin_set 0x03 [15]          ; back porch
    pin_set 0x03 [31]          ; active line part 1
    nop          [31]          ; active line part 2
    djnz r3, vga_line
    ; VSYNC pulse
    pin_set 0x01 [31]
    pin_set 0x03
    halt
