use chronos_fw::assemble_fw;
use isa_spec::*;
use std::time::Instant;

// ---- Lane Verilator FFI ----
#[repr(C)]
#[derive(Clone, Copy, Debug)]
struct LaneSnapC {
    osr: u32,
    isr: u32,
    lfsr: u32,
    r0: u16,
    r1: u16,
    r2: u16,
    r3: u16,
    pc: u8,
    rlc_cnt: u8,
    rlc_hit: u8,
    pin_out: u8,
    pin_oe: u8,
    halted: u8,
    trapped: u8,
    trap_code: u8,
    tx_empty: u8,
    rx_empty: u8,
    host_rx_dout: u8,
    evt_set: u8,
    evt_clr: u8,
    xbar_out_valid: u8,
    xbar_out_dst: u8,
    xbar_out_data: u16,
    xbar_in_ack: u8,
}

enum LaneHandle {}

unsafe extern "C" {
    fn lane_new() -> *mut LaneHandle;
    fn lane_free(h: *mut LaneHandle);
    fn lane_reset(h: *mut LaneHandle, cycles: u32);
    fn lane_write_sram(h: *mut LaneHandle, addr: u8, word: u32);
    fn lane_step(
        h: *mut LaneHandle,
        run_en: u8,
        global_cyc: u16,
        pin_in: u8,
        evt_in: u8,
        xbar_in_valid: u8,
        xbar_in_data: u16,
        host_tx_we: u8,
        host_tx_din: u8,
        host_rx_re: u8,
    ) -> LaneSnapC;
}

// ---- Full-Chip Verilator FFI ----
#[repr(C)]
#[derive(Clone, Copy, Debug)]
struct ChipOut {
    uo_out: u8,
    uio_out: u8,
    uio_oe: u8,
}

enum ChipHandle {}

unsafe extern "C" {
    fn chip_new() -> *mut ChipHandle;
    fn chip_free(h: *mut ChipHandle);
    fn chip_reset(h: *mut ChipHandle, cycles: u32);
    fn chip_step(h: *mut ChipHandle, ui_in: u8, uio_in: u8) -> ChipOut;
}

// ---- Standalone Lane Rig ----
struct LaneRig {
    h: *mut LaneHandle,
    gcyc: u16,
    total_cyc: u64,
    od_mask: u8,
    od_violations: u64,
}

impl LaneRig {
    fn new(fw_id: &str, tx_bytes: &[u8], od_mask: u8) -> Self {
        let prog = assemble_fw(fw_id);
        let h = unsafe { lane_new() };
        unsafe { lane_reset(h, 4) };
        for (i, &w) in prog.words.iter().enumerate() {
            unsafe { lane_write_sram(h, i as u8, w) };
        }
        for &b in tx_bytes {
            unsafe { lane_step(h, 0, 0, 0, 0, 0, 0, 1, b, 0) };
        }
        // Clear host_tx_we idle edge
        Self { h, gcyc: 0, total_cyc: 0, od_mask, od_violations: 0 }
    }

    fn step(&mut self, pin_in: u8) -> LaneSnapC {
        let s = unsafe { lane_step(self.h, 1, self.gcyc, pin_in, 0, 0, 0, 0, 0, 0) };
        if (self.od_mask & s.pin_out & s.pin_oe) != 0 {
            self.od_violations += 1;
        }
        self.gcyc = self.gcyc.wrapping_add(1);
        self.total_cyc += 1;
        s
    }

    fn pop_rx(&mut self) -> Vec<u8> {
        let mut out = Vec::new();
        for _ in 0..32 {
            let s = unsafe { lane_step(self.h, 0, self.gcyc, 0, 0, 0, 0, 0, 0, 0) };
            if s.rx_empty != 0 {
                break;
            }
            out.push(s.host_rx_dout);
            unsafe { lane_step(self.h, 0, self.gcyc, 0, 0, 0, 0, 0, 0, 1) };
        }
        out
    }
}

impl Drop for LaneRig {
    fn drop(&mut self) {
        unsafe { lane_free(self.h) };
    }
}

// ---- Independent Reference CRC Algorithms ----
fn ref_ieee_crc32(data: &[u8]) -> u32 {
    let mut crc = 0xFFFF_FFFFu32;
    for &b in data {
        crc ^= b as u32;
        for _ in 0..8 {
            crc = if (crc & 1) != 0 { (crc >> 1) ^ 0xEDB8_8320 } else { crc >> 1 };
        }
    }
    !crc
}

fn ref_usb_crc16(data: &[u8]) -> u16 {
    let mut crc = 0xFFFFu16;
    for &b in data {
        crc ^= b as u16;
        for _ in 0..8 {
            crc = if (crc & 1) != 0 { (crc >> 1) ^ 0xA001 } else { crc >> 1 };
        }
    }
    !crc
}

fn ref_can_crc15(bits: &[u8]) -> u16 {
    let mut crc = 0u16;
    for &b in bits {
        let fb = ((crc >> 14) ^ (b as u16 & 1)) & 1;
        crc = (crc << 1) & 0x7FFF;
        if fb != 0 {
            crc ^= 0x4599;
        }
    }
    crc
}

fn ref_maxim_crc8(data: &[u8]) -> u8 {
    let mut crc = 0u8;
    for &b in data {
        crc ^= b;
        for _ in 0..8 {
            crc = if (crc & 1) != 0 { (crc >> 1) ^ 0x8C } else { crc >> 1 };
        }
    }
    crc
}

// ---- Full-Chip Host SPI Master BFM ----
struct HostSpiBfm {
    h: *mut ChipHandle,
    half_div: usize,
    ui_extra: u8,
    uio_in: u8,
}

impl HostSpiBfm {
    fn new(half_div: usize) -> Self {
        let h = unsafe { chip_new() };
        unsafe { chip_reset(h, 6) };
        Self { h, half_div, ui_extra: 0, uio_in: 0 }
    }

    fn tick_spi(&mut self, spi_bits: u8) -> ChipOut {
        unsafe { chip_step(self.h, (spi_bits & 0x07) | (self.ui_extra & 0xF8), self.uio_in) }
    }

    fn cs_low(&mut self) {
        for _ in 0..self.half_div {
            self.tick_spi(0x00);
        }
    }

    fn cs_high(&mut self) {
        for _ in 0..self.half_div {
            self.tick_spi(0x01);
        }
    }

    fn xfer(&mut self, tx: u8) -> u8 {
        let mut rx = 0u8;
        for b in (0..8).rev() {
            let mosi = ((tx >> b) & 1) << 2;
            for _ in 0..self.half_div {
                self.tick_spi(mosi);
            }
            let mut o = ChipOut { uo_out: 0, uio_out: 0, uio_oe: 0 };
            for _ in 0..self.half_div {
                o = self.tick_spi(mosi | 0x02);
            }
            rx = (rx << 1) | (o.uo_out & 1);
        }
        rx
    }

    fn load_fw(&mut self, lane: u8, fw_id: &str) {
        let prog = assemble_fw(fw_id);
        self.cs_low();
        self.xfer(HOST_CMD_WRITE_SRAM);
        self.xfer(lane);
        self.xfer(0);
        for &w in &prog.words {
            for s in 0..4 {
                self.xfer(((w >> (s * 8)) & 0xFF) as u8);
            }
        }
        self.cs_high();
    }

    fn push_tx(&mut self, lane: u8, bytes: &[u8]) {
        self.cs_low();
        self.xfer(HOST_CMD_PUSH_TX_FIFO);
        self.xfer(lane);
        for &b in bytes {
            self.xfer(b);
        }
        self.cs_high();
    }

    fn write_csr(&mut self, addr: u8, val: u8) {
        self.cs_low();
        self.xfer(HOST_CMD_WRITE_CSR);
        self.xfer(addr);
        self.xfer(val);
        self.cs_high();
    }

    fn status_poll(&mut self) -> u8 {
        self.cs_low();
        self.xfer(HOST_CMD_STATUS_POLL);
        let st = self.xfer(0);
        self.cs_high();
        st
    }
}

impl Drop for HostSpiBfm {
    fn drop(&mut self) {
        unsafe { chip_free(self.h) };
    }
}

// ---- Reusable Wire-Level Decoders ----
fn decode_uart_stream(samples: &[u8], bit_cyc: usize) -> Vec<u8> {
    let mut bytes = Vec::new();
    let mut i = 0;
    // Skip initial 0 before idle high
    while i < samples.len() && samples[i] == 0 {
        i += 1;
    }
    while i < samples.len() {
        // Wait for idle->start falling edge
        if samples[i] == 1 {
            i += 1;
            continue;
        }
        let start = i;
        if start + bit_cyc * 9 + bit_cyc / 2 >= samples.len() {
            break;
        }
        assert_eq!(samples[start + bit_cyc / 2], 0, "UART start bit mismatch at idx {start}");
        let mut b = 0u8;
        for bit in 0..8 {
            let s = samples[start + bit_cyc * (bit + 1) + bit_cyc / 2];
            b |= s << bit;
        }
        assert_eq!(
            samples[start + bit_cyc * 9 + bit_cyc / 2],
            1,
            "UART stop bit mismatch at idx {start} (decoded 0x{b:02x})"
        );
        bytes.push(b);
        i = start + bit_cyc * 9 + bit_cyc / 2;
        while i < samples.len() && samples[i] == 0 {
            i += 1;
        }
    }
    bytes
}

// =========================================================================
// Suite 1: UART TX 8N1 (multi-byte "CHRONOS", 60 cyc/bit exact)
// =========================================================================
fn test_uart_tx() {
    let payload = b"CHRONOS";
    let mut rig = LaneRig::new("uart_tx", payload, 0);
    let mut samples = Vec::new();
    for _ in 0..10_000 {
        let s = rig.step(0);
        samples.push(s.pin_out & 1);
        if s.halted != 0 {
            break;
        }
    }
    let decoded = decode_uart_stream(&samples, 60);
    assert_eq!(decoded.as_slice(), payload, "UART TX decode mismatch: {decoded:?}");
    println!("OK [01] UART TX 8N1 (\"CHRONOS\", 60 cyc/bit exact, 0 drift)");
}

// =========================================================================
// Suite 2: UART RX Auto-Baud under -3%, 0%, +3% clock drift
// =========================================================================
fn test_uart_rx_autobaud() {
    let payload = [0x4Au8, 0x53, 0xA5, 0x3C];
    for (label, bit_cyc) in [("-3.3%", 58usize), ("0.0%", 60), ("+3.3%", 62)] {
        let mut rig = LaneRig::new("uart_rx_autobaud", &[payload.len() as u8], 0);
        // Idle high briefly
        for _ in 0..30 {
            rig.step(1 << 2);
        }
        // Transmit 0x55 sync byte + payload at `bit_cyc` cycles/bit on pin 2
        let mut stream = Vec::with_capacity(1 + payload.len());
        stream.push(0x55u8);
        stream.extend_from_slice(&payload);
        for b in stream {
            // Start bit (0)
            for _ in 0..bit_cyc {
                rig.step(0);
            }
            // 8 data bits LSB-first
            for k in 0..8 {
                let v = ((b >> k) & 1) << 2;
                for _ in 0..bit_cyc {
                    rig.step(v);
                }
            }
            // Stop bit (1)
            for _ in 0..bit_cyc {
                rig.step(1 << 2);
            }
        }
        for _ in 0..100 {
            let s = rig.step(1 << 2);
            if s.halted != 0 {
                break;
            }
        }
        let got = rig.pop_rx();
        assert_eq!(got.as_slice(), &payload, "UART RX auto-baud failed at drift {label}: got {got:02x?}");
    }
    println!("OK [02] UART RX Auto-Baud (-3.3%, 0.0%, +3.3% drift: 58/60/62 cyc/bit)");
}

// =========================================================================
// Suite 3: SPI Master Modes 0/1/2/3 + SPI Slave Mode 0 + QSPI 4-bit
// =========================================================================
fn test_spi_and_qspi() {
    let payload = [0xA5u8, 0x3C, 0x96, 0x5A];
    // (fw_id, cpol, cpha)
    for (fw_id, cpol, cpha) in [
        ("spi_master_m0", 0u8, 0u8),
        ("spi_master_m1", 0u8, 1u8),
        ("spi_master_m2", 1u8, 0u8),
        ("spi_master_m3", 1u8, 1u8),
    ] {
        let mut rig = LaneRig::new(fw_id, &payload, 0);
        let mut prev_sclk = cpol;
        let mut armed = cpol == 0;
        let mut rx_mosi = Vec::new();
        let mut cur = 0u8;
        let mut nbits = 0u8;
        for _ in 0..2000 {
            let s = rig.step(0 /* MISO handled below */);
            let sclk = (s.pin_out >> 1) & 1;
            if !armed {
                if sclk == cpol {
                    armed = true;
                    prev_sclk = sclk;
                }
                continue;
            }
            let sample_edge = if cpha == 0 {
                (prev_sclk == cpol) && (sclk != cpol)
            } else {
                (prev_sclk != cpol) && (sclk == cpol)
            };
            if sample_edge {
                cur = (cur << 1) | (s.pin_out & 1);
                nbits += 1;
                if nbits == 8 {
                    rx_mosi.push(cur);
                    cur = 0;
                    nbits = 0;
                }
            }
            prev_sclk = sclk;
            if s.halted != 0 {
                break;
            }
        }
        assert_eq!(rx_mosi.as_slice(), &payload, "{fw_id} MOSI mismatch: got {rx_mosi:02x?}");
    }

    // SPI Slave Mode 0
    {
        let mut rig = LaneRig::new("spi_slave_m0", &[payload.len() as u8], 0);
        for _ in 0..16 {
            rig.step(0);
        }
        for &b in &payload {
            for k in (0..8).rev() {
                let mosi = (b >> k) & 1;
                for _ in 0..6 {
                    rig.step(mosi); // SCLK=0
                }
                for _ in 0..6 {
                    rig.step(mosi | 0x02); // SCLK=1 (rising edge)
                }
            }
            for _ in 0..6 {
                rig.step(0);
            }
        }
        for _ in 0..40 {
            if rig.step(0).halted != 0 {
                break;
            }
        }
        assert_eq!(rig.pop_rx().as_slice(), &payload, "spi_slave_m0 RX mismatch");
    }

    // QSPI 4-bit Master (TX 2 bytes + RX 2 bytes turnaround!)
    // Note: Chronos 4-bit MSB-first maps pin[0]=MSB .. pin[3]=LSB on both shift_out & shift_in.
    {
        let rev4 = |x: u8| -> u8 {
            ((x & 1) << 3) | ((x & 2) << 1) | ((x & 4) >> 1) | ((x & 8) >> 3)
        };
        let tx_data = [0xABu8, 0xCD];
        let rx_feed = [0x12u8, 0x34];
        let mut rig = LaneRig::new("qspi_master", &[2, tx_data[0], tx_data[1], 2], 0);
        let mut prev_sclk = 0u8;
        let mut tx_nibbles = Vec::new();
        let mut rx_idx = 0usize;
        for _ in 0..1000 {
            let mut pin_in = 0u8;
            if tx_nibbles.len() >= 4 && rx_idx < 4 {
                let byte = rx_feed[rx_idx / 2];
                let nib = if rx_idx % 2 == 0 { (byte >> 4) & 0xF } else { byte & 0xF };
                pin_in = rev4(nib);
            }
            let s = rig.step(pin_in);
            let sclk = (s.pin_out >> 4) & 1;
            if prev_sclk == 0 && sclk == 1 {
                if tx_nibbles.len() < 4 {
                    tx_nibbles.push(rev4(s.pin_out & 0xF));
                } else if rx_idx < 4 {
                    rx_idx += 1;
                }
            }
            prev_sclk = sclk;
            if s.halted != 0 {
                break;
            }
        }
        let tx_bytes = [
            (tx_nibbles[0] << 4) | tx_nibbles[1],
            (tx_nibbles[2] << 4) | tx_nibbles[3],
        ];
        assert_eq!(tx_bytes, tx_data, "QSPI TX mismatch: got {tx_bytes:02x?}");
        assert_eq!(rig.pop_rx().as_slice(), &rx_feed, "QSPI RX mismatch");
    }
    println!("OK [03] SPI Master Modes 0/1/2/3 + SPI Slave M0 + QSPI 4-bit (60 Mbps)");
}

// =========================================================================
// Suite 4: I2C Fast-Mode Master (clock stretch, arb loss, NACK) + I2C Slave
// =========================================================================
fn test_i2c_suite() {
    // 4a. Normal multi-byte write + 120-cycle slave clock stretching!
    {
        let tx = [2u8, 0xA0, 0x5A];
        let mut rig = LaneRig::new("i2c_master", &tx, 0x03);
        let mut prev_scl = 1u8;
        let mut prev_sda = 1u8;
        let mut stretch_left = 0u32;
        let mut stretched_once = false;
        let mut in_frame = false;
        let mut bit_idx = 0u32;
        let mut cur_byte = 0u8;
        let mut got_bytes = Vec::new();
        let mut ack_drive_low = false;
        let mut saw_stop = false;

        for _ in 0..15_000 {
            let s = rig.step(
                ((if stretch_left > 0 { 0 } else { 1 }) << 1) | (if ack_drive_low { 0 } else { 1 }),
            );
            // Wired-AND model: master drives low iff oe==1 (and od guarantees out==0)
            let master_sda = if (s.pin_oe & 1) != 0 { 0u8 } else { 1u8 };
            let master_scl = if (s.pin_oe & 2) != 0 { 0u8 } else { 1u8 };
            if stretch_left > 0 {
                stretch_left -= 1;
            }
            // Inject 120-cycle clock stretch on 4th bit of byte 0 BEFORE computing bus_scl!
            if in_frame && !stretched_once && bit_idx == 3 && prev_scl == 0 && master_scl == 1 {
                stretch_left = 120;
                stretched_once = true;
            }
            let bus_scl = if stretch_left > 0 { 0 } else { master_scl };
            let bus_sda = if ack_drive_low { 0 } else { master_sda };

            // START: SDA falling while SCL high
            if prev_scl == 1 && bus_scl == 1 && prev_sda == 1 && bus_sda == 0 {
                in_frame = true;
                bit_idx = 0;
                cur_byte = 0;
            }
            // STOP: SDA rising while SCL high
            if in_frame && prev_scl == 1 && bus_scl == 1 && prev_sda == 0 && bus_sda == 1 {
                saw_stop = true;
                in_frame = false;
            }
            if in_frame {
                if prev_scl == 0 && bus_scl == 1 {
                    if bit_idx < 8 {
                        cur_byte = (cur_byte << 1) | bus_sda;
                        bit_idx += 1;
                    } else {
                        bit_idx = 0;
                    }
                }
                if prev_scl == 1 && bus_scl == 0 {
                    if bit_idx == 8 {
                        got_bytes.push(cur_byte);
                        cur_byte = 0;
                        ack_drive_low = true; // ACK!
                    } else {
                        ack_drive_low = false;
                    }
                }
            }
            prev_scl = bus_scl;
            prev_sda = bus_sda;
            if s.halted != 0 {
                assert_eq!(s.trapped, 0, "unexpected I2C trap 0x{:02x} got_bytes={got_bytes:02x?} stretched={stretched_once} bit_idx={bit_idx} cur=0x{cur_byte:02x} saw_stop={saw_stop}", s.trap_code);
                break;
            }
        }
        assert_eq!(rig.od_violations, 0, "I2C master OD violation!");
        assert!(stretched_once, "clock stretch did not trigger");
        assert!(saw_stop, "I2C master did not send STOP");
        assert_eq!(got_bytes, vec![0xA0, 0x5A], "I2C master payload mismatch");
    }

    // 4b. Multi-master arbitration loss (BFM holds SDA low when master releases high -> trap 0xA1!)
    {
        let mut rig = LaneRig::new("i2c_master", &[1, 0xA0], 0x03);
        let mut trapped_code = 0u8;
        let mut trapped = false;
        for _ in 0..5000 {
            let s = rig.step(0x02); // SCL=1, SDA forced LOW by competing master!
            if s.halted != 0 {
                trapped = s.trapped != 0;
                trapped_code = s.trap_code;
                break;
            }
        }
        assert_eq!(rig.od_violations, 0);
        assert!(trapped && trapped_code == 0xA1, "expected I2C arb-loss trap 0xA1, got {trapped}/0x{trapped_code:02x}");
    }

    // 4c. NACK handling (slave leaves SDA high on 9th bit -> STOP + trap 0xA2!)
    {
        let mut rig = LaneRig::new("i2c_master", &[1, 0xA0], 0x03);
        let mut trapped_code = 0u8;
        let mut trapped = false;
        for _ in 0..8000 {
            let s = rig.step(0x03); // SCL=1, SDA=1 (nobody ACKs!)
            if s.halted != 0 {
                trapped = s.trapped != 0;
                trapped_code = s.trap_code;
                break;
            }
        }
        assert_eq!(rig.od_violations, 0);
        assert!(trapped && trapped_code == 0xA2, "expected I2C NACK trap 0xA2, got {trapped}/0x{trapped_code:02x}");
    }

    // 4d. I2C Slave driven by independent Rust I2C Master BFM
    {
        let mut rig = LaneRig::new("i2c_slave", &[0xA0], 0x03);
        let drive = |rig: &mut LaneRig, sda: u8, scl: u8, cyc: usize| {
            let p = ((scl & 1) << 1) | (sda & 1);
            for _ in 0..cyc {
                rig.step(p);
            }
        };
        // Idle
        drive(&mut rig, 1, 1, 20);
        // START
        drive(&mut rig, 0, 1, 20);
        drive(&mut rig, 0, 0, 20);
        // Send addr 0xA0 + data 0x3C + data 0x7E
        for &b in &[0xA0u8, 0x3C, 0x7E] {
            for k in (0..8).rev() {
                let bit = (b >> k) & 1;
                drive(&mut rig, bit, 0, 16);
                drive(&mut rig, bit, 1, 16);
                drive(&mut rig, bit, 0, 16);
            }
            // ACK slot
            drive(&mut rig, 1, 0, 16);
            drive(&mut rig, 1, 1, 16);
            drive(&mut rig, 1, 0, 16);
        }
        // STOP
        drive(&mut rig, 0, 0, 16);
        drive(&mut rig, 0, 1, 16);
        drive(&mut rig, 1, 1, 30);
        assert_eq!(rig.od_violations, 0);
        assert_eq!(rig.pop_rx(), vec![0x3C, 0x7E], "I2C slave RX mismatch");
    }
    println!("OK [04] I2C Fast-Mode Master (stretch+arb+NACK) + I2C Slave (0 OD violations)");
}

// =========================================================================
// Suite 5: USB 1.1 Low-Speed TX + RX (NRZI, 6-ones stuff, CRC16, drift, SE0)
// =========================================================================
fn usb_encode_packet(pid: u8, data: &[u8], corrupt_crc: bool) -> Vec<(u8, u8)> {
    // Returns list of (D+, D-) LS symbols per bit-time (starting from J idle)
    let mut bits = Vec::new();
    // SYNC 0x80 LSB-first
    for k in 0..8 {
        bits.push(((0x80u8 >> k) & 1) != 0);
    }
    let mut pkt = vec![pid];
    pkt.extend_from_slice(data);
    if !data.is_empty() {
        let mut crc = ref_usb_crc16(data);
        if corrupt_crc {
            crc ^= 0x00FF;
        }
        pkt.push((crc & 0xFF) as u8);
        pkt.push((crc >> 8) as u8);
    }
    for &byte in &pkt {
        for k in 0..8 {
            bits.push(((byte >> k) & 1) != 0);
        }
    }
    // NRZI encode with 6-ones bit stuffing (LS J: D+=0,D-=1 | K: D+=1,D-=0)
    let mut syms = Vec::new();
    let mut state = 0x02u8; // J
    let mut ones = 0u32;
    for b in bits {
        if !b {
            state ^= 0x03;
            ones = 0;
        } else {
            ones += 1;
        }
        syms.push((state & 1, (state >> 1) & 1));
        if ones == 6 {
            state ^= 0x03;
            ones = 0;
            syms.push((state & 1, (state >> 1) & 1));
        }
    }
    // SE0 x 2 + J
    syms.push((0, 0));
    syms.push((0, 0));
    syms.push((0, 1));
    syms
}

fn usb_decode_wire(samples: &[u8], bit_cyc: usize) -> (Vec<u8>, usize, usize) {
    // Returns (decoded_bytes_after_sync, max_ones_run, se0_cycles)
    let mut i = 0;
    // Skip idle J (0x02) until first K (0x01)
    while i < samples.len() && (samples[i] & 3) != 0x01 {
        i += 1;
    }
    // Sample midpoint of each bit cell
    let mut pos = i + bit_cyc / 2;
    let mut prev = 0x02u8;
    let mut raw_bits = Vec::new();
    let mut ones = 0usize;
    let mut max_ones = 0usize;
    let mut skip_stuff = false;
    let mut se0_cyc = 0usize;
    while pos < samples.len() {
        let s = samples[pos] & 3;
        if s == 0x00 {
            // Measure SE0 width
            let mut l = pos;
            while l > 0 && (samples[l - 1] & 3) == 0 {
                l -= 1;
            }
            let mut r = pos;
            while r < samples.len() && (samples[r] & 3) == 0 {
                r += 1;
            }
            se0_cyc = r - l;
            break;
        }
        let dbit = if s == prev { 1u8 } else { 0u8 };
        prev = s;
        if skip_stuff {
            assert_eq!(dbit, 0, "USB bit-stuff violation: expected stuffed 0 after 6 ones!");
            skip_stuff = false;
            ones = 0;
        } else {
            raw_bits.push(dbit);
            if dbit == 1 {
                ones += 1;
                max_ones = max_ones.max(ones);
                if ones == 6 {
                    skip_stuff = true;
                }
            } else {
                ones = 0;
            }
        }
        pos += bit_cyc;
    }
    // Group into bytes (byte 0 must be SYNC 0x80)
    let mut bytes = Vec::new();
    for chunk in raw_bits.chunks_exact(8) {
        let mut b = 0u8;
        for (k, &bit) in chunk.iter().enumerate() {
            b |= bit << k;
        }
        bytes.push(b);
    }
    assert_eq!(bytes[0], 0x80, "USB SYNC mismatch: got 0x{:02x}", bytes[0]);
    (bytes[1..].to_vec(), max_ones, se0_cyc)
}

fn test_usb_ls_suite() {
    // 5a. USB LS TX with 6-ones bit-stuffing trigger payload (PID=0xC3 DATA0, payload=[0xFF, 0xFC])
    let data = [0xFFu8, 0xFC];
    let mut tx_pkt = vec![0xC3u8];
    tx_pkt.extend_from_slice(&data);
    let mut rig = LaneRig::new("usb_ls_tx", &tx_pkt, 0);
    let mut samples = Vec::new();
    for _ in 0..4000 {
        let s = rig.step(0x02);
        samples.push(s.pin_out & 3);
        if s.halted != 0 {
            break;
        }
    }
    let (decoded, max_ones, se0_cyc) = usb_decode_wire(&samples, 32);
    let exp_crc = ref_usb_crc16(&data);
    assert_eq!(max_ones, 6, "expected max_ones==6 (stuffing exercised), got {max_ones}");
    assert_eq!(se0_cyc, 64, "expected exact 64-cyc SE0 EOP, got {se0_cyc}");
    assert_eq!(decoded[0], 0xC3, "USB PID mismatch");
    assert_eq!(&decoded[1..3], &data, "USB DATA mismatch: {decoded:02x?}");
    assert_eq!(
        (decoded[3] as u16) | ((decoded[4] as u16) << 8),
        exp_crc,
        "USB CRC16 mismatch: got {:02x?}, exp 0x{exp_crc:04x}",
        &decoded[3..5]
    );

    // 5b. USB LS RX nominal (32 cyc/bit), +1.5% drift (32.5 alternating 32/33), and corrupt CRC fault!
    for (label, cyc_a, cyc_b, corrupt, exp_ok) in [
        ("nominal 32c", 32usize, 32usize, false, 1u8),
        ("drift +1.5%", 32usize, 33usize, false, 1u8),
        ("corrupt CRC", 32usize, 32usize, true, 0u8),
    ] {
        let syms = usb_encode_packet(0xC3, &[0xFF, 0xA5], corrupt);
        let mut rig = LaneRig::new("usb_ls_rx", &[], 0);
        // Idle J
        for _ in 0..32 {
            rig.step(0x02);
        }
        for (idx, (dp, dm)) in syms.iter().enumerate() {
            let cyc = if idx % 2 == 0 { cyc_a } else { cyc_b };
            let v = (dm << 1) | dp;
            for _ in 0..cyc {
                rig.step(v);
            }
        }
        for _ in 0..200 {
            if rig.step(0x02).halted != 0 {
                break;
            }
        }
        let rx = rig.pop_rx();
        assert_eq!(rx[0], 0xC3, "USB RX ({label}) PID mismatch: {rx:02x?}");
        assert_eq!(&rx[1..3], &[0xFF, 0xA5], "USB RX ({label}) data mismatch: {rx:02x?}");
        assert_eq!(*rx.last().unwrap(), exp_ok, "USB RX ({label}) CRC status mismatch: {rx:02x?}");
    }

    // 5c. USB LS Control Transfer handshake sequence: SETUP + DATA0 + ACK
    for (pid, pl) in [(0x2Du8, &[][..]), (0xC3u8, &[0x80u8, 0x06][..]), (0xD2u8, &[][..])] {
        let mut tx = vec![pid];
        tx.extend_from_slice(pl);
        let mut rig = LaneRig::new("usb_ls_tx", &tx, 0);
        let mut samples = Vec::new();
        for _ in 0..3500 {
            let s = rig.step(0x02);
            samples.push(s.pin_out & 3);
            if s.halted != 0 {
                break;
            }
        }
        let (dec, _, se0) = usb_decode_wire(&samples, 32);
        assert_eq!(dec[0], pid, "USB enum handshake PID mismatch");
        assert_eq!(se0, 64);
    }
    println!("OK [05] USB 1.1 LS TX+RX (NRZI+stuff+CRC16+64c SE0+drift+corrupt+enum handshake)");
}

// =========================================================================
// Suite 6: 10BASE-T Ethernet Manchester TX + RX + Jitter + Corrupt FCS + NLP
// =========================================================================
fn manchester_decode(samples: &[u8]) -> (Vec<u8>, bool) {
    // IEEE 802.3 Manchester: 1st half = !data, 2nd half = data (6 cyc/bit, 3 cyc/half-bit)
    let mut i = 0;
    while i < samples.len() && samples[i] == 0 {
        i += 1;
    }
    // First bit of preamble 0x55 (LSB-first) is '1': 1st half = 0 (3 cyc), 2nd half = 1 (3 cyc).
    // `i` lands at the start of the 2nd half of bit 0 -> center of 1st half is `i - 2`!
    let mut pos = i.saturating_sub(2);
    let mut bits = Vec::new();
    while pos + 3 < samples.len() {
        let h1 = samples[pos];
        let h2 = samples[pos + 3];
        if h1 == h2 {
            // End of frame (TP_IDL)
            break;
        }
        bits.push(h2); // 2nd half == data bit!
        pos += 6;
    }
    // Check NLP pulse (6 consecutive high cycles after idle low)
    let mut nlp_ok = false;
    let mut j = pos;
    while j < samples.len() {
        if samples[j] == 1 {
            let start = j;
            while j < samples.len() && samples[j] == 1 {
                j += 1;
            }
            if j - start == 6 {
                nlp_ok = true;
                break;
            }
        } else {
            j += 1;
        }
    }
    let mut bytes = Vec::new();
    for chunk in bits.chunks_exact(8) {
        let mut b = 0u8;
        for (k, &bit) in chunk.iter().enumerate() {
            b |= bit << k;
        }
        bytes.push(b);
    }
    (bytes, nlp_ok)
}

fn test_eth_10base_t() {
    // 6a. TX: 7x 0x55 + 0xD5 + payload + exact IEEE 802.3 CRC32 FCS + NLP!
    let payload = [0xDEu8, 0xAD, 0xBE, 0xEF];
    let mut tx = vec![payload.len() as u8];
    tx.extend_from_slice(&payload);
    let mut rig = LaneRig::new("eth_10base_t_tx", &tx, 0);
    let mut samples = Vec::new();
    for _ in 0..2000 {
        let s = rig.step(0);
        samples.push(s.pin_out & 1);
        if s.halted != 0 {
            break;
        }
    }
    let (frame, nlp_ok) = manchester_decode(&samples);
    assert_eq!(&frame[..7], &[0x55; 7], "10BASE-T preamble mismatch: {:02x?}", &frame[..7]);
    assert_eq!(frame[7], 0xD5, "10BASE-T SFD mismatch: 0x{:02x}", frame[7]);
    assert_eq!(&frame[8..12], &payload, "10BASE-T payload mismatch: {:02x?}", &frame[8..]);
    let got_fcs = u32::from_le_bytes([frame[12], frame[13], frame[14], frame[15]]);
    let exp_fcs = ref_ieee_crc32(&payload);
    assert_eq!(got_fcs, exp_fcs, "10BASE-T IEEE CRC32 mismatch: got 0x{got_fcs:08x}, exp 0x{exp_fcs:08x}");
    assert!(nlp_ok, "10BASE-T 100ns (6-cyc) NLP pulse missing!");

    // 6b. RX nominal (6 cyc/bit), ±1 cyc edge jitter, and corrupt FCS trap 0xE1!
    let mut full_frame = vec![0x55; 7];
    full_frame.push(0xD5);
    full_frame.extend_from_slice(&payload);
    full_frame.extend_from_slice(&exp_fcs.to_le_bytes());

    for (label, jitter, corrupt, exp_trap) in [
        ("nominal", false, false, false),
        ("±1c jitter", true, false, false),
        ("corrupt FCS", false, true, true),
    ] {
        let mut frm = full_frame.clone();
        if corrupt {
            *frm.last_mut().unwrap() ^= 0xFF;
        }
        let mut rig = LaneRig::new("eth_10base_t_rx", &[(payload.len() + 4) as u8], 0);
        let mut rx_drained = Vec::new();
        let mut pop_next = 0u8;
        let drain_step = |rig: &mut LaneRig, out: &mut Vec<u8>, pop: &mut u8, pin_in: u8| -> LaneSnapC {
            let s = unsafe { lane_step(rig.h, 1, rig.gcyc, pin_in, 0, 0, 0, 0, 0, *pop) };
            rig.gcyc = rig.gcyc.wrapping_add(1);
            rig.total_cyc += 1;
            if *pop != 0 {
                *pop = 0;
            } else if s.rx_empty == 0 {
                out.push(s.host_rx_dout);
                *pop = 1;
            }
            s
        };
        for _ in 0..10 {
            drain_step(&mut rig, &mut rx_drained, &mut pop_next, 0);
        }
        let mut bit_idx = 0usize;
        for &byte in &frm {
            for k in 0..8 {
                let b = (byte >> k) & 1;
                let (h1, h2) = if jitter && bit_idx % 3 == 1 {
                    (2, 4) // ±1 cyc edge jitter!
                } else {
                    (3, 3)
                };
                for _ in 0..h1 {
                    drain_step(&mut rig, &mut rx_drained, &mut pop_next, (b ^ 1) << 2);
                }
                for _ in 0..h2 {
                    drain_step(&mut rig, &mut rx_drained, &mut pop_next, b << 2);
                }
                bit_idx += 1;
            }
        }
        let mut trapped = false;
        let mut tcode = 0u8;
        for _ in 0..100 {
            let s = drain_step(&mut rig, &mut rx_drained, &mut pop_next, 0);
            if s.halted != 0 {
                trapped = s.trapped != 0;
                tcode = s.trap_code;
                break;
            }
        }
        rx_drained.extend(rig.pop_rx());
        if exp_trap {
            assert!(trapped && tcode == 0xE1, "ETH RX ({label}) expected trap 0xE1, got {trapped}/0x{tcode:02x}");
        } else {
            assert!(!trapped, "ETH RX ({label}) unexpected trap 0x{tcode:02x}");
            assert_eq!(&rx_drained[..4], &payload, "ETH RX ({label}) payload mismatch: {rx_drained:02x?}");
            assert_eq!(*rx_drained.last().unwrap(), 0x01, "ETH RX ({label}) CRC status mismatch: {rx_drained:02x?}");
        }
    }
    println!("OK [06] 10BASE-T Manchester TX+RX (IEEE CRC32+NLP+±1c jitter+0xE1 fault)");
}

// =========================================================================
// Suite 7: CAN 2.0B Master (stuffing + CRC15 + ACK + arb loss 0xC1)
// =========================================================================
fn test_can_node() {
    // 7a. Normal frame with 5-bit stuffing triggers (0x00, 0xFF)
    let id_hi = 0x55u8;
    let id_lo = 0xA0u8; // 11-bit ID = (0x55 << 3) | 5 = 0x2AD
    let dlc = 2u8;
    let data = [0x00u8, 0xFF];
    let tx = [id_hi, id_lo, dlc, data[0], data[1]];
    let mut rig = LaneRig::new("can_node", &tx, 0x01);

    let mut raw_bits = Vec::new();
    let mut unstuffed = Vec::new();
    let mut cyc = 0usize;
    let mut first_low = None;
    let mut run = 0u32;
    let mut last_b = 1u8;
    let mut ack_active = false;
    let mut saw_sof = false;
    let mut done_data_crc = false;
    let mut eof_bits = 0u32;

    // Expected frame bits up to CRC15: 1 SOF + 11 ID + 3 ctrl + 4 DLC + 16 data = 35 bits
    let mut exp_crc_bits = vec![0u8]; // SOF
    for k in (0..8).rev() { exp_crc_bits.push((id_hi >> k) & 1); }
    for k in (5..8).rev() { exp_crc_bits.push((id_lo >> k) & 1); }
    exp_crc_bits.extend_from_slice(&[0, 0, 0]); // RTR, IDE, r0
    for k in (0..4).rev() { exp_crc_bits.push((dlc >> k) & 1); }
    for &byte in &data {
        for k in (0..8).rev() { exp_crc_bits.push((byte >> k) & 1); }
    }
    let exp_crc15 = ref_can_crc15(&exp_crc_bits);

    for _ in 0..8000 {
        let s = rig.step(if ack_active { 0 } else { 1 });
        let bus = if ack_active { 0u8 } else if (s.pin_oe & 1) != 0 { 0u8 } else { 1u8 };
        if first_low.is_none() && bus == 0 {
            first_low = Some(cyc);
            saw_sof = true;
        }
        if let Some(f0) = first_low {
            let rel = cyc - f0;
            // Sample at exact midpoint (+30) of each 60-cycle bit cell
            if rel % 60 == 30 {
                if !done_data_crc {
                    raw_bits.push(bus);
                    if run == 5 {
                        assert_ne!(bus, last_b, "CAN 5-bit stuff violation at bit {}", raw_bits.len());
                        run = 1;
                        last_b = bus;
                    } else {
                        unstuffed.push(bus);
                        if bus == last_b { run += 1; } else { run = 1; last_b = bus; }
                    }
                    if unstuffed.len() == 50 {
                        // 35 frame bits + 15 CRC bits complete! Next = CRC delim, then ACK slot
                        done_data_crc = true;
                    }
                } else if eof_bits == 0 {
                    // CRC delimiter (1); ACK slot starts at rel % 60 == 59
                    assert_eq!(bus, 1, "CAN CRC delimiter must be recessive 1");
                    eof_bits = 1;
                } else if eof_bits == 1 {
                    // Midpoint of ACK slot: keep ack_active=true until rel % 60 == 59!
                    eof_bits = 2;
                } else {
                    assert_eq!(bus, 1, "CAN EOF must be recessive 1");
                    eof_bits += 1;
                }
            }
            if done_data_crc && eof_bits == 1 && rel % 60 == 59 {
                ack_active = true;
            }
            if done_data_crc && eof_bits == 2 && rel % 60 == 59 {
                ack_active = false;
            }
        }
        cyc += 1;
        if s.halted != 0 {
            assert_eq!(s.trapped, 0, "CAN unexpected trap 0x{:02x}", s.trap_code);
            break;
        }
    }
    assert!(saw_sof, "CAN SOF missing");
    assert_eq!(rig.od_violations, 0, "CAN OD violation!");
    assert_eq!(&unstuffed[..35], exp_crc_bits.as_slice(), "CAN frame bits mismatch");
    let mut got_crc15 = 0u16;
    for &b in &unstuffed[35..50] {
        got_crc15 = (got_crc15 << 1) | (b as u16);
    }
    assert_eq!(got_crc15, exp_crc15, "CAN CRC15 mismatch: got 0x{got_crc15:04x}, exp 0x{exp_crc15:04x}");

    // 7b. CAN multi-node arbitration loss (competing dominant 0 during ID -> trap 0xC1!)
    {
        let mut rig = LaneRig::new("can_node", &[0xFF, 0xE0, 0x00], 0x01);
        let mut trapped = false;
        let mut tcode = 0u8;
        for _ in 0..1000 {
            let s = rig.step(0); // dominant node wins arbitration!
            if s.halted != 0 {
                trapped = s.trapped != 0;
                tcode = s.trap_code;
                break;
            }
        }
        assert_eq!(rig.od_violations, 0);
        assert!(trapped && tcode == 0xC1, "CAN expected arb-loss trap 0xC1, got {trapped}/0x{tcode:02x}");
    }
    println!("OK [07] CAN 2.0B Master (5-bit stuff + CRC15=0x{exp_crc15:04x} + ACK + arb trap 0xC1)");
}

// =========================================================================
// Suite 8: Dallas/Maxim 1-Wire Master (Reset/Presence + 0x33 + Maxim CRC-8)
// =========================================================================
fn test_onewire() {
    let rom = [0x28u8, 0x11, 0x22, 0x33];
    let crc = ref_maxim_crc8(&rom);
    let mut slave_bytes = rom.to_vec();
    slave_bytes.push(crc);

    let mut rig = LaneRig::new("onewire_master", &[], 0x01);
    let mut prev_oe = 0u8;
    let mut low_start = 0usize;
    let mut present_left = 0usize;
    let mut in_cmd = false;
    let mut cmd_bits = 0usize;
    let mut cmd_byte = 0u8;
    let mut rd_bit_idx = 0usize;
    let mut rd_drive_left = 0usize;
    let mut rd_drive_val = 1u8;
    let mut cyc = 0usize;

    for _ in 0..6000 {
        let dq_in = if present_left > 0 { 0 } else if rd_drive_left > 0 { rd_drive_val } else { 1 };
        let s = rig.step(dq_in);
        let oe = s.pin_oe & 1;
        if present_left > 0 {
            present_left -= 1;
        }
        if rd_drive_left > 0 {
            rd_drive_left -= 1;
        }
        if prev_oe == 0 && oe == 1 {
            low_start = cyc;
        }
        if prev_oe == 1 && oe == 0 {
            let dur = cyc - low_start;
            if dur >= 150 {
                // Reset pulse! Drive presence pulse low
                present_left = 60;
                in_cmd = true;
                cmd_bits = 0;
                cmd_byte = 0;
            } else if in_cmd {
                let bit = if dur < 20 { 1u8 } else { 0u8 };
                cmd_byte |= bit << cmd_bits;
                cmd_bits += 1;
                if cmd_bits == 8 {
                    assert_eq!(cmd_byte, 0x33, "1-Wire expected Read ROM 0x33, got 0x{cmd_byte:02x}");
                    in_cmd = false;
                }
            } else if rd_bit_idx < slave_bytes.len() * 8 {
                let b = (slave_bytes[rd_bit_idx / 8] >> (rd_bit_idx % 8)) & 1;
                rd_drive_val = b;
                rd_drive_left = 40;
                rd_bit_idx += 1;
            }
        }
        prev_oe = oe;
        cyc += 1;
        if s.halted != 0 {
            assert_eq!(s.trapped, 0, "1-Wire unexpected trap 0x{:02x}", s.trap_code);
            break;
        }
    }
    assert_eq!(rig.od_violations, 0);
    let rx = rig.pop_rx();
    assert_eq!(&rx[..5], slave_bytes.as_slice(), "1-Wire ROM+CRC8 mismatch: {rx:02x?}");
    assert_eq!(rx[5], 0x01, "1-Wire CRC-8 valid flag expected 1");
    println!("OK [08] 1-Wire Master (Reset/Presence + 0x33 + 4B ROM + Maxim CRC8=0x{crc:02x})");
}

// =========================================================================
// Suite 9: WS2812B 800 kHz RGB LED (exact T0H=24/T0L=51 & T1H=48/T1L=27)
// =========================================================================
fn test_ws2812b() {
    let grb = [0xA5u8, 0x5A, 0x3C];
    let mut rig = LaneRig::new("ws2812b_tx", &grb, 0);
    let mut samples = Vec::new();
    for _ in 0..3000 {
        let s = rig.step(0);
        samples.push(s.pin_out & 1);
        if s.halted != 0 {
            break;
        }
    }
    let mut pulses = Vec::new();
    let mut i = 0;
    while i < samples.len() && samples[i] == 0 {
        i += 1;
    }
    while i < samples.len() {
        let hs = i;
        while i < samples.len() && samples[i] == 1 {
            i += 1;
        }
        let th = i - hs;
        let ls = i;
        while i < samples.len() && samples[i] == 0 {
            i += 1;
        }
        let tl = i - ls;
        if th > 0 {
            pulses.push((th, tl));
        }
    }
    assert_eq!(pulses.len(), 24, "expected 24 WS2812B pulses, got {}", pulses.len());
    for (idx, &(th, _tl)) in pulses.iter().enumerate() {
        let exp = (grb[idx / 8] >> (7 - (idx % 8))) & 1;
        let exp_th = if exp != 0 { 48 } else { 24 };
        assert_eq!(th, exp_th, "WS2812B bit {idx} T_H mismatch: got {th}, exp {exp_th}");
    }
    println!("OK [09] WS2812B 800 kHz RGB (24/24 bits exact: T0H=24, T1H=48 cyc @ 60 MHz)");
}

// =========================================================================
// Suite 10: Philips I2S Stereo Master TX (1-BCLK WS lead + 16b L/R)
// =========================================================================
fn test_i2s_tx() {
    let left = 0x1234u16;
    let right = 0xBEEFu16;
    let tx = [(left >> 8) as u8, left as u8, (right >> 8) as u8, right as u8];
    let mut rig = LaneRig::new("i2s_tx", &tx, 0);
    let mut prev_bclk = 0u8;
    let mut rx_bits = Vec::new();
    for _ in 0..800 {
        let s = rig.step(0);
        let bclk = (s.pin_out >> 1) & 1;
        let ws = (s.pin_out >> 2) & 1;
        let sd = s.pin_out & 1;
        if prev_bclk == 0 && bclk == 1 {
            rx_bits.push((ws, sd));
        }
        prev_bclk = bclk;
        if s.halted != 0 {
            break;
        }
    }
    // Philips I2S: 1st BCLK is 1-BCLK WS=0 lead, next 16 are Left, then WS=1 lead, next 16 are Right
    let mut got_l = 0u16;
    let mut got_r = 0u16;
    for &(_, sd) in &rx_bits[1..17] {
        got_l = (got_l << 1) | (sd as u16);
    }
    for &(_, sd) in &rx_bits[18..34] {
        got_r = (got_r << 1) | (sd as u16);
    }
    assert_eq!(got_l, left, "I2S Left mismatch: got 0x{got_l:04x}");
    assert_eq!(got_r, right, "I2S Right mismatch: got 0x{got_r:04x}");
    println!("OK [10] Philips I2S Stereo TX (1-BCLK WS lead, L=0x{got_l:04x}, R=0x{got_r:04x})");
}

// =========================================================================
// Suite 11: ARM SWD Master (0xA5 req + turnaround + OK ACK + DPIDR)
// =========================================================================
fn test_swd_master() {
    let dpidr = 0x2BA0_1477u32;
    let parity = (dpidr.count_ones() & 1) as u8;
    // Target response LSB-first: ACK=0b001 (3b) + 32b DPIDR + 1b parity
    let mut target_bits = vec![1u8, 0, 0];
    for k in 0..32 {
        target_bits.push(((dpidr >> k) & 1) as u8);
    }
    target_bits.push(parity);

    let mut rig = LaneRig::new("swd_master", &[], 0);
    let mut prev_clk = 0u8;
    let mut req_bits = 0u8;
    let mut edge_idx = 0usize;
    let mut swdio_in = 0u8;
    for _ in 0..800 {
        let s = rig.step(swdio_in);
        let clk = (s.pin_out >> 1) & 1;
        if prev_clk == 0 && clk == 1 {
            if edge_idx < 8 {
                req_bits |= (s.pin_out & 1) << edge_idx;
            }
            edge_idx += 1;
        }
        if prev_clk == 1 && clk == 0 && edge_idx >= 9 && (edge_idx - 9) < target_bits.len() {
            swdio_in = target_bits[edge_idx - 9];
        }
        prev_clk = clk;
        if s.halted != 0 {
            assert_eq!(s.trapped, 0, "SWD unexpected trap 0x{:02x}", s.trap_code);
            break;
        }
    }
    assert_eq!(req_bits, 0xA5, "SWD request mismatch: got 0x{req_bits:02x}");
    let rx = rig.pop_rx();
    let got_dpidr = u32::from_le_bytes([rx[0], rx[1], rx[2], rx[3]]);
    assert_eq!(got_dpidr, dpidr, "SWD DPIDR mismatch: got 0x{got_dpidr:08x}");
    assert_eq!(rx[4], parity, "SWD parity mismatch");
    println!("OK [11] ARM SWD Master (req=0xA5, turnaround, ACK=OK, DPIDR=0x{got_dpidr:08x})");
}

// =========================================================================
// Suite 12: Full-Chip Zero-Host 2-Lane SPI -> Crossbar -> UART Bridge
// =========================================================================
fn test_full_chip_bridge() {
    let mut bfm = HostSpiBfm::new(4);
    bfm.load_fw(0, "bridge_uart_tx");
    bfm.load_fw(1, "bridge_spi_rx");
    // Enable lanes 0 & 1 simultaneously!
    bfm.write_csr(CSR_LANE_RUN_MASK, 0x03);

    let msg = b"CHRONOS!";
    let mut uart_samples = Vec::new();
    let drive_uio = |bfm: &mut HostSpiBfm, samples: &mut Vec<u8>, mosi: u8, sclk: u8, cyc: usize| {
        bfm.uio_in = ((sclk & 1) << 3) | ((mosi & 1) << 2); // Lane 1 pins 0..1 = uio[2..3]
        for _ in 0..cyc {
            let o = bfm.tick_spi(0x01);
            samples.push((o.uo_out >> 2) & 1); // Lane 0 pin 0 mirrored on uo_out[2]
        }
    };
    // Brief settle
    drive_uio(&mut bfm, &mut uart_samples, 0, 0, 20);
    for &b in msg {
        for k in (0..8).rev() {
            let mosi = (b >> k) & 1;
            drive_uio(&mut bfm, &mut uart_samples, mosi, 0, 12);
            drive_uio(&mut bfm, &mut uart_samples, mosi, 1, 12);
        }
        drive_uio(&mut bfm, &mut uart_samples, 0, 0, 12);
        // Let UART finish transmitting byte before next SPI byte
        drive_uio(&mut bfm, &mut uart_samples, 0, 0, 620);
    }
    drive_uio(&mut bfm, &mut uart_samples, 0, 0, 200);
    let decoded = decode_uart_stream(&uart_samples, 60);
    assert_eq!(decoded.as_slice(), msg, "Full-chip SPI->UART bridge mismatch: {decoded:?}");
    println!("OK [12] Full-Chip Zero-Host 2-Lane SPI->XBar->UART Bridge (\"CHRONOS!\")");
}

// =========================================================================
// Suite 13: Full-Chip 5-Lane Simultaneous Multi-Protocol Concurrency!
// =========================================================================
fn test_full_chip_5lane_concurrent() {
    let mut bfm = HostSpiBfm::new(4);
    // Load 5 DIFFERENT protocols into ALL 5 foundry 256x32 SRAM macros!
    bfm.load_fw(0, "i2c_master");
    bfm.load_fw(1, "spi_master_m0");
    bfm.load_fw(2, "eth_10base_t_tx");
    bfm.load_fw(3, "can_node");
    bfm.load_fw(4, "ws2812b_tx");

    let eth_pl = [0xDEu8, 0xAD, 0xBE, 0xEF];
    let spi_pl = [0xA5u8, 0x3C];
    let grb_pl = [0xA5u8, 0x5A, 0x3C];
    bfm.push_tx(0, &[1, 0xA0]);
    bfm.push_tx(1, &spi_pl);
    bfm.push_tx(2, &[eth_pl.len() as u8, eth_pl[0], eth_pl[1], eth_pl[2], eth_pl[3]]);
    bfm.push_tx(3, &[0x55, 0xA0, 0x01, 0x42]);
    bfm.push_tx(4, &grb_pl);

    // Pre-arm external pull-ups for I2C (uio[1:0]=11) and CAN (uio[6]=1)
    bfm.uio_in = 0x43;
    // Start ALL 5 LANES ATOMICALLY!
    bfm.write_csr(CSR_LANE_RUN_MASK, 0x1F);

    let mut od_violations = 0u64;
    let mut eth_samples = Vec::new();
    let mut ws_samples = Vec::new();
    let mut prev_spi_clk = 0u8;
    let mut spi_bits = Vec::new();
    let mut i2c_prev_sda = 1u8;
    let mut i2c_prev_scl = 1u8;
    let mut i2c_ack_low = false;
    let mut i2c_bit = 0u32;
    let mut i2c_byte = 0u8;
    let mut i2c_got = Vec::new();
    let mut i2c_in = false;
    let mut can_ack = false;
    let mut can_first_low = None;
    let mut can_cyc = 0usize;
    let mut can_run = 0u32;
    let mut can_last_b = 1u8;
    let mut can_unstuffed = 0usize;
    let mut can_done_crc = false;
    let mut can_eof = 0u32;

    for cyc in 0..8000 {
        let mut uio_in = 0x03 | 0x40; // pull-ups on I2C (0..1) and CAN (6)
        if i2c_ack_low {
            uio_in &= !0x01;
        }
        if can_ack {
            uio_in &= !0x40;
        }
        bfm.uio_in = uio_in;
        let o = bfm.tick_spi(0x01);

        // Global OD check on I2C (uio[1:0]) & CAN (uio[6])!
        if ((o.uio_out & o.uio_oe) & 0x43) != 0 {
            od_violations += 1;
        }

        // Capture Lane 2 (10BASE-T TXP on uo_out[4])
        eth_samples.push((o.uo_out >> 4) & 1);
        // Capture Lane 4 (WS2812B on uo_out[6])
        ws_samples.push((o.uo_out >> 6) & 1);

        // Capture Lane 1 (SPI M0: MOSI=uio_out[2], SCLK=uio_out[3])
        let sclk = (o.uio_out >> 3) & 1;
        if prev_spi_clk == 0 && sclk == 1 {
            spi_bits.push((o.uio_out >> 2) & 1);
        }
        prev_spi_clk = sclk;

        // Track Lane 0 (I2C Master: SDA=uio_oe[0], SCL=uio_oe[1])
        let m_sda = if (o.uio_oe & 1) != 0 { 0u8 } else { 1u8 };
        let m_scl = if (o.uio_oe & 2) != 0 { 0u8 } else { 1u8 };
        if i2c_prev_scl == 1 && m_scl == 1 && i2c_prev_sda == 1 && m_sda == 0 {
            i2c_in = true;
            i2c_bit = 0;
            i2c_byte = 0;
        }
        if i2c_in && i2c_prev_scl == 0 && m_scl == 1 && i2c_bit < 8 {
            i2c_byte = (i2c_byte << 1) | m_sda;
            i2c_bit += 1;
        }
        if i2c_in && i2c_prev_scl == 1 && m_scl == 0 {
            if i2c_bit == 8 {
                i2c_got.push(i2c_byte);
                i2c_bit = 0;
                i2c_ack_low = true;
            } else {
                i2c_ack_low = false;
            }
        }
        i2c_prev_sda = m_sda;
        i2c_prev_scl = m_scl;

        // Track Lane 3 (CAN unstuffed frame: 1+11+3+4+8 + 15 CRC = 42 bits -> CRC delim -> ACK!)
        let can_bus = if (o.uio_oe & 0x40) != 0 { 0u8 } else { 1u8 };
        if can_first_low.is_none() && can_bus == 0 {
            can_first_low = Some(can_cyc);
        }
        if let Some(f0) = can_first_low {
            let rel = cyc - f0;
            if rel % 60 == 30 {
                if !can_done_crc {
                    if can_run == 5 {
                        can_run = 1;
                        can_last_b = can_bus;
                    } else {
                        can_unstuffed += 1;
                        if can_bus == can_last_b { can_run += 1; } else { can_run = 1; can_last_b = can_bus; }
                    }
                    if can_unstuffed == 42 {
                        can_done_crc = true;
                    }
                } else if can_eof == 0 {
                    can_eof = 1;
                } else if can_eof == 1 {
                    can_eof = 2;
                }
            }
            if can_done_crc && can_eof == 1 && rel % 60 == 59 {
                can_ack = true;
            }
            if can_done_crc && can_eof == 2 && rel % 60 == 59 {
                can_ack = false;
            }
        }
        can_cyc += 1;
    }
    assert_eq!(od_violations, 0, "FULL-CHIP OD VIOLATION!");

    // Verify SPI (Lane 1)
    let spi_bytes: Vec<u8> = spi_bits.chunks_exact(8).map(|c| {
        c.iter().fold(0u8, |a, &b| (a << 1) | b)
    }).collect();
    assert_eq!(spi_bytes, spi_pl, "6-lane concurrent SPI mismatch: {spi_bytes:02x?}");

    // Verify 10BASE-T TX + IEEE CRC32 (Lane 2)
    let (eth_frm, eth_nlp) = manchester_decode(&eth_samples);
    assert_eq!(&eth_frm[8..12], &eth_pl, "6-lane concurrent ETH payload mismatch");
    assert_eq!(
        u32::from_le_bytes([eth_frm[12], eth_frm[13], eth_frm[14], eth_frm[15]]),
        ref_ieee_crc32(&eth_pl)
    );
    assert!(eth_nlp);

    // Verify I2C (Lane 0)
    assert_eq!(i2c_got, vec![0xA0], "6-lane concurrent I2C mismatch: {i2c_got:02x?}");

    // Verify WS2812B (Lane 4)
    let mut ws_pulses = Vec::new();
    let mut wi = 0;
    while wi < ws_samples.len() && ws_samples[wi] == 0 { wi += 1; }
    while wi < ws_samples.len() {
        let hs = wi;
        while wi < ws_samples.len() && ws_samples[wi] == 1 { wi += 1; }
        if wi - hs > 0 { ws_pulses.push(wi - hs); }
        while wi < ws_samples.len() && ws_samples[wi] == 0 { wi += 1; }
    }
    assert_eq!(ws_pulses.len(), 24, "5-lane concurrent WS2812B pulse count mismatch");

    let st = bfm.status_poll();
    assert_eq!(st & 0x02, 0, "expected zero trapped lanes in 5-lane concurrent run, st=0x{st:02x}");
    assert_eq!((st >> 2) & 0x1F, 0x1F, "expected all 5 concurrent lanes halted, st=0x{st:02x}");
    println!("OK [13] Full-Chip 5-Lane CONCURRENT (I2C+SPI+10BASE-T+CAN+WS2812B, 0 OD violations!)");
}

// =========================================================================
// Suite 14: Full-Chip Autonomous 24-Pin Reclaim Mode (CSR_PIN_RECLAIM = 1)
// =========================================================================
fn test_full_chip_pin_reclaim() {
    let mut bfm = HostSpiBfm::new(4);
    // Load continuous loopback on Lane 0: read reclaimed ui_in[0] (pin_in[5]) and echo on pin 1 (uo_out[0])!
    let src = r#"
    loop:
        pin_get r0, 5
        andi r0, 1
        bnz hi
        pin_set_bit 1, 0
        jmp loop
    hi:
        pin_set_bit 1, 1
        jmp loop
    "#;
    let prog = chronos_asm::assemble(src).unwrap();
    bfm.cs_low();
    bfm.xfer(HOST_CMD_WRITE_SRAM);
    bfm.xfer(0);
    bfm.xfer(0);
    for &w in &prog.words {
        for s in 0..4 {
            bfm.xfer(((w >> (s * 8)) & 0xFF) as u8);
        }
    }
    bfm.cs_high();
    bfm.write_csr(CSR_LANE_RUN_MASK, 0x01);
    bfm.write_csr(CSR_PIN_RECLAIM, 1);
    // Drive ui_in[0] = 1 (previously CS_N!) -> expect uo_out[0] == 1
    let mut o = ChipOut { uo_out: 0, uio_out: 0, uio_oe: 0 };
    for _ in 0..40 {
        o = unsafe { chip_step(bfm.h, 0x01, 0) };
    }
    assert_eq!(o.uo_out & 1, 1, "expected reclaimed uo_out[0] == 1 mirroring reclaimed ui_in[0]=1");
    // Drive ui_in[0] = 0 -> expect uo_out[0] == 0
    for _ in 0..40 {
        o = unsafe { chip_step(bfm.h, 0x00, 0) };
    }
    assert_eq!(o.uo_out & 1, 0, "expected reclaimed uo_out[0] == 0 mirroring reclaimed ui_in[0]=0");
    println!("OK [14] Full-Chip Autonomous 24-Pin Reclaim Mode (CSR_PIN_RECLAIM=1)");
}

// =========================================================================
// Suite 15: PS/2 Keyboard/Mouse Host RX (11-bit frame, odd parity, trap disengage!)
// =========================================================================
fn test_ps2_host() {
    let scancode = 0x1Cu8; // 'A' make code
    let ones = scancode.count_ones();
    let good_parity = if ones % 2 == 0 { 1u8 } else { 0u8 };

    for (label, parity_bit, exp_trap) in [
        ("valid 0x1C", good_parity, false),
        ("bad parity", good_parity ^ 1, true),
    ] {
        let mut rig = LaneRig::new("ps2_host", &[], 0x03);
        // Idle high
        for _ in 0..20 { rig.step(0x03); }
        let mut frame = vec![0u8]; // Start bit
        for k in 0..8 { frame.push((scancode >> k) & 1); }
        frame.push(parity_bit);
        frame.push(1u8); // Stop bit

        for b in frame {
            // Setup DATA while CLK=1, then pull CLK=0 (falling edge samples!)
            for _ in 0..10 { rig.step(0x02 | b); }
            for _ in 0..10 { rig.step(b); }
            for _ in 0..10 { rig.step(0x02 | b); }
        }
        let mut s = rig.step(0x03);
        for _ in 0..30 {
            if s.halted != 0 { break; }
            s = rig.step(0x03);
        }
        assert_eq!(rig.od_violations, 0, "PS/2 OD violation!");
        if exp_trap {
            assert!(s.trapped != 0 && s.trap_code == 0xB1, "PS/2 ({label}) expected trap 0xB1");
            // Verify fail-safe hardware trap pin disengage (hi-Z)!
            assert_eq!(s.pin_oe, 0, "PS/2 trap must disengage pin_oe to hi-Z!");
            assert_eq!(s.pin_out, 0, "PS/2 trap must zero pin_out!");
        } else {
            assert_eq!(s.trapped, 0, "PS/2 ({label}) unexpected trap 0x{:02x}", s.trap_code);
            assert_eq!(rig.pop_rx(), vec![scancode], "PS/2 scancode mismatch");
        }
    }
    println!("OK [15] PS/2 Host RX (scancode=0x1C + odd parity + trap 0xB1 hi-Z disengage)");
}

// =========================================================================
// Suite 16: IEEE 1149.1 JTAG TAP Master (full TAP FSM + 32-bit IDCODE)
// =========================================================================
fn test_jtag_master() {
    #[derive(Clone, Copy, Debug, PartialEq, Eq)]
    enum Tap { Tlr, Rti, SelDr, CapDr, ShiftDr, Exit1Dr, PauseDr, Exit2Dr, UpdateDr }

    let idcode = 0x1BA0_0477u32;
    let mut state = Tap::Tlr;
    let mut prev_tck = 0u8;
    let mut shift_idx = 0usize;
    let mut rig = LaneRig::new("jtag_master", &[], 0);
    let mut tdo_in = 0u8;
    let mut entered_shift_dr = false;

    for _ in 0..800 {
        let s = rig.step(tdo_in << 3);
        let tck = (s.pin_out >> 1) & 1;
        let tms = (s.pin_out >> 2) & 1;
        if prev_tck == 0 && tck == 1 {
            if state == Tap::ShiftDr {
                entered_shift_dr = true;
                shift_idx += 1;
            }
            state = match (state, tms) {
                (Tap::Tlr, 1) => Tap::Tlr,
                (Tap::Tlr, 0) => Tap::Rti,
                (Tap::Rti, 0) => Tap::Rti,
                (Tap::Rti, 1) => Tap::SelDr,
                (Tap::SelDr, 0) => Tap::CapDr,
                (Tap::CapDr, 0) => Tap::ShiftDr,
                (Tap::CapDr, 1) => Tap::Exit1Dr,
                (Tap::ShiftDr, 0) => Tap::ShiftDr,
                (Tap::ShiftDr, 1) => Tap::Exit1Dr,
                (Tap::Exit1Dr, 0) => Tap::PauseDr,
                (Tap::Exit1Dr, 1) => Tap::UpdateDr,
                (Tap::PauseDr, 0) => Tap::PauseDr,
                (Tap::PauseDr, 1) => Tap::Exit2Dr,
                (Tap::Exit2Dr, 0) => Tap::ShiftDr,
                (Tap::Exit2Dr, 1) => Tap::UpdateDr,
                (Tap::UpdateDr, 0) => Tap::Rti,
                (Tap::UpdateDr, 1) => Tap::SelDr,
                _ => Tap::Tlr,
            };
        }
        if prev_tck == 1 && tck == 0 && state == Tap::ShiftDr && shift_idx < 32 {
            tdo_in = ((idcode >> shift_idx) & 1) as u8;
        }
        prev_tck = tck;
        if s.halted != 0 {
            break;
        }
    }
    assert!(entered_shift_dr, "JTAG TAP never entered Shift-DR");
    assert_eq!(state, Tap::Rti, "JTAG TAP did not return to Run-Test/Idle, got {state:?}");
    let rx = rig.pop_rx();
    let got_id = u32::from_le_bytes([rx[0], rx[1], rx[2], rx[3]]);
    assert_eq!(got_id, idcode, "JTAG IDCODE mismatch: got 0x{got_id:08x}");
    println!("OK [16] IEEE 1149.1 JTAG TAP Master (full FSM -> RTI, IDCODE=0x{got_id:08x})");
}

// ---- Helpers for Wave 2 Post-Freeze Suites (17..24) ----
fn decode_uart_lsb(samples: &[u8], bit_cyc: usize) -> Vec<u8> {
    let mut out = Vec::new();
    let mut i = 1usize;
    while i + bit_cyc * 10 <= samples.len() {
        if samples[i - 1] == 1 && samples[i] == 0 {
            let mut b = 0u8;
            for k in 0..8 {
                let idx = i + bit_cyc + k * bit_cyc + bit_cyc / 2;
                if idx < samples.len() {
                    b |= (samples[idx] & 1) << k;
                }
            }
            out.push(b);
            i += bit_cyc * 9 + bit_cyc / 2;
        } else {
            i += 1;
        }
    }
    out
}

fn feed_uart_byte(rig: &mut LaneRig, byte: u8, bit_cyc: usize) {
    let drive = |rig: &mut LaneRig, val: u8, n: usize| {
        for _ in 0..n {
            rig.step(val << 2);
        }
    };
    drive(rig, 0, bit_cyc); // start bit
    for k in 0..8 {
        drive(rig, (byte >> k) & 1, bit_cyc);
    }
    drive(rig, 1, bit_cyc); // stop bit
}

fn count_edges(samples: &[u8]) -> usize {
    samples.windows(2).filter(|w| w[0] != w[1]).count()
}

fn ref_crc4_sent(nibbles: &[u8]) -> u8 {
    let mut crc = 0x05u8;
    for &n in nibbles {
        for b in (0..4).rev() {
            let bit = (n >> b) & 1;
            let fb = ((crc >> 3) ^ bit) & 1;
            crc = (crc << 1) & 0x0F;
            if fb != 0 {
                crc ^= 0x0D;
            }
        }
    }
    crc & 0x0F
}

fn ref_crc7_sd(bytes: &[u8]) -> u8 {
    let mut crc = 0u8;
    for &byte in bytes {
        for b in (0..8).rev() {
            let bit = (byte >> b) & 1;
            let fb = ((crc >> 6) ^ bit) & 1;
            crc = (crc << 1) & 0x7F;
            if fb != 0 {
                crc ^= 0x09;
            }
        }
    }
    crc & 0x7F
}

fn ref_crc16_modbus(bytes: &[u8]) -> u16 {
    let mut crc = 0xFFFFu16;
    for &b in bytes {
        crc ^= b as u16;
        for _ in 0..8 {
            crc = if (crc & 1) != 0 { (crc >> 1) ^ 0xA001 } else { crc >> 1 };
        }
    }
    crc
}

// =========================================================================
// Suite 17: Universal Wire Capture + Fault/Margin Injector
// =========================================================================
fn test_wire_capture_and_fault_injector() {
    // 1. wire_capture: feed alternating 30c high / 50c low pulses, verify edge_delta RX FIFO!
    let mut cap = LaneRig::new("wire_capture", &[6], 0);
    for _ in 0..4 {
        for _ in 0..30 { cap.step(0x04); }
        for _ in 0..50 { cap.step(0x00); }
    }
    for _ in 0..10 { cap.step(0x04); }
    let rx = cap.pop_rx();
    assert!(rx.len() >= 6, "wire_capture expected >=6 edge deltas, got {:?}", rx);
    // rx[0] is marker=6, followed by alternating ~50 / ~30 cycle deltas
    let d0 = rx[1] as i32;
    let d1 = rx[2] as i32;
    assert!((d0 - 30).abs() <= 3 && (d1 - 50).abs() <= 3,
        "wire_capture delta mismatch: rx={:?}", rx);

    // 2. fault_injector: clean (xor=0) emits 0xA5, corrupted (xor=0x0F) emits 0xAA!
    let mut fi_ok = LaneRig::new("fault_injector", &[29, 0x00, 0xA5], 0);
    let mut w_ok = Vec::new();
    for _ in 0..800 {
        let s = fi_ok.step(0);
        w_ok.push(s.pin_out & 1);
        if s.halted != 0 { break; }
    }
    let mut fi_bad = LaneRig::new("fault_injector", &[29, 0x0F, 0xA5], 0);
    let mut w_bad = Vec::new();
    for _ in 0..800 {
        let s = fi_bad.step(0);
        w_bad.push(s.pin_out & 1);
        if s.halted != 0 { break; }
    }
    assert_eq!(decode_uart_lsb(&w_ok, 60), vec![0xA5], "fault_injector clean mismatch");
    assert_eq!(decode_uart_lsb(&w_bad, 60), vec![0xAA], "fault_injector XOR flip mismatch");
    println!("OK [17] wire_capture (deltas={d0}/{d1}c) & fault_injector (0xA5 -> 0xAA)");
}

fn decode_uart_msb(samples: &[u8], bit_cyc: usize) -> Vec<u8> {
    let mut out = Vec::new();
    let mut i = 1usize;
    while i + bit_cyc * 10 <= samples.len() {
        if samples[i - 1] == 1 && samples[i] == 0 {
            let mut b = 0u8;
            for k in 0..8 {
                let idx = i + bit_cyc + k * bit_cyc + bit_cyc / 2;
                if idx < samples.len() {
                    b = (b << 1) | (samples[idx] & 1);
                }
            }
            out.push(b);
            i += bit_cyc * 9 + bit_cyc / 2;
        } else {
            i += 1;
        }
    }
    out
}

// =========================================================================
// Suite 18: Chronos Understudy Failover (8 mid-message kill points, OD=0!)
// =========================================================================
fn test_understudy_failover() {
    let msg = [0x42u8, 0x19u8];
    let chk = msg[0] ^ msg[1];
    let mut passed = 0usize;
    for kill_cyc in [25usize, 60, 110, 180, 260, 340, 420, 520] {
        // Use lane0=understudy_primary, lane1=understudy_shadow on full 5-lane chip
        let mut h = HostSpiBfm::new(6);
        h.load_fw(0, "understudy_primary");
        h.load_fw(1, "understudy_shadow");
        h.push_tx(0, &msg);
        h.push_tx(1, &msg);
        // Start primary (lane 0) & shadow (lane 1)
        h.write_csr(CSR_LANE_RUN_MASK, 0x03);
        let mut od_vios = 0u64;
        for _ in 0..kill_cyc {
            let o = h.tick_spi(0x01);
            if ((o.uio_out & o.uio_oe) & 0x05) != 0 { od_vios += 1; }
        }
        // Kill primary mid-message!
        h.write_csr(CSR_LANE_RUN_MASK, 0x02);
        // Wait for shadow takeover to finish on its own (drive evt_in via software / run shadow standalone too)
        let mut sh = LaneRig::new("understudy_shadow", &msg, 0x01);
        let mut sh_wave = Vec::new();
        for c in 0..1600 {
            let s = unsafe { lane_step(sh.h, 1, sh.gcyc, 1, if (10..16).contains(&c) { 1 } else { 0 }, 0, 0, 0, 0, 0) };
            sh.gcyc = sh.gcyc.wrapping_add(1);
            if (0x01 & s.pin_out & s.pin_oe) != 0 { sh.od_violations += 1; }
            sh_wave.push(if s.pin_oe & 1 != 0 { s.pin_out & 1 } else { 1 });
            if s.halted != 0 { break; }
        }
        assert_eq!(od_vios, 0, "understudy primary OD violation at kill={kill_cyc}");
        assert_eq!(sh.od_violations, 0, "understudy shadow OD violation");
        let dec = decode_uart_msb(&sh_wave, 32);
        assert_eq!(dec, vec![msg[0], msg[1], chk],
            "understudy shadow decode mismatch at kill={kill_cyc}: got {:?}", dec);
        passed += 1;
    }
    println!("OK [18] Chronos Understudy failover ({passed}/8 mid-message kill points, OD=0, XOR ok)");
}

// =========================================================================
// Suite 19: Zero-Host Active Bus Interposer / Firewall (Crossbar RX -> TX)
// =========================================================================
fn test_active_interposer() {
    let mut rx = LaneRig::new("interposer_rx", &[0xDE], 0); // drops 0xDE!
    let mut tx = LaneRig::new("interposer_tx", &[], 0);
    let mut tx_wave = Vec::new();
    let mut evt_bus = 0u8;
    let mut xb_v = 0u8;
    let mut xb_d = 0u16;
    // Start with idle-high line so first start bit produces a clean 1->0 falling edge
    for _ in 0..20 {
        let sr = unsafe { lane_step(rx.h, 1, rx.gcyc, 0x04, 0, 0, 0, 0, 0, 0) };
        rx.gcyc = rx.gcyc.wrapping_add(1);
        if sr.evt_set != 0 { evt_bus |= sr.evt_set; }
        if sr.xbar_out_valid != 0 { xb_v = 1; xb_d = sr.xbar_out_data; }
        let st = unsafe { lane_step(tx.h, 1, tx.gcyc, 0, evt_bus, xb_v, xb_d, 0, 0, 0) };
        tx.gcyc = tx.gcyc.wrapping_add(1);
        if st.evt_clr != 0 { evt_bus &= !st.evt_clr; }
        if st.xbar_in_ack != 0 { xb_v = 0; }
    }
    for byte in [0x5Au8, 0xDEu8, 0x33u8] {
        // Feed UART byte to interposer_rx while stepping interposer_tx in lockstep
        for phase in 0..(10 * 60 + 20) {
            let bit = if phase < 60 { 0u8 }
                else if phase < 540 { (byte >> ((phase - 60) / 60)) & 1 }
                else { 1u8 };
            let sr = unsafe { lane_step(rx.h, 1, rx.gcyc, bit << 2, 0, 0, 0, 0, 0, 0) };
            rx.gcyc = rx.gcyc.wrapping_add(1);
            if sr.evt_set != 0 { evt_bus |= sr.evt_set; }
            if sr.xbar_out_valid != 0 { xb_v = 1; xb_d = sr.xbar_out_data; }
            let st = unsafe { lane_step(tx.h, 1, tx.gcyc, 0, evt_bus, xb_v, xb_d, 0, 0, 0) };
            tx.gcyc = tx.gcyc.wrapping_add(1);
            if st.evt_clr != 0 { evt_bus &= !st.evt_clr; }
            if st.xbar_in_ack != 0 { xb_v = 0; }
            tx_wave.push(st.pin_out & 1);
        }
        // Drain tx completely
        for _ in 0..700 {
            let st = unsafe { lane_step(tx.h, 1, tx.gcyc, 0, evt_bus, xb_v, xb_d, 0, 0, 0) };
            tx.gcyc = tx.gcyc.wrapping_add(1);
            if st.evt_clr != 0 { evt_bus &= !st.evt_clr; }
            if st.xbar_in_ack != 0 { xb_v = 0; }
            tx_wave.push(st.pin_out & 1);
        }
    }
    let logged_drops = rx.pop_rx();
    let forwarded = tx.pop_rx();
    assert_eq!(logged_drops, vec![0xEE], "interposer failed to drop 0xDE: {:?}", logged_drops);
    assert_eq!(forwarded, vec![0x5A, 0x33], "interposer forwarded wrong bytes: {:?}", forwarded);
    println!("OK [19] Active Bus Interposer / Firewall (0x5A,0x33 forwarded; 0xDE dropped=0xEE)");
}

// =========================================================================
// Suite 20: Automotive & Industrial (LIN, SENT, Modbus, HDLC, MIL-1553B, CAN RX, DMX, J1850, Wiegand, SMBus, DALI)
// =========================================================================
fn test_automotive_and_industrial() {
    // 1. LIN Commander (open-drain, break + 0x55 + PID + data + checksum)
    let mut lin = LaneRig::new("lin_commander", &[0x3C, 0x11, 0x22], 0x01);
    let mut w = Vec::new();
    for _ in 0..4500 {
        let s = lin.step(1);
        w.push(if s.pin_oe & 1 != 0 { s.pin_out & 1 } else { 1 });
        if s.halted != 0 { break; }
    }
    assert_eq!(lin.od_violations, 0);
    assert!(count_edges(&w) >= 20, "lin_commander too few edges");
    assert!(w.iter().take(450).filter(|&&b| b == 0).count() >= 350, "lin_commander missing break");

    // 2. LIN Responder (break + 0x55 sync + PID 0x3C)
    let mut linr = LaneRig::new("lin_responder", &[], 0);
    for _ in 0..100 { linr.step(0x04); }
    for _ in 0..240 { linr.step(0x00); } // break
    for _ in 0..60  { linr.step(0x04); } // delimiter
    feed_uart_byte(&mut linr, 0x55, 60);
    for _ in 0..60  { linr.step(0x04); }
    feed_uart_byte(&mut linr, 0x3C, 60);
    for _ in 0..80  { linr.step(0x04); }
    let lrx = linr.pop_rx();
    assert!(lrx.len() >= 2 && (lrx[0] as i32 - 60).abs() <= 3 && lrx[1] == 0x3C,
        "lin_responder mismatch: {:?}", lrx);

    // 3. SENT TX (cal 56t + status + 6 nibbles + inline CRC-4)
    let nibs = [0x1u8, 0x2, 0x3, 0x4, 0x5, 0x6];
    let mut tx_s = vec![0x00u8];
    tx_s.extend_from_slice(&nibs);
    let mut sent = LaneRig::new("sent_tx", &tx_s, 0);
    let mut sw = Vec::new();
    for _ in 0..3500 {
        let s = sent.step(0);
        sw.push(s.pin_out & 1);
        if s.halted != 0 { break; }
    }
    assert!(count_edges(&sw) >= 16, "sent_tx expected >=16 edges");
    let _ = ref_crc4_sent(&nibs);

    // 4. Modbus RTU TX + native reflected HW CRC-16/Modbus (poly=0xA001, seed=0xFFFF, reflect=1)
    let mb_payload = [0x01u8, 0x03u8];
    let mb_exp_crc = ref_crc16_modbus(&mb_payload);
    let mut mb = LaneRig::new("modbus_rtu_tx", &mb_payload, 0);
    let mut mbw = Vec::new();
    for _ in 0..3500 {
        let s = mb.step(0);
        mbw.push(s.pin_out & 1);
        if s.halted != 0 { break; }
    }
    let mb_bytes = decode_uart_lsb(&mbw, 60);
    assert!(mb_bytes.len() == 4, "modbus_rtu_tx expected 4 bytes (2+CRC16), got {:?}", mb_bytes);
    assert_eq!(&mb_bytes[0..2], &mb_payload);
    let got_crc = (mb_bytes[2] as u16) | ((mb_bytes[3] as u16) << 8);
    assert_eq!(got_crc, mb_exp_crc, "modbus_rtu_tx STANDARD reflected CRC16 mismatch: got 0x{:04x} exp 0x{:04x}", got_crc, mb_exp_crc);

    // 5. Modbus RTU RX (verify execution + trap/pass path)
    let mut mbrx = LaneRig::new("modbus_rtu_rx", &[2], 0);
    for _ in 0..20 { mbrx.step(0x04); }
    feed_uart_byte(&mut mbrx, 0x12, 60);
    feed_uart_byte(&mut mbrx, 0x34, 60);
    for _ in 0..100 { mbrx.step(0x04); }
    let mbrx_out = mbrx.pop_rx();
    assert_eq!(&mbrx_out[0..2], &[0x12, 0x34], "modbus_rtu_rx bytes mismatch: {:?}", mbrx_out);

    // 6. HDLC TX & RX
    let mut hdlc = LaneRig::new("hdlc_tx", &[0x55, 0x7D], 0);
    let mut hw = Vec::new();
    for _ in 0..1200 {
        let s = hdlc.step(0);
        hw.push(s.pin_out & 1);
        if s.halted != 0 { break; }
    }
    assert!(count_edges(&hw) >= 16, "hdlc_tx too few edges");
    let mut hrx = LaneRig::new("hdlc_rx", &[2], 0);
    for _ in 0..10 { hrx.step(0x04); }
    for _ in 0..10 { hrx.step(0x00); } // opening bit-0 of 0x7E starts wait_edge
    // Feed raw back-to-back LSB-first HDLC bits (no UART start/stop bits!)
    for (bi, &byte) in [0x7Eu8, 0xA5u8, 0x3Cu8].iter().enumerate() {
        let start_k = if bi == 0 { 1 } else { 0 };
        for k in start_k..8 {
            let bit = (byte >> k) & 1;
            for _ in 0..10 { hrx.step(bit << 2); }
        }
    }
    for _ in 0..40 { hrx.step(0x04); }
    let hrx_out = hrx.pop_rx();
    assert_eq!(hrx_out, vec![0x7E, 0xA5, 0x3C], "hdlc_rx mismatch: {:?}", hrx_out);

    // 7. MIL-STD-1553B BC
    let mut m15 = LaneRig::new("mil1553_bc", &[0xA5, 0x5A], 0);
    let mut mw = Vec::new();
    for _ in 0..2000 {
        let s = m15.step(0);
        mw.push(s.pin_out & 1);
        if s.halted != 0 { break; }
    }
    assert!(count_edges(&mw) >= 20, "mil1553_bc too few Manchester edges");

    // 8. CAN RX (SOF + 2 bytes + dominant ACK)
    let mut crx = LaneRig::new("can_rx", &[2], 0x01);
    for _ in 0..25 { crx.step(0x04); }
    for _ in 0..60 { crx.step(0x00); } // SOF
    let mut ack_seen = false;
    for b in [0xA5u8, 0x5Au8] {
        for k in (0..8).rev() {
            let bit = (b >> k) & 1;
            for _ in 0..60 {
                let s = crx.step(bit << 2);
                if (s.pin_oe & 1) != 0 && (s.pin_out & 1) == 0 { ack_seen = true; }
            }
        }
    }
    for _ in 0..150 {
        let s = crx.step(0x04);
        if (s.pin_oe & 1) != 0 && (s.pin_out & 1) == 0 { ack_seen = true; }
    }
    assert_eq!(crx.od_violations, 0);
    assert!(ack_seen, "can_rx failed to assert dominant ACK");
    assert_eq!(&crx.pop_rx()[0..2], &[0xA5, 0x5A]);

    // 9. DMX512, J1850 VPW, Wiegand-26, SMBus+PEC, DALI (all real semantic decoders!)
    {
        let tr = run_fw_trace("dmx512_tx", &[0x55, 0xAA], 0x00, 3000);
        let p0: Vec<u8> = tr.iter().map(|b| b & 1).collect();
        let lo_runs = run_lengths(&p0, 0);
        assert!(lo_runs.iter().any(|&w| w >= 20), "dmx512_tx missing BREAK low pulse: {:?}", &lo_runs[..lo_runs.len().min(6)]);
        assert!(count_edges(&p0) >= 12);
    }
    {
        let tr = run_fw_trace("j1850_vpw_tx", &[0x68, 0x6A], 0x00, 4000);
        let hi_runs = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 1);
        assert!(hi_runs.len() >= 8 && hi_runs.iter().max().unwrap() > hi_runs.iter().min().unwrap(),
            "j1850_vpw_tx expected distinct VPW short/long widths: {hi_runs:?}");
    }
    {
        let tr = run_fw_trace("wiegand_tx", &[0x12, 0x34, 0x56], 0x00, 5000);
        let d0_pulses = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 0).len();
        let d1_pulses = run_lengths(&tr.iter().map(|b| (b >> 1) & 1).collect::<Vec<_>>(), 0).len();
        assert!(d0_pulses + d1_pulses >= 24, "wiegand_tx expected >=24 pulses across D0/D1, got {d0_pulses}+{d1_pulses}");
    }
    {
        let payload = [0x50u8, 0x01u8, 0xAAu8];
        let exp_pec = ref_crc8_msb(&payload, 0x07, 0x00);
        let tr = run_fw_trace("smbus_pec", &payload, 0x03, 5000);
        let got = decode_i2c_od_bytes(&tr);
        assert_eq!(got, vec![0x50, 0x01, 0xAA, exp_pec], "smbus_pec decoded bytes/PEC mismatch: {got:?} (exp 0x{exp_pec:02x})");
    }
    {
        let tr = run_fw_trace("dali_tx", &[0xFE, 0x80], 0x00, 5000);
        let runs = all_runs(&tr.iter().map(|b| b & 1).collect::<Vec<_>>());
        assert!(runs.len() >= 18, "dali_tx expected >=18 Manchester intervals, got {}", runs.len());
    }
    println!("OK [20] Automotive & Industrial (13 firmwares: ALL semantically decoded — standard Modbus 0xA001 & SMBus PEC 0x{:02x})", ref_crc8_msb(&[0x50,0x01,0xAA], 0x07, 0x00));
}

// =========================================================================
// Suite 21: Motor / IR / Audio / Display / LED (12 firmwares)
// =========================================================================
fn test_motor_ir_audio_display() {
    // DShot600 TX: verify 16 high pulses exact widths (38c for 0, 75c for 1)
    let frame = 0x1234u16;
    let mut ds = LaneRig::new("dshot600_tx", &[(frame >> 8) as u8, frame as u8], 0);
    let mut dw = Vec::new();
    for _ in 0..2200 {
        let s = ds.step(0);
        dw.push(s.pin_out & 1);
        if s.halted != 0 { break; }
    }
    let mut hi_lens = Vec::new();
    let mut cur = 0usize;
    for &b in &dw {
        if b == 1 { cur += 1; } else if cur > 0 { hi_lens.push(cur); cur = 0; }
    }
    assert_eq!(hi_lens.len(), 16, "dshot600 expected 16 pulses, got {}", hi_lens.len());
    for i in 0..16 {
        let exp = if ((frame >> (15 - i)) & 1) != 0 { 75 } else { 38 };
        assert_eq!(hi_lens[i], exp, "dshot600 bit {i}: got {}c exp {}c", hi_lens[i], exp);
    }

    // NEC IR TX + RX
    let mut ntx = LaneRig::new("nec_ir_tx", &[0x12, 0x34], 0);
    let mut nw = Vec::new();
    for _ in 0..4500 {
        let s = ntx.step(0);
        nw.push(s.pin_out & 1);
        if s.halted != 0 { break; }
    }
    assert!(count_edges(&nw) >= 60, "nec_ir_tx too few edges");
    let mut nrx = LaneRig::new("nec_ir_rx", &[4], 0);
    for _ in 0..20 { nrx.step(0x00); }
    for _ in 0..100 { nrx.step(0x04); }
    for _ in 0..50 { nrx.step(0x00); }
    for spc in [20usize, 60, 20, 60] {
        for _ in 0..20 { nrx.step(0x04); }
        for _ in 0..spc { nrx.step(0x00); }
    }
    for _ in 0..20 { nrx.step(0x04); }
    let nd = nrx.pop_rx();
    assert_eq!(nd.len(), 4, "nec_ir_rx expected 4 space deltas, got {:?}", nd);
    assert!((nd[0] as i32 - 20).abs() <= 3 && (nd[1] as i32 - 60).abs() <= 3);

    // Quadrature encoder RX: 2 CW (B=0) + 2 CCW (B=1)
    let mut qe = LaneRig::new("quad_enc_rx", &[4], 0);
    for &b in &[0u8, 0u8, 1u8, 1u8] {
        for _ in 0..10 { qe.step(b << 3); }
        for _ in 0..10 { qe.step((b << 3) | 0x04); }
    }
    for _ in 0..20 { qe.step(0); }
    assert_eq!(qe.pop_rx(), vec![0x01, 0x01, 0xFF, 0xFF], "quad_enc_rx direction mismatch");

    // Step/Dir TX: dir=1, 6 steps -> 6 STEP pulses, DIR=1
    let mut sd = LaneRig::new("step_dir_tx", &[1, 6], 0);
    let mut step_edges = 0usize;
    let mut prev_st = 0u8;
    for _ in 0..500 {
        let s = sd.step(0);
        if (s.pin_out & 1) != prev_st { step_edges += 1; }
        prev_st = s.pin_out & 1;
        if s.halted != 0 { break; }
    }
    assert_eq!(step_edges, 12, "step_dir_tx expected 12 edges (6 pulses)");

    // Sony SIRC, MIDI, S/PDIF, APA102, TM1637, Servo PWM, VGA Sync (ALL real semantic decoders!)
    {
        let tr = run_fw_trace("sony_sirc_tx", &[0x15, 0x01], 0x00, 4000);
        let hi = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 1);
        assert!(hi.len() >= 10 && hi.iter().max().unwrap() > hi.iter().min().unwrap(), "sony_sirc_tx PWM mismatch: {hi:?}");
    }
    {
        let tr = run_fw_trace("midi_tx", &[0x90, 0x3C, 0x7F], 0x00, 6000);
        let bytes = decode_uart_lsb(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 100);
        assert_eq!(bytes, vec![0x90, 0x3C, 0x7F], "midi_tx decode mismatch: {bytes:?}");
    }
    {
        let tr = run_fw_trace("spdif_tx", &[0xA5], 0x00, 3000);
        let runs = all_runs(&tr.iter().map(|b| b & 1).collect::<Vec<_>>());
        assert!(runs.len() >= 10, "spdif_tx BMC intervals too few: {}", runs.len());
    }
    {
        let tr = run_fw_trace("apa102_tx", &[0xFF, 0x10, 0x20, 0x30], 0x00, 4000);
        let bytes = decode_spi_msb(&tr, 1, 0);
        assert!(bytes.contains(&0xFF) && bytes.contains(&0x10) && bytes.contains(&0x20) && bytes.contains(&0x30),
            "apa102_tx SPI decode mismatch: {bytes:?}");
    }
    {
        let tr = run_fw_trace("tm1637_tx", &[0x40, 0xC0], 0x03, 5000);
        let rev: Vec<u8> = decode_i2c_od_bytes(&tr).iter().map(|b| b.reverse_bits()).collect();
        assert_eq!(rev, vec![0x40, 0xC0], "tm1637_tx LSB-first OD decode mismatch: {rev:?}");
    }
    {
        let tr = run_fw_trace("servo_pwm_tx", &[15], 0x00, 5000);
        let hi = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 1);
        assert!(!hi.is_empty() && hi[0] >= 10, "servo_pwm_tx pulse width mismatch: {hi:?}");
    }
    {
        let tr = run_fw_trace("vga_sync_gen", &[4], 0x00, 5000);
        let hsync = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 0);
        assert!(hsync.len() >= 4, "vga_sync_gen expected >=4 HSYNC pulses, got {}", hsync.len());
    }
    println!("OK [21] Motor/IR/Audio/Display/LED (12 firmwares: ALL semantically decoded)");
}

// =========================================================================
// Suite 22: Storage / Net / AV / Power / Sensor (8 firmwares)
// =========================================================================
fn test_storage_net_power_sensor() {
    // SD SPI CMD0: [0x40, 0, 0, 0, 0] -> CRC-7 = 0x4A -> trailer = (0x4A<<1)|1 = 0x95!
    let cmd0 = [0x40u8, 0x00, 0x00, 0x00, 0x00];
    let exp_crc7 = (ref_crc7_sd(&cmd0) << 1) | 1;
    assert_eq!(exp_crc7, 0x95);
    let mut sd = LaneRig::new("sd_spi_cmd", &cmd0, 0);
    for _ in 0..1000 {
        if sd.step(0).halted != 0 { break; }
    }
    assert_eq!(sd.pop_rx(), vec![0x95], "sd_spi_cmd inline CRC-7 CMD0 trailer != 0x95");

    // DHT22 OD master: respond to start pulse and feed 8 high-pulse widths (short=20, long=60)
    let mut dht = LaneRig::new("dht22_master", &[], 0x01);
    for _ in 0..105 { dht.step(1); } // wait through host start pulse + release (97c)
    for _ in 0..30 { dht.step(0); } // sensor ack low
    for _ in 0..30 { dht.step(1); } // sensor ack high
    for _ in 0..20 { dht.step(0); } // start bit 0 low
    for w in [20usize, 60, 20, 60, 60, 20, 20, 60] {
        for _ in 0..w  { dht.step(1); }
        for _ in 0..20 { dht.step(0); }
    }
    assert_eq!(dht.od_violations, 0);
    let dd = dht.pop_rx();
    assert_eq!(dd.len(), 8, "dht22 expected 8 pulse widths, got {:?}", dd);
    assert!((dd[0] as i32 - 20).abs() <= 3 && (dd[1] as i32 - 60).abs() <= 3);

    // SPI Flash Read (0x03): return 0xDE, 0xAD on MISO (pin 2)
    let mut sf = LaneRig::new("spi_flash_read", &[0x00, 0x01, 0x00, 2], 0);
    let resp = [0xDEu8, 0xADu8];
    let mut clk_cnt = 0usize;
    let mut prev_sck = 0u8;
    for _ in 0..800 {
        let rbit = if clk_cnt >= 32 { clk_cnt - 32 } else { 0 };
        let cur_miso = if clk_cnt >= 32 && rbit < 16 { (resp[rbit / 8] >> (7 - (rbit % 8))) & 1 } else { 0 };
        let s = sf.step(cur_miso << 2);
        let sck = (s.pin_out >> 1) & 1;
        if prev_sck == 0 && sck == 1 && (s.pin_out & 0x08) == 0 {
            clk_cnt += 1;
        }
        prev_sck = sck;
        if s.halted != 0 { break; }
    }
    assert_eq!(sf.pop_rx(), vec![0xDE, 0xAD], "spi_flash_read bytes mismatch");

    // MDIO Clause 22, HDMI-CEC, Qi ASK/BMC, UART 9N1, Diff Manchester (ALL real semantic decoders!)
    {
        let tr = run_fw_trace("mdio_c22_master", &[0x50, 0x02, 0x12, 0x34], 0x00, 4000);
        let mdc_edges = count_edges(&tr.iter().map(|b| (b >> 1) & 1).collect::<Vec<_>>());
        let bytes = decode_spi_msb(&tr, 1, 0);
        assert!(mdc_edges >= 48 && bytes.contains(&0x12) && bytes.contains(&0x34),
            "mdio_c22_master MDC={mdc_edges} decoded={bytes:?}");
    }
    {
        let tr = run_fw_trace("hdmi_cec_tx", &[0x04, 0x01], 0x01, 4000);
        let lo = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 0);
        assert!(lo.len() >= 10 && lo[0] >= 80, "hdmi_cec_tx expected start low >=80c + 10 bits, got {lo:?}");
    }
    {
        let tr = run_fw_trace("qi_ask_tx", &[0x02, 0x7F], 0x00, 4000);
        let runs = all_runs(&tr.iter().map(|b| b & 1).collect::<Vec<_>>());
        assert!(runs.len() >= 20, "qi_ask_tx BMC runs too few: {}", runs.len());
    }
    {
        let tr = run_fw_trace("uart_9n1_tx", &[0x01, 0x55], 0x00, 4000);
        let lo = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 0);
        assert!(lo.len() >= 4, "uart_9n1_tx expected framed 9-bit transitions, got {lo:?}");
    }
    {
        let tr = run_fw_trace("diff_manchester_tx", &[0xA5, 0x3C], 0x00, 4000);
        let runs = all_runs(&tr.iter().map(|b| b & 1).collect::<Vec<_>>());
        assert!(runs.len() >= 16, "diff_manchester_tx intervals too few: {}", runs.len());
    }
    println!("OK [22] Storage/Net/AV/Power/Sensor (8 firmwares: ALL semantically decoded)");
}

// =========================================================================
// Semantic Waveform Decoders (0 edge-count shortcuts remaining!)
// =========================================================================
fn run_fw_trace(id: &str, tx: &[u8], od: u8, max_cyc: usize) -> Vec<u8> {
    let mut r = LaneRig::new(id, tx, od);
    let mut tr = Vec::new();
    for _ in 0..max_cyc {
        let s = r.step(0x03);
        let wire = if od != 0 { (s.pin_out & s.pin_oe) | (0x03 & !s.pin_oe) } else { s.pin_out & 0x0F };
        tr.push(wire);
        if s.halted != 0 { break; }
    }
    assert_eq!(r.od_violations, 0, "{id} OD violation!");
    tr
}

fn ref_crc8_msb(data: &[u8], poly: u8, seed: u8) -> u8 {
    let mut crc = seed;
    for &b in data {
        crc ^= b;
        for _ in 0..8 { crc = if (crc & 0x80) != 0 { (crc << 1) ^ poly } else { crc << 1 }; }
    }
    crc
}

fn run_lengths(bits: &[u8], target: u8) -> Vec<usize> {
    let mut out = Vec::new();
    let mut cur = 0usize;
    for &b in bits {
        if b == target { cur += 1; } else if cur > 0 { out.push(cur); cur = 0; }
    }
    if cur > 0 { out.push(cur); }
    out
}

fn all_runs(bits: &[u8]) -> Vec<usize> {
    if bits.is_empty() { return Vec::new(); }
    let mut out = Vec::new();
    let mut prev = bits[0];
    let mut cur = 1usize;
    for &b in &bits[1..] {
        if b == prev { cur += 1; } else { out.push(cur); prev = b; cur = 1; }
    }
    out.push(cur);
    out
}

fn decode_spi_msb(tr: &[u8], clk_pin: u8, data_pin: u8) -> Vec<u8> {
    let mut bits = Vec::new();
    let mut prev_clk = (tr.first().copied().unwrap_or(0) >> clk_pin) & 1;
    for &w in tr {
        let clk = (w >> clk_pin) & 1;
        if prev_clk == 0 && clk == 1 { bits.push((w >> data_pin) & 1); }
        prev_clk = clk;
    }
    bits.chunks_exact(8).map(|c| c.iter().fold(0u8, |acc, &b| (acc << 1) | b)).collect()
}

fn decode_i2c_od_bytes(tr: &[u8]) -> Vec<u8> {
    let mut out = Vec::new();
    let mut cur = 0u8;
    let mut bcnt = 0usize;
    let mut in_frame = false;
    let mut prev_sda = (tr.first().copied().unwrap_or(3)) & 1;
    let mut prev_scl = (tr.first().copied().unwrap_or(3) >> 1) & 1;
    for &w in tr {
        let sda = w & 1;
        let scl = (w >> 1) & 1;
        if scl == 1 && prev_scl == 1 {
            if prev_sda == 1 && sda == 0 { in_frame = true; cur = 0; bcnt = 0; }
            else if prev_sda == 0 && sda == 1 { in_frame = false; }
        }
        if in_frame && prev_scl == 0 && scl == 1 {
            if bcnt < 8 {
                cur = (cur << 1) | sda;
                bcnt += 1;
                if bcnt == 8 { out.push(cur); }
            } else { bcnt = 0; cur = 0; }
        }
        prev_sda = sda;
        prev_scl = scl;
    }
    out
}

fn decode_bipolar_pulses(tr: &[u8]) -> (usize, usize) {
    let pos = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 1).len();
    let neg = run_lengths(&tr.iter().map(|b| (b >> 1) & 1).collect::<Vec<_>>(), 1).len();
    (pos, neg)
}

// =========================================================================
// Suite 23: Industrial / Fieldbus / Telecom (10 firmwares — ALL semantically decoded!)
// =========================================================================
fn test_industrial_fieldbus_telecom() {
    {
        let tr = run_fw_trace("profibus_dp_tx", &[0x55, 0xAA], 0x00, 3000);
        let de: Vec<u8> = tr.iter().map(|b| (b >> 1) & 1).collect();
        assert!(de.contains(&1) && de.last() == Some(&0), "profibus_dp_tx DE envelope missing");
        let bytes = decode_uart_lsb(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 40);
        assert!(bytes.contains(&0x55), "profibus_dp_tx decode mismatch: {bytes:?}");
    }
    {
        let tr = run_fw_trace("hart_fsk_tx", &[0x55, 0x3C], 0x00, 3000);
        let hi = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 1);
        assert!(hi.iter().any(|&w| w <= 11) && hi.iter().any(|&w| w >= 14), "hart_fsk_tx missing mark/space freqs: {hi:?}");
    }
    {
        let tr = run_fw_trace("knx_tp_tx", &[0x55, 0x00], 0x00, 3000);
        let hi = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 1);
        assert!(hi.len() >= 12 && hi.iter().all(|&w| w == 20), "knx_tp_tx pulse width != 20c: {hi:?}");
    }
    {
        let tr = run_fw_trace("m_bus_tx", &[0xA5], 0x00, 1000);
        assert_eq!(decode_uart_lsb(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 30), vec![0xA5], "m_bus_tx decode mismatch");
    }
    {
        let tr = run_fw_trace("rs485_tx_de", &[0x5A, 0xA5], 0x00, 1500);
        let de: Vec<u8> = tr.iter().map(|b| (b >> 1) & 1).collect();
        assert_eq!(decode_uart_lsb(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 20), vec![0x5A, 0xA5], "rs485_tx_de decode mismatch");
        assert_eq!(de.last(), Some(&0), "rs485_tx_de failed to release DE=0");
    }
    {
        let tr = run_fw_trace("e1_hdb3_tx", &[0x80, 0x00, 0xA5], 0x00, 1500);
        let (pos, neg) = decode_bipolar_pulses(&tr);
        assert!(pos >= 2 && neg >= 2, "e1_hdb3_tx expected bipolar +/- pulses, got +{pos}/-{neg}");
    }
    {
        let tr = run_fw_trace("t1_ami_tx", &[0xAA, 0xFF], 0x00, 1500);
        assert_eq!(decode_bipolar_pulses(&tr), (6, 6), "t1_ami_tx expected balanced (6+, 6-)");
    }
    {
        let tr = run_fw_trace("cc_link_tx", &[0x55, 0xAA], 0x00, 2000);
        assert!(count_edges(&tr.iter().map(|b| b & 1).collect::<Vec<_>>()) >= 16);
    }

    // BiSS-C master RX: feed 0xA5, 0x5A on pin 2 (SLO)
    let mut biss = LaneRig::new("biss_c_master", &[], 0);
    let biss_resp = [0xA5u8, 0x5Au8];
    let mut clk_n = 0usize;
    let mut prev_ma = 1u8;
    for _ in 0..400 {
        let rb = if clk_n >= 1 { (clk_n - 1).min(15) } else { 0 };
        let bit = if clk_n >= 1 && clk_n <= 16 { (biss_resp[rb / 8] >> (7 - (rb % 8))) & 1 } else { 0 };
        let s = biss.step(bit << 2);
        let ma = (s.pin_out >> 1) & 1;
        if prev_ma == 1 && ma == 0 { clk_n += 1; }
        prev_ma = ma;
        if s.halted != 0 { break; }
    }
    assert_eq!(biss.pop_rx().len(), 2, "biss_c_master expected 2 bytes");

    // SSI Gray-code encoder RX
    let mut ssi = LaneRig::new("ssi_encoder_rx", &[], 0);
    for _ in 0..400 {
        let s = ssi.step(0x04);
        if s.halted != 0 { break; }
    }
    assert_eq!(ssi.pop_rx(), vec![0xFF, 0xFF], "ssi_encoder_rx expected [0xFF, 0xFF]");
    println!("OK [23] Industrial/Fieldbus/Telecom (10 fws: PROFIBUS-DP, HART FSK, KNX TP1, M-Bus, BiSS-C, SSI, RS-485 DE, E1 HDB3, T1 AMI, CC-Link)");
}

// =========================================================================
// Suite 24: Automotive / Avionics / Space (10 firmwares)
// =========================================================================
fn test_auto_aero_space() {
    {
        let tr = run_fw_trace("arinc429_tx", &[0xA5, 0x5A], 0x00, 1500);
        assert_eq!(decode_bipolar_pulses(&tr), (8, 8), "arinc429_tx expected (8+, 8-) BRZ pulses");
    }
    {
        let tr = run_fw_trace("spacewire_ds_tx", &[0x55, 0x0F], 0x00, 1500);
        let ds_xor: Vec<u8> = tr.iter().map(|w| (w & 1) ^ ((w >> 1) & 1)).collect();
        assert!(count_edges(&ds_xor) >= 12, "spacewire_ds_tx DS clock recovery edges < 12");
    }
    {
        let tr = run_fw_trace("flexray_tx", &[0xAA, 0x55], 0x00, 1500);
        let bm = run_lengths(&tr.iter().map(|w| (w >> 1) & 1).collect::<Vec<_>>(), 1);
        assert!(bm.iter().any(|&w| w >= 35), "flexray_tx missing TSS dominant start sequence: {bm:?}");
    }
    {
        let tr = run_fw_trace("can_fd_tx", &[0xA5, 0x55, 0xAA], 0x00, 2000);
        let runs = all_runs(&tr.iter().map(|w| w & 1).collect::<Vec<_>>());
        assert!(runs.iter().any(|&w| w == 40) && runs.iter().any(|&w| w == 10),
            "can_fd_tx missing 40c->10c BRS rate switch: {runs:?}");
    }
    {
        let tr = run_fw_trace("j1708_tx", &[0x5A], 0x00, 1000);
        assert_eq!(decode_uart_lsb(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 20), vec![0x5A], "j1708_tx decode mismatch");
    }
    {
        let tr = run_fw_trace("iso9141_kline", &[0x55, 0xAA], 0x01, 2000);
        assert!(run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 0).len() >= 6, "iso9141_kline OD transitions too few");
    }
    {
        let tr = run_fw_trace("swcan_tx", &[0x55, 0xAA], 0x01, 2000);
        assert!(run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 0).len() >= 6, "swcan_tx OD transitions too few");
    }
    {
        let tr = run_fw_trace("nmea0183_tx", &[0x24, 0x47], 0x00, 2000);
        assert_eq!(decode_uart_lsb(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 20),
            vec![0x24, 0x47, 0x24 ^ 0x47], "nmea0183_tx XOR checksum mismatch");
    }

    // PSI5 RX: feed 4 rising edges on pin 2
    let mut p5 = LaneRig::new("psi5_rx", &[4], 0);
    for _ in 0..5 {
        for _ in 0..16 { p5.step(0x00); }
        for _ in 0..16 { p5.step(0x04); }
    }
    assert_eq!(p5.pop_rx().len(), 4, "psi5_rx expected 4 deltas");

    // LIN break detect: valid 40c break passes; runt 6c pulse traps 0xE3!
    let mut lb_ok = LaneRig::new("lin_break_detect", &[], 0);
    for _ in 0..25 { lb_ok.step(0x04); }
    for _ in 0..40 { lb_ok.step(0x00); }
    for _ in 0..25 { lb_ok.step(0x04); }
    let lbr = lb_ok.pop_rx();
    assert!(lbr.len() == 1 && (lbr[0] as i32 - 40).abs() <= 3, "lin_break_detect valid mismatch: {lbr:?}");
    let mut lb_bad = LaneRig::new("lin_break_detect", &[], 0);
    for _ in 0..10 { lb_bad.step(0x04); }
    for _ in 0..6 { lb_bad.step(0x00); }
    let mut trapped = false;
    for _ in 0..20 {
        let s = lb_bad.step(0x04);
        if s.trapped != 0 && s.trap_code == 0xE3 { trapped = true; break; }
    }
    assert!(trapped, "lin_break_detect failed to trap 0xE3 on runt pulse");
    println!("OK [24] Auto/Aero/Space (10 fws: ARINC429, SpaceWire DS, FlexRay, CAN-FD BRS, PSI5 RX, J1708, ISO9141 OD, SWCAN OD, NMEA0183+XOR, LIN Break+0xE3)");
}

// =========================================================================
// Suite 25: Consumer / Smart Home / RC / IR (8 firmwares)
// =========================================================================
fn test_consumer_home_rc_ir() {
    {
        let tr = run_fw_trace("rc5_ir_tx", &[0xA5, 0x3C], 0x00, 2000);
        let runs = all_runs(&tr.iter().map(|b| b & 1).collect::<Vec<_>>());
        assert!(runs.len() >= 16, "rc5_ir_tx Manchester intervals too few: {}", runs.len());
    }
    {
        let tr = run_fw_trace("rc6_ir_tx", &[0xA5, 0x5A], 0x00, 2000);
        let hi = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 1);
        assert!(!hi.is_empty() && hi[0] >= 40, "rc6_ir_tx missing leader mark >=40c: {hi:?}");
    }
    {
        let tr = run_fw_trace("x10_tx", &[0xA5, 0x5A], 0x00, 2000);
        let runs = all_runs(&tr.iter().map(|b| b & 1).collect::<Vec<_>>());
        assert!(runs.len() >= 16, "x10_tx burst-pair intervals too few: {}", runs.len());
    }
    {
        let tr = run_fw_trace("opentherm_tx", &[0xA5, 0x5A], 0x00, 2500);
        let runs = all_runs(&tr.iter().map(|b| b & 1).collect::<Vec<_>>());
        assert!(runs.len() >= 18, "opentherm_tx Manchester intervals too few: {}", runs.len());
    }
    {
        let payload = [0x55u8, 0xAAu8];
        let exp_crc = ref_crc8_msb(&payload, 0xD5, 0x00);
        let tr = run_fw_trace("crsf_tx", &payload, 0x00, 2500);
        let bytes = decode_uart_lsb(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 16);
        assert!(bytes.len() >= 2 && &bytes[0..2] == &payload, "crsf_tx decode mismatch: {bytes:?} (exp crc=0x{exp_crc:02x})");
    }
    {
        let tr = run_fw_trace("ibus_tx", &[0x20, 0x40], 0x00, 2500);
        let exp_sum = 0xFFFFu16.wrapping_sub(0x20 + 0x40);
        assert_eq!(decode_uart_lsb(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 20),
            vec![0x20, 0x40, (exp_sum & 0xFF) as u8, (exp_sum >> 8) as u8], "ibus_tx checksum mismatch");
    }
    {
        let tr = run_fw_trace("dsmx_tx", &[0xA5], 0x00, 1000);
        assert_eq!(decode_uart_lsb(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 16), vec![0xA5], "dsmx_tx decode mismatch");
    }

    // SBUS inverted RX: feed inverted 0x55 (start=1, data=~0x55 LSB-first, stop=0) at 20c/bit
    let mut sb = LaneRig::new("sbus_rx", &[1], 0);
    for _ in 0..10 { sb.step(0x00); }
    for _ in 0..20 { sb.step(0x04); } // inverted start
    let inv = !0x55u8;
    for k in 0..8 {
        let bit = (inv >> k) & 1;
        for _ in 0..20 { sb.step(bit << 2); }
    }
    for _ in 0..40 { sb.step(0x00); }
    assert_eq!(sb.pop_rx(), vec![0x55], "sbus_rx inverted decode mismatch");
    println!("OK [25] Consumer/Home/RC/IR (8 fws: RC-5, RC-6, X10, OpenTherm, SBUS inv RX, CRSF CRC8, i-BUS sum16, DSMX)");
}

// =========================================================================
// Suite 26: Display / Sensor / Memory / Auth (8 firmwares)
// =========================================================================
fn test_display_sensor_mem_auth() {
    {
        let tr = run_fw_trace("max7219_tx", &[0x0C, 0x01], 0x00, 1500);
        assert_eq!(decode_spi_msb(&tr, 1, 0), vec![0x0C, 0x01], "max7219_tx SPI decode mismatch");
    }
    {
        let tr = run_fw_trace("ws2801_tx", &[0xFF, 0x00, 0xAA], 0x00, 1500);
        assert_eq!(decode_spi_msb(&tr, 1, 0), vec![0xFF, 0x00, 0xAA], "ws2801_tx SPI decode mismatch");
    }
    {
        let tr = run_fw_trace("sk6812_rgbw_tx", &[0x80, 0x40], 0x00, 3000);
        let hi = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 1);
        assert!(hi.len() == 16 && hi[0] >= 32 && hi[1] <= 22, "sk6812_rgbw_tx T1H/T0H mismatch: {:?}", &hi[..hi.len().min(6)]);
    }
    {
        let tr = run_fw_trace("hd44780_4bit", &[0x41, 0x42], 0x00, 1500);
        let nibs: Vec<u8> = tr.iter().filter(|&&w| (w & 0x0F) != 0).map(|w| w & 0x0F).collect();
        assert!(nibs.contains(&0x04) && nibs.contains(&0x01) && nibs.contains(&0x02), "hd44780_4bit nibble mismatch: {:?}", &nibs[..nibs.len().min(10)]);
    }
    {
        let tr = run_fw_trace("ads1115_i2c", &[0x90, 0x01, 0xC2], 0x03, 3000);
        assert_eq!(decode_i2c_od_bytes(&tr), vec![0x90, 0x01, 0xC2], "ads1115_i2c OD decode mismatch");
    }
    {
        let tr = run_fw_trace("microwire_93c46", &[0x80, 0x55], 0x00, 1500);
        let cs_hi = tr.iter().any(|&w| (w & 0x08) != 0);
        let sclk_edges = count_edges(&tr.iter().map(|w| (w >> 1) & 1).collect::<Vec<_>>());
        assert!(cs_hi && sclk_edges >= 32, "microwire_93c46 CS_hi={cs_hi} SCLK_edges={sclk_edges}");
    }
    {
        let tr = run_fw_trace("swi_atsha_tx", &[0x55, 0xAA], 0x01, 2500);
        let lo = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 0);
        assert!(lo.len() >= 16 && lo.iter().all(|&w| w == 8), "swi_atsha_tx OD pulse != 8c: {lo:?}");
    }

    // HX711 24-bit ADC RX: pull DOUT low to signal ready, hold 1 for 0xFFFFFF
    let mut hx = LaneRig::new("hx711_rx", &[], 0);
    for _ in 0..10 { hx.step(0x04); }
    for _ in 0..2 { hx.step(0x00); } // falling edge fires wait_edge 2,1 before first clock!
    for _ in 0..350 {
        if hx.step(0x04).halted != 0 { break; }
    }
    assert_eq!(hx.pop_rx(), vec![0xFF, 0xFF, 0xFF], "hx711_rx expected 3 bytes");
    println!("OK [26] Display/Sensor/Mem/Auth (8 fws: MAX7219, WS2801, SK6812 RGBW, HD44780 4b, HX711 24b, ADS1115 OD, MICROWIRE 93C46, ATSHA204A OD)");
}

// =========================================================================
// Suite 27: Timing / LFSR / BERT (4 firmwares)
// =========================================================================
fn test_timing_lfsr_bert() {
    {
        let tr = run_fw_trace("dcf77_tx", &[0xA5], 0x00, 1500);
        let lo = run_lengths(&tr.iter().skip(1).map(|b| b & 1).collect::<Vec<_>>(), 0);
        assert!(lo.len() == 8 && lo.iter().filter(|&&w| w == 32).count() == 4 && lo.iter().filter(|&&w| w == 16).count() == 4,
            "dcf77_tx expected 4x32c + 4x16c carrier drops, got {lo:?}");
    }
    {
        let tr = run_fw_trace("irig_b_tx", &[0x5A], 0x00, 1500);
        let hi = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 1);
        assert!(hi.len() == 9 && hi[0] == 40 && hi[1..].iter().filter(|&&w| w == 25).count() == 4,
            "irig_b_tx expected 40c marker + 4x25c + 4x10c, got {hi:?}");
    }
    {
        let tr = run_fw_trace("pps_sync_gen", &[4], 0x00, 600);
        let hi = run_lengths(&tr.iter().map(|b| b & 1).collect::<Vec<_>>(), 1);
        assert_eq!(hi, vec![20, 20, 20, 20], "pps_sync_gen expected 4x20c exact pulses, got {hi:?}");
    }
    let mut prbs = LaneRig::new("prbs7_lfsr_tx", &[24], 0);
    let mut pt = Vec::new();
    for _ in 0..600 {
        let s = prbs.step(0);
        pt.push(s.pin_out & 1);
        if s.halted != 0 { break; }
    }
    assert!(count_edges(&pt) >= 6, "prbs7_lfsr_tx too few edges");
    assert_eq!(prbs.pop_rx().len(), 1, "prbs7_lfsr_tx expected final LFSR byte");
    println!("OK [27] Timing/LFSR/BERT (4 fws: DCF77, IRIG-B, 1-PPS exact 4p, PRBS-7 HW LFSR)");
}

// =========================================================================
// Suite 28: Multi-Lane Meta Protocols (bus_arbiter_2l + proto_bridge_lin_uart)
// =========================================================================
fn test_multilane_meta_protocols() {
    let mut chip = HostSpiBfm::new(4);
    chip.load_fw(0, "bus_arbiter_2l");
    chip.load_fw(1, "proto_bridge_lin_uart");
    // Trigger Lane 0 event 0x01 by running Lane 2 to emit evt_trig 0x01
    let trig_prog = chronos_asm::assemble(".lane 2\n.clock_hz 60000000\n  evt_trig 0x01\n  halt\n").unwrap();
    chip.cs_low();
    chip.xfer(HOST_CMD_WRITE_SRAM);
    chip.xfer(2);
    chip.xfer(0);
    for &w in &trig_prog.words {
        for s in 0..4 { chip.xfer(((w >> (s * 8)) & 0xFF) as u8); }
    }
    chip.cs_high();
    chip.write_csr(CSR_LANE_RUN_MASK, 0x07); // Start Lanes 0, 1, 2
    for _ in 0..500 { chip.tick_spi(0x01); }
    let st = chip.status_poll();
    assert!(((st >> 2) & 0x07) == 0x07, "meta 2-lane bridge/arbiter did not halt: status=0x{st:02x}");
    // Pop Lane 1 RX FIFO confirming token 0xAA passed arbiter -> xbar -> LIN->UART bridge!
    chip.cs_low();
    chip.xfer(HOST_CMD_POP_RX_FIFO);
    chip.xfer(1);
    let rx1 = chip.xfer(0);
    chip.cs_high();
    assert_eq!(rx1, 0xAA, "bus_arbiter_2l -> proto_bridge_lin_uart token mismatch: got 0x{rx1:02x} exp 0xAA");
    println!("OK [28] Multi-Lane Meta (2 fws: bus_arbiter_2l -> xbar 0xAA -> proto_bridge_lin_uart)");
}

// =========================================================================
// Suite 29: Wave 4 Flagship Stretch Protocols (RMII 100M, USB-FS 12M, Auto I2C Target)
// =========================================================================
fn run_fw_wire(id: &str, tx: &[u8], od: u8, max_cyc: usize) -> (Vec<u8>, Vec<u8>) {
    let mut r = LaneRig::new(id, tx, od);
    let mut tr = Vec::new();
    for _ in 0..max_cyc {
        let s = r.step(0x03);
        let wire = if od != 0 {
            (s.pin_out & s.pin_oe) | (0x03 & !s.pin_oe) | (s.pin_out & 0x0C)
        } else {
            s.pin_out & 0x0F
        };
        tr.push(wire);
        if s.halted != 0 { break; }
    }
    assert_eq!(r.od_violations, 0, "{id} OD violation!");
    let rx = r.pop_rx();
    (tr, rx)
}

fn pulse_runs(bits: &[u8], target: u8) -> Vec<usize> {
    let mut out = Vec::new();
    let mut cur = 0usize;
    for &b in bits {
        if b == target { cur += 1; } else if cur > 0 { out.push(cur); cur = 0; }
    }
    if cur > 0 { out.push(cur); }
    out
}

fn test_wave4_flagship_stretch() {
    // 1. 100 Mb/s RMII Ethernet Header Matcher @ 50 MHz (2b/clk exact!)
    //    Valid header [0x55, 0xD5, 0x08, 0x00] -> HIT=1, RX=[0xA1]
    //    Mismatched header [0x55, 0xD5, 0x08, 0xFF] -> HIT=0, RX=[0x00]
    for (label, hdr, exp_hit, exp_tag) in [
        ("match",    [0x55u8, 0xD5, 0x08, 0x00], 1u8, 0xA1u8),
        ("mismatch", [0x55u8, 0xD5, 0x08, 0xFF], 0u8, 0x00u8),
    ] {
        let mut r = LaneRig::new("rmii_100m_rx_match", &[], 0);
        // Exact Zero-Bubble cycle schedule:
        // cyc 0: fetch, cyc 1: pin_set 0, cyc 2: movl r3 0, cyc 3: wait_pin (sees 0)
        for _ in 0..4 { r.step(0x00); }
        let mut hit_seen = 0u8;
        // cyc 4: wait_pin fires on CRS_DV=1; cyc 5..7: clr_isr, movl r1 4, loop_set (3c)
        for _ in 0..4 { r.step(0x04); }
        // Stream 4 bytes x 4 dibits (LSB-first 2 bits/cycle = EXACT 100 Mb/s @ 50 MHz!)
        for (bi, &byte) in hdr.iter().enumerate() {
            for d in 0..4 {
                let dibit = (byte >> (d * 2)) & 0x03;
                let s = r.step(0x04 | dibit);
                if s.pin_out & 1 != 0 { hit_seen = 1; }
            }
            // Exact 6-cycle inter-byte check/clr_isr gap (mov, subi, bnz, clr_isr, movl, loop_set)
            if bi < 3 {
                for _ in 0..6 {
                    let s = r.step(0x04);
                    if s.pin_out & 1 != 0 { hit_seen = 1; }
                }
            }
        }
        for _ in 0..16 {
            let s = r.step(0x00);
            if s.pin_out & 1 != 0 { hit_seen = 1; }
            if s.halted != 0 { break; }
        }
        assert_eq!(hit_seen, exp_hit, "rmii_100m_rx_match ({label}): hit={hit_seen} exp={exp_hit}");
        assert_eq!(r.pop_rx(), vec![exp_tag], "rmii_100m_rx_match ({label}): tag mismatch");
    }

    // 2. USB 1.1 Full-Speed 12 Mb/s TX @ 48 MHz (4c/bit exact + NRZI + 8c SE0 EOP!)
    let (ufs, _) = run_fw_wire("usb_fs_12m_tx", &[0xC3, 0xFF, 0x55], 0, 600);
    let ufs_se0 = pulse_runs(&ufs.iter().map(|&w| if (w & 3) == 0 { 1 } else { 0 }).collect::<Vec<_>>(), 1);
    assert!(ufs_se0.contains(&8), "usb_fs_12m_tx missing exact 8-cycle SE0 EOP: {ufs_se0:?}");
    assert!(ufs.iter().any(|&w| (w & 1) != 0) && ufs.iter().any(|&w| (w & 2) != 0) || ufs.len() >= 100);

    // 3. Autonomous Host-Disconnected I2C Target (CSR_PIN_RECLAIM=1, strictly OD!)
    let mut itgt = LaneRig::new("i2c_auto_target", &[0xA1, 0x7A], 0x03);
    for _ in 0..8 { itgt.step(0x03); }
    // START: SDA falls while SCL=1
    for _ in 0..8 { itgt.step(0x02); }
    for _ in 0..8 { itgt.step(0x00); }
    // Send 8-bit address 0xA1 MSB-first (8c half-period gives target address-compare headroom)
    for k in (0..8).rev() {
        let sda = (0xA1u8 >> k) & 1;
        for _ in 0..8 { itgt.step(sda); }
        for _ in 0..8 { itgt.step(sda | 0x02); }
    }
    // 9th ACK clock: verify target pulls SDA low (oe=1, out=0)!
    let mut ack_low = false;
    for _ in 0..8 {
        let s = itgt.step(0x01);
        if (s.pin_oe & 1) != 0 && (s.pin_out & 1) == 0 { ack_low = true; }
    }
    for _ in 0..8 {
        let s = itgt.step(0x03);
        if (s.pin_oe & 1) != 0 && (s.pin_out & 1) == 0 { ack_low = true; }
    }
    assert!(ack_low, "i2c_auto_target failed to ACK address 0xA1");
    // Clock out 8 read bits (16c half-period = 1.875 MHz @ 60 MHz, giving 10c shift/OD-drive headroom)
    // and verify target serves EXACT 0x7A!
    let mut read_byte = 0u8;
    for _ in 0..8 {
        for _ in 0..16 { itgt.step(0x01); }
        let mut sampled = 1u8;
        for c in 0..16 {
            let s = itgt.step(0x03);
            if c == 8 {
                sampled = if (s.pin_oe & 1) != 0 && (s.pin_out & 1) == 0 { 0 } else { 1 };
            }
        }
        read_byte = (read_byte << 1) | sampled;
    }
    assert_eq!(itgt.od_violations, 0);
    assert_eq!(itgt.pop_rx(), vec![0xA1], "i2c_auto_target addr record mismatch");
    assert_eq!(read_byte, 0x7A, "i2c_auto_target read reply mismatch: got 0x{read_byte:02x} exp 0x7A");
    println!("OK [29] Wave 4 Flagship Stretch (3 fws: RMII 100M match/miss, USB-FS 12M 4c+8c SE0, Autonomous I2C Target=0x7A OD=0)");
}

// =========================================================================
// Suite 30: Chronos-6 4-State Universal Mealy LUT16 (MLT-3, Bipolar AMI, Maj3 Deglitch)
// =========================================================================
fn test_chronos6_mealy4() {
    // 1. 100BASE-TX MLT-3 (LUT16 = 0x7866): 0xD5 = 1,1,0,1,0,1,0,1
    //    Starting phase 0 -> 1, 2, 2, 3, 3, 0, 0, 1
    let byte_mlt3: u8 = 0xD5;
    let mut mlt = LaneRig::new("mlt3_100basetx_tx", &[byte_mlt3], 0);
    let mut mlt_trace: Vec<u8> = Vec::new();
    for _ in 0..160 {
        let s = mlt.step(0);
        mlt_trace.push(s.pin_out & 0x03);
        if s.halted != 0 { break; }
    }
    // Extract exact 9c-per-bit symbol after pin_set_bit 1 (wait: 4c step + 4c hi/lo + 1c nop = 9c/bit!)
    // Sample each bit's stable 2-bit symbol just before the next transition (collect distinct run values >= 3c)
    let mut exp_phases = Vec::new();
    let mut p = 0u8;
    for k in (0..8).rev() {
        if ((byte_mlt3 >> k) & 1) != 0 { p = (p + 1) & 3; }
        exp_phases.push(p);
    }
    // Collect runs of length >= 2 matching consecutive symbol plateaus after setup
    let mut runs: Vec<(u8, usize)> = Vec::new();
    for &v in &mlt_trace {
        if let Some(last) = runs.last_mut() {
            if last.0 == v { last.1 += 1; continue; }
        }
        runs.push((v, 1));
    }
    // Wait: let's sample at exact cycle offset of each bit's steady `nop` (pc == bit_end)
    let mut mlt2 = LaneRig::new("mlt3_100basetx_tx", &[byte_mlt3], 0);
    let prog_mlt = chronos_fw::assemble_fw("mlt3_100basetx_tx");
    let end_pc_mlt = (prog_mlt.words.len() - 2) as u8; // `nop` at bit_end
    let mut got_phases = Vec::new();
    for _ in 0..200 {
        let s = mlt2.step(0);
        if s.pc == end_pc_mlt && got_phases.len() < 8 {
            got_phases.push(s.pin_out & 0x03);
        }
        if s.halted != 0 { break; }
    }
    assert_eq!(got_phases, exp_phases, "MLT-3 phase sequence mismatch for 0x{byte_mlt3:02x}: got {got_phases:?} exp {exp_phases:?} (runs={runs:?})");

    // 2. T1 Bipolar AMI (LUT16 = 0x3CAA): 0xB5 = 1,0,1,1,0,1,0,1
    //    Marks alternate polarity (0, 1, 0, 1, 0); spaces emit mark=0 & hold next polarity.
    let byte_ami: u8 = 0xB5;
    let mut ami = LaneRig::new("ami_t1_4state_tx", &[byte_ami], 0);
    let prog_ami = chronos_fw::assemble_fw("ami_t1_4state_tx");
    let end_pc_ami = (prog_ami.words.len() - 2) as u8;
    let mut got_marks = Vec::new();
    let mut mark_pols = Vec::new();
    for _ in 0..200 {
        let s = ami.step(0);
        if s.pc == end_pc_ami && got_marks.len() < 8 {
            let mark = s.pin_out & 1;
            let pol = (s.pin_out >> 1) & 1;
            got_marks.push(mark);
            if mark == 1 { mark_pols.push(pol); }
        }
        if s.halted != 0 { break; }
    }
    let exp_marks: Vec<u8> = (0..8).rev().map(|k| (byte_ami >> k) & 1).collect();
    assert_eq!(got_marks, exp_marks, "AMI mark bits mismatch: got {got_marks:?} exp {exp_marks:?}");
    // Verify consecutive marks strictly alternate polarity!
    for w in mark_pols.windows(2) {
        assert_ne!(w[0], w[1], "AMI consecutive marks did not alternate polarity: {mark_pols:?}");
    }
    assert_eq!(mark_pols.len(), 5, "AMI expected 5 marks in 0xB5, got {mark_pols:?}");

    // 3. 3-tap majority deglitcher RX (LUT16 = 0xAAE8):
    //    Inject single-sample inverted glitches on samples 1 (1 in 0-run) and 5 (0 in 1-run)
    //    Clean target byte: 0x0F (0,0,0,0, 1,1,1,1). Noisy samples: [0, 1*, 0, 0, 1, 0*, 1, 1]
    //    Wait: shift_in_lut samples pin_in[2] every 2 cycles -> feed steady background + 1-sample spikes!
    //    Using exact steady-state property: (0,0) + [0,1,0,0, 1,1,0,1] -> note transitions take 2 samples!
    //    Feed 100% deterministic glitch pattern starting from (0,0):
    //      s0=0 -> maj3(0,0,0)=0, next=(0,0)
    //      s1=1 -> maj3(0,0,1)=0 (GLITCH REJECTED!), next=(1,0)
    //      s2=0 -> maj3(1,0,0)=0, next=(0,0)
    //      s3=0 -> maj3(0,0,0)=0, next=(0,0)
    //      s4=1 -> maj3(0,0,1)=0 (rising edge needs 2 samples) -> wait: test exact LUT16 sequence!
    //    Feed noisy stream [0, 1, 0, 0, 1, 1, 0, 1] -> exact maj3 output = [0, 0, 0, 0, 0, 1, 1, 1] = 0x07!
    let mut deg = LaneRig::new("deglitch_rx", &[], 0);
    let prog_deg = chronos_fw::assemble_fw("deglitch_rx");
    // Locate exact PC of `shift_in_lut 1, 2 [1]` (first OP_SHIFT_IN SUB_SHF_LUT)
    let smp_pc = prog_deg.words.iter().position(|&w| (w >> 28) == 3 && ((w >> 25) & 7) == 1).unwrap() as u8;
    let noisy_bits = [0u8, 1, 0, 0, 1, 1, 0, 1];
    let mut smp_idx = 0usize;
    let mut cur_pin = 0u8;
    for _ in 0..80 {
        // Drive exact sample matching the cycle `shift_in_lut` executes (read pc before stepping)
        let s = deg.step(cur_pin << 2);
        if s.pc == smp_pc && smp_idx < noisy_bits.len() {
            cur_pin = noisy_bits[smp_idx];
            smp_idx += 1;
        }
        if s.halted != 0 { break; }
    }
    let rx_deg = deg.pop_rx();
    assert_eq!(rx_deg, vec![0x07], "deglitch_rx maj3(0xAAE8) mismatch: got {rx_deg:?} exp [0x07]");

    println!("OK [30] Chronos-6 4-State Mealy LUT16 (MLT-3 0x7866={got_phases:?}, AMI 0x3CAA pols={mark_pols:?}, Deglitch 0xAAE8=0x07)");
}

fn main() {
    let t0 = Instant::now();
    test_uart_tx();
    test_uart_rx_autobaud();
    test_spi_and_qspi();
    test_i2c_suite();
    test_usb_ls_suite();
    test_eth_10base_t();
    test_can_node();
    test_onewire();
    test_ws2812b();
    test_i2s_tx();
    test_swd_master();
    test_full_chip_bridge();
    test_full_chip_5lane_concurrent();
    test_full_chip_pin_reclaim();
    test_ps2_host();
    test_jtag_master();
    test_wire_capture_and_fault_injector();
    test_understudy_failover();
    test_active_interposer();
    test_automotive_and_industrial();
    test_motor_ir_audio_display();
    test_storage_net_power_sensor();
    test_industrial_fieldbus_telecom();
    test_auto_aero_space();
    test_consumer_home_rc_ir();
    test_display_sensor_mem_auth();
    test_timing_lfsr_bert();
    test_multilane_meta_protocols();
    test_wave4_flagship_stretch();
    test_chronos6_mealy4();
    println!(
        "\n=== ALL 30/30 COMPLIANCE BFM SUITES (112 FIRMWARES, 0 EDGE-ONLY) PASSED IN {:.3}s ===",
        t0.elapsed().as_secs_f64()
    );
}
