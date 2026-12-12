# Historical dev14 local evidence — 2026-12-07

Architecture: Tom Dyer. Implementation and qualification: ChatGPT.

Evidence level: LOCAL_PASS, not estate acceptance.
Recovered dev12 archive SHA-256: 700488b02dad2b6ee844a6b3c8a8734664ad04e0961ce9d5f587f302120c16ca.
Runtime: ooRexx 5.3.0 r13196, Linux x86_64, supplied Debian archive SHA-256
8add57fd2463403c9e91f3f49856e3f61b34753938abab3a617fc8063d2df4ae.

Standards tool: user-provided oorexx_standards_enforcer.py SHA-256
978d0eb24cde13e014f2aeb61bccec1e6e6049792031c593e11407af17d545d8.
Strict scan: 40 source files, 0 errors, 0 warnings, PASS.

The Source Editor and Atomic File test used exact accepted main package paths
packages/oorexx_source_editor_v0.1-dev9 and packages/oorexx_atomic_file_v0.1-dev1.
SourceEditor.cls git blob: 0df0c59f034b8d5567196bf2793b567b5a2b1ce2.
Native Atomic File source was compiled with the same runtime headers.

Local test transcript (paths normalized):
Open Object Rexx Version 5.3.0 r13196 - Internal Test Version
Build date: Aug  3 2026
Addressing mode: 64
Copyright (c) 1995, 2004 IBM Corporation. All rights reserved.
Copyright (c) 2005-2026 Rexx Language Association. All rights reserved.
This program and the accompanying materials are made available under the terms
of the Common Public License v1.0 which accompanies this distribution or at
https://www.oorexx.org/license.html
PASS native ANSI host-neutral I/O and UTF-8 key decoding
PASS CLI UI contract
PASS host-neutral ANSI core
PASS Rexx shape gates
PASS document runtime
PASS editor model syntax completion resize caret
PASS semantic trace headless resize shift-selection
PASS editor projection completion replacement golden semantic trace
PASS editor controller keys selection resize shortcuts
PASS mail reader bounded identity read signed-send delegation
PASS list detail action stable identity semantic trace
PASS prompt edit submit history
PASS application-owned semantic action map
PASS form labels fields selection stable identity wide narrow screen
PASS bounded renderer content clipping and reserved footer
PASS disjoint content regions
PASS completion presentation preserves candidate identity and order
PASS UTF-8 geometry, safe clipping, scalar encoding, prompt deletion and caret
CLIUI editor fixture: <package>/examples/editor/sample.rex language=oorexx
syntax spans=3 completion candidates=16
The interactive NewShell host binds the same document to ANSI/curses or Wire.
PASS native ANSI package loaded from unrelated working directory
PASS ANSI PTY / Headless cells, cursor, stable command trace 80x24 plain
PASS ANSI PTY / Headless cells, cursor, stable command trace 48x16 plain
PASS ANSI PTY / Headless cells, cursor, stable command trace 10x3 plain
PASS ANSI PTY / Headless cells, cursor, stable command trace 80x24 unicode
PASS ANSI PTY / Headless cells, cursor, stable command trace 48x16 unicode
PASS ANSI PTY / Headless cells, cursor, stable command trace 10x3 unicode
PASS Source Editor dev9 native completion candidate presentation

The estate-only NotNotes dev19 differential gate is not claimed as a local pass.
