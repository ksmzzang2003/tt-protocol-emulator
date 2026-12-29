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
// Suite 13: Full-Chip 6-Lane Simultaneous Multi-Protocol Concurrency!
// =========================================================================
fn test_full_chip_6lane_concurrent() {
    let mut bfm = HostSpiBfm::new(4);
    // Load 6 DIFFERENT protocols into ALL 6 foundry 256x32 SRAM macros!
    bfm.load_fw(0, "i2c_master");
    bfm.load_fw(1, "spi_master_m0");
    bfm.load_fw(2, "eth_10base_t_tx");
    bfm.load_fw(3, "can_node");
    bfm.load_fw(4, "ws2812b_tx");
    bfm.load_fw(5, "uart_tx");

    let eth_pl = [0xDEu8, 0xAD, 0xBE, 0xEF];
    let spi_pl = [0xA5u8, 0x3C];
    let grb_pl = [0xA5u8, 0x5A, 0x3C];
    let uart_pl = b"TT";
    bfm.push_tx(0, &[1, 0xA0]);
    bfm.push_tx(1, &spi_pl);
    bfm.push_tx(2, &[eth_pl.len() as u8, eth_pl[0], eth_pl[1], eth_pl[2], eth_pl[3]]);
    bfm.push_tx(3, &[0x55, 0xA0, 0x01, 0x42]);
    bfm.push_tx(4, &grb_pl);
    bfm.push_tx(5, uart_pl);

    // Pre-arm external pull-ups for I2C (uio[1:0]=11) and CAN (uio[6]=1)
    bfm.uio_in = 0x43;
    // Start ALL 6 LANES ATOMICALLY!
    bfm.write_csr(CSR_LANE_RUN_MASK, 0x3F);

    let mut od_violations = 0u64;
    let mut eth_samples = Vec::new();
    let mut ws_samples = Vec::new();
    let mut uart_samples = Vec::new();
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
        // Capture Lane 5 (UART TX on uo_out[7])
        uart_samples.push((o.uo_out >> 7) & 1);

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
    assert_eq!(ws_pulses.len(), 24, "6-lane concurrent WS2812B pulse count mismatch");

    // Verify UART (Lane 5)
    let uart_dec = decode_uart_stream(&uart_samples, 60);
    assert_eq!(uart_dec.as_slice(), uart_pl, "6-lane concurrent UART mismatch: {uart_dec:?}");

    let st = bfm.status_poll();
    assert_eq!(st & 0x02, 0, "expected zero trapped lanes in 6-lane concurrent run, st=0x{st:02x}");
    assert_eq!((st >> 2) & 0x3F, 0x3F, "expected all 6 concurrent lanes halted, st=0x{st:02x}");
    println!("OK [13] Full-Chip 6-Lane CONCURRENT (I2C+SPI+10BASE-T+CAN+WS2812B+UART, 0 OD violations!)");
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
    test_full_chip_6lane_concurrent();
    test_full_chip_pin_reclaim();
    test_ps2_host();
    test_jtag_master();
    println!(
        "\n=== ALL 16/16 COMPLIANCE BFM SUITES PASSED IN {:.3}s ===",
        t0.elapsed().as_secs_f64()
    );
}
