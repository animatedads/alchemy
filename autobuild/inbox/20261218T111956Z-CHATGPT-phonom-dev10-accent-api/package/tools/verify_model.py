#!/usr/bin/env python3
"""Verify model hashes before deployment and check GB canonical inventory."""
import hashlib, json, pathlib
root = pathlib.Path(__file__).resolve().parents[1]
for model in (root/"model", root/"model-gb"):
    if not model.is_dir() and model.name=="model-gb":
        continue
    m = json.loads((model/"metadata.json").read_text())
    assert m["schema"] == "phonom-model/1"
    for filename, expected in m["files"].items():
        actual = hashlib.sha256((model/filename).read_bytes()).hexdigest()
        if actual != expected:
            raise ValueError(f"Corrupt model: {model.name}/{filename}")
    # Weighted next-word pruning depends on non-increasing lexical priors.
    priors = [int(row.split("\t", 2)[1])
              for row in (model/"words.tsv").read_text(encoding="ascii").splitlines()]
    assert all(prior > 0 for prior in priors)
    assert all(a >= b for a, b in zip(priors, priors[1:]))
    if "phones" in m:
        allowed = set(m["phones"])
        n = 0
        for row in (model/"words.tsv").read_text(encoding="ascii").splitlines():
            word,prior,keys,variants = row.split("\t")
            for pron in variants.split("|"):
                if not set(pron.split()).issubset(allowed):
                    raise ValueError(f"Invalid British phone: {word}/{pron}")
            n += 1
        assert n==m["words"]
    print(f"PASS: {model.name} SHA256 checks")
