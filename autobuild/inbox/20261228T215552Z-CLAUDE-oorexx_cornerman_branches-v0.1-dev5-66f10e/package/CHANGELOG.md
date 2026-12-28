# Changelog

## 0.1-dev1 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

The engine, TB01-TB12 (REQ-00015379).

## 0.1-dev2 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

The Cornerman plugin: seven tools, books kept for each account (PB01-PB10, REQ-00015389). BranchBook.cls moved to the package folder, as the
manifest pins it there. "What next" looks only at the branches that a blocker can change. The number of entries can be set by the host.

## 0.1-dev3 (2026-12-25, Claude (Opus 5.6); architecture Tom Dyer)

branches.show with parts: the entries one by one, for the desktop app (BW11, REQ-00015413).

Mended: `all` never worked over MCP in dev1 and dev2. A JSON true reaches the tool as the word `true` and was compared
with `1`, so the short tree came back. The test PB07 compared two such answers with each other and passed. It now also
checks that the full tree is longer than the short one. The unit tests of the engine were right, since they call it directly.

## 0.1-dev4 (2026-12-27, Claude (Opus 5.6); architecture Tom Dyer)

Two exports for other plugins, branches.book@1 and branches.failed@1 (BE01-BE10, REQ-00016023). They need core dev43, where an export has
its own stores. The tools and their answers are as in dev3. The tests of the core run on dev43 only.

## 0.1-dev5 (2026-12-28, Claude (Opus 5.6); architecture and rules Tom Dyer)

FAULT MENDED, there since dev1: when a book was damaged, the server's log got the text of the error, which can hold words of the book. Now it
gets rc, sigl, the condition and the number. Nothing else is changed.
