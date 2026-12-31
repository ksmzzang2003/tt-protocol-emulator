; 2-Lane Hardware Bus Arbiter Meta-Protocol — Grants Access via Event + Mailbox
; Lane 0 polls requester event 0x01; grants token 0xAA over xbar -> Lane 1, else 0x00.
.lane 0
.clock_hz 60000000

    wait_evt 0x01
    .timing_begin bus_arb_latency exact=4
    movl r0, 0xAA
    xbar_send 1, r0
    evt_clr 0x01
    evt_trig 0x02
    .timing_end bus_arb_latency
    push_rs r0
    halt
