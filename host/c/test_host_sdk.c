#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "chronos_host.h"

typedef struct {
    int cs;
    uint8_t tx_log[256];
    size_t tx_len;
    uint8_t rx_q[32];
    size_t rx_pos;
    uint8_t csr[256];
} mock_spi_t;

static void mock_cs(void *ctx, int level) {
    mock_spi_t *m = (mock_spi_t *)ctx;
    m->cs = level;
}

static uint8_t mock_xfer(void *ctx, uint8_t tx) {
    mock_spi_t *m = (mock_spi_t *)ctx;
    assert(m->cs == 0);
    assert(m->tx_len < sizeof(m->tx_log));
    m->tx_log[m->tx_len++] = tx;
    if (m->rx_pos < sizeof(m->rx_q)) {
        return m->rx_q[m->rx_pos++];
    }
    return 0;
}

int main(void) {
    mock_spi_t m;
    memset(&m, 0, sizeof(m));
    m.cs = 1;
    chronos_host_t h = { &m, mock_cs, mock_xfer };

    /* 1. Verify WRITE_SRAM little-endian burst framing */
    const uint32_t words[2] = { 0xDEADBEEFu, 0x12345678u };
    chronos_write_sram(&h, 3, 0x10, words, 2);
    const uint8_t exp_sram[11] = {
        0x01, 0x03, 0x10,
        0xEF, 0xBE, 0xAD, 0xDE,
        0x78, 0x56, 0x34, 0x12
    };
    assert(m.tx_len == sizeof(exp_sram));
    assert(memcmp(m.tx_log, exp_sram, sizeof(exp_sram)) == 0);

    /* 1b. Verify READ_SRAM little-endian burst framing */
    m.tx_len = 0; m.rx_pos = 0;
    m.rx_q[3] = 0xEF; m.rx_q[4] = 0xBE; m.rx_q[5] = 0xAD; m.rx_q[6] = 0xDE;
    m.rx_q[7] = 0x78; m.rx_q[8] = 0x56; m.rx_q[9] = 0x34; m.rx_q[10] = 0x12;
    uint32_t rwords[2] = {0};
    chronos_read_sram(&h, 3, 0x10, rwords, 2);
    assert(m.tx_len == 11 && m.tx_log[0] == 0x02 && m.tx_log[1] == 0x03 && m.tx_log[2] == 0x10);
    assert(rwords[0] == 0xDEADBEEFu && rwords[1] == 0x12345678u);

    /* 1c. Verify READ_CSR 3-byte framing (matches chronos_host_spi.sv ST_RWAIT & test/test.py) */
    m.tx_len = 0; m.rx_pos = 0;
    m.rx_q[2] = 0x5A;
    assert(chronos_read_csr(&h, CHRONOS_CSR_RUN_MASK) == 0x5A);
    assert(m.tx_len == 3 && m.tx_log[0] == 0x04 && m.tx_log[1] == 0x00 && m.tx_log[2] == 0x00);

    /* 2. Verify streaming burst POP_RX_FIFO (4 consecutive bytes in 1 CS window) */
    m.tx_len = 0; m.rx_pos = 0;
    m.rx_q[2] = 0xAA; m.rx_q[3] = 0xBB; m.rx_q[4] = 0xCC; m.rx_q[5] = 0xDD;
    uint8_t got[4] = {0};
    chronos_pop_rx_burst(&h, 2, got, 4);
    assert(m.tx_len == 6 && m.tx_log[0] == 0x06 && m.tx_log[1] == 0x02);
    assert(got[0] == 0xAA && got[1] == 0xBB && got[2] == 0xCC && got[3] == 0xDD);

    /* 3. Verify STATUS_POLL */
    m.tx_len = 0; m.rx_pos = 0;
    m.rx_q[1] = 0x7D;
    assert(chronos_status_poll(&h) == 0x7D);
    assert(m.tx_len == 2 && m.tx_log[0] == 0x07);

    /* 4. Verify hot_swap_lane keeps peer lanes (0..2 = 0x07) running! */
    m.tx_len = 0; m.rx_pos = 0;
    m.rx_q[2] = 0x17; /* initial RUN_MASK: lanes 0,1,2,4 running (3-byte READ_CSR!) */
    const uint32_t sw[1] = { 0xF0000000u };
    const uint8_t tx[1] = { 0x5A };
    chronos_hot_swap_lane(&h, 4, sw, 1, tx, 1);
    /* First 3B READ_CSR(0x00) -> WRITE_CSR(0x00, 0x07) -> RESET(0x10) -> RESET(0x00) -> WRITE_SRAM -> PUSH_TX -> WRITE_CSR(0x00, 0x17) */
    assert(m.tx_log[0] == 0x04 && m.tx_log[1] == 0x00);
    assert(m.tx_log[3] == 0x03 && m.tx_log[4] == 0x00 && m.tx_log[5] == 0x07);
    assert(m.tx_log[6] == 0x03 && m.tx_log[7] == 0x01 && m.tx_log[8] == 0x10);
    assert(m.tx_log[9] == 0x03 && m.tx_log[10] == 0x01 && m.tx_log[11] == 0x00);
    assert(m.tx_log[m.tx_len - 3] == 0x03 && m.tx_log[m.tx_len - 2] == 0x00 && m.tx_log[m.tx_len - 1] == 0x17);

    printf("OK [test_host_sdk] All C99 Host SPI SDK framing tests passed!\n");
    return 0;
}
