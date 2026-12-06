use crate::{DEADLINE, Error, Kind, Result};
use futures_util::{SinkExt, StreamExt};
use serde_json::{Value, json};
use starknet_rust_core::types::{BlockHeader, SubscriptionId};
use std::{
    collections::HashMap,
    sync::{Arc, Mutex as StdMutex},
    time::Duration,
};
use tokio::{
    net::TcpStream,
    sync::{Mutex, mpsc, oneshot},
    task::JoinHandle,
    time::{Instant, timeout},
};
use tokio_tungstenite::{
    Connector, MaybeTlsStream, WebSocketStream, connect_async_tls_with_config,
    tungstenite::{Message, protocol::WebSocketConfig},
};
use tokio_util::sync::CancellationToken;

type Socket = WebSocketStream<MaybeTlsStream<TcpStream>>;
type Ack = oneshot::Sender<Result<()>>;
fn fail(kind: Kind) -> Error {
    Error::new(kind, "newHeads")
}

#[derive(Clone, Debug)]
pub struct Header {
    pub number: u64,
    pub timestamp: u64,
    pub hash: [u8; 32],
    pub parent: [u8; 32],
}

struct Delivery {
    queue: mpsc::Sender<Header>,
    terminal: Arc<StdMutex<Option<Error>>>,
}
impl Delivery {
    fn terminate(&self, error: Error) {
        *self.terminal.lock().unwrap() = Some(error);
    }
}
enum Command {
    Subscribe(Delivery, oneshot::Sender<Result<String>>),
    Cancel(String, Ack),
}
enum Pending {
    Subscribe(Delivery, oneshot::Sender<Result<String>>),
    Cancel(String, Option<Ack>),
}
struct Running {
    commands: mpsc::Sender<Command>,
    stop: CancellationToken,
    task: JoinHandle<Result<()>>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum State {
    Idle,
    Connecting,
    Connected,
    Disconnecting,
    Disconnected,
}
pub struct Manager {
    url: reqwest::Url,
    tls: Arc<rustls::ClientConfig>,
    stop: CancellationToken,
    running: Mutex<Option<Running>>,
    pub state: tokio::sync::watch::Sender<State>,
}
impl Manager {
    pub fn new(url: reqwest::Url, tls: Arc<rustls::ClientConfig>, stop: CancellationToken) -> Self {
        Self {
            url,
            tls,
            stop,
            running: Mutex::new(None),
            state: tokio::sync::watch::channel(State::Idle).0,
        }
    }
    async fn sender(&self) -> Result<mpsc::Sender<Command>> {
        let mut slot = self.running.lock().await;
        if self.stop.is_cancelled() {
            return Err(fail(Kind::Closed));
        }
        if let Some(r) = slot.as_ref()
            && !r.task.is_finished()
            && !r.commands.is_closed()
        {
            return Ok(r.commands.clone());
        }
        if let Some(old) = slot.take() {
            let _ = old.task.await;
        }
        let config = WebSocketConfig::default()
            .max_message_size(Some(1024 * 1024))
            .max_frame_size(Some(1024 * 1024));
        let connect = connect_async_tls_with_config(
            self.url.as_str(),
            Some(config),
            false,
            Some(Connector::Rustls(self.tls.clone())),
        );
        self.state.send_replace(State::Connecting);
        let connected = tokio::select! {biased;
            _=self.stop.cancelled()=>Err(fail(Kind::Closed)),
            result=timeout(DEADLINE,connect)=>result.map_err(|_|fail(Kind::Deadline)).and_then(|r|r.map_err(|_|fail(Kind::Transport)))
        };
        let (socket, _) = connected.inspect_err(|_| {
            self.state.send_replace(State::Disconnected);
        })?;
        let (commands, rx) = mpsc::channel(32);
        let stop = self.stop.child_token();
        self.state.send_replace(State::Connected);
        let state = self.state.clone();
        let worker_stop = stop.clone();
        let task = tokio::spawn(async move {
            let result = run(socket, rx, worker_stop).await;
            state.send_replace(if result.is_err() {
                State::Disconnected
            } else {
                State::Idle
            });
            result
        });
        *slot = Some(Running {
            commands: commands.clone(),
            stop,
            task,
        });
        Ok(commands)
    }
    pub async fn subscribe(&self) -> Result<Subscription> {
        let commands = self.sender().await?;
        let (queue, events) = mpsc::channel(64);
        let terminal = Arc::new(StdMutex::new(None));
        let (reply, ack) = oneshot::channel();
        commands
            .try_send(Command::Subscribe(
                Delivery {
                    queue,
                    terminal: terminal.clone(),
                },
                reply,
            ))
            .map_err(|e| match e {
                mpsc::error::TrySendError::Full(_) => fail(Kind::Overflow),
                _ => fail(Kind::Disconnected),
            })?;
        let remote = timeout(DEADLINE, ack)
            .await
            .map_err(|_| fail(Kind::Deadline))?
            .map_err(|_| fail(Kind::Disconnected))??;
        Ok(Subscription {
            remote,
            commands,
            events: Mutex::new(events),
            terminal,
            stop: CancellationToken::new(),
            cancelled: Mutex::new(None),
        })
    }
    pub async fn disconnect(&self) -> Result<()> {
        let mut slot = self.running.lock().await;
        if let Some(mut r) = slot.take() {
            self.state.send_replace(State::Disconnecting);
            r.stop.cancel();
            let result = match timeout(DEADLINE, &mut r.task).await {
                Ok(joined) => joined.map_err(|_| fail(Kind::Disconnected))?,
                Err(_) => {
                    r.task.abort();
                    let _ = r.task.await;
                    Err(fail(Kind::Deadline))
                }
            };
            self.state.send_replace(State::Idle);
            result
        } else {
            Ok(())
        }
    }
}
pub struct Subscription {
    remote: String,
    commands: mpsc::Sender<Command>,
    events: Mutex<mpsc::Receiver<Header>>,
    terminal: Arc<StdMutex<Option<Error>>>,
    stop: CancellationToken,
    cancelled: Mutex<Option<Result<()>>>,
}
impl Subscription {
    pub async fn next(&self) -> Result<Option<Header>> {
        let mut events = self.events.lock().await;
        let value = tokio::select! {biased; _=self.stop.cancelled()=>return Ok(None), item=events.recv()=>item};
        if let Some(error) = self.terminal.lock().unwrap().clone() {
            return Err(error);
        }
        Ok(value)
    }
    pub async fn cancel(&self) -> Result<()> {
        self.stop.cancel();
        let mut result = self.cancelled.lock().await;
        if let Some(previous) = result.as_ref() {
            return previous.clone();
        }
        let (reply, ack) = oneshot::channel();
        let outcome = timeout(DEADLINE, async {
            if self
                .commands
                .send(Command::Cancel(self.remote.clone(), reply))
                .await
                .is_err()
            {
                return Ok(());
            }
            ack.await.map_err(|_| fail(Kind::Disconnected))?
        })
        .await
        .unwrap_or_else(|_| Err(fail(Kind::Deadline)));
        *result = Some(outcome.clone());
        outcome
    }
}
impl Drop for Subscription {
    fn drop(&mut self) {
        if !self.stop.is_cancelled() {
            self.stop.cancel();
            let (reply, _) = oneshot::channel();
            let _ = self
                .commands
                .try_send(Command::Cancel(self.remote.clone(), reply));
        }
    }
}

struct Routing {
    next: u64,
    active: HashMap<String, Delivery>,
    pending: HashMap<u64, (Instant, Pending)>,
}
impl Routing {
    async fn request(
        &mut self,
        socket: &mut Socket,
        method: &str,
        params: Value,
        pending: Pending,
    ) -> Result<()> {
        self.next += 1;
        let msg =
            json!({"jsonrpc":"2.0","id":self.next,"method":method,"params":params}).to_string();
        self.pending.insert(self.next, (Instant::now(), pending));
        send(socket, Message::text(msg)).await
    }
    async fn unsubscribe(
        &mut self,
        socket: &mut Socket,
        id: String,
        reply: Option<Ack>,
    ) -> Result<()> {
        self.request(
            socket,
            "starknet_unsubscribe",
            json!({"subscription_id":id}),
            Pending::Cancel(id, reply),
        )
        .await
    }
    async fn command(&mut self, socket: &mut Socket, cmd: Command) -> Result<()> {
        match cmd {
            Command::Subscribe(events, reply) => {
                if self.active.len() + self.pending.len() >= 16 {
                    let _ = reply.send(Err(fail(Kind::Overflow)));
                    return Ok(());
                }
                self.request(
                    socket,
                    "starknet_subscribeNewHeads",
                    json!({"block_id":"latest"}),
                    Pending::Subscribe(events, reply),
                )
                .await
            }
            Command::Cancel(id, reply) => {
                if self.active.remove(&id).is_some() {
                    self.unsubscribe(socket, id, Some(reply)).await
                } else if let Some(waiter) =
                    self.pending
                        .values_mut()
                        .find_map(|(_, pending)| match pending {
                            Pending::Cancel(remote, waiter)
                                if *remote == id && waiter.is_none() =>
                            {
                                Some(waiter)
                            }
                            _ => None,
                        })
                {
                    *waiter = Some(reply);
                    Ok(())
                } else {
                    let _ = reply.send(Ok(()));
                    Ok(())
                }
            }
        }
    }
    async fn frame(&mut self, socket: &mut Socket, bytes: &[u8]) -> Result<()> {
        let msg: Value = serde_json::from_slice(bytes).map_err(|_| fail(Kind::Protocol))?;
        if msg["jsonrpc"] != "2.0" {
            return Err(fail(Kind::Protocol));
        }
        if let Some(id) = msg["id"].as_u64() {
            let (_, pending) = self
                .pending
                .remove(&id)
                .ok_or_else(|| fail(Kind::Protocol))?;
            let reply_error = msg.get("error").map(|e| Error {
                kind: Kind::Rpc,
                operation: "newHeads",
                code: e["code"].as_i64().and_then(|n| n.try_into().ok()),
            });
            match pending {
                Pending::Subscribe(events, reply) => {
                    if let Some(e) = reply_error {
                        let _ = reply.send(Err(e));
                        return Ok(());
                    }
                    let id: SubscriptionId = serde_json::from_value(msg["result"].clone())
                        .map_err(|_| fail(Kind::Protocol))?;
                    if self.active.contains_key(&id.0) {
                        return Err(fail(Kind::Protocol));
                    }
                    if reply.send(Ok(id.0.clone())).is_ok() {
                        self.active.insert(id.0, events);
                    } else {
                        self.unsubscribe(socket, id.0, None).await?
                    }
                }
                Pending::Cancel(_, reply) => {
                    let result = match reply_error {
                        Some(e) => Err(e),
                        None if msg["result"] == true => Ok(()),
                        _ => Err(fail(Kind::Protocol)),
                    };
                    if let Some(reply) = reply {
                        let _ = reply.send(result.clone());
                    }
                    result?;
                }
            }
        } else {
            let params = &msg["params"];
            let id = params["subscription_id"]
                .as_str()
                .ok_or_else(|| fail(Kind::Protocol))?;
            let Some(events) = self.active.get(id) else {
                return Ok(());
            };
            if msg["method"] != "starknet_subscriptionNewHeads" {
                return Err(fail(Kind::Protocol));
            }
            let header: BlockHeader = serde_json::from_value(params["result"].clone())
                .map_err(|_| fail(Kind::Protocol))?;
            let header = Header {
                number: header.block_number,
                timestamp: header.timestamp,
                hash: header.block_hash.to_bytes_be(),
                parent: header.parent_hash.to_bytes_be(),
            };
            if let Err(err) = events.queue.try_send(header) {
                if matches!(err, mpsc::error::TrySendError::Full(_)) {
                    events.terminate(fail(Kind::Overflow));
                }
                self.active.remove(id);
                self.unsubscribe(socket, id.to_owned(), None).await?;
            }
        }
        Ok(())
    }
}
async fn send(socket: &mut Socket, msg: Message) -> Result<()> {
    timeout(DEADLINE, socket.send(msg))
        .await
        .map_err(|_| fail(Kind::Deadline))?
        .map_err(|_| fail(Kind::Disconnected))
}
async fn run(
    mut socket: Socket,
    mut commands: mpsc::Receiver<Command>,
    stop: CancellationToken,
) -> Result<()> {
    let mut route = Routing {
        next: 0,
        active: HashMap::new(),
        pending: HashMap::new(),
    };
    let mut tick = tokio::time::interval(Duration::from_secs(2));
    let mut last_frame = Instant::now();
    let outcome = async {
        loop {
            tokio::select! {
                _ = stop.cancelled() => return Ok(()),
                command = commands.recv() => match command {
                    Some(command) => route.command(&mut socket, command).await?,
                    None => return Ok(()),
                },
                frame = socket.next() => {
                    let Some(Ok(message)) = frame else {return Err(fail(Kind::Disconnected))};
                    last_frame = Instant::now();
                    match message {
                        Message::Text(data) => route.frame(&mut socket, data.as_bytes()).await?,
                        Message::Ping(payload) => send(&mut socket, Message::Pong(payload)).await?,
                        Message::Pong(_) => (),
                        Message::Close(_) => return Err(fail(Kind::Disconnected)),
                        _ => return Err(fail(Kind::Protocol)),
                    }
                }
                _ = tick.tick() => {
                    let expired = route.pending.values().any(|(start, _)| start.elapsed() >= DEADLINE);
                    if expired || last_frame.elapsed() > Duration::from_secs(45) {
                        return Err(fail(Kind::Deadline));
                    }
                    if last_frame.elapsed() > Duration::from_secs(15) {
                        send(&mut socket, Message::Ping(Default::default())).await?;
                    }
                }
            }
        }
    }.await;
    if let Err(error) = &outcome {
        for events in route.active.values() {
            events.terminate(error.clone());
        }
    }
    for (_, (_, p)) in route.pending.drain() {
        let err = outcome.clone().err().unwrap_or_else(|| fail(Kind::Closed));
        match p {
            Pending::Subscribe(_, reply) => {
                let _ = reply.send(Err(err));
            }
            Pending::Cancel(_, Some(reply)) => {
                let _ = reply.send(Err(err));
            }
            _ => (),
        }
    }
    let close = send(&mut socket, Message::Close(None)).await;
    outcome.and(close)
}
