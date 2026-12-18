# ooRexx X.25 v0.1-dev6

Architecture Tom Dyer. Implementation and qualification ChatGPT, 18 December 2026.

## Increment

`src/XotStreamDecoder.cls` accepts fragmented or coalesced XOT input and returns parsed X25Packet objects. It applies the existing outbound XOT profile restrictions to received packets. Framing or packet errors permanently poison the decoder. An incomplete EOF fails closed. The caller owns the TCP connection and must close it on failure.

The deterministic estate job now exercises fragmented XOT decoding before its LAPB round trip. The existing UK residency and kill-site scenario remains mandatory.

## Run

```sh
REXX_BIN=/path/to/rexx LD_LIBRARY_PATH=/path/to/lib bash tests/run.sh
ALCHEMY_REPO_ROOT=/path/to/alchemy REXX_BIN=/path/to/rexx bash tests/run_emulator.sh
```

The first command runs ten suites on ooRexx 5.3.0 r13938. The second requires the actual dev17 grid and its dependencies. Missing dependencies return nonzero. Autobuilder must run both commands before publishing.

## Scope

The decoder provides a receive boundary for the existing limited modulo-8 profile. No socket, authenticated XTP session, physical LAPB, complete X.25 implementation or production gateway is commissioned. Estate security grants for the required classes remain a separate integration task.

See `docs/QUALIFICATION.md` and the X.25 Gopher sphere for evidence.
