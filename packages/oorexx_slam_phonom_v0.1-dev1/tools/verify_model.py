#!/usr/bin/env python3
"""Verify model hashes before deployment; no build-time dependencies."""
import hashlib, json, pathlib
model = pathlib.Path(__file__).resolve().parents[1] / "model"
m = json.loads((model/"metadata.json").read_text())
assert m["schema"] == "phonom-model/1"
for filename, expected in m["files"].items():
    actual = hashlib.sha256((model/filename).read_bytes()).hexdigest()
    if actual != expected:
        raise ValueError(f"Corrupt model: {filename}")
print("PASS: model SHA256 checks")
