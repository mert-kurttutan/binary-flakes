#!/usr/bin/env python3
"""Exercise the installed, unpacked CLI in a real PTY without an account."""
import errno
import fcntl
import os
import pty
import select
import signal
import struct
import subprocess
import sys
import tempfile
import termios
import time
from pathlib import Path

executable = str(Path(sys.argv[1]).resolve())
with tempfile.TemporaryDirectory(prefix="kimi-tui-") as work:
    master, slave = pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 40, 120, 0, 0))
    env = dict(os.environ, TERM="xterm-256color", COLORTERM="truecolor",
               KIMI_CODE_HOME=work, KIMI_DISABLE_TELEMETRY="1", XDG_CONFIG_HOME=work,
               XDG_CACHE_HOME=work, NO_COLOR="")
    process = subprocess.Popen([executable], cwd=work, env=env,
                               stdin=slave, stdout=slave, stderr=slave,
                               start_new_session=True)
    os.close(slave)
    output = bytearray()
    trusted_empty_fixture = False
    deadline = time.monotonic() + 12
    try:
        while time.monotonic() < deadline:
            ready, _, _ = select.select([master], [], [], 0.2)
            if ready:
                try:
                    chunk = os.read(master, 65536)
                except OSError as error:
                    if error.errno == errno.EIO:
                        break
                    raise
                output.extend(chunk)
                # Accept trust only for this newly created, empty fixture project.
                if not trusted_empty_fixture and b"Trust this project?" in output:
                    os.write(master, b"\r")
                    trusted_empty_fixture = True
                # Answer basic terminal capability probes; no user prompt is sent.
                if b"\x1b[6n" in chunk:
                    os.write(master, b"\x1b[1;1R")
                if b"\x1b[c" in chunk:
                    os.write(master, b"\x1b[?1;2c")
            if process.poll() is not None:
                break
        text = output.decode("utf-8", errors="replace")
        bad = ["Cannot find package", "ERR_MODULE_NOT_FOUND", "ERR_DLOPEN_FAILED",
               "Error:", "error while loading shared libraries"]
        if process.poll() is not None or any(marker in text for marker in bad):
            raise RuntimeError(f"TUI exited or failed (status={process.poll()}):\n{text[-12000:]}")
        if len(output) < 100 or "\x1b[" not in text or "Kimi" not in text or "No session yet" not in text:
            raise RuntimeError(f"No terminal UI rendered:\n{text[-12000:]}")
        if len(sys.argv) > 2:
            Path(sys.argv[2]).write_text(text)
        print("Kimi TUI rendered and remained running in an isolated PTY")
    finally:
        if process.poll() is None:
            os.killpg(process.pid, signal.SIGTERM)
            try:
                process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait()
        os.close(master)
