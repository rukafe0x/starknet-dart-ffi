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
                            state.unresolved.is_some() || state.next.is_some()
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
        if self.unresolved.is_some() {
            return Err(Error::new(Kind::InvalidParameters, "pendingNonce"));
        }
        self.unresolved = Some((nonce, hash));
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
        } else if reset {
            self.next = None
        }
        self.unresolved = None;
        Ok(())
    }
}
#[cfg(test)]
mod tests {
    use super::*;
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
