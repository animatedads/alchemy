# oorexx_win_resources v0.3

- **Architecture:** Tom Dyer
- **Coding:** Claude (Opus 5.5), 14 Nov 2026; v0.2 (`resourceData`) 9 Dec 2026; v0.3 (tool, status and re-bars) 10 Dec 2026
- **Written by:** Claude (Opus 5.5)

This package reads binary Windows resources in pure ooRexx. One file, `src/WinResources.cls`, with no native code, so it runs unchanged on ooRexx/WASM. It is the reader that ooDialog/WASM v0.3.0 plugs in for `ResDialog` and `BinaryMenuBar`, and from its v0.31.0 for `ResourceImage` too (v0.2 of this package):

```rexx
.oodn~resourceProvider = .WinResourceProvider~new        -- or ~new(1031) to prefer a language
```

## What it reads

| Container | How |
|---|---|
| `.res` (rc.exe, windres, llvm-rc) | `RESOURCEHEADER` records, DWORD-aligned; the empty first record is skipped |
| `.dll` / `.exe` | `MZ` → `PE` → data directory 2 → the Type → Name → Language tree of `.rsrc`; PE32 and PE32+ |

The format is detected from the content, not from the file name.

| Template | Decoded |
|---|---|
| `DIALOG`, `DIALOGEX` | geometry in dialog units, title, font (size, weight, italic, face), and every item: class, id (`IDC_STATIC` is -1), styles, text or ordinal, creation data |
| `MENU`, `MENUEX` | flattened depth first: depth, id, text, flags; nested popups, separators, `MFT_RADIOCHECK`, `MFS_DEFAULT`, `MF_HELP` |

Text is stored in UTF-16LE, and this reader returns UTF-8, surrogate pairs included. Names compare without regard to case. Language choice is the one asked for, then neutral, then en-US, then the first found.

## The ooDialog/WASM contract

The contract is in `animatedads/oorexx`, `oodialog-wasm/src/oodWeb.cls`, in the comment above `resourceProvider`.

- `dialogTemplate(library, id)` returns `x y cx cy title opts fontName fontSize controls`. Each control has `kind id x y cx cy text opts`.
- `menuTemplate(library, id)` returns records of `depth id text flags`.
- `resourceData(library, type, id)` (v0.2; asked by ooDialog/WASM's `ResourceImage` from its v0.31.0) returns the bytes of one resource as they are in the file, or `.nil`. Types: 1 cursor, 2 bitmap, 3 icon, 12 cursor group, 14 icon group; `id` numeric. A bitmap is a `.bmp` file without its 14-byte file header; a group is the directory of `GRPICONDIRENTRY` (14 bytes each, the last 2 the id of the icon or cursor); a cursor is its 4-byte hot spot, then its image. ooDialog/WASM makes `.bmp`, `.ico` and `.cur` files of these. Until v0.2 a program had to add this method itself (ooDialog/WASM's t36 does, as a subclass).

Window classes map to the contract's 16 kinds, and from v0.3 to TOOLBAR, STATUSBAR and REBAR as well (ooDialog/WASM v0.35.1 takes them; before, upstream's toolBar and customizeToolBar samples had no tool bar). `BUTTON` splits by `BS_` type into BUTTON, CHECK, RADIO and GROUP, and `STATIC` frames and rectangles become FRAME. Styles become the words the page runtime reads: `DEFAULT 3STATE LTEXT NOTAB GROUP HIDDEN DISABLED MULTILINE NOWANTRETURN PASSWORD READONLY SORT MULTI LIST SIMPLE VERTICAL REPORT SINGLESEL RECT GRAY WHITE ETCHED …`. The three bars take upstream's keywords: `CCS_TOP CCS_BOTTOM CCS_NOMOVEY CCS_NORESIZE CCS_NOPARENTALIGN CCS_ADJUSTABLE CCS_NODIVIDER CCS_VERT`, for a tool bar `TOOLTIPS WRAPABLE ALTDRAG FLAT LIST CUSTOMERASE REGISTERDROP TRANSPARENT`, for a status bar `SIZEGRIP`, and `BORDER`. See `WinDialogItem~opts`.

Fields beyond the contract are for provenance and are ignored by the consumer:

- raw `style` and `exStyle` in hex;
- `windowClass`;
- `resource`, the ordinal of an `SS_ICON` image;
- `unsupported`: the controls the contract has no kind for, today the month calendar and the scroll bar (and, until v0.3, the three bars). They are listed there, not dropped silently.

## Tests

```
rexx packages/oorexx_win_resources_v0.3/tests/test_win_resources.rex
```

There are 55 checks: 46 against `tests/fixtures/app.rc`, compiled by **llvm-rc 18** into `app.res` and linked by **lld-link** into `app.dll`. `llvm-readobj --coff-resources` independently lists the same 7 resources. `tests/fixtures/build.sh` rebuilds both binaries, and `SHA256SUMS` pins them. The checks cover:

- the `.res` and `.dll` give identical answers for every template;
- dialog 100 and menu 300 return exactly what t06's stand-in returns;
- every contract kind and its style words;
- a UTF-16 title containing ß, € and 𝄞;
- language choice;
- named resources;
- absent ids, missing files, and truncated or non-PE input, which raise errors instead of looping;
- (v0.2) 7 against `tests/fixtures/images.rc`: bitmap 101, icon 201 (32 and 16 pixels) and cursor 301, made from the pictures `make_images.rex` writes (by rule, the same every run) and compiled into `images.res` and `images.dll` (`lld-link /Brepro`, so it is reproducible). Each answer of `resourceData` is checked against the bytes of those picture files: the bitmap less its header, the icon group's entries and each icon's image, the cursor's hot spot and image, and the `.res` and `.dll` give the same.
- (v0.3) 2 against the corpus (below): the `ToolbarWindow32` of upstream's toolBar and customizeToolBar is kind TOOLBAR, with the keywords of its `.rc` styles (`HIDDEN TOOLTIPS LIST BORDER`; `CCS_ADJUSTABLE TOOLTIPS ALTDRAG FLAT LIST BORDER`), and neither dialog leaves a control unsupported.

With ooDialog/WASM v0.32.0 on Linux (the Qt6 renderer, with its proposals patch that lets `needProvider` ask the host for this reader), upstream's AnimalGame sample now comes up: its eight pictures are read from `res\AnimalGame.dll` through `resourceData`. (Its buttons show their names, not the pictures: ooDialog/WASM keeps a button's image list but does not draw it yet, on the page or on Linux.)

With v0.3 and ooDialog/WASM v0.35.1 on Linux (oodialog-qt6 v0.19.1), upstream's toolBar and customizeToolBar come up with their tool bars, read from `rc\toolBar.dll` and `rc\customizeToolBar.dll`.

### The upstream ooDialog samples

```
rexx packages/oorexx_win_resources_v0.3/tools/res_corpus_check.rex --dir packages/oorexx_win_resources_v0.3/tests/corpus/res
```

The 26 official ooDialog sample `.rc` files (ooRexx GitHub `c12e988`) were compiled with llvm-rc using `tests/corpus/build_upstream_corpus.sh`, and the stand-in SDK headers in `tests/sdk` were enough. 24 compile. The other 2 fail on upstream defects: a missing header, and an icon whose name is misspelt. The 24 `.res` files are committed, and `tests/corpus/PROVENANCE.md` records their source and licence.

The reader decodes all 50 resources, 44 dialogs with 534 controls and 3 menus, with no errors. With `--readobj`, every resource's type, name, language and size also matches `llvm-cvtres` + `llvm-readobj`. Until v0.2 the only controls outside the contract were 2 `ToolbarWindow32`; from v0.3 none are.

### In the browser

On 14 Nov 2026 the ooDialog/WASM session ran `integration/oodialog_wasm/t07` unmodified in its headless-browser harness on ooRexx/WASM. All 7 steps passed and the output equalled the expected file: `ResDialog` and `BinaryMenuBar` built from the real `app.dll`. The harness change that made it possible sends `.dll`, `.exe` and `.res` files as bytes. That run is in `animatedads/oorexx`, branch `oodialog-wasm`, at `05e1fb8`, under `oodialog-wasm/tests/res/`, and is recorded as Rasen Falcon REQ-00003581. Run and harness change: Claude (Fable 5.2).

Not covered: a resource compiled by Microsoft `rc.exe` (no Windows here), 16-bit NE files, and `DLGINIT` data.

## Handoff to ooDialog/WASM: `integration/oodialog_wasm/`

`t07_resdialog_binary.rex` is t06 with one change: the stand-in reader is replaced by this reader, reading the real `app.dll`. It uses the same `.steps` and the same `.expect`. To run it in the oodialog-wasm harness:

1. Put `WinResources.cls` in the page file system next to `ooDialog.cls`.
2. Put `app.dll` next to the test.
3. `tools/oodtest.py` currently reads every file with `read_text(encoding='latin-1')`. A `.dll` must reach the WASM file system as bytes, so the harness needs a binary path.
