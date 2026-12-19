#!/usr/bin/env python3
"""Check actual native streaming digest and peak RSS as input grows 16x."""
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile

WORKER = Path(__file__).resolve().with_name("sha256_stream_memory_worker.rex")
BLOCK = bytes.fromhex("00610062ff00010203") * 7281 + bytes.fromhex("fe0102ff000102")
assert len(BLOCK) == 65536

def run(blocks):
    expected = hashlib.sha256()
    for _ in range(blocks):
        expected.update(BLOCK)
    with tempfile.TemporaryFile(mode="w+t") as log:
        with subprocess.Popen([os.environ.get("REXX", "rexx"), str(WORKER), str(blocks)],
                              stdout=log, stderr=log, text=True) as proc:
            # wait4 obtains peak RSS for this exact child, not all children.
            _, status, usage = os.wait4(proc.pid, 0)
            proc.returncode = os.waitstatus_to_exitcode(status)
        log.seek(0)
        stdout = log.read()
        stderr = ""
    if proc.returncode or stdout.strip() != expected.hexdigest():
        raise RuntimeError(f"stream {blocks} blocks: rc={proc.returncode} {stdout} {stderr}")
    rss_kib = usage.ru_maxrss / (1024 if sys.platform == "darwin" else 1)
    print(f"PASS {blocks // 16} MiB exact digest, peak RSS {rss_kib / 1024:.1f} MiB", flush=True)
    return rss_kib

if __name__ == "__main__":
    small = run(128)    # 8 MiB
    large = run(2048)   # 128 MiB
    delta = (large - small) / 1024
    if delta > 32:
        raise SystemExit(f"FAIL peak RSS grew {delta:.1f} MiB (limit 32 MiB)")
    print(f"PASS bounded SHA-256 streaming RSS growth {delta:.1f} MiB")
