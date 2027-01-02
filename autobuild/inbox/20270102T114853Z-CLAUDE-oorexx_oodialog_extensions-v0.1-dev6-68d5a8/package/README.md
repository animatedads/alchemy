# oorexx_oodialog_extensions 0.1-dev6

What ooDialog has not had since the controls of Windows 98, which it was designed against: dockable panels (dev1), number boxes and date fields that can be empty (dev2), a box to sign in (dev3), readings of an instrument (dev4), tabs that close and move (dev5), sections that fold (dev6), then the list in `PLAN.md`.

Architecture: Tom Dyer. Coding: Claude (Opus 5.6). Written by: Claude (Opus 5.6), 1 January 2027. Licence: CPL v1.0.
Asked for by Tom Dyer, 1 January 2027: "the list of modern additions we need to add to the ooDialog in an oodialog extensions class, providing dockable windows, split displays etc".

## The rules it is built by

- **Plain ooDialog.** Only upstream ooDialog calls, so one class should serve every renderer.
- **Nothing that exists changes.** A program that does not require `OodExtensions.cls` cannot tell that it is there.
- **Nothing is built twice.** `OodSplitter.cls`, `OodSurface.cls` and `OodSurfaceDlg.cls` are the ooDialog Designer's (`oorexx_oodialog_designer_v0.101`, coding: Claude (Opus 5.5)), used unchanged and not copied here.
- **Keys as well as the mouse,** for every control but the signature, which has to be drawn: a program should offer a typed name as well.

## Docking

```rexx
::requires "OodExtensions.cls"
::class Desk subclass UserDialog inherit OodSurfaceHost OodSplitterHost OodDockHost
::method defineDialog
  self~createEdit(100, 0, 0, 50, 50, "MULTILINE")       -- the controls, as always
  self~createListBox(101, 0, 0, 50, 50)
  self~defineDock(900)                                   -- 12 ids, from 900
::method initDialog
  site = .OodDockSite~new
  site~centre~fill(self~newEdit(100))
  site~addPanel("views", "Views", "LEFT", 170)~pane~fill(self~newListBox(101))
  self~attachDock(site)
```

- **The user** drags a tab to another side, drags a bar, folds a side to a strip (the chevron), closes a panel (the cross).
- **The program**: `dock`, `close`, `open`, `activate`, `fold`, `unfold`; `listener~dockChanged(site)` after each change.
- **A layout to keep**: `layoutText` is one line; `useLayout(line)` takes it back. A line that is wrong changes nothing and answers `.false`. Panels the program no longer has are passed over, new ones keep their place.
- **Keys**, with the focus on a header: Left and Right turn the tabs, Control and an arrow docks the panel there, Space folds, Delete closes.
- A dialog that fills its edits in `initDialog` says `self~noAutoDetection` in `init`. Otherwise ooDialog writes its empty data attributes over them.

`examples/dockdemo.rex` is the program of both screen tests.

## Number boxes and dates that can be empty

```rexx
::class Request subclass UserDialog inherit OodEntryHost
::method initDialog
  price = self~attachNumber(100, .OodNumberBox~new("Price", 2, 0, 5000), 101)     -- the edit 100; messages in the static 101
  price~unit = "GBP"; price~needed = .true
  due = self~attachDate(110, .OodDateField~new("Needed by"), 111, 112)            -- the edit, its calendar button, messages
::method onSave unguarded
  if \self~entriesGood then return          -- every message shown, the focus on the first wrong field
  say price~value due~value                  -- 1234.5 and 2027-01-31, or .nil for an empty one
```

- They stand on an ordinary edit control, so a phone's keyboard, copy and paste and a screen reader have what they had.
- **Nothing is guessed.** "1,5" where the decimal mark is a point, 31/2/2027, or three places where two are kept stays as it was typed, with a message in words; `value` is then `.nil`.
- Dates are read as people write them: 2027-01-31, 31/1/27, 31 Jan 2027, 31/1, tomorrow, +7. They are written as 31 Jan 2027, which nobody can read as another day; `style` and `order` change that.
- Keys: Up and Down a step or a day, Page Up and Page Down ten steps or a month.
- A program may set the decimal mark, the mark between thousands, a unit, limits and the step.
- `OodEntryModel.cls` does the reading and writing without a dialog.

`examples/entrydemo.rex` is the program of the screen test.

## Sections that fold

```rexx
::method defineDialog                                             -- the form as it is when all of it is open
  self~defineSurface(200, 4, 4, 232, 14, "customer heading", 201)
::method initDialog
  parts = .OodSections~new(self); parts~shrink = .true            -- the window gets lower with it
  parts~add("customer", "Customer", 200, 201, .array~of(self~newStatic(301), self~newEdit(101)))
  parts~below = .array~of(self~newPushButton(1), self~newPushButton(2))
```

- A click on a heading folds and unfolds what is under it, and everything below moves. The keys do it too: Space or Enter, Left to fold, Right to unfold.
- `parts~folded` is one line to keep, `parts~folded = line` puts it back. `parts~single = .true`: opening one folds the others. `section~note` is a few words at the right of the heading.
- Name every control of a section, its labels too: one that is not named stays where it is.

`examples/sectionsdemo.rex` is the program of the screen test.

## Tabs that close and change their order

```rexx
::class Notes subclass UserDialog inherit OodSurfaceHost
::method defineDialog
  self~defineSurface(200, 4, 4, 252, 15, "note tabs", 201)
::method initDialog
  tabs = .OodTabs~new; tabs~listener = self
  tabs~add("shop", "Shopping", .array~of(self~newEdit(301)))      -- the edit is shown with its tab, hidden with the others
  self~attachSurface(200, tabs, 201)
::method tabClosing unguarded                                     -- answer .false to keep it
  use arg tabs, tab
  return \tab~unsaved
```

- A click selects, the cross closes, dragging moves. After a click the keys work too: Left, Right, Home, End; Control with Left or Right moves the tab; Delete closes it.
- `tab~unsaved = .true` puts a dot before the title. `tab~closable = .false` takes the cross away. `tabs~newButton = .true` adds a + at the end, told as `tabNew`.
- Too many tabs: the wide ones get narrower first, then the strip scrolls, and the one in front is always seen.
- `tabs~order` is the order as one line to keep; `tabs~order = line` puts it back, whatever tabs have come or gone since.

`examples/tabsdemo.rex` is the program of the screen tests.

## Readings of an instrument

```rexx
  r = self~attachNumber(101, .OodReadingBox~new("Insulation", 2, 0), 111)
  r~unit = "MOhm"; r~words = .array~of("N/A", "LIM")
  say r~value r~number r~mark r~meets(1)     -- typed as >200:  >200 200 > 1
```

- Takes what a meter shows: a number, `>200`, `<0.01`, or one of the `words`, typed as n/a, NA or N.A. `>200` is written back as `>200`, without zeros that would claim more was measured.
- `meets(low, high)` answers `.true`, `.false`, or `.nil` when the reading does not tell: `>200` is at least 1, and whether it is at least 300 nobody knows. A program has to treat `.nil` as its own case.

`examples/testsheet.rex` is an engineer's test sheet with three readings and a signature. Its limits are made up.

## A box to sign in

```rexx
::class Report subclass UserDialog inherit OodSurfaceHost
::method defineDialog
  self~defineSurface(200, 8, 22, 214, 60, "signature")
::method initDialog
  sign = .OodSignBox~new("Signature of the engineer"); sign~needed = .true
  self~attachSurface(200, sign, 0)
```

- `problem` says in words what is wrong: not signed, or only a dot. `undo` takes the last stroke back, `clear` all of it.
- `text` is the signature as one line, to keep; `fromText(line)` shows it again, in a box of any size, in its own proportions. A line that is none of these changes nothing and answers `.false`.
- `svg` is the same as a picture for a page or a report. `readOnly` shows a signature and takes none.
- **It is a picture of what was drawn, no proof of who drew it.** Who was signed in, and when, is for the program to keep with it.

`examples/signdemo.rex` is the program of the screen test.

## Tested, 1 January 2027

- `tests/t01_dock.rex`, 29 checks, no screen: every place and size; lines kept and refused; 400 random changes at random window sizes, after each of which the parts fill the area exactly.
- `tests/t02_entry.rex`, 103 checks, no screen: numbers and dates read, refused and written; every day of a hundred years there and back in three styles.
- `tests/t06_sections.rex`, 15 checks, no screen: places, what is shown, keys, one at a time, the height of the window.
- `tests/t05_tabs.rex`, 39 checks, no screen: selecting, closing and its question, order, mouse, keys, too little room.
- `tests/t04_reading.rex`, 56 checks, no screen: readings read, refused, written and judged.
- `tests/t03_sign.rex`, 28 checks, no screen: strokes, undo, a box of another size, lines kept and refused, the SVG.
- `tests/ood/en01_entry`: the purchase request with typing, keys, messages, saving and the calendar. `dk01_dock` and `dk02_keys`: docking with the mouse, and with the keys alone. `sg01_sign`: signed with the mouse, undone, refused, saved and shown again. `ts01_sheet`: the test sheet. `tb01_tabs`, `tb02_unsaved`: notes in tabs, moved, typed in, closed with a question. `fs01_sections`: a job sheet folded with the mouse and the keys. All eight pass with the same steps and the same expected output on the Linux Qt6 renderer (v0.49.0) and on ooDialog/WASM 0.45.0 in headless Chromium.
- **Not tested:** a finger or a pen; Windows, the Java renderer, Android; a screen with other than 96 dots per inch.

## Limits

- A panel cannot be floated as a window of its own yet.
- A folded left or right side shows the first letter of each panel: ooDialog cannot draw text on its side.
- The words of the messages and the months are English.
- The designer's version is named in `tests/run_all.rex`.
