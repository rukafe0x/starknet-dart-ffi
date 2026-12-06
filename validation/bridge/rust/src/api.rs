use crate::frb_generated::StreamSink;
use flutter_rust_bridge::frb;
use std::time::Duration;
use tokio::sync::watch;

#[frb(sync)]
pub fn bridge_version() -> String {
    env!("CARGO_PKG_VERSION").to_owned()
}

#[frb(opaque)]
pub struct Session {
    closed: watch::Sender<bool>,
    stop_ticks: watch::Sender<bool>,
}

pub struct ReadResult {
    pub closed: bool,
    pub value: u32,
}

#[derive(Debug)]
pub struct SessionClosed {
    pub operation: String,
}

impl Session {
    pub async fn open() -> Session {
        Session {
            closed: watch::channel(false).0,
            stop_ticks: watch::channel(false).0,
        }
    }

    pub async fn read(&self, value: u32) -> ReadResult {
        tokio::time::sleep(Duration::from_millis(1)).await;
        ReadResult {
            closed: *self.closed.borrow(),
            value,
        }
    }

    pub async fn ticks(&self, sink: StreamSink<u32>) {
        let mut stop = self.stop_ticks.subscribe();
        if !*stop.borrow() && sink.add(1).is_ok() {
            let _ = stop.wait_for(|closed| *closed).await;
        }
    }

    pub async fn ensure_open(&self) -> Result<(), SessionClosed> {
        if *self.closed.borrow() {
            Err(SessionClosed {
                operation: "ensure_open".to_owned(),
            })
        } else {
            Ok(())
        }
    }

    pub async fn cancel_ticks(&self) {
        self.stop_ticks.send_replace(true);
    }

    pub async fn close(&self) {
        self.closed.send_replace(true);
        self.cancel_ticks().await;
    }
}
