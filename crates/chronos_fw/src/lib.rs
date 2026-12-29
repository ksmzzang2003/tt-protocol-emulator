//! Embedded Chronos-6 protocol firmware portfolio (Tier 1, Tier 2, Tier 3).
//!
//! Every firmware is assembled from `firmware/*.asm`, statically verified to fit
//! inside a single `RM_IHPSG13_1P_256x32` SRAM macro (`<= 256` instructions), and
//! checked against its `.timing_begin` / `.timing_end` annotations.

use chronos_asm::{assemble, timing, AssembledProgram};

#[derive(Clone, Copy, Debug)]
pub struct FirmwareEntry {
    pub id: &'static str,
    pub tier: &'static str,
    pub clock_label: &'static str,
    pub rate_label: &'static str,
    pub features: &'static str,
    pub source: &'static str,
}

pub const ALL_FIRMWARES: &[FirmwareEntry] = &[
    FirmwareEntry {
        id: "uart_tx",
        tier: "Tier 1",
        clock_label: "60 MHz",
        rate_label: "1 Mbaud 8N1",
        features: "TX FIFO stream, zero-bubble HW loop, exact 60 cyc/bit",
        source: include_str!("../../../firmware/uart_tx.asm"),
    },
    FirmwareEntry {
        id: "uart_rx_autobaud",
        tier: "Tier 1",
        clock_label: "60 MHz",
        rate_label: "Auto-baud 8N1 (±3% drift)",
        features: "edge_delta measure, deadline math, wait_at, RX FIFO",
        source: include_str!("../../../firmware/uart_rx_autobaud.asm"),
    },
    FirmwareEntry {
        id: "spi_master_m0",
        tier: "Tier 1",
        clock_label: "60 MHz",
        rate_label: "15 MHz (Mode 0)",
        features: "side-set SCLK, full-duplex shift_out/in, 4 cyc/bit",
        source: include_str!("../../../firmware/spi_master_m0.asm"),
    },
    FirmwareEntry {
        id: "spi_master_m1",
        tier: "Tier 1",
        clock_label: "60 MHz",
        rate_label: "15 MHz (Mode 1)",
        features: "CPOL=0 CPHA=1, side-set SCLK, 4 cyc/bit",
        source: include_str!("../../../firmware/spi_master_m1.asm"),
    },
    FirmwareEntry {
        id: "spi_master_m2",
        tier: "Tier 1",
        clock_label: "60 MHz",
        rate_label: "15 MHz (Mode 2)",
        features: "CPOL=1 CPHA=0, side-set SCLK, 4 cyc/bit",
        source: include_str!("../../../firmware/spi_master_m2.asm"),
    },
    FirmwareEntry {
        id: "spi_master_m3",
        tier: "Tier 1",
        clock_label: "60 MHz",
        rate_label: "15 MHz (Mode 3)",
        features: "CPOL=1 CPHA=1, side-set SCLK, 4 cyc/bit",
        source: include_str!("../../../firmware/spi_master_m3.asm"),
    },
    FirmwareEntry {
        id: "spi_slave_m0",
        tier: "Tier 1",
        clock_label: "60 MHz",
        rate_label: "Mode 0 Slave",
        features: "wait_edge SCLK, RX FIFO push",
        source: include_str!("../../../firmware/spi_slave_m0.asm"),
    },
    FirmwareEntry {
        id: "qspi_master",
        tier: "Tier 1",
        clock_label: "60 MHz",
        rate_label: "60 Mbps Quad (15 MHz × 4)",
        features: "4-bit shift_out/shift_in, side-set pin4 SCLK, 4 cyc/nibble",
        source: include_str!("../../../firmware/qspi_master.asm"),
    },
    FirmwareEntry {
        id: "i2c_master",
        tier: "Tier 1",
        clock_label: "60 MHz",
        rate_label: "400 kHz Fast-Mode",
        features: "HW open-drain, clock stretch, multi-master arb, ACK/NACK",
        source: include_str!("../../../firmware/i2c_master.asm"),
    },
    FirmwareEntry {
        id: "i2c_slave",
        tier: "Tier 1",
        clock_label: "60 MHz",
        rate_label: "400 kHz Fast-Mode Slave",
        features: "HW open-drain, START/STOP detect, addr match, ACK, RX FIFO",
        source: include_str!("../../../firmware/i2c_slave.asm"),
    },
    FirmwareEntry {
        id: "usb_ls_tx",
        tier: "Tier 2",
        clock_label: "48 MHz",
        rate_label: "1.5 Mbps Low-Speed TX",
        features: "Zero-skew D+/D-, NRZI, 6-ones bit-stuff, CRC16, SE0 EOP",
        source: include_str!("../../../firmware/usb_ls_tx.asm"),
    },
    FirmwareEntry {
        id: "usb_ls_rx",
        tier: "Tier 2",
        clock_label: "48 MHz",
        rate_label: "1.5 Mbps Low-Speed RX (±1.5% drift)",
        features: "Edge resync, NRZI decode, unstuff, CRC16 check, SE0 EOP",
        source: include_str!("../../../firmware/usb_ls_rx.asm"),
    },
    FirmwareEntry {
        id: "eth_10base_t_tx",
        tier: "Tier 2",
        clock_label: "60 MHz",
        rate_label: "10 Mbps Manchester TX",
        features: "Preamble+SFD, zero-gap payload, inline IEEE CRC32, brev16 FCS, NLP",
        source: include_str!("../../../firmware/eth_10base_t_tx.asm"),
    },
    FirmwareEntry {
        id: "eth_10base_t_rx",
        tier: "Tier 2",
        clock_label: "60 MHz",
        rate_label: "10 Mbps Manchester RX (±1 cyc jitter)",
        features: "wait_edge sync, inline IEEE CRC32, magic residue 0xC704DD7B",
        source: include_str!("../../../firmware/eth_10base_t_rx.asm"),
    },
    FirmwareEntry {
        id: "can_node",
        tier: "Tier 2",
        clock_label: "60 MHz",
        rate_label: "1 Mbps CAN 2.0B TX",
        features: "HW OD, live ID arb, 5-bit stuffing, inline CRC15, ACK slot",
        source: include_str!("../../../firmware/can_node.asm"),
    },
    FirmwareEntry {
        id: "onewire_master",
        tier: "Tier 3",
        clock_label: "60 MHz",
        rate_label: "1-Wire Standard",
        features: "HW OD, Reset/Presence, R/W slots, inline Maxim CRC8",
        source: include_str!("../../../firmware/onewire_master.asm"),
    },
    FirmwareEntry {
        id: "ws2812b_tx",
        tier: "Tier 3",
        clock_label: "60 MHz",
        rate_label: "800 kHz RGB (75 cyc/bit)",
        features: "Exact T0H=24/T0L=51 & T1H=48/T1L=27, 24-bit GRB TX FIFO",
        source: include_str!("../../../firmware/ws2812b_tx.asm"),
    },
    FirmwareEntry {
        id: "i2s_tx",
        tier: "Tier 3",
        clock_label: "60 MHz",
        rate_label: "7.5 MHz BCLK Stereo",
        features: "Philips 1-BCLK WS lead, side-set BCLK+WS, 16b L/R TX FIFO",
        source: include_str!("../../../firmware/i2s_tx.asm"),
    },
    FirmwareEntry {
        id: "swd_master",
        tier: "Tier 3",
        clock_label: "60 MHz",
        rate_label: "7.5 MHz SWCLK",
        features: "DPIDR read req, Hi-Z turnaround, ACK check, 32b+parity RX",
        source: include_str!("../../../firmware/swd_master.asm"),
    },
    FirmwareEntry {
        id: "bridge_spi_rx",
        tier: "Tier 3",
        clock_label: "60 MHz",
        rate_label: "On-chip SPI→UART Bridge (RX)",
        features: "SPI Slave Mode 0, zero-latency xbar_send + evt_trig",
        source: include_str!("../../../firmware/bridge_spi_rx.asm"),
    },
    FirmwareEntry {
        id: "bridge_uart_tx",
        tier: "Tier 3",
        clock_label: "60 MHz",
        rate_label: "On-chip SPI→UART Bridge (TX)",
        features: "wait_evt, xbar_recv, zero-host 1 Mbaud UART TX",
        source: include_str!("../../../firmware/bridge_uart_tx.asm"),
    },
    FirmwareEntry {
        id: "ps2_host",
        tier: "Tier 3",
        clock_label: "60 MHz",
        rate_label: "PS/2 Keyboard/Mouse Host",
        features: "HW OD, falling-CLK RX, 1-bit GF(2) odd parity, trap disengage",
        source: include_str!("../../../firmware/ps2_host.asm"),
    },
    FirmwareEntry {
        id: "jtag_master",
        tier: "Tier 3",
        clock_label: "60 MHz",
        rate_label: "7.5 MHz JTAG TAP (IEEE 1149.1)",
        features: "Full TAP FSM, side-set TCK+TMS, 32-bit IDCODE RX, 8 cyc/bit",
        source: include_str!("../../../firmware/jtag_master.asm"),
    },
];

pub fn find_firmware(id: &str) -> &'static FirmwareEntry {
    ALL_FIRMWARES
        .iter()
        .find(|f| f.id == id)
        .unwrap_or_else(|| panic!("unknown firmware '{id}'"))
}

pub fn assemble_fw(id: &str) -> AssembledProgram {
    let fw = find_firmware(id);
    let prog = assemble(fw.source).unwrap_or_else(|e| panic!("assemble failed for {id}: {e}"));
    assert!(
        prog.words.len() <= 256,
        "firmware '{id}' has {} words (> 256 SRAM limit)",
        prog.words.len()
    );
    timing::verify_timings(&prog).unwrap_or_else(|e| panic!("timing failed for {id}: {e}"));
    prog
}

pub fn assemble_all() -> Vec<(&'static FirmwareEntry, AssembledProgram)> {
    ALL_FIRMWARES
        .iter()
        .map(|fw| (fw, assemble_fw(fw.id)))
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn all_23_firmwares_assemble_fit_256_and_pass_static_timing() {
        let all = assemble_all();
        assert_eq!(all.len(), 23);
        for (fw, prog) in all {
            assert!(
                !prog.words.is_empty() && prog.words.len() <= 256,
                "{}: bad word count {}",
                fw.id,
                prog.words.len()
            );
        }
    }
}
