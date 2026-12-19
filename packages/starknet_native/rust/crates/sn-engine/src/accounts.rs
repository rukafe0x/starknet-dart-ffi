//! Cairo 1 OpenZeppelin account v1 calldata.
use crate::{Error, Kind, Result, submissions::felt};
use starknet_rust_core::types::Felt;

pub struct Call {
    pub address: Vec<u8>,
    pub selector: Vec<u8>,
    pub calldata: Vec<Vec<u8>>,
}

const OP: &str = "openzeppelin";

/// OpenZeppelin Cairo 1.0.0 AccountComponent::assert_valid_new_owner.
pub fn ownership_digest(address: &[u8], current: &[u8]) -> Result<Vec<u8>> {
    let hash = starknet_rust_crypto::poseidon_hash_many(&[
        Felt::from_bytes_be_slice(b"StarkNet Message"),
        Felt::from_bytes_be_slice(b"accept_ownership"),
        felt(address, OP)?,
        felt(current, OP)?,
    ]);
    Ok(hash.to_bytes_be().to_vec())
}

/// Arguments of set_public_key(new_public_key, signature: Span<felt252>).
pub fn rotation(key: &[u8], acceptance: &[u8]) -> Result<Vec<Vec<u8>>> {
    let mut words = vec![constructor(key)?, Felt::TWO.to_bytes_be().to_vec()];
    words.extend(signature(acceptance)?);
    Ok(words)
}

pub fn constructor(key: &[u8]) -> Result<Vec<u8>> {
    let value = felt(key, OP)?;
    if value == Felt::ZERO {
        return Err(Error::new(Kind::InvalidParameters, OP));
    }
    Ok(value.to_bytes_be().to_vec())
}

pub fn signature(bytes: &[u8]) -> Result<Vec<Vec<u8>>> {
    if bytes.len() != 64 {
        return Err(Error::new(Kind::InvalidParameters, OP));
    }
    bytes
        .as_chunks::<32>()
        .0
        .iter()
        .map(|word| Ok(felt(word, OP)?.to_bytes_be().to_vec()))
        .collect()
}

pub fn execute(calls: Vec<Call>) -> Result<Vec<u8>> {
    if calls.is_empty() {
        return Err(Error::new(Kind::InvalidParameters, OP));
    }
    let mut size = 1usize;
    for call in &calls {
        size = size.saturating_add(3).saturating_add(call.calldata.len());
        if size > 16 * 1024 * 1024 / 32 {
            return Err(Error::new(Kind::Overflow, OP));
        }
    }
    let mut out = Vec::with_capacity(size * 32);
    out.extend(Felt::from(calls.len() as u64).to_bytes_be());
    for call in calls {
        out.extend(felt(&call.address, OP)?.to_bytes_be());
        out.extend(felt(&call.selector, OP)?.to_bytes_be());
        out.extend(Felt::from(call.calldata.len() as u64).to_bytes_be());
        for word in call.calldata {
            out.extend(felt(&word, OP)?.to_bytes_be());
        }
    }
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rejects_malformed_words_and_empty_calls() {
        assert!(constructor(&[0; 32]).is_err());
        assert!(constructor(&[255; 32]).is_err());
        assert!(signature(&[0; 63]).is_err());
        assert!(signature(&[255; 64]).is_err());
        assert!(execute(vec![]).is_err());
    }
}
