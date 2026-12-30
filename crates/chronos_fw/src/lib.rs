//! Embedded Chronos-5 protocol firmware portfolio (Tier 1, Tier 2, Tier 3).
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
    // ---- Post-Freeze Wave 2 Portfolio (40 firmwares, 0 RTL edits!) ----
    FirmwareEntry {
        id: "wire_capture",
        tier: "Post-Freeze (Synth)",
        clock_label: "60 MHz",
        rate_label: "Universal edge-delta capture",
        features: "wait_edge + edge_delta sniffer -> RX FIFO (drives auto-synth)",
        source: include_str!("../../../firmware/wire_capture.asm"),
    },
    FirmwareEntry {
        id: "fault_injector",
        tier: "Post-Freeze (Safety)",
        clock_label: "60 MHz",
        rate_label: "1 Mbaud margin/XOR fault inj",
        features: "Configurable half-bit timing skew + targeted payload XOR flip",
        source: include_str!("../../../firmware/fault_injector.asm"),
    },
    FirmwareEntry {
        id: "understudy_primary",
        tier: "Post-Freeze (Safety)",
        clock_label: "60 MHz",
        rate_label: "1.875 Mbaud OD primary",
        features: "Open-drain 2B+XOR frame TX paired with live shadow understudy",
        source: include_str!("../../../firmware/understudy_primary.asm"),
    },
    FirmwareEntry {
        id: "understudy_shadow",
        tier: "Post-Freeze (Safety)",
        clock_label: "60 MHz",
        rate_label: "1.875 Mbaud OD failover",
        features: "Event/watchdog takeover completes frame + valid XOR checksum",
        source: include_str!("../../../firmware/understudy_shadow.asm"),
    },
    FirmwareEntry {
        id: "interposer_rx",
        tier: "Post-Freeze (Bridge)",
        clock_label: "60 MHz",
        rate_label: "1 Mbaud firewall RX",
        features: "Active interposer drops blocked cmd, forwards via xbar + evt",
        source: include_str!("../../../firmware/interposer_rx.asm"),
    },
    FirmwareEntry {
        id: "interposer_tx",
        tier: "Post-Freeze (Bridge)",
        clock_label: "60 MHz",
        rate_label: "1 Mbaud firewall TX",
        features: "Zero-host xbar_recv downstream re-transmit + RX audit tap",
        source: include_str!("../../../firmware/interposer_tx.asm"),
    },
    FirmwareEntry {
        id: "lin_commander",
        tier: "Post-Freeze (Auto)",
        clock_label: "60 MHz",
        rate_label: "LIN 2.x (scaled 60c/bit)",
        features: "HW OD, 13-bit break, 0x55 sync, PID, inverted sum checksum",
        source: include_str!("../../../firmware/lin_commander.asm"),
    },
    FirmwareEntry {
        id: "lin_responder",
        tier: "Post-Freeze (Auto)",
        clock_label: "60 MHz",
        rate_label: "LIN 2.x Auto-Baud RX",
        features: "Break detect, 0x55 edge_delta baud measure, PID capture",
        source: include_str!("../../../firmware/lin_responder.asm"),
    },
    FirmwareEntry {
        id: "sent_tx",
        tier: "Post-Freeze (Auto)",
        clock_label: "60 MHz",
        rate_label: "SAE J2716 SENT (10c/tick)",
        features: "56-tick cal sync, status + 6 nibbles, inline HW CRC-4 (0x0D)",
        source: include_str!("../../../firmware/sent_tx.asm"),
    },
    FirmwareEntry {
        id: "modbus_rtu_tx",
        tier: "Post-Freeze (Ind)",
        clock_label: "60 MHz",
        rate_label: "Modbus RTU TX (60c/bit)",
        features: "8N1 frame + inline HW CRC-16/Modbus (0x8005, refl=1)",
        source: include_str!("../../../firmware/modbus_rtu_tx.asm"),
    },
    FirmwareEntry {
        id: "modbus_rtu_rx",
        tier: "Post-Freeze (Ind)",
        clock_label: "60 MHz",
        rate_label: "Modbus RTU RX (60c/bit)",
        features: "Inline HW CRC-16/Modbus check, fail-safe trap 0xB1 on bad CRC",
        source: include_str!("../../../firmware/modbus_rtu_rx.asm"),
    },
    FirmwareEntry {
        id: "hdlc_tx",
        tier: "Post-Freeze (Ind)",
        clock_label: "60 MHz",
        rate_label: "HDLC/PPP TX (10c/bit)",
        features: "0x7E flag, 5-ones RLC stuffing, inline HW CRC-16/CCITT",
        source: include_str!("../../../firmware/hdlc_tx.asm"),
    },
    FirmwareEntry {
        id: "hdlc_rx",
        tier: "Post-Freeze (Ind)",
        clock_label: "60 MHz",
        rate_label: "HDLC/PPP RX (10c/bit)",
        features: "0x7E flag sync, 5-ones RLC unstuffing, RX FIFO stream",
        source: include_str!("../../../firmware/hdlc_rx.asm"),
    },
    FirmwareEntry {
        id: "mil1553_bc",
        tier: "Post-Freeze (Aero)",
        clock_label: "60 MHz",
        rate_label: "1 Mbps MIL-STD-1553B",
        features: "3-bit sync, LUT16 diff Manchester, 1-bit GF(2) odd parity",
        source: include_str!("../../../firmware/mil1553_bc.asm"),
    },
    FirmwareEntry {
        id: "can_rx",
        tier: "Post-Freeze (Auto)",
        clock_label: "60 MHz",
        rate_label: "1 Mbps CAN 2.0B RX",
        features: "HW OD, SOF sync, inline HW CRC-15 (0x4599), dominant ACK",
        source: include_str!("../../../firmware/can_rx.asm"),
    },
    FirmwareEntry {
        id: "dmx512_tx",
        tier: "Post-Freeze (Ind)",
        clock_label: "60 MHz",
        rate_label: "DMX512 8N2 (32c/bit)",
        features: "22-bit break, 2-bit MAB, start code 0x00, 8N2 lighting slots",
        source: include_str!("../../../firmware/dmx512_tx.asm"),
    },
    FirmwareEntry {
        id: "j1850_vpw_tx",
        tier: "Post-Freeze (Auto)",
        clock_label: "60 MHz",
        rate_label: "SAE J1850 VPW",
        features: "SOF 60c, variable pulse width 20c/40c, inline HW CRC-8 (0x1D)",
        source: include_str!("../../../firmware/j1850_vpw_tx.asm"),
    },
    FirmwareEntry {
        id: "wiegand_tx",
        tier: "Post-Freeze (Ind)",
        clock_label: "60 MHz",
        rate_label: "Wiegand-26 Dual-Wire",
        features: "Active-low D0/D1 pulses, exact 20c pulse / 40c gap",
        source: include_str!("../../../firmware/wiegand_tx.asm"),
    },
    FirmwareEntry {
        id: "smbus_pec",
        tier: "Post-Freeze (Ind)",
        clock_label: "60 MHz",
        rate_label: "SMBus Write + PEC",
        features: "HW OD SDA/SCL, START/ACK/STOP, inline HW CRC-8 PEC (0x07)",
        source: include_str!("../../../firmware/smbus_pec.asm"),
    },
    FirmwareEntry {
        id: "dali_tx",
        tier: "Post-Freeze (Ind)",
        clock_label: "60 MHz",
        rate_label: "IEC 62386 DALI (50c/bit)",
        features: "Manchester bi-phase start/addr/data/stop, 25c half-bit exact",
        source: include_str!("../../../firmware/dali_tx.asm"),
    },
    FirmwareEntry {
        id: "dshot600_tx",
        tier: "Post-Freeze (Motor)",
        clock_label: "60 MHz",
        rate_label: "600 kbps DShot600",
        features: "Exact T0H=38/T0L=62 & T1H=75/T1L=25 (100c/bit ESC PWM)",
        source: include_str!("../../../firmware/dshot600_tx.asm"),
    },
    FirmwareEntry {
        id: "nec_ir_tx",
        tier: "Post-Freeze (IR)",
        clock_label: "60 MHz",
        rate_label: "NEC 32b IR (20c/unit)",
        features: "16u AGC + 8u space, pulse-distance addr/~addr/cmd/~cmd",
        source: include_str!("../../../firmware/nec_ir_tx.asm"),
    },
    FirmwareEntry {
        id: "nec_ir_rx",
        tier: "Post-Freeze (IR)",
        clock_label: "60 MHz",
        rate_label: "NEC IR Decoder RX",
        features: "AGC lock + edge_delta pulse-distance capture to RX FIFO",
        source: include_str!("../../../firmware/nec_ir_rx.asm"),
    },
    FirmwareEntry {
        id: "sony_sirc_tx",
        tier: "Post-Freeze (IR)",
        clock_label: "60 MHz",
        rate_label: "Sony SIRC-12 IR",
        features: "4u start burst, pulse-width 7b cmd + 5b addr LSB-first",
        source: include_str!("../../../firmware/sony_sirc_tx.asm"),
    },
    FirmwareEntry {
        id: "midi_tx",
        tier: "Post-Freeze (Audio)",
        clock_label: "60 MHz",
        rate_label: "MIDI 8N1 (100c/bit)",
        features: "3-byte musical message streamer, exact 100 cyc/bit loop",
        source: include_str!("../../../firmware/midi_tx.asm"),
    },
    FirmwareEntry {
        id: "spdif_tx",
        tier: "Post-Freeze (Audio)",
        clock_label: "60 MHz",
        rate_label: "S/PDIF BMC (20c/bit)",
        features: "Preamble 'B', Bi-phase Mark Code, inline GF(2) even parity",
        source: include_str!("../../../firmware/spdif_tx.asm"),
    },
    FirmwareEntry {
        id: "apa102_tx",
        tier: "Post-Freeze (LED)",
        clock_label: "60 MHz",
        rate_label: "15 Mbps APA102 DotStar",
        features: "32b start + GRB frames + 32b end, side-set CLK, 4c/bit exact",
        source: include_str!("../../../firmware/apa102_tx.asm"),
    },
    FirmwareEntry {
        id: "tm1637_tx",
        tier: "Post-Freeze (Disp)",
        clock_label: "60 MHz",
        rate_label: "TM1637 2-Wire OD",
        features: "HW OD DIO/CLK, LSB-first START/ACK/STOP display driver",
        source: include_str!("../../../firmware/tm1637_tx.asm"),
    },
    FirmwareEntry {
        id: "servo_pwm_tx",
        tier: "Post-Freeze (Motor)",
        clock_label: "60 MHz",
        rate_label: "RC Servo PWM (10c/tick)",
        features: "Programmable 10..20 tick pulse width inside 40-tick frame",
        source: include_str!("../../../firmware/servo_pwm_tx.asm"),
    },
    FirmwareEntry {
        id: "vga_sync_gen",
        tier: "Post-Freeze (Disp)",
        clock_label: "60 MHz",
        rate_label: "VGA HSYNC/VSYNC Gen",
        features: "FP/HSYNC(32c)/BP/Active scanline timing + VSYNC pulse",
        source: include_str!("../../../firmware/vga_sync_gen.asm"),
    },
    FirmwareEntry {
        id: "quad_enc_rx",
        tier: "Post-Freeze (Motor)",
        clock_label: "60 MHz",
        rate_label: "AB Quadrature Decoder",
        features: "Rising-edge A lock + B phase direction sign -> RX FIFO",
        source: include_str!("../../../firmware/quad_enc_rx.asm"),
    },
    FirmwareEntry {
        id: "step_dir_tx",
        tier: "Post-Freeze (Motor)",
        clock_label: "60 MHz",
        rate_label: "CNC Step/Dir (40c/step)",
        features: "Programmable direction + exact 20c/20c step pulse train",
        source: include_str!("../../../firmware/step_dir_tx.asm"),
    },
    FirmwareEntry {
        id: "mdio_c22_master",
        tier: "Post-Freeze (Net)",
        clock_label: "60 MHz",
        rate_label: "3 MHz MDIO Clause 22",
        features: "32b preamble + ST/OP/PHYAD/REGAD/TA/DATA, side-set MDC",
        source: include_str!("../../../firmware/mdio_c22_master.asm"),
    },
    FirmwareEntry {
        id: "sd_spi_cmd",
        tier: "Post-Freeze (Stor)",
        clock_label: "60 MHz",
        rate_label: "7.5 MHz SD SPI CMD48",
        features: "40b cmd+arg + inline HW CRC-7 (0x09) + stop-bit trailer",
        source: include_str!("../../../firmware/sd_spi_cmd.asm"),
    },
    FirmwareEntry {
        id: "hdmi_cec_tx",
        tier: "Post-Freeze (AV)",
        clock_label: "60 MHz",
        rate_label: "HDMI-CEC Open-Drain",
        features: "HW OD, start 120c/40c, asymmetric 0/1 bits, EOM & ACK slot",
        source: include_str!("../../../firmware/hdmi_cec_tx.asm"),
    },
    FirmwareEntry {
        id: "qi_ask_tx",
        tier: "Post-Freeze (Power)",
        clock_label: "60 MHz",
        rate_label: "Qi Wireless ASK/BMC",
        features: "11-bit preamble + BMC header/data + XOR checksum (15c half)",
        source: include_str!("../../../firmware/qi_ask_tx.asm"),
    },
    FirmwareEntry {
        id: "dht22_master",
        tier: "Post-Freeze (Sens)",
        clock_label: "60 MHz",
        rate_label: "DHT22 Single-Wire OD",
        features: "HW OD start pulse, presence lock, 8x edge_delta RX capture",
        source: include_str!("../../../firmware/dht22_master.asm"),
    },
    FirmwareEntry {
        id: "spi_flash_read",
        tier: "Post-Freeze (Stor)",
        clock_label: "60 MHz",
        rate_label: "15 MHz JEDEC Flash 0x03",
        features: "CS_N + opcode 0x03 + 24b addr + streaming RX bytes",
        source: include_str!("../../../firmware/spi_flash_read.asm"),
    },
    FirmwareEntry {
        id: "uart_9n1_tx",
        tier: "Post-Freeze (Ind)",
        clock_label: "60 MHz",
        rate_label: "1 Mbaud 9N1 (RS-485)",
        features: "9-bit address-mark multiprocessor serial TX (60c/bit exact)",
        source: include_str!("../../../firmware/uart_9n1_tx.asm"),
    },
    FirmwareEntry {
        id: "diff_manchester_tx",
        tier: "Post-Freeze (Net)",
        clock_label: "60 MHz",
        rate_label: "3 Mbps Diff Manchester",
        features: "IEEE 802.5 transition-coded clock+data (10c half-bit exact)",
        source: include_str!("../../../firmware/diff_manchester_tx.asm"),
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
    fn all_63_firmwares_assemble_fit_256_and_pass_static_timing() {
        let all = assemble_all();
        assert_eq!(all.len(), 63);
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
