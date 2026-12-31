#ifndef CHRONOS_HOST_H
#define CHRONOS_HOST_H

/* Single-header C99 Host SPI SDK for Chronos-5 (tt_um_chronos).
 * Matches `src/chronos_isa_defs.svh` and `src/chronos_host_spi.sv` byte-for-byte.
 */

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Host SPI command opcodes (chronos_isa_defs.svh) */
#define CHRONOS_CMD_NOP          0x00u
#define CHRONOS_CMD_WRITE_SRAM   0x01u
#define CHRONOS_CMD_READ_SRAM    0x02u
#define CHRONOS_CMD_WRITE_CSR    0x03u
#define CHRONOS_CMD_READ_CSR     0x04u
#define CHRONOS_CMD_PUSH_TX_FIFO 0x05u
#define CHRONOS_CMD_POP_RX_FIFO  0x06u
#define CHRONOS_CMD_STATUS_POLL  0x07u

/* Global & per-lane CSR addresses */
#define CHRONOS_CSR_RUN_MASK     0x00u
#define CHRONOS_CSR_RESET_MASK   0x01u
#define CHRONOS_CSR_HALT_STATUS  0x02u
#define CHRONOS_CSR_TRAP_STATUS  0x03u
#define CHRONOS_CSR_CYC_LO       0x04u
#define CHRONOS_CSR_CYC_HI       0x05u
#define CHRONOS_CSR_PIN_RECLAIM  0x06u
#define CHRONOS_CSR_TRACE_CTRL   0x07u
#define CHRONOS_CSR_PC_BASE      0x10u
#define CHRONOS_CSR_TRAP_BASE    0x20u
#define CHRONOS_CSR_STATUS_BASE  0x30u
#define CHRONOS_CSR_PIN_MAP_BASE 0x40u

#define CHRONOS_NUM_LANES        5u
#define CHRONOS_SRAM_DEPTH       256u
#define CHRONOS_FIFO_DEPTH       16u

typedef struct {
    void *ctx;
    void (*cs_set)(void *ctx, int level);
    uint8_t (*spi_xfer)(void *ctx, uint8_t tx);
} chronos_host_t;

static inline void chronos_write_csr(const chronos_host_t *h, uint8_t addr, uint8_t val) {
    h->cs_set(h->ctx, 0);
    (void)h->spi_xfer(h->ctx, CHRONOS_CMD_WRITE_CSR);
    (void)h->spi_xfer(h->ctx, addr);
    (void)h->spi_xfer(h->ctx, val);
    h->cs_set(h->ctx, 1);
}

/* READ_CSR is 3 SPI bytes (matches chronos_host_spi.sv ST_RWAIT & test/test.py). */
static inline uint8_t chronos_read_csr(const chronos_host_t *h, uint8_t addr) {
    uint8_t val;
    h->cs_set(h->ctx, 0);
    (void)h->spi_xfer(h->ctx, CHRONOS_CMD_READ_CSR);
    (void)h->spi_xfer(h->ctx, addr);
    val = h->spi_xfer(h->ctx, 0x00u);
    h->cs_set(h->ctx, 1);
    return val;
}

static inline void chronos_write_sram(const chronos_host_t *h, uint8_t lane,
                                      uint8_t start_addr, const uint32_t *words, size_t count) {
    size_t i;
    h->cs_set(h->ctx, 0);
    (void)h->spi_xfer(h->ctx, CHRONOS_CMD_WRITE_SRAM);
    (void)h->spi_xfer(h->ctx, (uint8_t)(lane & 0x07u));
    (void)h->spi_xfer(h->ctx, start_addr);
    for (i = 0; i < count; ++i) {
        uint32_t w = words[i];
        (void)h->spi_xfer(h->ctx, (uint8_t)(w & 0xFFu));
        (void)h->spi_xfer(h->ctx, (uint8_t)((w >> 8) & 0xFFu));
        (void)h->spi_xfer(h->ctx, (uint8_t)((w >> 16) & 0xFFu));
        (void)h->spi_xfer(h->ctx, (uint8_t)((w >> 24) & 0xFFu));
    }
    h->cs_set(h->ctx, 1);
}

/* Burst-read 32-bit little-endian instruction words from a halted lane SRAM. */
static inline void chronos_read_sram(const chronos_host_t *h, uint8_t lane,
                                     uint8_t start_addr, uint32_t *out_words, size_t count) {
    size_t i;
    h->cs_set(h->ctx, 0);
    (void)h->spi_xfer(h->ctx, CHRONOS_CMD_READ_SRAM);
    (void)h->spi_xfer(h->ctx, (uint8_t)(lane & 0x07u));
    (void)h->spi_xfer(h->ctx, start_addr);
    for (i = 0; i < count; ++i) {
        uint32_t b0 = h->spi_xfer(h->ctx, 0x00u);
        uint32_t b1 = h->spi_xfer(h->ctx, 0x00u);
        uint32_t b2 = h->spi_xfer(h->ctx, 0x00u);
        uint32_t b3 = h->spi_xfer(h->ctx, 0x00u);
        out_words[i] = b0 | (b1 << 8) | (b2 << 16) | (b3 << 24);
    }
    h->cs_set(h->ctx, 1);
}

static inline void chronos_push_tx(const chronos_host_t *h, uint8_t lane,
                                   const uint8_t *bytes, size_t count) {
    size_t i;
    h->cs_set(h->ctx, 0);
    (void)h->spi_xfer(h->ctx, CHRONOS_CMD_PUSH_TX_FIFO);
    (void)h->spi_xfer(h->ctx, (uint8_t)(lane & 0x07u));
    for (i = 0; i < count; ++i) {
        (void)h->spi_xfer(h->ctx, bytes[i]);
    }
    h->cs_set(h->ctx, 1);
}

/* Streaming burst pop from lane RX FIFO (matches chronos_host_spi.sv ST_ARG0/ST_READ). */
static inline void chronos_pop_rx_burst(const chronos_host_t *h, uint8_t lane,
                                        uint8_t *out, size_t count) {
    size_t i;
    if (count == 0u) return;
    h->cs_set(h->ctx, 0);
    (void)h->spi_xfer(h->ctx, CHRONOS_CMD_POP_RX_FIFO);
    (void)h->spi_xfer(h->ctx, (uint8_t)(lane & 0x07u));
    for (i = 0; i < count; ++i) {
        out[i] = h->spi_xfer(h->ctx, 0x00u);
    }
    h->cs_set(h->ctx, 1);
}

static inline uint8_t chronos_status_poll(const chronos_host_t *h) {
    uint8_t st;
    h->cs_set(h->ctx, 0);
    (void)h->spi_xfer(h->ctx, CHRONOS_CMD_STATUS_POLL);
    st = h->spi_xfer(h->ctx, 0x00u);
    h->cs_set(h->ctx, 1);
    return st;
}

static inline void chronos_hot_swap_lane(const chronos_host_t *h, uint8_t lane,
                                         const uint32_t *words, size_t word_count,
                                         const uint8_t *tx_bytes, size_t tx_count) {
    uint8_t bit = (uint8_t)(1u << (lane & 0x07u));
    uint8_t run_mask = chronos_read_csr(h, CHRONOS_CSR_RUN_MASK);
    chronos_write_csr(h, CHRONOS_CSR_RUN_MASK, (uint8_t)(run_mask & (uint8_t)~bit));
    chronos_write_csr(h, CHRONOS_CSR_RESET_MASK, bit);
    chronos_write_csr(h, CHRONOS_CSR_RESET_MASK, 0x00u);
    chronos_write_sram(h, lane, 0u, words, word_count);
    if (tx_bytes != NULL && tx_count > 0u) {
        chronos_push_tx(h, lane, tx_bytes, tx_count);
    }
    chronos_write_csr(h, CHRONOS_CSR_RUN_MASK, (uint8_t)(run_mask | bit));
}

#ifdef __cplusplus
}
#endif

#endif /* CHRONOS_HOST_H */
