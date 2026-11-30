#!/usr/bin/env python3
"""Send a QEMU QMP key event to a running virtual machine."""
from __future__ import annotations
import argparse
import json
import socket
import sys
import time
from pathlib import Path
from typing import Any

def read_response(stream: Any) -> dict[str, Any]:
    while True:
        line = stream.readline()
        if not line:
            raise RuntimeError("QEMU closed the QMP connection before replying.")
        response = json.loads(line)
        if "event" in response:
            continue
        if "error" in response:
            raise RuntimeError(f"QMP command failed: {response['error']}")
        if "return" in response:
            return response
        raise RuntimeError(f"Unexpected QMP response: {response!r}")

def connect_qmp(path: Path, timeout: float) -> socket.socket:
    deadline = time.monotonic() + timeout
    last_error: OSError | None = None
    while time.monotonic() < deadline:
        connection = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        try:
            connection.connect(str(path))
            connection.settimeout(10)
            return connection
        except OSError as error:
            last_error = error
            connection.close()
            time.sleep(0.1)
    raise TimeoutError(f"Could not connect to QEMU QMP socket {path}: {last_error}")

def send_key(path: Path, key: str, timeout: float) -> None:
    with connect_qmp(path, timeout) as connection:
        stream = connection.makefile("rb")
        greeting_line = stream.readline()
        if not greeting_line:
            raise RuntimeError("QEMU QMP socket returned no greeting.")
        greeting = json.loads(greeting_line)
        if "QMP" not in greeting:
            raise RuntimeError(f"QEMU QMP greeting is missing its QMP field: {greeting!r}")
        connection.sendall(b'{"execute":"qmp_capabilities"}\r\n')
        read_response(stream)
        payload = {
            "execute": "send-key",
            "arguments": {"keys": [{"type": "qcode", "data": key}], "hold-time": 120},
        }
        connection.sendall(json.dumps(payload).encode("utf-8") + b"\r\n")
        read_response(stream)
        print(f"Sent QEMU guest key: {key}")

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("socket", type=Path, help="QEMU QMP Unix socket path")
    parser.add_argument("key", nargs="?", default="ret", help="QEMU qcode (default: ret/Enter)")
    parser.add_argument("--connect-timeout", type=float, default=15.0)
    args = parser.parse_args()
    if args.connect_timeout <= 0:
        parser.error("--connect-timeout must be positive")
    try:
        send_key(args.socket, args.key, args.connect_timeout)
    except (OSError, TimeoutError, RuntimeError, ValueError, json.JSONDecodeError) as error:
        print(f"QEMU key injection failed: {error}", file=sys.stderr)
        return 1
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
