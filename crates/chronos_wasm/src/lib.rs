//! Zero-dependency WebAssembly wrapper around the REAL `chronos_asm` assembler,
//! static timing verifier, and cycle-accurate `chronos_golden::Lane` simulator.
//!
//! ABI (pure linear memory, zero wasm-bindgen needed):
//!   - `wasm_alloc(len) -> *mut u8` / `wasm_free(ptr, len)` (simple static scratch buffers)
//!   - `wasm_sim(asm_ptr, asm_len, tx_ptr, tx_len, max_cycles) -> u32` (returns cycles simulated)
//!   - `wasm_trace_ptr() -> *const u8` (1 byte/cycle: bit0=pin0, bit1=pin1, bit2=pin2, bit3=pin3, bit4=oe0, bit5=oe1, bit6=halted, bit7=trapped)
//!   - `wasm_rx_ptr() -> *const u8`, `wasm_rx_len() -> u32`
//!   - `wasm_words_len() -> u32`, `wasm_od_mask() -> u32`, `wasm_trap_code() -> u32`, `wasm_lfsr() -> u32`
//!   - `wasm_err_ptr() -> *const u8`, `wasm_err_len() -> u32`

use chronos_asm::assemble;
use chronos_golden::Lane;
use core::slice;

const MAX_TRACE: usize = 4096;
const MAX_RX: usize = 64;
const MAX_ASM: usize = 16384;
const MAX_TX: usize = 64;
const MAX_ERR: usize = 256;

static mut ASM_BUF: [u8; MAX_ASM] = [0; MAX_ASM];
static mut TX_BUF: [u8; MAX_TX] = [0; MAX_TX];
static mut TRACE_BUF: [u8; MAX_TRACE] = [0; MAX_TRACE];
static mut RX_BUF: [u8; MAX_RX] = [0; MAX_RX];
static mut ERR_BUF: [u8; MAX_ERR] = [0; MAX_ERR];

static mut LAST_RX_LEN: u32 = 0;
static mut LAST_WORDS_LEN: u32 = 0;
static mut LAST_OD_MASK: u32 = 0;
static mut LAST_TRAP_CODE: u32 = 0;
static mut LAST_LFSR: u32 = 0;
static mut LAST_ERR_LEN: u32 = 0;

#[no_mangle]
pub extern "C" fn wasm_asm_buf_ptr() -> *mut u8 {
    core::ptr::addr_of_mut!(ASM_BUF) as *mut u8
}

#[no_mangle]
pub extern "C" fn wasm_tx_buf_ptr() -> *mut u8 {
    core::ptr::addr_of_mut!(TX_BUF) as *mut u8
}

#[no_mangle]
pub extern "C" fn wasm_trace_ptr() -> *const u8 {
    core::ptr::addr_of!(TRACE_BUF) as *const u8
}

#[no_mangle]
pub extern "C" fn wasm_rx_ptr() -> *const u8 {
    core::ptr::addr_of!(RX_BUF) as *const u8
}

#[no_mangle]
pub extern "C" fn wasm_rx_len() -> u32 {
    unsafe { LAST_RX_LEN }
}

#[no_mangle]
pub extern "C" fn wasm_words_len() -> u32 {
    unsafe { LAST_WORDS_LEN }
}

#[no_mangle]
pub extern "C" fn wasm_od_mask() -> u32 {
    unsafe { LAST_OD_MASK }
}

#[no_mangle]
pub extern "C" fn wasm_trap_code() -> u32 {
    unsafe { LAST_TRAP_CODE }
}

#[no_mangle]
pub extern "C" fn wasm_lfsr() -> u32 {
    unsafe { LAST_LFSR }
}

#[no_mangle]
pub extern "C" fn wasm_err_ptr() -> *const u8 {
    core::ptr::addr_of!(ERR_BUF) as *const u8
}

#[no_mangle]
pub extern "C" fn wasm_err_len() -> u32 {
    unsafe { LAST_ERR_LEN }
}

fn write_err(msg: &str) {
    let bytes = msg.as_bytes();
    let n = bytes.len().min(MAX_ERR);
    unsafe {
        let dst = core::ptr::addr_of_mut!(ERR_BUF) as *mut u8;
        for i in 0..n {
            *dst.add(i) = bytes[i];
        }
        LAST_ERR_LEN = n as u32;
    }
}

/// Assemble & execute `ASM_BUF[..asm_len]` with `TX_BUF[..tx_len]` on the real `chronos_golden::Lane`.
/// Returns number of simulated cycles (0 indicates assembly error; inspect `wasm_err_ptr`).
#[no_mangle]
pub extern "C" fn wasm_sim(asm_len: u32, tx_len: u32, max_cycles: u32) -> u32 {
    unsafe {
        LAST_ERR_LEN = 0;
        LAST_RX_LEN = 0;
        LAST_WORDS_LEN = 0;
        LAST_OD_MASK = 0;
        LAST_TRAP_CODE = 0;
        LAST_LFSR = 0;
    }

    let alen = (asm_len as usize).min(MAX_ASM);
    let tlen = (tx_len as usize).min(MAX_TX);
    let cap = (max_cycles as usize).min(MAX_TRACE).max(1);

    let asm_bytes = unsafe { slice::from_raw_parts(core::ptr::addr_of!(ASM_BUF) as *const u8, alen) };
    let tx_bytes = unsafe { slice::from_raw_parts(core::ptr::addr_of!(TX_BUF) as *const u8, tlen) };

    let src = match core::str::from_utf8(asm_bytes) {
        Ok(s) => s,
        Err(_) => {
            write_err("invalid UTF-8 in assembly source");
            return 0;
        }
    };

    let prog = match assemble(src) {
        Ok(p) => p,
        Err(e) => {
            write_err(&e);
            return 0;
        }
    };

    let mut lane = Lane::new(prog.lane);
    lane.load_program(&prog.words);
    for &b in tx_bytes {
        if lane.tx_fifo.len() < chronos_golden::FIFO_DEPTH {
            lane.tx_fifo.push_back(b);
        }
    }
    lane.running = true;

    let mut cyc_done = 0u32;
    let trace_ptr = core::ptr::addr_of_mut!(TRACE_BUF) as *mut u8;
    for cyc in 0..cap {
        lane.step_cycle(cyc as u16, 0, false, 0);
        // Physical wire state for open-drain pins (pull-up = 1 when oe=0)
        let w0 = if (lane.od_mask & 1) != 0 {
            if (lane.pin_oe & 1) != 0 && (lane.pin_out & 1) == 0 { 0u8 } else { 1u8 }
        } else {
            lane.pin_out & 1
        };
        let w1 = if (lane.od_mask & 2) != 0 {
            if (lane.pin_oe & 2) != 0 && (lane.pin_out & 2) == 0 { 0u8 } else { 1u8 }
        } else {
            (lane.pin_out >> 1) & 1
        };
        let packed = w0
            | (w1 << 1)
            | (((lane.pin_out >> 2) & 1) << 2)
            | (((lane.pin_out >> 3) & 1) << 3)
            | ((lane.pin_oe & 1) << 4)
            | (((lane.pin_oe >> 1) & 1) << 5)
            | ((lane.halted as u8) << 6)
            | ((lane.trapped as u8) << 7);
        unsafe { *trace_ptr.add(cyc) = packed; }
        cyc_done = (cyc + 1) as u32;
        if lane.halted || lane.trapped {
            break;
        }
    }

    unsafe {
        let rx_ptr = core::ptr::addr_of_mut!(RX_BUF) as *mut u8;
        let rn = lane.rx_fifo.len().min(MAX_RX);
        for (i, &b) in lane.rx_fifo.iter().take(rn).enumerate() {
            *rx_ptr.add(i) = b;
        }
        LAST_RX_LEN = rn as u32;
        LAST_WORDS_LEN = prog.words.len() as u32;
        LAST_OD_MASK = lane.od_mask as u32;
        LAST_TRAP_CODE = lane.trap_code as u32;
        LAST_LFSR = lane.lfsr;
    }

    cyc_done
}
