//! Starknet primitives backed by the locked upstream implementations.
use crate::{
    Error, Kind, Result,
    submissions::{felt, felts},
};
use rand::TryRngCore;
use starknet_rust_core::{
    crypto::*,
    types::{
        Felt,
        contract::{CompiledClass, SierraClass},
    },
    utils::*,
};
use starknet_rust_crypto::{get_public_key, poseidon_hash, poseidon_hash_many};
use starknet_rust_curve::curve_params::EC_ORDER;
use zeroize::Zeroizing;

fn invalid() -> Error {
    Error::new(Kind::InvalidParameters, "crypto")
}

pub enum Digest {
    Pedersen,
    Poseidon,
    PedersenMany,
    PoseidonMany,
    Keccak,
    Selector,
    Sierra,
    CasmPoseidon,
    CasmBlake2s,
}

/// Pair operations accept packed independent pairs. Sequence hashes produce one digest.
pub fn digest(kind: Digest, input: &[u8]) -> Result<Vec<u8>> {
    use Digest::*;
    if input.len() > 16 * 1024 * 1024 {
        return Err(Error::new(Kind::Overflow, "digest"));
    }
    let hash = match kind {
        Pedersen | Poseidon => {
            if !input.len().is_multiple_of(64) || input.len() > 4096 * 64 {
                return Err(invalid());
            }
            let values = felts(input, "digest")?;
            return Ok(values
                .as_chunks::<2>()
                .0
                .iter()
                .flat_map(|pair| {
                    if matches!(kind, Pedersen) {
                        pedersen_hash(&pair[0], &pair[1])
                    } else {
                        poseidon_hash(pair[0], pair[1])
                    }
                    .to_bytes_be()
                })
                .collect());
        }
        PedersenMany | PoseidonMany => {
            if input.len() > 65536 * 32 {
                return Err(invalid());
            }
            let values = felts(input, "digest")?;
            if matches!(kind, PedersenMany) {
                compute_hash_on_elements(&values)
            } else {
                poseidon_hash_many(&values)
            }
        }
        Keccak => starknet_keccak(input),
        Selector => get_selector_from_name(std::str::from_utf8(input).map_err(|_| invalid())?)
            .map_err(|_| invalid())?,
        Sierra => serde_json::from_slice::<SierraClass>(input)
            .map_err(|_| invalid())?
            .class_hash()
            .map_err(|_| invalid())?,
        CasmPoseidon | CasmBlake2s => {
            let class: CompiledClass = serde_json::from_slice(input).map_err(|_| invalid())?;
            let algorithm = if matches!(kind, CasmPoseidon) {
                HashFunction::poseidon()
            } else {
                HashFunction::blake2s()
            };
            class
                .class_hash_with_hash_function(algorithm)
                .map_err(|_| invalid())?
        }
    };
    Ok(hash.to_bytes_be().to_vec())
}

pub fn address(salt: &[u8], class: &[u8], args: &[u8], deployer: &[u8]) -> Result<Felt> {
    if args.len() > 16 * 1024 * 1024 {
        return Err(invalid());
    }
    Ok(get_contract_address(
        felt(salt, "address")?,
        felt(class, "address")?,
        &felts(args, "address")?,
        felt(deployer, "address")?,
    ))
}

pub fn verify(public: &[u8], hash: &[u8], signature: &[u8]) -> Result<bool> {
    if signature.len() != 64 {
        return Err(invalid());
    }
    ecdsa_verify(
        &felt(public, "verify")?,
        &felt(hash, "verify")?,
        &Signature {
            r: felt(&signature[..32], "verify")?,
            s: felt(&signature[32..], "verify")?,
        },
    )
    .map_err(|_| invalid())
}

/// Development only. Upstream does not guarantee constant-time execution.
/// No secret formatting, serialization or export API.
pub struct DevelopmentKey(Zeroizing<[u8; 32]>);
impl DevelopmentKey {
    pub fn import(bytes: Vec<u8>) -> Result<Self> {
        let bytes = Zeroizing::new(bytes);
        let scalar = felt(&bytes, "import")?;
        if scalar == Felt::ZERO || scalar >= EC_ORDER {
            return Err(invalid());
        }
        let mut key = Zeroizing::new([0u8; 32]);
        key.copy_from_slice(&bytes);
        Ok(Self(key))
    }
    pub fn generate() -> Result<Self> {
        let mut key = Zeroizing::new([0u8; 32]);
        loop {
            rand::rngs::OsRng
                .try_fill_bytes(&mut *key)
                .map_err(|_| Error::new(Kind::Configuration, "entropy"))?;
            key[0] &= 15;
            if *key != [0; 32] && *key < EC_ORDER.to_bytes_be() {
                return Ok(Self(key));
            }
        }
    }
    pub fn public_key(&self) -> Felt {
        get_public_key(&Felt::from_bytes_be(&self.0))
    }
    pub fn sign(&self, hash: &[u8]) -> Result<Vec<u8>> {
        let sig = ecdsa_sign(&Felt::from_bytes_be(&self.0), &felt(hash, "sign")?)
            .map_err(|_| invalid())?;
        Ok([sig.r.to_bytes_be(), sig.s.to_bytes_be()].concat())
    }
}
pub fn flatten_sierra(input: &[u8]) -> Result<crate::protocol::FlattenedSierraClass> {
    if input.len() > 16 * 1024 * 1024 {
        return Err(Error::new(Kind::Overflow, "flattenSierra"));
    }
    serde_json::from_slice::<SierraClass>(input)
        .map_err(|_| invalid())?
        .flatten()
        .map_err(|_| invalid())
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn key_bounds_and_signature() {
        assert!(DevelopmentKey::import(vec![0; 32]).is_err());
        assert!(DevelopmentKey::import(EC_ORDER.to_bytes_be().to_vec()).is_err());
        let signer = DevelopmentKey::generate().unwrap();
        let public = signer.public_key().to_bytes_be();
        let sig = signer.sign(&[1; 32]).unwrap();
        assert_eq!(sig, signer.sign(&[1; 32]).unwrap());
        assert!(verify(&public, &[1; 32], &sig).unwrap());
        assert!(!verify(&public, &[2; 32], &sig).unwrap());
        assert!(digest(Digest::Poseidon, &[255; 64]).is_err());
        assert!(digest(Digest::Pedersen, &[0; 32]).is_err());
    }
}
