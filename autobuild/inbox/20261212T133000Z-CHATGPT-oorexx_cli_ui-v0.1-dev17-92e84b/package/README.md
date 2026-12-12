# ooRexx CLI UI v0.1-dev17

Renderer-neutral semantic CLI UI for NewShell and ordinary ooRexx applications.

Dev14 adds Unicode scalar-width screen projection, fragmented UTF-8 input and a real Mini NotNotes dev19 consumer regression gate.

Historical dev7 baseline was driven by the Mini NotNotes list/detail/action integration. It keeps application truth in ooRexx and makes the ANSI renderer directly usable from ooRexx through a native package built against the ooRexx package API.

## Dev7 additions

- `CliUiAnsiRenderer.cls`: ooRexx-facing renderer over the native ANSI ABI.
- `src/cliui_oorexx.cpp`: renderer-only ooRexx native package. It opens/closes the ANSI renderer, draws semantic projections, sets caret, resizes and converts native key events to normalized key arrays. It contains no application/domain authority.
- `CliUiTableModel`: stable row identity, selected identity, viewport and deterministic navigation.
- `CliUiTableProjection`: column names, visible selection and bounded viewport rendering.
- `CliUiDetailModel` / `CliUiDetailProjection`: read-only title, field/value and section projection without pretending details are an editable document.
- `CliUiPromptModel` / `CliUiPromptProjection`: reusable command line with edit buffer, caret, history, completion candidate storage, submit and cancel.
- `CliUiActionMap`: application-owned key/chord to semantic command mapping.
- list -> select -> detail -> action -> list-refresh acceptance fixture.
- strict environment qualification from an unrelated current working directory.

The renderer still deliberately does **not** enable alternate-screen mode, mouse tracking, bracketed-paste capture or terminal-global selection interception.

## Package resolution

Until the Alchemy package registry/loader is the deployment authority, the supported deterministic arrangement is:

```sh
export REXX_PATH=/path/to/oorexx_cli_ui/rexx${REXX_PATH:+:$REXX_PATH}
export LD_LIBRARY_PATH=/path/to/oorexx_cli_ui/lib:/path/to/oorexx/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
```

Applications can then be launched by absolute path from an unrelated working directory. `qualify_environment.sh` proves this arrangement rather than relying on cwd-relative `::requires` resolution.

## Build and qualification

Point `REXX_HOME` at the exact ooRexx installation prefix:

```sh
REXX_HOME=/usr/local sh qualify_environment.sh
```

Qualification requires a real `rexx` executable and fails if it is absent. It compiles the C ANSI core and C++ ooRexx native package with warnings as errors, runs the original dev6 tests, the new semantic models, list/detail/action fixture, prompt fixture and a real ooRexx -> native ANSI projection. The curses provider is deliberately unavailable; it is not qualified.

## Semantic boundary

```text
application truth in ooRexx
        |
semantic models/controllers
        |
semantic projections
     /       \
headless    ANSI
              |
       native renderer ABI
              |
           CliUiIo
```

No `Window/Dialog/Button/widget-tree` application hierarchy is introduced.

## Dev9
Composite screen projection allocates a bounded table region before detail/form content rather than overlaying at row four. Footer rows remain reserved.

## dev10 bounded composite projection
Screen projection now uses a presentation-only clipping adapter for all nested
projections. Detail/long forms cannot paint over the final status/prompt rows;
columns are clipped and caret coordinates clamped. Prompt uses a dedicated
semantic style token mapped to the renderer default color. This does not
change domain identity, transport, or native terminal ownership.

Qualification caveat: the r13196 Debian runtime was not downloadable in this
execution environment. The dev10 changes are source/static qualified only,
not an ooRexx runtime-qualified release. Re-run qualify_environment.sh with
a real ooRexx installation before acceptance.

## dev11 candidate
Adds CliUiBoundedRenderer to enforce content clipping and footer reservation during composite screen projection. This candidate requires ooRexx runtime requalification; ANSI PTY visual equivalence is not yet proven.

## dev12 correction (2026-10-29)

The composite screen now partitions its available content area into disjoint table, detail and form regions. `CliUiBoundedRenderer~region(first,last)` clips each projection to its assigned rows, preventing detail and form content from overwriting each other or the reserved footer. The release remains a source candidate until ooRexx runtime qualification.

## Dev13 — estate reconciliation (2026-12-07)

Architecture: Tom Dyer. Coding and qualification: ChatGPT.

- Complete dev12 source recovered (archive SHA-256 700488b02dad2b6ee844a6b3c8a8734664ad04e0961ce9d5f587f302120c16ca), plus the completion-presentation adapter and regression from the earlier Git branch.
- One-based Rexx coordinates are translated at the native bridge into the ABI's zero-based coordinates. Native bounds and control-byte sanitisation prevent a text projection from escaping its region.
- Key bursts are queued in order; incomplete CSI input is retained across reads, with an ESC disambiguation timeout. The ANSI provider never changes host terminal modes.
- Bounded footer prompt keeps the caret visible, even with a long buffer; multiline detail sections use separate rows. Small screens reserve status/prompt.
- Source Editor dev9 owns the source completion provider and candidate objects. The presentation adapter retains those exact objects and ordering. The original CLI UI word completion fixture remains a generic demonstration, not a source authority.
- The package has a manifest-first identity, versioned immutable publication destination and fail-closed Autobuilder tests. The source-only package builds the native library against the target ooRexx headers, without shipping a binary.
- Qualification selects an explicit namespace (no ambient REXX_PATH), builds in a temporary directory and runs from an unrelated working directory. The estate test resolves accepted Source Editor dev9 and Atomic File dev1 from ALCHEMY_REPO_ROOT, builds Atomic File's bridge in a temporary copy, then exercises actual SourceCompletionCandidate objects.
- Python PTY qualification reconstructs the ANSI screen and compares text cells, cursor and command trace with Headless at 80x24, 48x16 and 10x3. It uses the same fixture and action map, including a batched DOWN/ENTER/A/Q input stream.

Local qualification uses the genuine supplied 5.3.0 r13196 Linux runtime. The current estate build host (from a 2026-12-07 PASS receipt) runs ooRexx 5.3.0 beta 17d0d8c. Only a new Autobuilder PASS receipt establishes dev14 qualification on that host.

Dev14 adds deterministic UTF-8 scalar-width geometry for bounded screen/form/prompt projection and ANSI output. The native TEXT event carries a Unicode scalar; use `renderer~keyText(key)` to obtain UTF-8 bytes. Prompt backspace removes a whole scalar; its caret remains a byte offset. Full grapheme shaping and Unicode source-editor movement remain outside qualification. See [dev14 changelog](docs/DEV14_CHANGELOG.md). Terminal mode and input timing remain the responsibility of the host; no alternate screen, mouse capture, or bracketed paste mode is enabled. The curses backend remains fail-closed. No live NotNotes or NewShell deployment is asserted.

## Dev15 — accepted 10 December 2026

Bounded form projection keeps the focused field visible where the region has a title and at least one field row. Only visible fields are projected and label widths are measured over that window. Prompt movement and deletion preserve UTF-8 scalar byte boundaries, and history recall restores the original unsubmitted draft and caret. Application controllers choose how keys map to these methods; no business action is inferred. ABI 2 is unchanged. Previous local qualification is historical dev14 evidence. Dev15 accepted: autobuild/receipts/20261210T203100Z-CHATGPT-oorexx_cli_ui-v0.1-dev15-c4e291.json.

## Dev16 — accepted 12 December 2026

The document's public caret and selection offsets remain one-based bytes; keyboard movement uses explicit scalar motion. The terminal editor scrolls by cells and traverses only visible lines after locating the viewport. Byte-count completion replacement validates boundaries and refuses stale text/caret/selection. The source editor remains the owner of completion candidates; this generic presentation fixture does not replace that service. Scalar geometry is not grapheme shaping; no visual selection highlighting or deployment claim. Adds an isolated NotNotes dev24 CLI differential, without changing its vendor lock. Dev16 is accepted only by its own receipt.

## Dev17 candidate

The generic CLI editor now draws selection-styled visible runs from the existing byte selection range, clipped in terminal cells. Selection of only a newline or zero-width scalar has no independent highlight cell. Document revisions invalidate completion even when subsequent edits restore the original bytes; opening another file clears pending completion. ABI 2, Source Editor completion authority and existing consumer gates remain unchanged. Dev17 requires its own PASS receipt.
