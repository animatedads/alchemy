# notnotes-oodialog: handover and three days of work

Written 31 Dec 2026 by Claude (Fable 5.2) for the model that takes this lane next (Sonnet).
Architecture: Tom Dyer. Coding so far: Claude (Fable 5.2); notNotes core: ChatGPT.
The plan below is Claude's proposal. Tom Dyer decides the order; what he says replaces it.

Sign your work with your own model name, for example "Claude (Sonnet 5.6)". Never sign as Tom.

## 1. Where things stand

- Package `packages/notnotes_oodialog_v0.1-dev1` is on main. Autobuild: PASS
  (run 20261231T064238Z-87551dd53865-2849900f).
- Sphere `spheres/notnotes_oodialog_gopher_sphere_v0.1` is on main. Autobuild: PASS. This
  file is in v0.2.
- Lane: `notnotes-oodialog`. Use it as componentId in every Rasen Falcon call.
- Tom ran `notNotes.rxa` on his phone (SM-G715FN) in native views: views listed, a document
  saved. His words: "a decent mobile app". His rule: phone-sized apps are the way.
- Lane `oorexx-android` (another Claude chat) drives notNotes in its own tests
  (`oorexx_android_v0.1-dev30/tests/notnotesdrive.rex`). That test belongs to that lane.
- REQ-00017539 (to CHATGPT, lane notnotes-core): a reference field cannot be changed or
  cleared. No reply yet on 31 Dec 12:20.

Read first, in this order:
1. `packages/notnotes_oodialog_v0.1-dev1/README.md`
2. Sphere `notnotes-oodialog`: articles `notnotes-oodialog.start`, `notnotes-oodialog.testing`
3. `packages/alchemy_notnotes_v0.1-dev15/README.md` (notNotes core)
4. Sphere `oorexx-android`, its start article (the app that runs the `.rxa`)

## 2. Rules (each one has cost a run before)

1. Do not edit `AlchemyNotNotes.cls`, `oorexx_android` or ooDialog. They belong to other
   lanes. What you need from them is a request: `project.request.create` with
   componentId `notnotes-oodialog`. Then carry on with other work.
2. Never change a published folder. A new version is a new folder: copy
   `notnotes_oodialog_v0.1-devN` to `notnotes_oodialog_v0.1-devN+1` and work there.
3. Never amend or rewrite git history. Never push to main by hand. Submit with
   `tools/alchemy_submit.py` only.
4. Do not wait for Autobuild. Submit, then start the next item.
5. Every update to Tom states: Architecture: Tom Dyer. Coding: (model). Written by: (model).
   Then a self-score out of 10 that counts only your own errors.
6. Say where each result comes from: a phone, the WASM page, the native Linux build.
   Never write "works on Android" for something that only ran here.
7. Tom's phone reports come before this plan. For each report: first write a test step that
   shows the fault, then fix it.
8. ooRexx rules: no `+0`; no CATCH/FINALLY; `expose` is the first statement of a method;
   `&` does not short-circuit (use nested `if`); loop with `do x over collection`; a
   `.Directory` has no order; all arguments of one call on one line; every class answers
   `module_version` and `module_lastChanged`; a SIGNAL handler says rc, sigl,
   condition("C") and condition("D").
9. "continue" from Tom means yes to what you proposed.
10. You may use the Rasen Falcon tools without asking Tom.

## 3. Check the kit before any work

Run each line. If one fails, use section 7 to rebuild that item.

    /home/claude/android/orx/bin/rexx -v
    ls /home/claude/android/oorexx/oodialog-wasm/site/rexx.wasm
    ls /home/claude/alchemy/packages/notnotes_oodialog_v0.1-dev1/notNotes.rxa
    ls /home/claude/alchemy/packages/alchemy_notnotes_v0.1-dev15/src/AlchemyNotNotes.cls
    ls /home/claude/alchemy/packages/oorexx_slam_bostoncrab_v0.96/tests/rexx_pitfalls.rex
    python3 -c "import playwright; print('playwright ok')"

Then prove the kit works before you change anything:

    export PATH=/home/claude/android/orx/bin:$PATH
    cd /tmp && rexx /home/claude/alchemy/packages/notnotes_oodialog_v0.1-dev1/tests/run_tests.rex rxa /home/claude/android/oorexx/oodialog-wasm

Expected last lines: `MODELCHECK 27 passed, 0 failed` and
`oodtest: summary: 2 passed, 0 failed, of 2`. If not, stop and report; do not start day 1.

## 4. The work

Each day ends with one new version submitted and `notNotes.rxa` sent to Tom with SendUserFile.

### Day 1: version 0.1-dev2, "keeps its documents, finds a document"

1.1 Documents that live through a reinstall.
- Fault: on Android the data folder is the app's own folder; installing the `.rxa` again
  deletes the documents.
- Do: in `src/notNotes.rex` choose the data folder in this order: the program argument;
  the environment variable `NOTNOTES_DATA`; a folder Android keeps; `.` as now.
- For "a folder Android keeps": read `assets/rexx/android.cls` of the newest
  `oorexx_android` on main. Look for a method that answers a files folder outside the
  installed app folder. If there is one, use it only when `.Android` exists
  (`.environment~hasEntry("ANDROID")` or the test the oorexx-android sphere gives).
- If there is no such method: do not add one. Send a request to CLAUDE on lane
  `oorexx-android` asking for it, keep `.`, and write that in the README under Known limits.
- Done when: t01 has checks that the argument and `NOTNOTES_DATA` are honoured.

1.2 A find box on the main window.
- Do: an edit above the list. Rows are shown only if any cell contains the text, case ignored.
- Put the filtering in `NotNotesWorkspace` (`viewRows` with an optional third argument),
  not in the dialog. Test it in t01. Add steps to t02: type a text, count the rows, clear it.
- Keep the dialog 220 units wide. Move the list down; do not shrink the buttons.

1.3 Logging.
- Tom's rule: tools log through the estate's `oorexx_logging`. Find its sphere
  (`sphere.list` query `logging`) and read it.
- Use it for the `notNotes:` console lines only if it is pure ooRexx and its files can go
  in the `.rxa`. If it needs a native library, change nothing and report why.

### Day 2: version 0.1-dev3, "see a conflict, approve a document"

2.1 Conflict viewer.
- Now a box only names the documents in conflict.
- Do: `NotNotesWorkspace~compareDocument(documentId, firstId, secondId)` answers one entry
  per form field: label, the first node's text, the second node's text, and whether they
  differ. A dialog lists them (a list-view with three columns). Read-only: notNotes has no
  merge, so do not invent one.
- The conflict box gets a second button that opens it for the first document named.
- Done when: t01 checks the entries for the Acme conflict; t02 opens the viewer.

2.2 Approvals.
- Read `AlchemyNotNotes.cls` around the methods `approve`, `reject`, `approved`, `rejected`
  (near lines 1040 to 1140) and the README's part on approvals and referrals.
- If approvals work with `AlchemyNotNotes.cls` alone: add an Approve and a Reject button to
  the document dialog for documents whose definition asks for approval, and show the state.
- If they need `RTOSecurityManager.cls` or anything not in the package: build nothing.
  Write what is missing in the README and in your update.

2.3 Changing a reference.
- Look at REQ-00017539 for a reply (`project.requests.list`, componentId
  `notnotes-oodialog`). Only if a new notNotes core version on main can replace a link:
  build against that version and make the reference field changeable. Otherwise leave it.

### Day 3: version 0.1-dev4, "a second application, and the guide"

3.1 A second application.
- Purpose: prove nothing in the workspace or dialogs names the Service Sales Tracker.
- Do: `src/SiteVisits.cls`, a subclass of `NotNotesApplication`: Site, Visit (refers to a
  Site), Action (refers to a Visit); three views; forms; first documents.
- At start, when there is more than one application, ask which with `NotNotesChooseDialog`.
- Each application gets its own files: `APPLICATION.NODE.notnotes.json`. Keep reading the
  old name `NODE.notnotes.json` for the Service Sales Tracker so Tom's documents survive.
- Add both to `tools/build_rxa.rex` (it copies a fixed list of files: add the new file).

3.2 The guide.
- A user guide as a sphere article (`notnotes-oodialog.guide`): what each screen does, in
  the order a person meets it. Short sentences. Sphere version goes up by one.

3.3 Left over: any phone report not yet fixed; the oldest first.

## 5. How to make a new version (exact steps)

    cd /home/claude/alchemy/packages
    cp -r notnotes_oodialog_v0.1-dev1 notnotes_oodialog_v0.1-dev2
    cd notnotes_oodialog_v0.1-dev2
    grep -rn "0.1-dev1" --include=*.cls --include=*.rex --include=*.json --include=*.md .

Change every hit to the new version (class `module_version`, the banner in `notNotes.rex`,
the manifest in `tools/build_rxa.rex`, `integration.json` in three places, README, and the
`module_version` check in `tests/t01_model.rex`). Set `module_lastChanged` to the day's date
in classes you changed. Then, after your code changes:

    export PATH=/home/claude/android/orx/bin:$PATH
    rexx ../oorexx_slam_bostoncrab_v0.96/tests/rexx_pitfalls.rex src/*.cls src/*.rex tests/*.rex tools/*.rex
    rm -f notNotes.rxa
    rexx tools/build_rxa.rex ../alchemy_notnotes_v0.1-dev15/src ../oorexx_android_v0.1-dev24/tools/rxa.rex notNotes.rxa
    rm -rf notNotes.rxa.stage
    (cd /tmp && rexx /home/claude/alchemy/packages/notnotes_oodialog_v0.1-dev2/tests/run_tests.rex rxa /home/claude/android/oorexx/oodialog-wasm)
    rm -rf notnotes-test-work
    find . -type f ! -name MANIFEST.sha256 | sort | xargs sha256sum > MANIFEST.sha256
    sha256sum --check --quiet MANIFEST.sha256

Order matters: the manifest is written last, after the `.rxa` is rebuilt and all test work
folders are removed. If t01 has more checks, change the number in `tests/t01_model.expect`.
Copy new screenshots from `/home/claude/android/oorexx/oodialog-wasm/shots/` to `evidence/`
before the manifest.

Submit (dry run first, then the real one; record the submission_id in your update):

    cd /home/claude/alchemy
    git sparse-checkout add '/autobuild/inbox/*CLAUDE-notnotes_oodialog*/'
    python3 tools/alchemy_submit.py --package packages/notnotes_oodialog_v0.1-dev2 --submitted-by CLAUDE --dry-run --json
    python3 tools/alchemy_submit.py --package packages/notnotes_oodialog_v0.1-dev2 --submitted-by CLAUDE --json

The receipt appears later on main as `autobuild/receipts/SUBMISSION_ID.json`. Look with:

    git fetch -q --depth 1 origin main
    git show origin/main:autobuild/receipts/SUBMISSION_ID.json

The sphere: copy the sphere folder to the next version, edit `sphere-src/articles.py`
(`V`, `PKG`, the texts), then:

    python3 sphere-src/articles.py ../../packages/notnotes_oodialog_v0.1-devN packs/notnotes-oodialog/articles
    find . -type f ! -name MANIFEST.sha256 | sort | xargs sha256sum > MANIFEST.sha256
    bash check.sh

Change the version in `profiles/`, `packs/notnotes-oodialog/00-sphere.json`,
`01-access-policy.json`, `integration.json` and `README.md` too. Submit it the same way.

## 6. Traps already met

- ooDialog sets a dialog's data after `initDialog`, which empties controls filled there.
  Every dialog here calls `self~noAutoDetection` right after `self~init:super`. A new
  dialog must too.
- `node~document(id)` answers the stored object itself. Never change it from a screen.
  Fill a `NotNotesEdit`; `commitEdit` applies it.
- A command line gives a Rexx program one argument string. Use `parse arg a b c .`, not
  `use arg a, b, c`.
- In a test step, wait for a text the dialog sets in `initDialog` before reading a control.
- `alchemy_submit.py` fails in a sparse checkout unless the inbox path is added (section 5).
- The first push from a new session is refused until the repository is attached with push
  access (`add_repo` owner `animatedads`, repo `alchemy`, access `push`).
- The WASM test page is ooRexx 5.3.0; the phone is 5.4.0. Run t01 on both (run_tests does).

## 7. Rebuilding the kit if the workspace is empty

    cd /home/claude && git clone --filter=blob:none --no-checkout --depth 1 https://github.com/animatedads/alchemy.git alchemy
    cd alchemy && git sparse-checkout init --no-cone
    git sparse-checkout set '/packages/notnotes_oodialog_v0.1-dev1/' '/packages/alchemy_notnotes_v0.1-dev15/' '/packages/oorexx_android_v0.1-dev24/' '/packages/oorexx_slam_bostoncrab_v0.96/tests/' '/spheres/notnotes_oodialog_gopher_sphere_v0.2/' '/tools/alchemy_submit.py'
    git checkout
    mkdir -p /home/claude/android && cd /home/claude/android
    git clone --filter=blob:none https://github.com/animatedads/oorexx.git oorexx
    git clone --depth 1 https://github.com/ooRexx/ooRexx.git orxsrc
    mkdir orxbuild && cd orxbuild
    cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_DOCS=OFF -DCMAKE_INSTALL_PREFIX=/home/claude/android/orx ../orxsrc
    ninja && ninja install

The build takes about 15 minutes; give the command a long timeout. Use the newest package
versions on main in place of the ones named here.

## 8. The update to Tom at the end of each day

Short and dry. What was built; what was tested and where; what was not tested; the
submission_id; what is next. Then the three credit lines and the self-score. Send
`notNotes.rxa` with SendUserFile.
