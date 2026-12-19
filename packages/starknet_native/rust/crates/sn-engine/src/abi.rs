//! Cairo 1 ABI argument, result and event serialization.
use crate::{Error, Kind, Result};
use serde_json::{Map, Value, json};
use starknet_rust_core::{
    types::{Felt, contract::AbiEntry},
    utils::{get_selector_from_name, normalize_address},
};
use std::collections::{HashMap, HashSet};

const LIMIT: usize = 65536;
fn invalid() -> Error {
    Error::new(Kind::InvalidParameters, "contractAbi")
}
fn text(v: &Value) -> Result<&str> {
    v.as_str().ok_or_else(invalid)
}
fn list(v: &Value) -> Result<&[Value]> {
    v.as_array().map(Vec::as_slice).ok_or_else(invalid)
}
fn json_input(s: &str) -> Result<Value> {
    if s.len() > 4 * 1024 * 1024 {
        return Err(invalid());
    }
    serde_json::from_str(s).map_err(|_| invalid())
}
fn felt(v: &Value) -> Result<Felt> {
    let s = text(v)?.strip_prefix("0x").ok_or_else(invalid)?;
    if s.is_empty() || !s.bytes().all(|b| b.is_ascii_hexdigit()) {
        return Err(invalid());
    }
    let n = Felt::from_hex(s).map_err(|_| invalid())?;
    if format!("{n:x}").trim_start_matches('0') != s.trim_start_matches('0').to_ascii_lowercase() {
        return Err(invalid());
    }
    Ok(n)
}
fn hex(n: Felt) -> Value {
    json!(format!("{n:#x}"))
}
fn uint(n: Felt, bits: u32) -> Result<u128> {
    let bytes = n.to_bytes_be();
    let low = u128::from_be_bytes(bytes[16..].try_into().map_err(|_| invalid())?);
    if bytes[..16] != [0; 16] || (bits < 128 && low >= 1u128 << bits) {
        return Err(invalid());
    }
    Ok(low)
}

pub struct Abi {
    functions: HashMap<String, Value>,
    definitions: HashMap<String, Value>,
    constructor: Option<Value>,
}
impl Abi {
    pub fn parse(input: &str) -> Result<Self> {
        let input = json_input(input)?;
        let entries = match input.get("abi") {
            Some(Value::String(s)) => json_input(s)?,
            Some(v) => v.clone(),
            None => input,
        };
        serde_json::from_value::<Vec<AbiEntry>>(entries.clone()).map_err(|_| invalid())?;
        let mut abi = Self {
            functions: HashMap::new(),
            definitions: HashMap::new(),
            constructor: None,
        };
        for e in list(&entries)? {
            match text(&e["type"])? {
                "function" => abi.function(e)?,
                "interface" => {
                    for f in list(&e["items"])? {
                        if f["type"] == "function" {
                            abi.function(f)?;
                        }
                    }
                }
                "struct" | "enum" | "event" => {
                    if abi
                        .definitions
                        .insert(text(&e["name"])?.to_owned(), e.clone())
                        .is_some()
                    {
                        return Err(invalid());
                    }
                }
                "constructor" if abi.constructor.is_some() => return Err(invalid()),
                "constructor" => abi.constructor = Some(e.clone()),
                _ => {}
            }
        }
        Ok(abi)
    }
    fn function(&mut self, f: &Value) -> Result<()> {
        let name = text(&f["name"])?;
        if self
            .functions
            .insert(name.into(), f.clone())
            .is_some_and(|old| old != *f)
        {
            return Err(invalid());
        }
        Ok(())
    }

    fn resolve_function(&self, name: &str) -> Result<&Value> {
        if let Some(entry) = self.functions.get(name) {
            return Ok(entry);
        }
        let mut parts = name.split('_');
        let mut alias = parts.next().unwrap_or_default().to_owned();
        for part in parts {
            let mut chars = part.chars();
            let first = chars.next().ok_or_else(invalid)?;
            alias.extend(first.to_uppercase());
            alias.extend(chars);
        }
        self.functions.get(&alias).ok_or_else(invalid)
    }

    pub fn encode(&self, function: Option<&str>, args: &str) -> Result<String> {
        let args = json_input(args)?;
        let function = function
            .map(|name| self.resolve_function(name))
            .transpose()?;
        let fields = match function {
            Some(f) => list(&f["inputs"])?,
            None => self
                .constructor
                .as_ref()
                .map(|c| list(&c["inputs"]))
                .transpose()?
                .unwrap_or(&[]),
        };
        let arguments = list(&args)?;
        if fields.len() != arguments.len() {
            return Err(invalid());
        }
        let mut codec = Codec::new(self, &[]);
        for (f, v) in fields.iter().zip(arguments) {
            codec.value(text(&f["type"])?, Some(v), 0)?;
        }
        let selector = function
            .map(|entry| {
                get_selector_from_name(text(&entry["name"])?)
                    .map(hex)
                    .map_err(|_| invalid())
            })
            .transpose()?;
        Ok(json!({"selector":selector,"calldata":codec.output.into_iter().map(hex).collect::<Vec<_>>()}).to_string())
    }
    pub fn decode(&self, function: &str, input: &[Felt]) -> Result<String> {
        if input.len() > LIMIT {
            return Err(invalid());
        }
        let mut codec = Codec::new(self, input);
        let fields = list(&self.resolve_function(function)?["outputs"])?;
        let result = fields
            .iter()
            .map(|f| codec.value(text(&f["type"])?, None, 0))
            .collect::<Result<Vec<_>>>()?;
        codec.finish()?;
        Ok(json!(result).to_string())
    }

    pub fn event(&self, keys: &[Felt], data: &[Felt]) -> Result<String> {
        if keys.len() + data.len() > LIMIT {
            return Err(invalid());
        }
        let events = self.definitions.values().filter(|e| e["type"] == "event");
        let referenced: HashSet<_> = events
            .clone()
            .flat_map(|event| {
                let field = if event["kind"] == "enum" {
                    "variants"
                } else {
                    "members"
                };
                event[field]
                    .as_array()
                    .into_iter()
                    .flatten()
                    .filter(|f| f["kind"] == "nested" || f["kind"] == "flat")
                    .filter_map(|f| f["type"].as_str())
            })
            .collect();
        let roots = events.filter(|e| e["name"].as_str().is_some_and(|n| !referenced.contains(n)));
        let mut matches = Vec::new();
        for root in roots {
            let mut key = Codec::new(self, keys);
            let mut data = Codec::new(self, data);
            if root["kind"] == "struct" {
                let name = text(&root["name"])?
                    .rsplit("::")
                    .next()
                    .ok_or_else(invalid)?;
                if key.take(None).ok() != Some(get_selector_from_name(name).map_err(|_| invalid())?)
                {
                    continue;
                }
            }
            if let Ok(v) = self.event_entry(root, &mut key, &mut data, 0)
                && key.finish().is_ok()
                && data.finish().is_ok()
            {
                matches.push(v);
            }
        }
        if matches.len() != 1 {
            return Err(invalid());
        }
        Ok(matches.remove(0).to_string())
    }
    fn event_entry(
        &self,
        entry: &Value,
        key: &mut Codec<'_>,
        data: &mut Codec<'_>,
        depth: usize,
    ) -> Result<Value> {
        key.charge(depth)?;
        if entry["kind"] == "enum" {
            let mut found = None;
            for v in list(&entry["variants"])? {
                key.charge(depth)?;
                let (key_pos, data_pos) = (key.pos, data.pos);
                let name = text(&v["name"])?;
                let matched = v["kind"] == "flat"
                    || key.take(None).ok()
                        == Some(get_selector_from_name(name).map_err(|_| invalid())?);
                if matched
                    && let Some(def) = self.definitions.get(text(&v["type"])?)
                    && let Ok(decoded) = self.event_entry(def, key, data, depth + 1)
                {
                    if found.is_some() {
                        return Err(invalid());
                    }
                    found = Some((decoded, key.pos, data.pos));
                }
                key.pos = key_pos;
                data.pos = data_pos;
            }
            let (event, k, d) = found.ok_or_else(invalid)?;
            key.pos = k;
            data.pos = d;
            return Ok(event);
        }
        let mut fields = Map::new();
        for m in list(&entry["members"])? {
            let ty = text(&m["type"])?;
            let value = match text(&m["kind"])? {
                "key" => key.value(ty, None, depth + 1)?,
                "data" => data.value(ty, None, depth + 1)?,
                "nested" | "flat" => {
                    if m["kind"] == "nested"
                        && key.take(None)?
                            != get_selector_from_name(text(&m["name"])?).map_err(|_| invalid())?
                    {
                        return Err(invalid());
                    }
                    json!([
                        "event",
                        self.event_entry(
                            self.definitions.get(ty).ok_or_else(invalid)?,
                            key,
                            data,
                            depth + 1
                        )?
                    ])
                }
                _ => return Err(invalid()),
            };
            if fields.insert(text(&m["name"])?.into(), value).is_some() {
                return Err(invalid());
            }
        }
        Ok(json!({"name":entry["name"],"fields":fields}))
    }
}

struct Codec<'a> {
    abi: &'a Abi,
    input: &'a [Felt],
    output: Vec<Felt>,
    pos: usize,
    budget: usize,
}
impl<'a> Codec<'a> {
    fn new(abi: &'a Abi, input: &'a [Felt]) -> Self {
        Self {
            abi,
            input,
            output: vec![],
            pos: 0,
            budget: LIMIT,
        }
    }
    fn charge(&mut self, depth: usize) -> Result<()> {
        if depth > 48 {
            return Err(invalid());
        }
        self.budget = self.budget.checked_sub(1).ok_or_else(invalid)?;
        Ok(())
    }
    fn finish(&self) -> Result<()> {
        if self.pos == self.input.len() {
            Ok(())
        } else {
            Err(invalid())
        }
    }
    fn take(&mut self, out: Option<Felt>) -> Result<Felt> {
        if let Some(n) = out {
            if self.output.len() == LIMIT {
                return Err(invalid());
            }
            self.output.push(n);
            return Ok(n);
        }
        let n = *self.input.get(self.pos).ok_or_else(invalid)?;
        self.pos += 1;
        Ok(n)
    }
    fn value(&mut self, ty: &str, input: Option<&Value>, depth: usize) -> Result<Value> {
        self.charge(depth)?;
        let wrap = |tag, v| Ok(json!([tag, v]));
        if let Some(inner) = ["core::array::Array::<", "core::array::Span::<"]
            .into_iter()
            .find_map(|p| ty.strip_prefix(p)?.strip_suffix('>'))
        {
            let args = input.map(list).transpose()?;
            let n = uint(self.take(args.map(|a| Felt::from(a.len())))?, 32)? as usize;
            if n > self.budget {
                return Err(invalid());
            }
            let result = (0..n)
                .map(|i| self.value(inner, args.map(|a| &a[i]), depth + 1))
                .collect::<Result<Vec<_>>>()?;
            return wrap("list", json!(result));
        }
        if ty.starts_with('(') && ty.ends_with(')') {
            let types = tuple(&ty[1..ty.len() - 1])?;
            let args = input.map(list).transpose()?;
            if args.is_some_and(|a| a.len() != types.len()) {
                return Err(invalid());
            }
            let result = types
                .iter()
                .enumerate()
                .map(|(i, t)| self.value(t, args.map(|a| &a[i]), depth + 1))
                .collect::<Result<Vec<_>>>()?;
            return wrap("list", json!(result));
        }
        match ty {
            "core::felt252"
            | "core::starknet::class_hash::ClassHash"
            | "core::starknet::contract_address::ContractAddress" => {
                let n = self.take(input.map(felt).transpose()?)?;
                let tag = ty.rsplit("::").next().ok_or_else(invalid)?;
                if tag == "ContractAddress" && normalize_address(n) != n {
                    return Err(invalid());
                }
                return wrap(tag, hex(n));
            }
            "core::bool" => {
                let arg = input.map(|v| v.as_bool().ok_or_else(invalid)).transpose()?;
                return wrap(
                    "bool",
                    json!(uint(self.take(arg.map(|v| Felt::from(u8::from(v))))?, 1)? != 0),
                );
            }
            "core::byte_array::ByteArray" => return wrap("ByteArray", json!(self.bytes(input)?)),
            "core::integer::u256" => {
                let args = input.map(list).transpose()?;
                if args.is_some_and(|a| a.len() != 2) {
                    return Err(invalid());
                }
                let low = self.take(args.map(|a| felt(&a[0])).transpose()?)?;
                let high = self.take(args.map(|a| felt(&a[1])).transpose()?)?;
                uint(low, 128)?;
                uint(high, 128)?;
                return wrap("u256", json!([hex(low), hex(high)]));
            }
            _ => {}
        }
        if let Some(name) = ty.strip_prefix("core::integer::") {
            let signed = name.starts_with('i');
            let bits = name
                .get(1..)
                .and_then(|s| s.parse::<u32>().ok())
                .filter(|b| matches!(b, 8 | 16 | 32 | 64 | 128))
                .ok_or_else(invalid)?;
            if !signed && !name.starts_with('u') {
                return Err(invalid());
            }
            let arg = input
                .map(|v| {
                    let s = text(v)?;
                    if let Some(magnitude) = s.strip_prefix('-') {
                        if !signed {
                            return Err(invalid());
                        }
                        let n = felt(&json!(magnitude))?;
                        if uint(n, bits)? > 1u128 << (bits - 1) {
                            return Err(invalid());
                        }
                        Ok(-n)
                    } else {
                        let n = felt(v)?;
                        uint(n, bits - u32::from(signed))?;
                        Ok(n)
                    }
                })
                .transpose()?;
            let n = self.take(arg)?;
            let out = if signed && uint(n, bits - 1).is_err() {
                if uint(-n, bits)? > 1u128 << (bits - 1) {
                    return Err(invalid());
                }
                json!(format!("-{:#x}", -n))
            } else {
                uint(n, bits)?;
                hex(n)
            };
            return wrap(if bits <= 32 { "int" } else { "bigint" }, out);
        }
        let def = self.abi.definitions.get(ty).ok_or_else(invalid)?;
        match text(&def["type"])? {
            "struct" => {
                let fields = list(&def["members"])?;
                let args = input
                    .map(|v| v.as_object().ok_or_else(invalid))
                    .transpose()?;
                if args.is_some_and(|a| a.len() != fields.len()) {
                    return Err(invalid());
                }
                let mut result = Map::new();
                for f in fields {
                    let name = text(&f["name"])?;
                    let arg = args.map(|a| a.get(name).ok_or_else(invalid)).transpose()?;
                    if result
                        .insert(name.into(), self.value(text(&f["type"])?, arg, depth + 1)?)
                        .is_some()
                    {
                        return Err(invalid());
                    }
                }
                wrap("struct", json!(result))
            }
            "enum" => {
                let variants = list(&def["variants"])?;
                let args = input.map(list).transpose()?;
                let idx = args
                    .map(|a| {
                        if a.len() != 2 {
                            return Err(invalid());
                        }
                        variants
                            .iter()
                            .position(|v| v["name"] == a[0])
                            .map(Felt::from)
                            .ok_or_else(invalid)
                    })
                    .transpose()?;
                let idx = uint(self.take(idx)?, 32)? as usize;
                let variant = variants.get(idx).ok_or_else(invalid)?;
                Ok(json!([
                    "enum",
                    variant["name"],
                    self.value(text(&variant["type"])?, args.map(|a| &a[1]), depth + 1)?
                ]))
            }
            _ => Err(invalid()),
        }
    }

    fn bytes(&mut self, input: Option<&Value>) -> Result<Vec<u8>> {
        let bytes = input
            .map(|v| {
                list(v)?
                    .iter()
                    .map(|b| {
                        b.as_u64()
                            .and_then(|n| u8::try_from(n).ok())
                            .ok_or_else(invalid)
                    })
                    .collect::<Result<Vec<_>>>()
            })
            .transpose()?;
        let chunks = uint(
            self.take(bytes.as_ref().map(|v| Felt::from(v.len() / 31)))?,
            32,
        )? as usize;
        if chunks > LIMIT / 31 {
            return Err(invalid());
        }
        let mut result = Vec::with_capacity(chunks * 31);
        for i in 0..chunks {
            let word = self
                .take(
                    bytes
                        .as_ref()
                        .map(|v| Felt::from_bytes_be_slice(&v[i * 31..(i + 1) * 31])),
                )?
                .to_bytes_be();
            if word[0] != 0 {
                return Err(invalid());
            }
            result.extend_from_slice(&word[1..]);
        }
        let tail = bytes.as_ref().map(|v| &v[chunks * 31..]);
        let word = self
            .take(tail.map(Felt::from_bytes_be_slice))?
            .to_bytes_be();
        let len = uint(self.take(tail.map(|v| Felt::from(v.len())))?, 5)? as usize;
        if len >= 31 || word[..32 - len].iter().any(|b| *b != 0) {
            return Err(invalid());
        }
        result.extend_from_slice(&word[32 - len..]);
        Ok(result)
    }
}
fn tuple(inner: &str) -> Result<Vec<&str>> {
    let mut depth = 0i32;
    let mut start = 0;
    let mut fields = Vec::new();
    for (i, c) in inner.char_indices() {
        match c {
            '<' | '(' => depth += 1,
            '>' | ')' => depth -= 1,
            ',' if depth == 0 => {
                fields.push(inner[start..i].trim());
                start = i + 1;
            }
            _ => {}
        }
        if depth < 0 {
            return Err(invalid());
        }
    }
    if depth != 0 {
        return Err(invalid());
    }
    if !inner[start..].trim().is_empty() {
        fields.push(inner[start..].trim());
    }
    Ok(fields)
}

pub fn parse_felts(input: &[u8]) -> Result<Vec<Felt>> {
    if input.len() > 32 * LIMIT {
        return Err(invalid());
    }
    crate::submissions::felts(input, "contractAbi")
}

pub fn typed_data(
    input: &str,
    operation: &str,
    ty: Option<&str>,
    address: Option<&[u8]>,
) -> Result<String> {
    use starknet_rust_core::types::typed_data::TypedData;
    if input.len() > 256 * 1024 {
        return Err(invalid());
    }
    let raw = json_input(input)?;
    let data: TypedData = serde_json::from_value(raw.clone()).map_err(|_| invalid())?;
    let e = data.encoder();
    // The pinned upstream selector encoder expects an entry-point name.
    // SRC9 signs already resolved selectors, so hash that exact schema here.
    let outside = data.revision().to_string() == "1"
        && raw["primaryType"] == "OutsideExecution"
        && raw["domain"]["name"] == "Account.execute_from_outside"
        && e.domain().version == Felt::TWO;
    let struct_hash = || {
        if outside {
            outside_struct_hash(&raw["message"], e)
        } else {
            e.encode_value(data.primary_type(), data.message())
                .map_err(|_| invalid())
        }
    };
    let hash = match operation {
        "domain" => e.domain().encoded_hash(),
        "type" => e
            .types()
            .get_type_hash(ty.ok_or_else(invalid)?)
            .map_err(|_| invalid())?,
        "struct" => struct_hash()?,
        "message" => {
            let address = crate::submissions::felt(address.ok_or_else(invalid)?, "typedData")?;
            if outside {
                starknet_rust_crypto::poseidon_hash_many(&[
                    starknet_rust_core::utils::cairo_short_string_to_felt("StarkNet Message")
                        .map_err(|_| invalid())?,
                    e.domain().encoded_hash(),
                    address,
                    struct_hash()?,
                ])
            } else {
                data.message_hash(address).map_err(|_| invalid())?
            }
        }
        "validate" => {
            struct_hash()?;
            return Ok(json!({"revision":data.revision().to_string(),"domain":raw["domain"],"chainId":hex(e.domain().chain_id)}).to_string());
        }
        _ => return Err(invalid()),
    };
    Ok(format!("{hash:#x}"))
}

pub fn udc_address(
    class_hash: &[u8],
    salt: &[u8],
    constructor: &[u8],
    account: Option<&[u8]>,
    udc: &[u8],
) -> Result<Vec<u8>> {
    use starknet_rust_core::utils::{UdcUniqueSettings, UdcUniqueness, get_udc_deployed_address};
    let parse = |b: &[u8]| crate::submissions::felt(b, "udc");
    let uniqueness = match account {
        Some(a) => UdcUniqueness::Unique(UdcUniqueSettings {
            deployer_address: parse(a)?,
            udc_contract_address: parse(udc)?,
        }),
        None => UdcUniqueness::NotUnique,
    };
    Ok(get_udc_deployed_address(
        parse(salt)?,
        parse(class_hash)?,
        &uniqueness,
        &parse_felts(constructor)?,
    )
    .to_bytes_be()
    .to_vec())
}

pub fn outside_typed_data(request: &str) -> Result<String> {
    let request = json_input(request)?;
    let after: u64 = text(&request["executeAfter"])?
        .parse()
        .map_err(|_| invalid())?;
    let before: u64 = text(&request["executeBefore"])?
        .parse()
        .map_err(|_| invalid())?;
    let calls = list(&request["calls"])?;
    if after >= before || calls.is_empty() {
        return Err(invalid());
    }
    let fields = |fields: &[(&str, &str)]| {
        fields
            .iter()
            .map(|(name, ty)| json!({"name":name,"type":ty}))
            .collect::<Vec<_>>()
    };
    Ok(json!({
        "types":{
            "StarknetDomain":fields(&[("name","shortstring"),("version","shortstring"),("chainId","shortstring"),("revision","shortstring")]),
            "OutsideExecution":fields(&[("Caller","ContractAddress"),("Nonce","felt"),("Execute After","u128"),("Execute Before","u128"),("Calls","Call*")]),
            "Call":fields(&[("To","ContractAddress"),("Selector","selector"),("Calldata","felt*")])
        },
        "primaryType":"OutsideExecution",
        "domain":{"name":"Account.execute_from_outside","version":"2","chainId":request["chainId"],"revision":1},
        "message":{"Caller":request["caller"],"Nonce":request["nonce"],"Execute After":after.to_string(),"Execute Before":before.to_string(),"Calls":calls}
    }).to_string())
}

fn outside_struct_hash(
    message: &Value,
    encoder: &starknet_rust_core::types::typed_data::Encoder,
) -> Result<Felt> {
    use starknet_rust_crypto::poseidon_hash_many;
    let call_type = encoder
        .types()
        .get_type_hash("Call")
        .map_err(|_| invalid())?;
    let outside_type = encoder
        .types()
        .get_type_hash("OutsideExecution")
        .map_err(|_| invalid())?;
    if hex(call_type) != "0x3635c7f2a7ba93844c0d064e18e487f35ab90f7c39d00f186a781fc3f0c2ca9"
        || hex(outside_type) != "0x312b56c05a7965066ddbda31c016d8d05afc305071c0ca3cdc2192c3c2f1f0f"
    {
        return Err(invalid());
    }
    let address = |v: &Value| -> Result<Felt> {
        let a = felt(v)?;
        if normalize_address(a) != a {
            return Err(invalid());
        }
        Ok(a)
    };
    let calls = list(&message["Calls"])?
        .iter()
        .map(|call| {
            let args = list(&call["Calldata"])?
                .iter()
                .map(felt)
                .collect::<Result<Vec<_>>>()?;
            Ok(poseidon_hash_many(&[
                call_type,
                address(&call["To"])?,
                felt(&call["Selector"])?,
                poseidon_hash_many(&args),
            ]))
        })
        .collect::<Result<Vec<_>>>()?;
    let time = |key: &str| {
        text(&message[key])?
            .parse::<u64>()
            .map(Felt::from)
            .map_err(|_| invalid())
    };
    Ok(poseidon_hash_many(&[
        outside_type,
        address(&message["Caller"])?,
        felt(&message["Nonce"])?,
        time("Execute After")?,
        time("Execute Before")?,
        poseidon_hash_many(&calls),
    ]))
}
