#!/usr/bin/env python3
"""Render the installed Pi TUI offline in an empty project without credentials."""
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

executable = str(Path(sys.argv[1]).absolute())
with tempfile.TemporaryDirectory(prefix="pi-tui-") as work:
    master, slave = pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 40, 120, 0, 0))
    env = {
        "PATH": os.environ["PATH"], "HOME": work,
        "TERM": "xterm-256color", "COLORTERM": "truecolor", "LANG": "C.UTF-8",
        "PI_CODING_AGENT_DIR": str(Path(work, "agent")),
        "XDG_CONFIG_HOME": work, "XDG_CACHE_HOME": work,
        "PI_SKIP_VERSION_CHECK": "1",
    }
    process = subprocess.Popen(
        [executable, "--offline", "--no-session", "--no-extensions", "--no-skills", "--no-prompt-templates"],
        cwd=work, env=env, stdin=slave, stdout=slave, stderr=slave,
        start_new_session=True,
    )
    os.close(slave)
    output = bytearray()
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
                if b"\x1b[6n" in chunk:
                    os.write(master, b"\x1b[1;1R")
                if b"\x1b[c" in chunk:
                    os.write(master, b"\x1b[?1;2c")
            if process.poll() is not None:
                break
        text = output.decode("utf-8", errors="replace")
        bad = ["Cannot find package", "ERR_MODULE_NOT_FOUND", "ERR_DLOPEN_FAILED",
               "error while loading shared libraries", "Theme file not found", "ENOENT"]
        if process.poll() is not None or any(marker in text for marker in bad):
            raise RuntimeError(f"TUI exited or failed (status={process.poll()}):\n{text[-12000:]}")
        if (len(output) < 100 or "\x1b[" not in text
                or "Pi can explain its own features" not in text
                or "No models available" not in text):
            raise RuntimeError(f"No terminal UI rendered:\n{text[-12000:]}")
        if len(sys.argv) > 2:
            Path(sys.argv[2]).write_text(text)
        print("Pi TUI rendered and remained running offline in an isolated PTY")
    finally:
        if process.poll() is None:
            os.killpg(process.pid, signal.SIGTERM)
            try:
                process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait()
        os.close(master)
