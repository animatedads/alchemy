# X.25 dev6 XOT receive boundary

18 December 2026. Architecture Tom Dyer. Implementation ChatGPT.

Dev5 passed both required Autobuilder tests. Receipt `autobuild/receipts/20261218T084400Z-CHATGPT-oorexx-x25-v0.1-dev5-638215.json` points to run `20261218T093442Z-9e3b17a538d0-a3c51b4b`.

Dev6 adds XotStreamDecoder for incremental parsing, packet validation, permanent failure after malformed input and incomplete EOF detection. The estate job exercises fragmented XOT frames before its LAPB round trip. Ten suites passed on r13938 locally. The dev17 grid test remains mandatory.

Submission `20261218T100500Z-CHATGPT-oorexx-x25-v0.1-dev6-741206` uses branch `autobuild-submit/20261218T100500Z-CHATGPT-oorexx-x25-v0.1-dev6-741206` and ready commit `cde3efb1d9b0980dc0f5b88a4810975332ce9a3c`. All 22 staged contents were read back and matched the tested local files. Receipt pending at this checkpoint.

Live TCP, authenticated XTP, physical links and production commissioning remain unqualified. The caller owns connection closure on decoder failure.
