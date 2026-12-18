use sn_engine::crypto::{DevelopmentKey, Digest, digest, verify};
use std::{hint::black_box, time::Instant};

fn measure(name: &str, mut op: impl FnMut()) {
    for _ in 0..3 {
        op()
    }
    let mut samples = Vec::new();
    for _ in 0..20 {
        let start = Instant::now();
        op();
        samples.push(start.elapsed().as_micros());
    }
    samples.sort_unstable();
    println!("Rust {name} median={}us p95={}us", samples[9], samples[18]);
}
fn main() {
    let signer = DevelopmentKey::generate().unwrap();
    let msg = [1u8; 32];
    let public = signer.public_key().to_bytes_be();
    let sig = signer.sign(&msg).unwrap();
    measure("sign", || {
        black_box(signer.sign(&msg).unwrap());
    });
    measure("verify", || {
        assert!(verify(&public, &msg, &sig).unwrap());
    });
    for size in [1, 16, 256, 4096] {
        let input = vec![1u8; 64 * size];
        measure(&format!("poseidon/{size}"), || {
            black_box(digest(Digest::Poseidon, &input).unwrap());
        });
        measure(&format!("pedersen/{size}"), || {
            black_box(digest(Digest::Pedersen, &input).unwrap());
        });
    }
}
