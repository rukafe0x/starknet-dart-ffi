"""Capture and select complete Devnet snapshots without rounding JSON integers."""

import hashlib
import json
from pathlib import Path
import re
import shutil
import sys
import tempfile
from urllib.request import ProxyHandler, Request, build_opener


def digest(path):
    checksum = hashlib.sha256()
    with path.open("rb") as data:
        for block in iter(lambda: data.read(1024 * 1024), b""):
            checksum.update(block)
    return checksum.hexdigest()


def read_manifest(directory):
    return json.loads((directory / "contracts.json").read_text(encoding="utf-8"))


def checked_manifest(directory):
    manifest = read_manifest(directory)
    if manifest["stateSha256"] != digest(directory / "state.json"):
        raise ValueError("Devnet snapshot checksum mismatch. Run devnet:setup again.")
    return manifest


def capture(endpoint, directory):
    if not re.fullmatch(r"http://127\.0\.0\.1:\d+/rpc", endpoint):
        raise ValueError("Expected a loopback RPC URL")
    request = Request(
        endpoint,
        data=b'{"jsonrpc":"2.0","id":1,"method":"devnet_dump"}',
        headers={"Content-Type": "application/json"},
    )
    with build_opener(ProxyHandler({})).open(request, timeout=30) as response:
        envelope = json.load(response)
    dump = envelope.get("result")
    if envelope.get("id") != 1 or not isinstance(dump, dict) or not dump:
        raise ValueError("Devnet did not return a state dump")
    state = directory / "state.json"
    with state.open("x", encoding="utf-8") as output:
        json.dump(dump, output, separators=(",", ":"))
    manifest = read_manifest(directory)
    manifest["stateSha256"] = digest(state)
    (directory / "contracts.json").write_text(
        json.dumps(manifest, indent=2) + "\n", encoding="utf-8"
    )


def publish(source, destination):
    destination.mkdir(parents=True, exist_ok=True)
    generation = Path(tempfile.mkdtemp(prefix="snapshot-", dir=destination))
    try:
        for name in ("state.json", "contracts.json"):
            shutil.copyfile(source / name, generation / name)
        checked_manifest(generation)
        with tempfile.NamedTemporaryFile(
            mode="w", encoding="utf-8", prefix=".current-", dir=destination, delete=False
        ) as pointer:
            pointer.write(generation.name + "\n")
        temporary_pointer = Path(pointer.name)
        try:
            temporary_pointer.replace(destination / "current")
        finally:
            temporary_pointer.unlink(missing_ok=True)
    except Exception:
        shutil.rmtree(generation)
        raise
    print(generation)


def select(directory):
    if not (directory / "current").is_file():
        raise ValueError("No saved Devnet snapshot. Run devnet:setup first.")
    name = (directory / "current").read_text(encoding="utf-8").strip()
    if not re.fullmatch(r"snapshot-[a-z0-9_]+", name):
        raise ValueError("Invalid snapshot reference. Run devnet:setup again.")
    generation = directory / name
    checked_manifest(generation)
    print(generation)


def compare(first, second):
    left = checked_manifest(first)
    right = checked_manifest(second)
    # Timestamps and block hashes can vary across equivalent fixture states.
    del left["stateSha256"]
    del right["stateSha256"]
    if left != right:
        raise ValueError("Independently seeded contract metadata differs")
    print("Independent seeds produced identical contract addresses and class hashes")


if __name__ == "__main__":
    mode, *args = sys.argv[1:]
    try:
        if mode == "capture":
            capture(args[0], Path(args[1]))
        elif mode == "publish":
            publish(Path(args[0]), Path(args[1]))
        elif mode == "select":
            select(Path(args[0]))
        elif mode == "compare":
            compare(Path(args[0]), Path(args[1]))
        else:
            raise ValueError("Unknown snapshot command")
    except (KeyError, OSError, ValueError) as error:
        sys.exit(f"Devnet snapshot {mode}: {error}")
