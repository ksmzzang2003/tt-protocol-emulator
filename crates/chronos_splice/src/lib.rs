//! `chronos_splice`: Blood-inspired Typed-Effect Dependency-Spliced Incremental Verifier.
//!
//! Zero external crates (includes compact pure-Rust FIPS 180-4 SHA-256).
//! Content-addressed cache splices edits strictly to the dirty DAG cone while skipping clean proofs.

use std::collections::{BTreeMap, BTreeSet};
use std::fmt;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::time::Instant;

// ---- Pure-Rust SHA-256 (FIPS 180-4) ----
const K: [u32; 64] = [
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
];

pub fn sha256(data: &[u8]) -> [u8; 32] {
    let mut h: [u32; 8] = [
        0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
        0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
    ];
    let bit_len = (data.len() as u64) * 8;
    let mut msg = data.to_vec();
    msg.push(0x80);
    while (msg.len() % 64) != 56 { msg.push(0); }
    msg.extend_from_slice(&bit_len.to_be_bytes());
    for chunk in msg.chunks_exact(64) {
        let mut w = [0u32; 64];
        for i in 0..16 {
            w[i] = u32::from_be_bytes([chunk[4*i], chunk[4*i+1], chunk[4*i+2], chunk[4*i+3]]);
        }
        for i in 16..64 {
            let s0 = w[i-15].rotate_right(7) ^ w[i-15].rotate_right(18) ^ (w[i-15] >> 3);
            let s1 = w[i-2].rotate_right(17) ^ w[i-2].rotate_right(19) ^ (w[i-2] >> 10);
            w[i] = w[i-16].wrapping_add(s0).wrapping_add(w[i-7]).wrapping_add(s1);
        }
        let [mut a, mut b, mut c, mut d, mut e, mut f, mut g, mut hh] = h;
        for i in 0..64 {
            let s1 = e.rotate_right(6) ^ e.rotate_right(11) ^ e.rotate_right(25);
            let ch = (e & f) ^ ((!e) & g);
            let t1 = hh.wrapping_add(s1).wrapping_add(ch).wrapping_add(K[i]).wrapping_add(w[i]);
            let s0 = a.rotate_right(2) ^ a.rotate_right(13) ^ a.rotate_right(22);
            let maj = (a & b) ^ (a & c) ^ (b & c);
            let t2 = s0.wrapping_add(maj);
            hh = g; g = f; f = e; e = d.wrapping_add(t1);
            d = c; c = b; b = a; a = t1.wrapping_add(t2);
        }
        h[0] = h[0].wrapping_add(a); h[1] = h[1].wrapping_add(b);
        h[2] = h[2].wrapping_add(c); h[3] = h[3].wrapping_add(d);
        h[4] = h[4].wrapping_add(e); h[5] = h[5].wrapping_add(f);
        h[6] = h[6].wrapping_add(g); h[7] = h[7].wrapping_add(hh);
    }
    let mut out = [0u8; 32];
    for i in 0..8 { out[4*i..4*i+4].copy_from_slice(&h[i].to_be_bytes()); }
    out
}

pub fn sha256_hex(data: &[u8]) -> String {
    sha256(data).iter().map(|b| format!("{:02x}", b)).collect()
}

// ---- Typed Effect System (Blood-inspired algebraic effect discipline) ----
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Effect {
    Lint,
    SbyProof,
    SimdCheck,
    VerilatorFlagship,
    LeanCheck,
}

impl fmt::Display for Effect {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Effect::Lint => write!(f, "Effect::Lint"),
            Effect::SbyProof => write!(f, "Effect::SbyProof"),
            Effect::SimdCheck => write!(f, "Effect::SimdCheck"),
            Effect::VerilatorFlagship => write!(f, "Effect::VerilatorFlagship"),
            Effect::LeanCheck => write!(f, "Effect::LeanCheck"),
        }
    }
}

pub struct Node {
    pub id: &'static str,
    pub effect: Effect,
    pub inputs: Vec<PathBuf>,
    pub deps: Vec<&'static str>,
    pub shell_cmd: String,
    pub cwd: PathBuf,
}

#[derive(Clone, Debug)]
pub struct NodeReport {
    pub id: &'static str,
    pub effect: Effect,
    pub ran: bool,
    pub ms: f64,
    pub digest: String,
}

#[derive(Clone, Debug)]
pub struct RunReport {
    pub nodes_run: usize,
    pub nodes_cached: usize,
    pub wall_ms: f64,
    pub details: Vec<NodeReport>,
}

pub struct SpliceCache {
    pub path: PathBuf,
    pub entries: BTreeMap<String, String>,
}

impl SpliceCache {
    pub fn load(path: &Path) -> Self {
        let mut entries = BTreeMap::new();
        if let Ok(txt) = std::fs::read_to_string(path) {
            for line in txt.lines() {
                let t = line.trim().trim_end_matches(',');
                if let Some((k, v)) = t.split_once(':') {
                    let ks = k.trim().trim_matches('"');
                    let vs = v.trim().trim_matches('"');
                    if !ks.is_empty() && vs.len() == 64 {
                        entries.insert(ks.to_string(), vs.to_string());
                    }
                }
            }
        }
        Self { path: path.to_path_buf(), entries }
    }

    pub fn save(&self) {
        if let Some(p) = self.path.parent() { std::fs::create_dir_all(p).ok(); }
        let mut s = String::from("{\n");
        let n = self.entries.len();
        for (i, (k, v)) in self.entries.iter().enumerate() {
            let comma = if i + 1 < n { "," } else { "" };
            s.push_str(&format!("  \"{}\": \"{}\"{}\n", k, v, comma));
        }
        s.push_str("}\n");
        std::fs::write(&self.path, s).unwrap();
    }
}

pub fn node_digest(node: &Node, dep_digests: &BTreeMap<&str, String>, salt_paths: &BTreeSet<PathBuf>) -> String {
    let mut buf = Vec::with_capacity(1024);
    buf.extend_from_slice(node.id.as_bytes());
    buf.extend_from_slice(format!("|{}|", node.effect).as_bytes());
    for p in &node.inputs {
        buf.extend_from_slice(p.to_string_lossy().as_bytes());
        buf.push(b'=');
        if let Ok(bytes) = std::fs::read(p) {
            buf.extend_from_slice(&sha256(&bytes));
        } else {
            buf.extend_from_slice(b"MISSING");
        }
        if salt_paths.contains(p) {
            buf.extend_from_slice(b"|SIM_EDIT");
        }
        buf.push(b';');
    }
    for d in &node.deps {
        buf.extend_from_slice(d.as_bytes());
        buf.push(b':');
        if let Some(dg) = dep_digests.get(d) {
            buf.extend_from_slice(dg.as_bytes());
        }
        buf.push(b';');
    }
    sha256_hex(&buf)
}

pub fn execute_dag(nodes: &[Node], cache: &mut SpliceCache, sim_edited_paths: &[PathBuf]) -> RunReport {
    let salt: BTreeSet<PathBuf> = sim_edited_paths.iter().cloned().collect();
    let t_all = Instant::now();
    let mut computed: BTreeMap<&str, String> = BTreeMap::new();
    let mut details = Vec::with_capacity(nodes.len());
    let mut nodes_run = 0usize;
    let mut nodes_cached = 0usize;

    for node in nodes {
        let dg = node_digest(node, &computed, &salt);
        let hit = cache.entries.get(node.id).map(|s| s == &dg).unwrap_or(false);
        if hit {
            nodes_cached += 1;
            details.push(NodeReport { id: node.id, effect: node.effect, ran: false, ms: 0.0, digest: dg.clone() });
        } else {
            let t0 = Instant::now();
            let status = Command::new("bash")
                .args(["-lc", &node.shell_cmd])
                .current_dir(&node.cwd)
                .status()
                .expect("spawn splice node");
            let ms = t0.elapsed().as_secs_f64() * 1e3;
            assert!(status.success(), "splice node '{}' ({}) failed!", node.id, node.effect);
            nodes_run += 1;
            if sim_edited_paths.is_empty() {
                cache.entries.insert(node.id.to_string(), dg.clone());
            }
            details.push(NodeReport { id: node.id, effect: node.effect, ran: true, ms, digest: dg.clone() });
        }
        computed.insert(node.id, dg);
    }
    if sim_edited_paths.is_empty() {
        cache.save();
    }
    RunReport {
        nodes_run,
        nodes_cached,
        wall_ms: t_all.elapsed().as_secs_f64() * 1e3,
        details,
    }
}
