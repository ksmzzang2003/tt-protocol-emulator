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
    // ---- Wave 3 Post-Freeze Expansion (+42 firmwares, 0 RTL edits -> 105 total) ----
    // Industrial / Fieldbus / Telecom (10)
    FirmwareEntry { id: "profibus_dp_tx", tier: "Post-Freeze (Ind)", clock_label: "60 MHz", rate_label: "1.5 Mbps RS-485 8E1", features: "Even parity + DE enable envelope, 40c/bit exact", source: include_str!("../../../firmware/profibus_dp_tx.asm") },
    FirmwareEntry { id: "hart_fsk_tx", tier: "Post-Freeze (Ind)", clock_label: "60 MHz", rate_label: "Bell-202 FSK", features: "Dual-frequency mark/space carrier synthesis", source: include_str!("../../../firmware/hart_fsk_tx.asm") },
    FirmwareEntry { id: "knx_tp_tx", tier: "Post-Freeze (Ind)", clock_label: "60 MHz", rate_label: "KNX TP1", features: "1/3-bit dominant pulse + recessive rest", source: include_str!("../../../firmware/knx_tp_tx.asm") },
    FirmwareEntry { id: "m_bus_tx", tier: "Post-Freeze (Ind)", clock_label: "60 MHz", rate_label: "EN 13757-2 M-Bus", features: "Wired current-loop 8E1, 30c/bit exact", source: include_str!("../../../firmware/m_bus_tx.asm") },
    FirmwareEntry { id: "biss_c_master", tier: "Post-Freeze (Ind)", clock_label: "60 MHz", rate_label: "7.5 MHz BiSS-C", features: "MA clock + ACK/start + 16b SLO encoder RX", source: include_str!("../../../firmware/biss_c_master.asm") },
    FirmwareEntry { id: "ssi_encoder_rx", tier: "Post-Freeze (Ind)", clock_label: "60 MHz", rate_label: "6 MHz SSI", features: "Clocked 16-bit Gray-code encoder reader", source: include_str!("../../../firmware/ssi_encoder_rx.asm") },
    FirmwareEntry { id: "rs485_tx_de", tier: "Post-Freeze (Ind)", clock_label: "60 MHz", rate_label: "3 Mbps RS-485", features: "Auto DE lead-in/hold turnaround envelope", source: include_str!("../../../firmware/rs485_tx_de.asm") },
    FirmwareEntry { id: "e1_hdb3_tx", tier: "Post-Freeze (Ind)", clock_label: "60 MHz", rate_label: "ITU-T E1 HDB3", features: "Bipolar +/- rail AMI with 4-zero violation", source: include_str!("../../../firmware/e1_hdb3_tx.asm") },
    FirmwareEntry { id: "t1_ami_tx", tier: "Post-Freeze (Ind)", clock_label: "60 MHz", rate_label: "DS1/T1 AMI", features: "Alternating mark inversion bipolar +/- rails", source: include_str!("../../../firmware/t1_ami_tx.asm") },
    FirmwareEntry { id: "cc_link_tx", tier: "Post-Freeze (Ind)", clock_label: "60 MHz", rate_label: "CC-Link Fieldbus", features: "0x7E flag + inline HW CRC-16/CCITT", source: include_str!("../../../firmware/cc_link_tx.asm") },
    // Automotive / Avionics / Space (10)
    FirmwareEntry { id: "arinc429_tx", tier: "Post-Freeze (Aero)", clock_label: "60 MHz", rate_label: "ARINC 429 BRZ", features: "Bipolar Return-to-Zero +/- rail encoding", source: include_str!("../../../firmware/arinc429_tx.asm") },
    FirmwareEntry { id: "spacewire_ds_tx", tier: "Post-Freeze (Aero)", clock_label: "60 MHz", rate_label: "10 Mbps SpaceWire", features: "ECSS Data-Strobe (DS) transition encoding", source: include_str!("../../../firmware/spacewire_ds_tx.asm") },
    FirmwareEntry { id: "flexray_tx", tier: "Post-Freeze (Auto)", clock_label: "60 MHz", rate_label: "FlexRay Dual-Ch", features: "TSS + BSS + differential BP/BM pair", source: include_str!("../../../firmware/flexray_tx.asm") },
    FirmwareEntry { id: "can_fd_tx", tier: "Post-Freeze (Auto)", clock_label: "60 MHz", rate_label: "CAN-FD BRS (4x)", features: "Dynamic mid-frame baud switch (40c->10c) + CRC15", source: include_str!("../../../firmware/can_fd_tx.asm") },
    FirmwareEntry { id: "psi5_rx", tier: "Post-Freeze (Auto)", clock_label: "60 MHz", rate_label: "PSI5 Sensor RX", features: "Edge-delta Manchester airbag sensor capture", source: include_str!("../../../firmware/psi5_rx.asm") },
    FirmwareEntry { id: "j1708_tx", tier: "Post-Freeze (Auto)", clock_label: "60 MHz", rate_label: "SAE J1708 8N1", features: "Heavy-duty RS-485 bus TX, 20c/bit exact", source: include_str!("../../../firmware/j1708_tx.asm") },
    FirmwareEntry { id: "iso9141_kline", tier: "Post-Freeze (Auto)", clock_label: "60 MHz", rate_label: "ISO 9141 K-Line", features: "OBD-II strictly open-drain 8N1 (shift_peek)", source: include_str!("../../../firmware/iso9141_kline.asm") },
    FirmwareEntry { id: "swcan_tx", tier: "Post-Freeze (Auto)", clock_label: "60 MHz", rate_label: "GMLAN SWCAN", features: "Single-wire OD CAN + SOF + inline CRC-15", source: include_str!("../../../firmware/swcan_tx.asm") },
    FirmwareEntry { id: "nmea0183_tx", tier: "Post-Freeze (Aero)", clock_label: "60 MHz", rate_label: "NMEA 0183 GPS", features: "8N1 sentence stream + appended XOR checksum", source: include_str!("../../../firmware/nmea0183_tx.asm") },
    FirmwareEntry { id: "lin_break_detect", tier: "Post-Freeze (Auto)", clock_label: "60 MHz", rate_label: "LIN Break RX", features: "Dominant break width measure + trap 0xE3 runt", source: include_str!("../../../firmware/lin_break_detect.asm") },
    // Consumer / Smart Home / RC / IR (8)
    FirmwareEntry { id: "rc5_ir_tx", tier: "Post-Freeze (RC/IR)", clock_label: "60 MHz", rate_label: "Philips RC-5 IR", features: "Bi-phase Manchester IR TX (16c half exact)", source: include_str!("../../../firmware/rc5_ir_tx.asm") },
    FirmwareEntry { id: "rc6_ir_tx", tier: "Post-Freeze (RC/IR)", clock_label: "60 MHz", rate_label: "Philips RC-6 IR", features: "Leader pulse + bi-phase Manchester (10c half)", source: include_str!("../../../firmware/rc6_ir_tx.asm") },
    FirmwareEntry { id: "x10_tx", tier: "Post-Freeze (Home)", clock_label: "60 MHz", rate_label: "X10 Powerline", features: "Complementary 120 kHz burst-pair encoding", source: include_str!("../../../firmware/x10_tx.asm") },
    FirmwareEntry { id: "opentherm_tx", tier: "Post-Freeze (Home)", clock_label: "60 MHz", rate_label: "OpenTherm HVAC", features: "Start/stop + Manchester frame (20c half exact)", source: include_str!("../../../firmware/opentherm_tx.asm") },
    FirmwareEntry { id: "sbus_rx", tier: "Post-Freeze (RC/IR)", clock_label: "60 MHz", rate_label: "Futaba SBUS RX", features: "Inverted 8N1 start-edge RX + XOR 0xFF decode", source: include_str!("../../../firmware/sbus_rx.asm") },
    FirmwareEntry { id: "crsf_tx", tier: "Post-Freeze (RC/IR)", clock_label: "60 MHz", rate_label: "TBS CRSF RC", features: "8N1 stream + inline HW CRC-8/DVB-S2 (0xD5)", source: include_str!("../../../firmware/crsf_tx.asm") },
    FirmwareEntry { id: "ibus_tx", tier: "Post-Freeze (RC/IR)", clock_label: "60 MHz", rate_label: "FlySky i-BUS", features: "8N1 stream + 16-bit inverted sum checksum", source: include_str!("../../../firmware/ibus_tx.asm") },
    FirmwareEntry { id: "dsmx_tx", tier: "Post-Freeze (RC/IR)", clock_label: "60 MHz", rate_label: "Spektrum DSMX", features: "16c/bit exact satellite RC receiver TX", source: include_str!("../../../firmware/dsmx_tx.asm") },
    // Display / Sensor / Memory / Auth (8)
    FirmwareEntry { id: "max7219_tx", tier: "Post-Freeze (Disp)", clock_label: "60 MHz", rate_label: "MAX7219 Matrix", features: "16-bit addr+data shift + LOAD latch pulse", source: include_str!("../../../firmware/max7219_tx.asm") },
    FirmwareEntry { id: "ws2801_tx", tier: "Post-Freeze (Disp)", clock_label: "60 MHz", rate_label: "10 MHz WS2801", features: "Clocked 2-wire RGB LED strip + latch pause", source: include_str!("../../../firmware/ws2801_tx.asm") },
    FirmwareEntry { id: "sk6812_rgbw_tx", tier: "Post-Freeze (Disp)", clock_label: "60 MHz", rate_label: "800 kHz SK6812W", features: "32-bit GRBW PWM (T0H=18c, T1H=36c exact)", source: include_str!("../../../firmware/sk6812_rgbw_tx.asm") },
    FirmwareEntry { id: "hd44780_4bit", tier: "Post-Freeze (Disp)", clock_label: "60 MHz", rate_label: "HD44780 4-Bit", features: "Parallel nibble bus D7..D4 + side-set EN strobe", source: include_str!("../../../firmware/hd44780_4bit.asm") },
    FirmwareEntry { id: "hx711_rx", tier: "Post-Freeze (Sens)", clock_label: "60 MHz", rate_label: "HX711 24-Bit ADC", features: "DOUT ready wait + 24b RX + 25th gain pulse", source: include_str!("../../../firmware/hx711_rx.asm") },
    FirmwareEntry { id: "ads1115_i2c", tier: "Post-Freeze (Sens)", clock_label: "60 MHz", rate_label: "ADS1115 I2C ADC", features: "Strictly open-drain START/data/ACK/STOP write", source: include_str!("../../../firmware/ads1115_i2c.asm") },
    FirmwareEntry { id: "microwire_93c46", tier: "Post-Freeze (Mem)", clock_label: "60 MHz", rate_label: "93C46 MICROWIRE", features: "Active-HIGH CS + mandatory '1' start + cmd TX", source: include_str!("../../../firmware/microwire_93c46.asm") },
    FirmwareEntry { id: "swi_atsha_tx", tier: "Post-Freeze (Auth)", clock_label: "60 MHz", rate_label: "ATSHA204A SWI", features: "Crypto auth OD single-wire 2-pulse/1-pulse", source: include_str!("../../../firmware/swi_atsha_tx.asm") },
    // Timing / LFSR / Multi-Lane Meta (6)
    FirmwareEntry { id: "dcf77_tx", tier: "Post-Freeze (Time)", clock_label: "60 MHz", rate_label: "DCF77 Timecode", features: "AM carrier drop PWM (0=16c, 1=32c exact)", source: include_str!("../../../firmware/dcf77_tx.asm") },
    FirmwareEntry { id: "irig_b_tx", tier: "Post-Freeze (Time)", clock_label: "60 MHz", rate_label: "IRIG-B Timecode", features: "Marker(40c)/One(25c)/Zero(10c) PWM framing", source: include_str!("../../../firmware/irig_b_tx.asm") },
    FirmwareEntry { id: "pps_sync_gen", tier: "Post-Freeze (Time)", clock_label: "60 MHz", rate_label: "Precision 1-PPS", features: "Programmable N-pulse exact reference train", source: include_str!("../../../firmware/pps_sync_gen.asm") },
    FirmwareEntry { id: "prbs7_lfsr_tx", tier: "Post-Freeze (BERT)", clock_label: "60 MHz", rate_label: "10 Mbps PRBS-7", features: "Inline HW LFSR (x^7+x^6+1) BERT stream", source: include_str!("../../../firmware/prbs7_lfsr_tx.asm") },
    FirmwareEntry { id: "bus_arbiter_2l", tier: "Post-Freeze (Meta)", clock_label: "60 MHz", rate_label: "2-Lane Arbiter", features: "Event wait -> 4c token grant over 16b xbar", source: include_str!("../../../firmware/bus_arbiter_2l.asm") },
    FirmwareEntry { id: "proto_bridge_lin_uart", tier: "Post-Freeze (Meta)", clock_label: "60 MHz", rate_label: "LIN->UART Bridge", features: "Zero-host xbar RX -> 8N1 UART TX forwarder", source: include_str!("../../../firmware/proto_bridge_lin_uart.asm") },
    // Wave 4 Flagship Stretch Protocols (+3 firmwares -> 108 total, 85 post-freeze, 0 RTL edits)
    FirmwareEntry { id: "rmii_100m_rx_match", tier: "Post-Freeze (100M)", clock_label: "50 MHz", rate_label: "100 Mb/s RMII RX", features: "2b/clk dibit ingest, 4B header matcher -> HIT pin", source: include_str!("../../../firmware/rmii_100m_rx_match.asm") },
    FirmwareEntry { id: "usb_fs_12m_tx", tier: "Post-Freeze (USB-FS)", clock_label: "48 MHz", rate_label: "12 Mb/s USB-FS TX", features: "4c/bit exact NRZI LUT16 + RLC6 + CRC16 + 8c SE0", source: include_str!("../../../firmware/usb_fs_12m_tx.asm") },
    FirmwareEntry { id: "i2c_auto_target", tier: "Post-Freeze (Auto)", clock_label: "60 MHz", rate_label: "Autonomous I2C", features: "Host-disconnected OD target (CSR_PIN_RECLAIM=1)", source: include_str!("../../../firmware/i2c_auto_target.asm") },
    // Chronos-6 Showcase Flagships (+4 firmwares -> 112 total, 39 Tier 1 flagships)
    FirmwareEntry { id: "mlt3_100basetx_tx", tier: "Tier 1 (Mealy4)", clock_label: "60 MHz", rate_label: "100BASE-TX MLT-3", features: "4-state Mealy LUT16=0x7866, exact 8c/bit, 2-bit phase", source: include_str!("../../../firmware/mlt3_100basetx_tx.asm") },
    FirmwareEntry { id: "ami_t1_4state_tx", tier: "Tier 1 (Mealy4)", clock_label: "60 MHz", rate_label: "T1 Bipolar AMI", features: "4-state Mealy LUT16=0x3CAA, alternating mark polarity", source: include_str!("../../../firmware/ami_t1_4state_tx.asm") },
    FirmwareEntry { id: "deglitch_rx", tier: "Tier 1 (Mealy4)", clock_label: "60 MHz", rate_label: "Maj3 Deglitch RX", features: "4-state Mealy LUT16=0xAAE8, 1c HW glitch rejection", source: include_str!("../../../firmware/deglitch_rx.asm") },
    FirmwareEntry { id: "meta_self_synth", tier: "Tier 1 (Meta)", clock_label: "60 MHz", rate_label: "Zero-Host Synth", features: "Autonomous XBAR dst=5/6/7 SRAM DMA & live hot-swap", source: include_str!("../../../firmware/meta_self_synth.asm") },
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
    fn all_112_firmwares_assemble_fit_256_and_pass_static_timing() {
        let all = assemble_all();
        assert_eq!(all.len(), 112);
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
