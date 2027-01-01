; Chronos-7 TTA Flagship: meta_self_synth
; Zero-Host Meta-Lane DMA rewrite T=12c->20c
; Words: 32 / 256

movi r0, 0x040                         ; 000: 10000040
movh r0, 0x10                          ; 001: 19010010
xbar_send 5, r0                        ; 002: 7100000d
movi r0, 0x100                         ; 003: 10000100
xbar_send 5, r0                        ; 004: 7100000d
movi r0, 0x001                         ; 005: 10000001
xbar_send 6, r0                        ; 006: 7100000e
movi r0, 0x001                         ; 007: 10000001
movh r0, 0x60                          ; 008: 19010060
xbar_send 7, r0                        ; 009: 7100000f
movi r0, 0x008                         ; 010: 10000008
movh r0, 0x48                          ; 011: 19010048
xbar_send 6, r0                        ; 012: 7100000e
movi r0, 0x000                         ; 013: 10000000
movh r0, 0x50                          ; 014: 19010050
xbar_send 7, r0                        ; 015: 7100000f
movi r0, 0x001                         ; 016: 10000001
movh r0, 0x48                          ; 017: 19010048
xbar_send 6, r0                        ; 018: 7100000e
movi r0, 0x020                         ; 019: 10000020
movh r0, 0x80                          ; 020: 19010080
xbar_send 7, r0                        ; 021: 7100000f
movi r0, 0x002                         ; 022: 10000002
movh r0, 0x20                          ; 023: 19010020
xbar_send 5, r0                        ; 024: 7100000d
movi r0, 0x000                         ; 025: 10000000
movh r0, 0x20                          ; 026: 19010020
xbar_send 5, r0                        ; 027: 7100000d
movi r0, 0x002                         ; 028: 10000002
movh r0, 0x10                          ; 029: 19010010
xbar_send 5, r0                        ; 030: 7100000d
halt                                   ; 031: f0000000
