use std::thread;
use std::time::Instant;

#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct SimOut {
    cycle_cnt: u16,
    crc: u16,
    pin_out: u8,
    pin_oe: u8,
}

enum SimHandle {}

unsafe extern "C" {
    fn sim_new() -> *mut SimHandle;
    fn sim_free(h: *mut SimHandle);
    fn sim_reset(h: *mut SimHandle, cycles: u32);
    fn sim_step(
        h: *mut SimHandle,
        en: u8,
        in_bit: u8,
        od_mode: u8,
        tx_bit: u8,
        poly_cfg: u16,
    ) -> SimOut;
    fn sim_fuzz_batch(
        h: *mut SimHandle,
        seed: u64,
        cycles: u64,
        poly_cfg: u16,
        out_crc_sink: *mut u64,
    ) -> u64;
}

struct Golden {
    cnt: u16,
    crc: u16,
    pin_out: u8,
    pin_oe: u8,
}

impl Golden {
    fn new() -> Self {
        Self {
            cnt: 0,
            crc: 0xFFFF,
            pin_out: 0,
            pin_oe: 0,
        }
    }

    fn step(&mut self, en: u8, in_bit: u8, od_mode: u8, tx_bit: u8, poly_cfg: u16) -> SimOut {
        if en != 0 {
            let fb = ((self.crc >> 15) ^ (in_bit as u16)) & 1;
            self.cnt = self.cnt.wrapping_add(1);
            self.crc = (self.crc << 1) ^ if fb != 0 { poly_cfg } else { 0 };
            self.pin_out = if od_mode != 0 { 0 } else { tx_bit };
            self.pin_oe = if od_mode != 0 { (tx_bit == 0) as u8 } else { 1 };
        } else {
            self.pin_out = 0;
            self.pin_oe = 0;
        }
        SimOut {
            cycle_cnt: self.cnt,
            crc: self.crc,
            pin_out: self.pin_out,
            pin_oe: self.pin_oe,
        }
    }
}

fn next_rng(state: &mut u64) -> u64 {
    let mut x = *state;
    x ^= x >> 12;
    x ^= x << 25;
    x ^= x >> 27;
    *state = x;
    x.wrapping_mul(0x2545_F491_4F6C_DD1D)
}

fn main() {
    const POLY_CRC16_CCITT: u16 = 0x1021;
    const STEP_CYCLES: u64 = 1_000_000;
    const BATCH_PER_THREAD: u64 = 10_000_000;
    const THREADS: usize = 8;

    // 1. Per-cycle Rust-FFI lockstep verification (1M cycles)
    let h = unsafe { sim_new() };
    unsafe { sim_reset(h, 4) };
    let mut golden = Golden::new();
    let mut rng = 0xCAFE_BABE_DEAD_BEEFu64;

    let t0 = Instant::now();
    for cyc in 1..=STEP_CYCLES {
        let r = next_rng(&mut rng);
        let en = (r & 1) as u8;
        let in_bit = ((r >> 1) & 1) as u8;
        let od_mode = ((r >> 2) & 1) as u8;
        let tx_bit = ((r >> 3) & 1) as u8;
        let got = unsafe { sim_step(h, en, in_bit, od_mode, tx_bit, POLY_CRC16_CCITT) };
        let exp = golden.step(en, in_bit, od_mode, tx_bit, POLY_CRC16_CCITT);
        assert_eq!(got, exp, "FFI lockstep mismatch at cycle {cyc}");
        if od_mode != 0 {
            assert!(!(got.pin_out == 1 && got.pin_oe == 1), "open-drain violation!");
        }
    }
    let dt_ffi = t0.elapsed().as_secs_f64();
    println!(
        "OK [1-core per-cycle Rust-FFI] {STEP_CYCLES} cycles in {:.3}s = {:.2} Mcycles/s (0 mismatches)",
        dt_ffi,
        (STEP_CYCLES as f64) / dt_ffi / 1e6
    );

    // 2. Single-core batched lockstep (10M cycles)
    let mut sink: u64 = 0;
    let t1 = Instant::now();
    let fail = unsafe { sim_fuzz_batch(h, 0x1234_5678_9ABC_DEF0, BATCH_PER_THREAD, POLY_CRC16_CCITT, &mut sink) };
    let dt_1c = t1.elapsed().as_secs_f64();
    assert_eq!(fail, 0, "1-core batch fuzz failed at cycle {fail}");
    println!(
        "OK [1-core batched C++20]      {BATCH_PER_THREAD} cycles in {:.3}s = {:.2} Mcycles/s (crc=0x{sink:04x})",
        dt_1c,
        (BATCH_PER_THREAD as f64) / dt_1c / 1e6
    );
    unsafe { sim_free(h) };

    // 3. 8-core parallel fuzzing (80M cycles total)
    let t2 = Instant::now();
    let mut total_crc = 0u64;
    thread::scope(|s| {
        let handles: Vec<_> = (0..THREADS)
            .map(|tid| {
                s.spawn(move || {
                    let th = unsafe { sim_new() };
                    let mut crc_out: u64 = 0;
                    let seed = 0xA5A5_0000_0000_0001u64 ^ ((tid as u64 + 1) * 0x9E37_79B9_7F4A_7C15);
                    let f = unsafe { sim_fuzz_batch(th, seed, BATCH_PER_THREAD, POLY_CRC16_CCITT, &mut crc_out) };
                    unsafe { sim_free(th) };
                    assert_eq!(f, 0, "thread {tid} batch fuzz failed at cycle {f}");
                    crc_out
                })
            })
            .collect();
        for jh in handles {
            total_crc ^= jh.join().unwrap();
        }
    });
    let dt_8c = t2.elapsed().as_secs_f64();
    let total_cycles = (THREADS as u64) * BATCH_PER_THREAD;
    println!(
        "OK [8-core parallel fuzz]      {total_cycles} cycles in {:.3}s = {:.2} Mcycles/s (xor=0x{total_crc:04x})",
        dt_8c,
        (total_cycles as f64) / dt_8c / 1e6
    );
}
