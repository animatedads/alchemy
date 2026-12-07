# Cornerman Code-Assist 0.1-dev1

A read-only ooRexx semantic projection for the coding LLM. It uses the existing SSC v0.2.3 source analyzer and contract comparator, and the Boston Crab v0.39 pitfall gate. See [specification](CODE_ASSIST_SPEC.md) and [real estate qualification](examples/ESTATE_SAMPLE.md).

## Run locally

Requirements: working ooRexx runtime (rexx on PATH; its shared libraries accessible), POSIX shell and sha256sum. No provider accounts or network needed. From the package directory:

    sh tests/run.sh

A trusted local operator may use:

    bin/code-assist scan tests/fixtures/core1 Core Core-line 1 fixture:1 /tmp/codeassist-core.psv
    bin/code-assist scan tests/fixtures/app App App-line 1 fixture:app1 /tmp/codeassist-app.psv
    printf '%s\n' /tmp/codeassist-core.psv /tmp/codeassist-app.psv > /tmp/codeassist-manifest.txt
    bin/code-assist query /tmp/codeassist-manifest.txt stats
    bin/code-assist query /tmp/codeassist-manifest.txt lookup Core.Base.act#CLASS 10
    bin/code-assist query /tmp/codeassist-manifest.txt impact Core.Base.act#CLASS 12 3
    bin/code-assist query /tmp/codeassist-manifest.txt outbound App.Driver.launch 12
    bin/code-assist query /tmp/codeassist-manifest.txt entrypoints App 12
    bin/code-assist query /tmp/codeassist-manifest.txt dependencies App 12
    bin/code-assist compare /tmp/codeassist-manifest.txt tests/fixtures/core1 tests/fixtures/core2 Core Core-line 1 2 25

Use fresh private staging paths and an operator-verified immutable tree identifier. The CLI trusts source IDs and local manifest paths; do not use arbitrary untrusted input. The active graph accepts only one revision per component. Scan reuse refuses a changed identity at the same shard path. Separate candidate compare refuses against stale baseline bytes. Query output is escaped KEY=VALUE records; evidence includes path, line, hash and source ID. The default graph result never certifies safe change or accepted status.

## Layout

- src/CodeAssist.cls — projection, candidate evidence graph and contract-review adapter
- bin/ — command-line entrypoint
- vendor/ssc/ — exact source analyzer and crypto dependency
- vendor/bostoncrab/ — exact pitfall checker
- tests/ — source fixtures and sealed expectations; tests/LOCAL-RESULTS.txt records the qualification
- examples/ — compact real-estate trial and an optional resident query benchmark
- integration.json — candidate Autobuild package manifest

No production authorization, provider calls, network connector, LLM-generated summaries or remote deployment are included. No real source tree or derived benchmark index is distributed here. See specification for production admission requirements.
