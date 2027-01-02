; SENT (SAE J2716) TX on Lane 0 (pin 0 = TX, push-pull, idle HIGH)
; 1 tick = 2 cycles
; Pulse 0 (Sync): 10c LOW + 102c HIGH = 112c
; Pulses 1..4 (Data nibble n = 0..15): 10c LOW + (14 + 2*n)c HIGH = 2*(12 + n)c
; EOF marker: 10c LOW, then drive HIGH and halt

    pin_out 0, 1           ; 1c: latch HIGH before enabling OE
    pin_oe_byte 0x01 dly=5 ; 6c: push-pull pin 0 idle HIGH (>= 4c)

    ; --- Pulse 0: Sync (112 cycles = 10c LOW + 102c HIGH) ---
    pin_out 0, 0 dly=9     ; 10c LOW
    pin_out 0, 1 dly=4     ; 5c HIGH
    movi r3, 12            ; 1c HIGH
sync_hi:
    djnz sync_hi dly=7     ; 12 * 8 = 96c HIGH (total HIGH = 102c)

    ; --- Pulse 1: Data nibble 1 ---
    pin_out 0, 0           ; 1c LOW
    pull r0                ; 1c LOW
    movi r1, 0x0f          ; 1c LOW
    and r0                 ; 1c LOW (r0 = n)
    movi r1, 6             ; 1c LOW
    add r0                 ; 1c LOW (r0 = n + 6)
    mov r3, r0 dly=3       ; 4c LOW (total LOW = 10c)
    pin_out 0, 1 dly=1     ; 2c HIGH
p1_hi:
    djnz p1_hi dly=1       ; (n + 6) * 2 = 12 + 2*n c HIGH (total HIGH = 14 + 2*n)

    ; --- Pulse 2: Data nibble 2 ---
    pin_out 0, 0           ; 1c LOW
    pull r0                ; 1c LOW
    movi r1, 0x0f          ; 1c LOW
    and r0                 ; 1c LOW (r0 = n)
    movi r1, 6             ; 1c LOW
    add r0                 ; 1c LOW (r0 = n + 6)
    mov r3, r0 dly=3       ; 4c LOW (total LOW = 10c)
    pin_out 0, 1 dly=1     ; 2c HIGH
p2_hi:
    djnz p2_hi dly=1       ; (n + 6) * 2 = 12 + 2*n c HIGH (total HIGH = 14 + 2*n)

    ; --- Pulse 3: Data nibble 3 ---
    pin_out 0, 0           ; 1c LOW
    pull r0                ; 1c LOW
    movi r1, 0x0f          ; 1c LOW
    and r0                 ; 1c LOW (r0 = n)
    movi r1, 6             ; 1c LOW
    add r0                 ; 1c LOW (r0 = n + 6)
    mov r3, r0 dly=3       ; 4c LOW (total LOW = 10c)
    pin_out 0, 1 dly=1     ; 2c HIGH
p3_hi:
    djnz p3_hi dly=1       ; (n + 6) * 2 = 12 + 2*n c HIGH (total HIGH = 14 + 2*n)

    ; --- Pulse 4: Data nibble 4 ---
    pin_out 0, 0           ; 1c LOW
    pull r0                ; 1c LOW
    movi r1, 0x0f          ; 1c LOW
    and r0                 ; 1c LOW (r0 = n)
    movi r1, 6             ; 1c LOW
    add r0                 ; 1c LOW (r0 = n + 6)
    mov r3, r0 dly=3       ; 4c LOW (total LOW = 10c)
    pin_out 0, 1 dly=1     ; 2c HIGH
p4_hi:
    djnz p4_hi dly=1       ; (n + 6) * 2 = 12 + 2*n c HIGH (total HIGH = 14 + 2*n)

    ; --- End-of-frame marker ---
    pin_out 0, 0 dly=9     ; 10c LOW
    pin_out 0, 1 dly=3     ; 4c HIGH, stay idle HIGH
    halt
