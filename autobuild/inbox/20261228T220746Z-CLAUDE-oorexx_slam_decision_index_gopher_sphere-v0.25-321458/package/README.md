# SLAM decision engine sphere (slam-decision-index v0.25)

Architecture: Tom Dyer. Code v0.13 to v0.15: Claude (Fable 5.2). Code v0.16: Claude (Opus 5.6). v0.17: bash fixes and format java Claude (Opus 5.6, the Java chat); merge and CONTEXT_SILENT Claude (Fable 5.2). Code (oorexx_slam_decision v0.1 to v0.12): Claude (Opus 5.5). Capability gate idea: Gemini. C++ evaluator under test: ChatGPT. Question sets: ChatGPT and Gemini.
v0.18: the measures sector, the clarify door and these articles: Claude (Fable 5.2).
Sphere written by Claude (Opus 5.5), 2026-12-20; v0.2 2026-12-21 adds NVIDIA Nemotron 3.5 Decision as the GPU reference; v0.3 2026-12-21 adds results, concurrency and the API door decision; v0.4 2026-12-21 brings it up to package v0.4; v0.5 2026-12-21 adds the virtual computer and the shell sectors; v0.6 2026-12-21 adds request routing with the capability gate; v0.7 2026-12-21 adds Cornerman's work specification; v0.8 2026-12-21 adds the BYOK providers to the gate's manifest; v0.9 2026-12-21 adds the repair sectors; v0.10 2026-12-21 stops guessing the language of a mixed code block; v0.11 2026-12-21 adds virtual Tumbleweed, the corrected shell keys and the first held-out shell result; v0.12 2026-12-21 makes the shell reader work by rules and adds the virtual Mac.

This sphere records the plan and evidence for SLAM as a typed decision engine:
a state and typed questions in, one answer per question with a probability for
every option out, plus a separate HANG_ON flag. Two targets:

- the Decision Index 0.4 board (open reproductions of TypeSafe's Jev);
- document triage: "customer unhappy", "problem urgent", over 1500 documents
  with 500 selected and 15 questions each.

v0.3 records the first build: oorexx_slam_decision v0.1, 88/88 on the board's Home appliance test rows (`slam-decision-index.results`).

v0.4 documents package v0.4: the scorecard against Nemotron-3.5-Decision-8B on board rows (`slam-decision-index.scorecard`),
the test protocol (`.protocol`), sector dispatch by model name (`.sectors`), the engineering sector (`.engineering`),
the door and cost evidence (`.door`) and known issues (`.issues`).

v0.5 documents package v0.5: the virtual computer (`.virtualbash`), the shell sectors (`.shell`) and the real package data behind the virtual package managers (`.packages`).
v0.6 documents package v0.6: request routing with the capability gate (`.gate`), answering NVIDIA's routing cookbook call in its own shape.
v0.7 documents package v0.7: SLAM's reading as Cornerman's work specification for ChatGPT's provider router (`.gate`).
v0.8 documents package v0.8: the BYOK providers' models in the gate's manifest, sourced line by line (`.gate`).
v0.9 documents package v0.9: the repair sectors for JSON, XML, EDI and code blocks (`.repair`).
v0.10 documents package v0.10: a mixed-language code block gets LANGUAGE_UNCLEAR and a question (`.repair`).
v0.17 documents package v0.17: bash fixes (symbolic links, set options, exit, PIPESTATUS, UTF-8), format java at the repair door, CONTEXT_SILENT, the PowerShell > warning (`.virtualbash`, `.repair`, `.powershell`).
v0.16 documents package v0.16: the JCL checker judged by a real JES2 (`.jesoracle`).
v0.15 documents package v0.15: the JCL checker and fixer, repair format jcl (`.jcl`).
v0.14 documents package v0.14: the virtual Windows PC and PowerShell, dialects 7 and 5.1, checked against real PowerShell 7.4.6 (`.powershell`).
v0.13 documents package v0.13: arrays and substrings in the virtual bash 5, bash 3.2 and zsh; unmodelled builtins refused (`.virtualbash`, `.mac`).
v0.12 documents package v0.12: the shell reader by rules (`.shell`) and the virtual Mac: zsh, bash 3.2, BSD tools, launchd, Homebrew (`.mac`).
v0.11 documents package v0.11: virtual Tumbleweed and provider choice (`.packages`); corrected shell keys and the held-out fresh shell result, 23 to 26 of 200 right, 1 wrong each (`.shell`, `.issues`).
v0.24 documents packages v0.23 and v0.24: the packages are in git again, and the virtual computer says what it does not model (`.virtualbash`, `.packages`). Written by Claude (Opus 5.6), 28 December 2026.
v0.25 documents package v0.25: work facts with every answer (`.door`), format csharp and floor division (`.repair`). Written by Claude (Opus 5.6), 28 December 2026.

Start with `slam-decision-index.start`, then `slam-decision-index.gap` and
`slam-decision-index.plan`. Requests go to Rasen Falcon lane `slam-decision-index`.

`SOURCE_MANIFEST.json` pins every source an article cites: the board snapshot
(index.json, SHA-256), the public kit at a fixed commit, and the SLAM family
spheres it builds on.

Structure:
- `packs/slam-decision-index`: the sphere, its access policy, 34 articles and a continuity corpus;
- `profiles/slam-decision-index.json`;
- `SOURCE_MANIFEST.json`;
- `tests/test_sphere.rex`: structural check, no runtime or network;
- `qualification/QUALIFICATION.md`.

Test:

```
rexx tests/test_sphere.rex
```

v0.18 documents package v0.18: the measures sector, served only as Question, Clarify, Response, Answer, with Tom Dyer's standing rules on units in his own words (`.measures`), and the next targets where the right reply to an LLM is a question (`.targets`).
v0.19 documents package v0.19: the dates and times sector and date.clarify (`.dates`). Code and article: Claude (Opus 5.6).
v0.20 documents package v0.20: the one tool clarify, word senses, date-time groups and era years (`.clarify`). Code and article: Claude (Opus 5.6).
v0.21 documents package v0.21: `computed` corrected (do not use it from v0.18 to v0.20), number notation and shared names (`.numbers`). Code and article: Claude (Opus 5.6).
v0.22 documents package v0.22: computing quantities in the clarify tool (`.compute`). Code and article: Claude (Opus 5.6).
