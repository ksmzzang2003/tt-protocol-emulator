; Chronos-6 Showcase: Zero-Host Autonomous On-Chip Meta-Lane Self-Synthesizer
; Runs on Lane 0 with Host SPI CS_N = 1 forever!
;   1. Measures incoming external wire half-period on pin_in[2] (ui_in[3]) via wait_edge + DELTA
;   2. Tracks previous period in OSR so unchanged wire frequency never re-halts Lane 1!
;   3. On change, dynamically synthesizes a 3-word exact-period square-wave program for Lane 1
;   4. Halts & resets Lane 1 via Meta-Lane CSR port (XBAR dst=5)
;   5. Streams synthesized 32-bit Chronos words into Lane 1 SRAM (XBAR dst=6/7)
;   6. Atomically restarts Lane 1 with 0-cycle jitter on peer Lanes 2 & 3!

.lane 0
.clock_hz 60000000

    movl r3, 9              ; Constant shift amount (delay field sits at bits [13:9])
    movl r0, 0
    mov osr, r0             ; Last synthesized half-period = 0 (forces initial synth)
loop:
    ; Measure exact high half-period (rising -> falling) on dedicated ui_in[3] (pin_in[2])
    wait_edge 2, 0
    wait_edge 2, 1
    mov r0, DELTA           ; r0 = measured half-period in clock cycles (e.g. 6c or 10c)

    ; Skip noise/glitches (half_period < 3 -> can't form delay_lo = hp - 2)
    cmpi r0, 3
    bc loop

    ; Skip re-synthesis if wire half-period is unchanged!
    mov r1, osr
    cmp r0, r1
    bz loop
    mov osr, r0             ; Record new half-period

    ; Compute HIGH delay = r0 - 1, LOW delay = r0 - 2 (accounts for 1c jmp 0)
    mov r1, r0
    subi r1, 1              ; d_hi = half_period - 1
    mov r2, r1
    subi r2, 1              ; d_lo = half_period - 2

    ; Synthesize Word 0: OP_PIN_OP SUB_PIN_SET delay=d_hi imm9=1  (0x1000_0001 | (d_hi << 9))
    shl r1, r3
    ori r1, 1

    ; Synthesize Word 1: OP_PIN_OP SUB_PIN_SET delay=d_lo imm9=0  (0x1000_0000 | (d_lo << 9))
    shl r2, r3

    ; Step 1: Halt Lane 1 (META_CTRL: clear=0x02 -> [9:5]=0x02 => 0x1040)
    movl r0, 0x40
    movh r0, 0x10
    xbar_send 5, r0

    ; Step 2: Pulse Lane 1 reset (assert 0x2002, deassert 0x2000) -> PC=0, clean state
    movl r0, 0x02
    movh r0, 0x20
    xbar_send 5, r0
    movl r0, 0x00
    movh r0, 0x20
    xbar_send 5, r0

    ; Step 3: Select target Lane 1, SRAM addr 0 (0x0100)
    movl r0, 0x00
    movh r0, 0x01
    xbar_send 5, r0

    ; Step 4: Write Word 0 (pin_set 1 [d_hi]) via META_LO (dst=6) + META_HI_COMMIT (dst=7)
    xbar_send 6, r1
    movl r0, 0x00
    movh r0, 0x10
    xbar_send 7, r0

    ; Step 5: Write Word 1 (pin_set 0 [d_lo])
    xbar_send 6, r2
    xbar_send 7, r0

    ; Step 6: Write Word 2 (jmp 0 = 0xB000_0000)
    movl r0, 0x00
    xbar_send 6, r0
    movh r0, 0xB0
    xbar_send 7, r0

    ; Step 7: Atomically start Lane 1 (META_CTRL: set=0x02 => 0x1002)
    movl r0, 0x02
    movh r0, 0x10
    xbar_send 5, r0

    ; Track autonomously forever!
    jmp loop
