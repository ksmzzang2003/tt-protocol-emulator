//! Concurrent 3-protocol demo: UART + SPI + I2C on three lanes at once.
//!
//! The same three flagship firmwares that pass individually in `tta_verify`
//! (uart_tx, spi_master_m0, i2c_master_od) are loaded into three separate
//! lanes and stepped in one shared cycle loop, exactly as the 5-lane silicon
//! runs them. Every wire is decoded and checked, and the demo asserts a
//! non-trivial window in which all three protocols are mid-frame at the
//! same time. No hardware or flagship firmware is changed: this is a
//! firmware/demo composition only.
//!
//! Run: cargo run --release -p chronos_tta --bin concurrent_3proto_demo
//! The lane model used here is the one proven cycle-identical to the
//! Verilated RTL by the 1M-cycle lockstep diff in `tta_verify`, which also
//! runs this same scenario on real RTL lanes (section 3.29).

use chronos_tta::flagships;
use chronos_tta::TtaLane;

fn decode_uart_bytes(trace: &[(u8, u8)], bit_cycles: usize) -> Vec<u8> {
    let mut out = Vec::new();
    let mut i = 0;
    let mut seen_idle = false;
    while i < trace.len() {
        let hi = (trace[i].1 & 1) != 0 && (trace[i].0 & 1) != 0;
        let lo = (trace[i].1 & 1) != 0 && (trace[i].0 & 1) == 0;
        if !seen_idle {
            if hi {
                seen_idle = true;
            }
            i += 1;
            continue;
        }
        if lo {
            let start = i;
            let mut b = 0u8;
            for bit in 0..8 {
                let s = start + bit_cycles + bit * bit_cycles + bit_cycles / 2;
                if s < trace.len() && (trace[s].0 & 1) != 0 {
                    b |= 1 << bit;
                }
            }
            out.push(b);
            i = start + 9 * bit_cycles + bit_cycles / 2;
            seen_idle = false;
        } else {
            i += 1;
        }
    }
    out
}

fn main() {
    // Lane 0: UART TX, 10 cycles/bit. Lane 1: SPI master mode 0, slowed to
    // 25-cycle half periods so its frame spans the others. Lane 2: I2C
    // master (open-drain), 12-cycle quarters.
    let uart_prog = flagships::uart_tx(10);
    let spi_prog = flagships::spi_master_m0(25);
    let i2c_prog = flagships::i2c_master_od(12);

    let mut lane_uart = TtaLane::new(true);
    let mut lane_spi = TtaLane::new(true);
    let mut lane_i2c = TtaLane::new(true);
    lane_uart.load_program(&uart_prog);
    lane_spi.load_program(&spi_prog);
    lane_i2c.load_program(&i2c_prog);

    let msg = b"C7!";
    for &b in msg {
        lane_uart.tx_fifo.push_back(b);
    }
    lane_spi.tx_fifo.push_back(0xA5);
    lane_i2c.tx_fifo.push_back(0x42);
    lane_i2c.tx_fifo.push_back(0x9B);

    let miso_byte: u8 = 0x3C;
    let mut uart_trace: Vec<(u8, u8)> = Vec::new();
    let mut mosi = 0u8;
    let mut prev_sck = 0u8;
    let mut spi_bit_idx = 0usize;
    let mut od_vios = 0u32;
    let mut saw_start = false;
    let mut saw_stop = false;
    let mut prev_sda = 1u8;
    let mut prev_scl = 1u8;
    let mut i2c_bits: Vec<u8> = Vec::new();
    let mut halt_cyc = [None::<u32>; 3];
    let mut overlap_cycles = 0u32;

    for c in 0..4000u16 {
        // All three lanes advance in the same cycle, as on silicon.
        let cur_miso = if spi_bit_idx < 8 {
            (miso_byte >> (7 - spi_bit_idx)) & 1
        } else {
            0
        };
        lane_uart.step(true, false, c, 0, 0, false, 0);
        lane_spi.step(true, false, c, cur_miso << 3, 0, false, 0);
        lane_i2c.step(true, false, c, 0, 0, false, 0); // slave ACKs low

        uart_trace.push((lane_uart.pin_out, lane_uart.pin_oe));

        let sck = (lane_spi.pin_out >> 1) & 1;
        if sck == 1 && prev_sck == 0 && ((lane_spi.pin_out >> 2) & 1) == 0 {
            mosi = (mosi << 1) | (lane_spi.pin_out & 1);
        }
        if sck == 0 && prev_sck == 1 && ((lane_spi.pin_out >> 2) & 1) == 0 {
            spi_bit_idx += 1;
        }
        prev_sck = sck;

        if (lane_i2c.od_mask & lane_i2c.pin_out & lane_i2c.pin_oe) != 0 {
            od_vios += 1;
        }
        let sda = if (lane_i2c.pin_oe & 1) != 0 {
            lane_i2c.pin_out & 1
        } else {
            1
        };
        let scl = if (lane_i2c.pin_oe & 2) != 0 {
            (lane_i2c.pin_out >> 1) & 1
        } else {
            1
        };
        if scl == 1 && prev_scl == 1 && prev_sda == 1 && sda == 0 {
            saw_start = true;
        }
        if scl == 1 && prev_scl == 1 && prev_sda == 0 && sda == 1 {
            saw_stop = true;
        }
        if saw_start && scl == 1 && prev_scl == 0 {
            i2c_bits.push(sda);
        }
        prev_sda = sda;
        prev_scl = scl;

        let halted = [lane_uart.halted, lane_spi.halted, lane_i2c.halted];
        for (i, &h) in halted.iter().enumerate() {
            if h && halt_cyc[i].is_none() {
                halt_cyc[i] = Some(c as u32);
            }
        }
        if halted.iter().all(|&h| !h) {
            overlap_cycles += 1;
        }
        if halted.iter().all(|&h| h) {
            break;
        }
    }

    let decoded = decode_uart_bytes(&uart_trace, 10);
    assert_eq!(decoded, msg, "UART mismatch: {:?}", decoded);
    assert_eq!(mosi, 0xA5, "SPI MOSI {mosi:02x}");
    let spi_rx = lane_spi.rx_fifo.pop_front().expect("SPI RX byte");
    assert_eq!(spi_rx, 0x3C, "SPI MISO {spi_rx:02x}");
    assert_eq!(od_vios, 0, "I2C open-drain violations");
    assert!(saw_start && saw_stop, "I2C START/STOP missing");
    assert!(i2c_bits.len() >= 17, "I2C bits {:?}", i2c_bits);
    let b0 = i2c_bits[0..8].iter().fold(0u8, |a, &x| (a << 1) | x);
    let b1 = i2c_bits[9..17].iter().fold(0u8, |a, &x| (a << 1) | x);
    assert_eq!((b0, b1), (0x42, 0x9B), "I2C bytes {b0:02x} {b1:02x}");
    assert!(
        overlap_cycles >= 50,
        "protocols did not overlap mid-frame: {overlap_cycles} cycles"
    );

    println!(
        "OK concurrent 3-protocol demo: UART \"{}\" + SPI MOSI=0x{:02X}/MISO=0x{:02X} + \
         I2C addr=0x{:02X} data=0x{:02X} (START/STOP, od_vios=0)",
        String::from_utf8_lossy(&decoded),
        mosi,
        spi_rx,
        b0,
        b1
    );
    println!(
        "   halt cycles uart={:?} spi={:?} i2c={:?}; all-three-active overlap = {} cycles",
        halt_cyc[0], halt_cyc[1], halt_cyc[2], overlap_cycles
    );
}
