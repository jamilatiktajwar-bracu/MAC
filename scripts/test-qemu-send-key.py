#!/usr/bin/env python3
"""Protocol test for the QEMU QMP key sender using a local fake server."""
from __future__ import annotations
import json
import socket
import subprocess
import sys
import tempfile
import threading
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
HELPER = ROOT / "scripts" / "qemu-send-key.py"

class QmpSendKeyTests(unittest.TestCase):
    def test_negotiates_qmp_and_sends_enter(self) -> None:
        with tempfile.TemporaryDirectory(prefix="mac-qmp-test-") as directory:
            path = Path(directory) / "qmp.sock"
            received: list[dict[str, object]] = []
            failures: list[str] = []
            server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            server.bind(str(path))
            server.listen(1)
            server.settimeout(5)
            def serve() -> None:
                try:
                    connection, _ = server.accept()
                    with connection:
                        connection.settimeout(5)
                        stream = connection.makefile("rb")
                        connection.sendall(
                            b'{"QMP":{"version":{"qemu":{"major":8,"minor":2,"micro":0}},'
                            b'"capabilities":[]}}\r\n'
                        )
                        for _ in range(2):
                            line = stream.readline()
                            if not line:
                                raise RuntimeError("client disconnected early")
                            received.append(json.loads(line))
                            connection.sendall(b'{"return":{}}\r\n')
                except Exception as error:
                    failures.append(str(error))
                finally:
                    server.close()
            thread = threading.Thread(target=serve, daemon=True)
            thread.start()
            result = subprocess.run(
                [sys.executable, str(HELPER), str(path), "ret"],
                capture_output=True, text=True, timeout=10, check=False,
            )
            thread.join(timeout=6)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertFalse(thread.is_alive(), "QMP server thread did not finish")
            self.assertEqual(failures, [])
            self.assertEqual(received[0], {"execute": "qmp_capabilities"})
            self.assertEqual(received[1]["execute"], "send-key")
            self.assertEqual(received[1]["arguments"]["keys"], [{"type": "qcode", "data": "ret"}])
            self.assertIn("Sent QEMU guest key: ret", result.stdout)

if __name__ == "__main__":
    unittest.main(verbosity=2)
