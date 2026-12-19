//! Per-engine account lanes. A dispatch stays uncertain until acknowledged or reconciled.
use crate::{Error, Kind, Result, protocol::Felt};
use std::{
    collections::HashMap,
    sync::{Arc, Mutex},
};
use tokio::sync::{Mutex as AsyncMutex, OwnedMutexGuard};

#[derive(Default)]
pub struct Lane {
    next: Option<Felt>,
    unresolved: Option<(Felt, Felt)>,
    // Acknowledgement advances the nonce. Only verification releases rotation.
    rotation: Option<[Felt; 3]>,
}
type Lanes = HashMap<(Felt, Felt), Arc<AsyncMutex<Lane>>>;
#[derive(Default)]
pub struct Coordinator {
    lanes: Mutex<Lanes>,
}
impl Coordinator {
    pub async fn acquire(&self, chain: Felt, account: Felt) -> Result<OwnedMutexGuard<Lane>> {
        let lane = {
            let mut lanes = self
                .lanes
                .lock()
                .map_err(|_| Error::new(Kind::Closed, "nonce"))?;
            if lanes.len() >= 4096 && !lanes.contains_key(&(chain, account)) {
                lanes.retain(|_, lane| {
                    Arc::strong_count(lane) > 1
                        || lane.try_lock().map_or(true, |state| {
                            state.unresolved.is_some()
                                || state.next.is_some()
                                || state.rotation.is_some()
                        })
                });
                if lanes.len() >= 4096 {
                    return Err(Error::new(Kind::Overflow, "nonce"));
                }
            }
            lanes.entry((chain, account)).or_default().clone()
        };
        Ok(lane.lock_owned().await)
    }
}
impl Lane {
    pub fn resolve(&self, observed: Felt) -> Felt {
        self.next.unwrap_or_default().max(observed)
    }
    pub fn pending(&self) -> Option<Felt> {
        self.unresolved.map(|(_, hash)| hash)
    }
    pub fn dispatch(&mut self, nonce: Felt, hash: Felt) -> Result<()> {
        if self.unresolved.is_some() || self.rotation.is_some() {
            return Err(Error::new(Kind::InvalidParameters, "pendingNonce"));
        }
        self.unresolved = Some((nonce, hash));
        Ok(())
    }
    pub fn rotation(&self) -> Option<[Felt; 3]> {
        self.rotation
    }
    pub fn dispatch_rotation(
        &mut self,
        nonce: Felt,
        hash: Felt,
        previous: Felt,
        next: Felt,
    ) -> Result<()> {
        self.dispatch(nonce, hash)?;
        self.rotation = Some([hash, previous, next]);
        Ok(())
    }
    pub fn confirm_rotation(&mut self, hash: Felt) -> Result<()> {
        if self.rotation.map(|entry| entry[0]) != Some(hash) {
            return Err(Error::new(Kind::InvalidParameters, "rotationHash"));
        }
        if self.unresolved.is_some() {
            self.finish(hash, true, false)?;
        }
        self.rotation = None;
        Ok(())
    }
    pub fn finish(&mut self, hash: Felt, accepted: bool, reset: bool) -> Result<()> {
        let Some((nonce, pending)) = self.unresolved else {
            return Err(Error::new(Kind::InvalidParameters, "nonce"));
        };
        if hash != pending {
            return Err(Error::new(Kind::InvalidParameters, "nonceHash"));
        }
        if accepted {
            self.next = Some(self.resolve(nonce + Felt::ONE))
        } else {
            self.rotation = None;
            if reset {
                self.next = None
            }
        }
        self.unresolved = None;
        Ok(())
    }
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn rotation_separates_acknowledgement_from_verified_ownership() {
        let mut lane = Lane::default();
        let hash = Felt::from(10u64);
        let start = Felt::from(7u64);
        lane.dispatch_rotation(start, hash, Felt::ONE, Felt::TWO)
            .unwrap();
        lane.finish(hash, false, false).unwrap();
        assert_eq!(lane.resolve(start), start);
        assert!(lane.rotation().is_none());
        lane.dispatch_rotation(start, hash, Felt::ONE, Felt::TWO)
            .unwrap();
        lane.finish(hash, true, false).unwrap();
        assert!(lane.dispatch(start + Felt::ONE, Felt::ONE).is_err());
        assert!(lane.confirm_rotation(Felt::ONE).is_err());
        lane.confirm_rotation(hash).unwrap();
        assert_eq!(lane.resolve(start), start + Felt::ONE);
        let external = Felt::from(15u64);
        assert_eq!(lane.resolve(external), external);
        lane.dispatch_rotation(external, hash, Felt::TWO, Felt::ONE)
            .unwrap();
        lane.confirm_rotation(hash).unwrap();
        assert!(lane.pending().is_none());
        assert_eq!(lane.resolve(start), external + Felt::ONE);
    }
    #[tokio::test]
    async fn pending_survives_release() {
        let c = Coordinator::default();
        let mut lane = c.acquire(Felt::ONE, Felt::TWO).await.unwrap();
        lane.dispatch(Felt::ONE, Felt::TWO).unwrap();
        drop(lane);
        let mut lane = c.acquire(Felt::ONE, Felt::TWO).await.unwrap();
        assert!(lane.dispatch(Felt::ONE, Felt::ONE).is_err());
        assert!(lane.finish(Felt::ONE, true, false).is_err());
        lane.finish(Felt::TWO, true, false).unwrap();
        assert_eq!(lane.resolve(Felt::ZERO), Felt::TWO);
    }
}
