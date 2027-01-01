# Qualification: oorexx_cornerman_desktop 0.1-dev5

Written by Claude (Opus 5.6), 24 Dec 2026. All runs in Claude's workspace unless it says Autobuild.

- tests/unit_desk.rex, no window: 42 PASS as an ordinary user with the real Teach client dev15; without it 41 and CD06's first
  check is NOT RUN (the client refuses to run as root, and Autobuild has no lessons).
- The window on the Qt 6 renderer v0.31 (Qt 6.4.2, X, openbox), as an ordinary user, by hand-written mouse and key scripts and
  screenshots: a task with steps and answer, Enter and Shift+Enter, the stop before sending, Stop, folded steps, Lessons with
  a real lesson, Tools, the agent menu, restart, 1000 x 640, Escape, the close button while an agent works.
- The same files on the browser renderer v0.43 (ooRexx/WASM 0.2.5, Chrome): the window opens; Lessons, Tools and a code check
  work (tests/browser_look.py). Agents and Teach are programs, so they cannot be started from a page; it says so.
- Faults found by these runs and mended: the code check first ran the pasted code; the second save of a conversation failed;
  Escape once made the window impossible to close; the field was hidden behind its card.

Not tested: a real agent (none is signed in here; a stand-in spoke Claude Code's stream), Windows, macOS, the Java and terminal
renderers, a screen reader, a high-resolution screen.

## dev2 (24 Dec 2026, Claude (Opus 5.6))

- tests/unit_changes.rex: 67 PASS as an ordinary user with a small full disk; 66 without it. As root two are NOT RUN.
- In the window on Qt 6, with the stand-in agent: two files suggested; Apply refused after the file was changed by hand, then
  applied; restart; Undo byte for byte; Apply all with the second file not writable: the first was put back; Apply all;
  refused and broken changes; the next message told the agent what was applied.
- Not tested: whether a real agent keeps to the form. If it does not, its words are shown and nothing is applied.

## dev3

Wording only; the evidence is dev2's, and the tests with no window were run again. Its first Autobuild run failed (20261224T071841Z-d7573a9c5378-15557aed): the
random test in unit_changes expected text back when it drew the same text twice, where showing no difference is right. The
decision at fault: 60 random draws, which seldom meet that case, passed as evidence. Now 2000 draws and a test for the case;
68 PASS with a small full disk, 67 without. No product code changed.

## dev4 (24 Dec 2026, Claude (Opus 5.6))

- tests/unit_service.rex: 56 PASS. Teach is a stand-in; its answers were recorded from the real core dev34 with the rules plugin
  dev6. Six faults put in on purpose were each caught (one, in the quoting of an address, only after its test was made stronger; it hangs the suite).
- tests/live/live_decisions.rex, with the real packaged Teach dev16 over TLS on this computer's own address: 13 PASS with the
  rules plugin, 3 PASS on a core without it, 6 PASS with an allowance of 2 decisions. Not in Autobuild: rules dev6 is not in git.
- In the window on Qt 6, with the real service: sign-in, Stop, a no, a yes, the list, three tries, a hole, the code as a task sent to the
  stand-in agent, sign-out. 1280 x 720. The page on the browser renderer, where it says that Teach is not there.
- Not tested: the live Cornerman, a person at the sign-in pages (a script pressed Allow), a real agent, Windows, macOS.

## dev5 (24 Dec 2026, Claude (Opus 5.6))

- tests/unit_service.rex: 73 PASS, on answers recorded from core dev34 with rules dev6. Four faults put in on purpose: three caught at
  once; the fourth, an assumed answer shown as given, only after a test for it was added.
- tests/live/live_decisions.rex against a fresh real node: 16 PASS, with two questions answered one after another.
- In the window on Qt 6 with the real service: seven PHIA words and a yes or no, both answered, then the decision with what it rests on.
  The window also opens on the browser renderer.
- Not tested: the live Cornerman, Windows, macOS. A question that waits for an LLM: the core cannot ask one yet.

## dev6 (24 Dec 2026, Claude (Opus 5.6))

- tests/unit_reach.rex: 33 PASS. Ten faults put in on purpose, ten caught.
- tests/live/live_agents.sh: the real programs, started by this app's own classes, with a stand-in for the model that asks for
  allowed, forbidden and locked things. Claude Code 2.1.358 and 2.1.346, Codex 0.180.0 and 0.177.3: 13 PASS each, with decisions
  from a real Cornerman (core dev34, rules dev6) through Teach dev18. Gemini CLI 0.74.1: 5 PASS; it has no lock and gets no tools.
  Looked at: a personal MCP server that writes, a locked folder inside and outside, through a link, one that is itself a link,
  one with ( ) [ ] in its name, a file outside the folder, a write by command, rules_release, rules_hole_fill.
- Found by these runs and mended before publishing: Codex takes [x] in a folder's name as a pattern, so that folder was open;
  Codex does not start when the locked folder is a link; Teach dev17 passes over --only and would have given Codex every rules
  tool, so decisions now need a Teach that says dev18 or later; a program that waits for input held the app up.
- In the window on Qt 6 with the real Claude Code: both switches, a restart, the steps, Gemini CLI's words, a start in a locked folder.
- NOT EXPLAINED: tests/unit_service.rex failed 9 of 73 checks in one run. More than 30 runs since, 12 of them on a loaded computer,
  passed. The cause was not found. The suite now keeps its folder and its state when it fails.
- Codex reads files outside the working folder unless they are locked. That is how its read-only works.
- Not tested: a real model, the live Cornerman, Windows, macOS.

## dev7 (24 Dec 2026, Claude (Opus 5.6))

- tests/unit_opinion.rex: 27 PASS, with a service that answers from a script. Eleven faults put in on purpose: eight caught at once.
  Two of the other three are guards that cover each other; broken together they are caught. The last was caught after its test
  was made stronger. tests/unit_reach.rex: 38 PASS.
- tests/live/live_opinion.rex, 20 PASS each with the real Claude Code 2.1.358 and 2.1.346 and Codex 0.180.0 and 0.177.3: the hold's
  own recorded test session goes round in circles, the agent prepares, a script confirms on the real page /opinions of a real
  core dev36, the app sends once, and the core's own loopback provider answers. Also: left, restart, 429, an answer that
  cannot be read, reasoning that went on. Against a core with no key, with no outside calls and with a provider that its zone
  book does not name: each said in words. With no core at all: said, and the agent works on.
- In the window on Qt 6 with the real Claude Code: the switch, the card, the page opened, the reply, the task for the agent, no core, Stop.
- The first run in the window showed a bare code (ZONE_DENIED) to the person; now each refusal has words.
- The agents answered from a script. Whether a real model uses the hold when it should is not known.
- Not tested: a real provider, a real model, the live Cornerman, Windows, macOS.

## dev8 (24 Dec 2026, Claude (Opus 5.6))

- WITH A REAL MODEL, dev7 on Tom's computer (openSUSE, ooRexx 5.3.0 r13762, Claude Code 2.1.336, claude-opus-5-5): the simple tasks
  were answered without the hold; the locked folder stayed unread; a change came in the right form and could be applied, and
  nothing was written; one real second opinion (claude-opus-5-6, 0.09 USD) was gated, confirmed, sent once and shown. Its text
  is in tests/recorded/opinion_real.txt. All three hard questions were stopped by the maker's safeguards; two had used the hold.
- The test script counted those stops as answers (PASS). The decision at fault: it looked at the length of a text and not at how the run ended.
- dev8: unit_reach 41 PASS, unit_opinion 28 PASS; the live suites with stand-ins as for dev7, current versions: 20, 20, 13, 13, 5 PASS.
- NOT YET KNOWN: whether the new wording is accepted by a real model.

## dev9 (24 Dec 2026, Claude (Opus 5.6))

- WITH REAL MODELS, dev8 on Tom's computer, three hard questions with the hold on and off, one simple one:
  claude-opus-5-5: stopped by its maker's safeguards 0 of 6 (dev7: 3 of 3). The hold was used in 3 of 3 and changed no conclusion. 0.23 USD.
  claude-haiku-5-5: 0 of 6 stopped, the hold used in 3 of 3, not in the simple one. 0.01 USD.
  With the hold off, Haiku gave 20-45% as the PHIA range of "unlikely", which is the range of the US ICD 203. With it on, it corrected
  itself to 25-35% and named the source. In H2 the hold escalated and a second opinion was prepared at 0.32 USD, for a question
  that Haiku had answered as well without it. In H3 there was no clear gain. Three questions show what can happen, not how often.
- dev9: unit_reach 44 PASS, unit_opinion 28 PASS; the live suites with stand-ins, current versions: 20, 20, 13, 13, 5 PASS. The menu, the choice
  and a restart in the window on Qt 6.
- NOT YET KNOWN: whether Haiku now leaves the address and the sending to the app.

## dev10 (24 Dec 2026, Claude (Opus 5.6))

- unit_desk 42 PASS (43 as an ordinary user), unit_changes 69, unit_service 83, unit_reach 44, unit_opinion 28. unit_service passed 30 times in a row after
  the race in the Decisions page was mended; before, 2 of 9 runs failed one check. This is not the failure of dev6, whose cause is still not known.
- The live suites with stand-ins for the model, against core dev36 and core dev37, both with rules dev9: 20, 20, 13, 13, 5 PASS on each.
- In the window on Qt 6 against core dev37: an allowance of 5 used up in five tries; the Usage page opened; the Python code taken, both
  files applied; cornerman_rules.py equal to Cornerman's text; the program refused without a key and answered with one.
- A name of ours that the drawing surface has too broke the window in the first build. unit_desk now looks for that.
- Not tested: a real model placing the client file, the live Cornerman, Windows, macOS.
- The first submission of dev10 passed its tests and was refused, because it named dev9 as the place to publish to. run_tests.sh now checks that.

## dev11 (24 Dec 2026, Claude (Opus 5.6))

- unit_desk 42 PASS, unit_changes 69, unit_service 91, unit_reach 44, unit_opinion 28.
- With Teach dev19 and rules dev9: live_decisions 17 PASS on core dev37 (ended there) and 17 on core dev36 (not ended, and said). On core dev37 with a
  stand-in for the model: live_agents 13, 13, 5 and live_opinion 20, 20 PASS.
- In the window on Qt 6: signed out with the core running, and with the core stopped. The first says that the access has ended there; the second where to end it.
- CORRECTION to dev10: live_decisions was not run for dev10 and would have failed, for faults in the test and not in the app.
- Not tested: the live Cornerman, Windows, macOS, the browser renderer in this build.

## dev12 (24 Dec 2026, Claude (Opus 5.6))

- unit_desk 42 PASS, unit_changes 69, unit_service 91, unit_reach 61, unit_opinion 28.
- tests/live/live_switch: 5 PASS with the real Claude Code 2.1.346 and a stand-in that refuses on Opus 5.5. With its own default Opus 5 was asked third and said; with
  Opus 5.5 chosen no other model was asked. In both cases Claude Code first tries once more on the same model; there is a step for that.
- WHAT THE STAND-IN SHOWS of the refusal's kind: cyber, bio, frontier_llm and cryptanalysis lead to another model, reasoning_extraction does not. Tom's run ended on
  Opus 5 with reasoning_extraction, so the first refusal was of another kind or his Claude Code differs. That is not known.
- live_agents with core dev37, rules dev9 and Teach dev19: 13, 13, 5 PASS.
- Not tested: a real refusal with this build, Windows, macOS, the browser renderer in this build.

## dev13 (24 Dec 2026, Claude (Opus 5.6))

- As dev12, with unit_reach 62 and live_switch 6 PASS, and in the window on Qt 6 with the real Claude Code and the refusing stand-in.
- One view in the window showed no change of model: the test's workspace sets CLAUDE_CODE_DISABLE_REFUSAL_FALLBACK. The app leaves such a variable of the person as it is.

## dev14 (24 Dec 2026, Claude (Opus 5.6))

- unit_desk 42 PASS, unit_changes 69, unit_service 109, unit_reach 62, unit_opinion 30.
- live_decisions, with Teach dev19: core dev38 with rules dev17 22 PASS; core dev37 with rules dev12 22; core dev38 with rules dev9, which keeps no answers, 18.
  Rules dev17 was made for core dev38. Core dev37 does not load it, and the app then says that there are no business rules.
- live_opinion 20, 20 and live_agents 13, 13, 5 PASS on core dev38 with rules dev17 (stand-in for the model).
- On the real plugin: with one broken kept answer a release was not promoted to live, also not with accept_gaps and accept_breaks; after it was taken away it was.
- In the window on Qt 6, core dev38 and rules dev17: asked, kept, and said beside the answer when asked again.
- Not tested: a real ZONE_DENIED from opinion.prepare (its words are tested from the source of dev38), the live Cornerman, Windows, macOS, the browser renderer in this build.

## dev15 (25 Dec 2026, Claude (Opus 5.6))

- unit_desk 42 PASS, unit_changes 69, unit_service 109, unit_reach 62, unit_opinion 30, unit_branches 34. The code was broken in eight ways on purpose, and unit_branches noticed each.
- live_branches: 8, 8 PASS (Claude Code 2.1.358, Codex; stand-in for the model) on core dev39 with the plugin branches dev3 and rules dev19. Core dev38 without the plugin: 2, 2 PASS.
- live_opinion on core dev39 with confirmBy: 21 with each agent. On core dev38 without it: 20 (Claude Code).
- live_decisions 22 PASS on core dev38 with rules dev17, and on core dev39 with rules dev19. live_agents 13, 13, 5 on core dev39.
- live_switch 6 PASS with Claude Code 2.1.346 and with 2.1.358.
- In the window on Qt 6, on core dev39: the list, a tree short and whole, the switch, an answer with its book, the tree from there, a chosen plan, and deleting.
- Run wrong at first: live_decisions as root, which Teach refuses, and two suites after it had signed out. The figures above are from right runs.
- Not tested: a real model that decides itself whether to use the branches, the live Cornerman (it has no branches plugin yet), Windows, macOS, the browser renderer in this build.

## dev16 (25 Dec 2026, Claude (Opus 5.6))

- unit_desk 42 PASS, unit_changes 69, unit_service 109, unit_reach 62, unit_opinion 30, unit_branches 34, unit_browser 27. The code was broken in six ways on purpose, and unit_browser noticed each.
- live_browser: 8, 8 PASS (Claude Code 2.1.358, Codex; stand-in for the model) with core dev40, the plugin of oorexx_browser dev17 in Cornerman's plugin host, the browser host with the page in a uMI of the grid emulator, and the test site of oorexx_browser. The person's yes was given on the real page /approvals; the site got the form once. Core dev38 without the plugin: 1, 1 PASS.
- On core dev40 also: live_branches 8 (Claude Code), live_opinion 21 (Codex), live_agents 13, 13, 5, live_decisions 22. live_switch 6.
- In the window on Qt 6: all switches on, the card, the page opened by its button, yes there, "I have answered", and the agent going on.
- Not tested: a real model, a real web site, the live Cornerman, Windows, macOS, the browser renderer in this build.

## dev17 (26 Dec 2026, Claude (Opus 5.6))

- unit_desk 42 PASS, unit_changes 69, unit_service 109, unit_reach 62, unit_opinion 30, unit_branches 34, unit_browser 27, unit_tasks 32, unit_names 6. The code was broken in nine ways on purpose, and unit_tasks noticed each.
- live_tasks: 13, 13 PASS (Claude Code 2.1.358, Codex; stand-in for the model) with core dev42, the plugin task dev1, the bench dev5 in Cornerman's plugin host (its places in the host's own process, which is for tests) and C interpreter v0.24. The person's yes was given on the real page /approvals.
- live_browser 8, 8 on core dev42. A core without tasks: 1, 1. Also on dev42: live_branches 8 (Claude Code), live_opinion 21 (Codex), live_agents 13, 13, 5, live_decisions 22. live_switch 6.
- In the window on Qt 6: a plan proposed, the card, yes, "I have answered", a wrong program, Cornerman's verdict, the list, a task with its tests.
- Not tested: a real model, the bench in uMIs, the live Cornerman, Windows, macOS, the browser renderer in this build.

## dev18 (27 Dec 2026, Claude (Opus 5.6))

- unit_searches 26 PASS, new. The code was broken in seven ways on purpose, and unit_searches noticed each. The other suites as in dev17, unit_reach 63.
- live_searches: 8, 8 PASS (Claude Code 2.1.358, Codex 0.177.3; stand-in for the model) with core dev42, the plugin of oorexx_browser dev18 in Cornerman's plugin host and the browser host with the page in a uMI. Without our setting the same test shows that Codex offers web_search to its model.
- live_browser 8, 8. live_agents 11, 11, 5. live_tasks 13, 13, now with the bench dev6.
- In the window on Qt 6: an answer with a figure of its own, one without, one with a search that was not checked, and "Look them up again" pressed, with the real Claude Code.
- unit_starts, new: 60 rounds of four programs at once, none stuck. The same with ooRexx alone: 3 stuck in 10 rounds. unit_service was run twelve times after it: 109 PASS each. On Windows, or without bash, a program is started as before, so the fault may still be there.
- Not tested: a real model, a real web site, Gemini CLI's own search in a run (its lines are tested from its documented form), the live Cornerman, Windows, macOS, the browser renderer in this build.

## dev19 (27 Dec 2026, Claude (Opus 5.6))

- unit_reach 65 PASS, the other suites as in dev18.
- live_agents: 12, 12, 6 PASS (Claude Code 2.1.358, Codex 0.177.3, Gemini CLI 0.74.1; stand-in for the model). Without the new file the test
  shows that Gemini CLI offers google_web_search to its model.
- With core dev43: live_searches 8, 8 and live_browser 8, 8 (oorexx_browser dev20), live_branches 8, 8 (branches dev4), live_tasks 13, 13 (task dev1, bench dev7).
  The branches and tasks runs were made with dev18, whose code for them is the same.
- Not tested: a real model, a company's central Gemini policy, Windows, macOS.

## dev20 (27 Dec 2026, Claude (Opus 5.6))

- unit_tasks 40, unit_browser 29 PASS, the other suites as in dev19.
- live_tasks: 18, 18 PASS (Claude Code 2.1.358, Codex 0.177.3; stand-in for the model) with core dev43, task dev2, bench dev7, C v0.26, C++ v38.5, IBM machine v0.1-dev30.
  Among them a job in RPG IV with a CL driver, proposed, sealed at /approvals, failed once and passed once. The job is that of the task plugin's own test.
- live_browser 9, 9 (oorexx_browser dev21), live_searches 8, 8, live_agents 12, 12, 6.
- Found by the live test and mended before publishing: the line of an error page was passed over for Claude Code.
- Looked at in the Qt 6 window: the list, the RPG job, its tests with their drivers.
- Not tested: a real model, a real IBM i, the live Cornerman, Windows, macOS.

## dev21 (28 Dec 2026, Claude (Opus 5.6))

- unit_rules 11 PASS, new; four breaks made on purpose were noticed. The other suites as in dev20.
- Live with core dev43 (Claude Code, Codex; stand-in for the model): browser 9, 9; searches 8, 8; agents 12, 12, 6 with Gemini CLI; tasks 18, 18; branches 8, 8.
- Every page opened in the Qt 6 window with a signed-in home; desktop.log had no fault.
- Not tested: a real model, the live Cornerman, Windows, macOS.

## dev22 (29 Dec 2026, Claude (Opus 5.6))

- unit_decide 39 PASS, new; every writing call is counted. The other suites as in dev21.
- live_rules 52 PASS, new: core dev44, rules dev23, effects dev2, vat dev7. Among them: somebody else changes the rule, or releases, between the look and the press.
- live_rules WITHOUT 3 PASS: the same core without effects and vat.
- live_suggest 13, 13 PASS, new: Claude Code 2.1.358 and Codex 0.177.3, stand-in for the model. live_agents 14, 14, 6; live_branches passed for Claude Code.
- Looked at in the Qt 6 window: the list, the four parts, a rule being changed, the step to live, reviews, the ready questions, an invoice and a contract answered, suggested rules.
- Not tested: whether a real model writes good rules in the form that it is given, how well a real model judges a tone for effects, the live Cornerman, Windows, macOS.
  Not run again: tasks, searches and browser (their code is the same).

## dev23 (29 Dec 2026, Claude (Opus 5.6))

- unit_cases 21 PASS, new. The other suites as in dev22.
- live_cases 32 PASS, new: core dev44, cases dev2. Among them: somebody else takes the step first, and an answer that is lost after Cornerman did the work.
- live_suggest 13, 13 PASS (Claude Code, Codex; stand-in for the model). live_rules 52 PASS with rules dev25, effects dev3, vat dev9; without the three plugins 4 PASS.
- Found by the live test and mended: the key of a call was made with nine digits of precision, so two calls could have had the same one.
- Looked at in the Qt 6 window: who and role, the list, a case, a policy.
- Not tested: a real model, the live Cornerman, Windows, macOS.

## dev24 (29 Dec 2026, Claude (Opus 5.6))

- unit_cages 29 PASS, new. The other suites as in dev23.
- live_cages 50 PASS, new: core dev44, cage v0.1-dev2 and steel cage v0.1-dev5 as submitted to Autobuild (not on main then), with their keeper and real sealed networks.
  Among them: a PowerHA pair, a sign-on at a 5250, a cable cut and mended, power off, wound back. Without the plugin 1 PASS.
- live_cageagent 3, 3 PASS (Claude Code, Codex; stand-in for the model).
- Used by mouse in the Qt 6 window: list, board, dragging, switching on, a cut cable, CL at an AS/400, a 5250 sign-on. Found there and mended: a message above the board moved it away under the pointer.
- Not tested: 3270, a real model building a network, the live Cornerman, Windows, macOS.

## dev25 (31 Dec 2026, Claude (Opus 5.6))

- The app is dev24 with another version number. All unit suites PASS.
- Every live test again, with the newest packages of 31 December (tests/live/known_good.txt; core dev45), through tests/live/lab.sh:
  rules 52, cases 32, cages 50, without plugins 4 and 1; with Claude Code and Codex together: suggest 26, cages 6, branches 16, tasks 36, second opinion 40, browser 18, searches 16; with Gemini CLI too: agents 34. The model is a stand-in in each.
- The first whole run failed for the browser: old browser hosts of the test node were not stopped and shared one spool folder. That was a fault of lab.sh, not of the plugin. Mended, and run twice with browser, branches and cages in one node.
- Not tested: a real model, 3270, the live Cornerman, Windows, macOS, and whether a smaller model can work from HANDOVER.md alone.

## dev26 (31 Dec 2026, Claude (Opus 5.6))

- unit_cases 40 PASS (21 before), with answers recorded from the real plugin. The other suites as in dev25.
- live_cases 45 PASS (32 before): core dev45, cases dev6 (dev25 was tested with dev5). Among them: a promise that runs out while the test waits, one refused by the rule's limit, one kept too late.
- live_suggest: Claude Code and Codex, 13 each, PASS; the model is a stand-in.
- Looked at in the Qt 6 window: What is due with all three parts, a case with a late promise, the form.
- Not tested: more than 50 entries against the real plugin (the second page only with a stand-in service), a deadline that is missed for real, a real model, the live Cornerman, Windows, macOS.

## dev27 (31 Dec 2026, Claude (Opus 5.6))

- unit_brand 30 PASS, new. All unit suites PASS, after one expected sentence was brought up to date (the switch now names brands too).
- The whole live regression (`lab.sh all`), with core dev45, rules dev28, effects dev8, vat dev12, cases dev6, cage dev9, brand dev1, bench dev11, browser dev31:
  rules 52, cases 45, brand 16 (new), suggest 26 without and 26 with the brand plugin, agents 34, cages 50 and 6, branches 16, tasks 36, second opinion 40, browser 18, searches 16, without plugins 5 and 1. No FAIL.
- Among the brand tests: the test person approves a claim on the real page /approvals, and the page and the check follow.
- Looked at in the Qt 6 window: list, book, brief, check with findings.
- Correction to dev26: its live_suggest was 12 of 13 with each agent, not 13. The test counted the tools of dev25.
- Not tested: an agent that uses the brand tools (only that they are there), a real model, the live Cornerman, Windows, macOS.

## dev28 (1 Jan 2027, Claude (Opus 5.6))

- All unit suites PASS; unit_cases 49, unit_decide 48, unit_brand 32.
- The whole live regression (`lab.sh all`), with core dev45, rules dev28, effects dev8, vat dev12, cases dev6, cage dev10, brand dev2, branches dev5, task dev2, bench dev14, browser dev33:
  rules 53, cases 48, brand 16, suggest 30 without and 34 with the brand plugin, agents 34, cages 50 and 6, branches 16, tasks 36, second opinion 40, browser 18, searches 16, without plugins 5 and 1. No FAIL.
- New among them: Claude Code and Codex call brand_guide, brand_brief, brand_check, effects_security and cases_reminders, and are not offered the tools that write. The model is a stand-in.
- Looked at in the Qt 6 window: the reminders, the security question with its example.
- Not tested: a reminder that is late, against the real plugin; more than 50 reminders; a real model; the live Cornerman; Windows; macOS.

## dev29 (1 Jan 2027, Claude (Opus 5.6))

- unit_matters 47 PASS, new. All unit suites PASS. Five breaks made in the code on purpose were each noticed by unit_matters.
- The whole live regression (`lab.sh all`), with core dev45, rules dev28, effects dev8, vat dev12, cases dev6, cage dev11, brand dev2, sheet dev3, grounds dev12, branches dev5, task dev2, bench dev14:
  matters 19 (new), rules 53, cases 48, brand 16, suggest 32, and 38 with brand, sheet and grounds, agents 34, cages 50 and 6, branches 16, tasks 36, second opinion 40, browser 18, searches 16, without plugins 6 and 1. No FAIL.
- Looked at in the Qt 6 window: the list, a sheet, a fact that falls, the form, an argued matter. That found that the form had its needed field where the cursor was not.
- Not tested: an agent that reads a sheet with real contents and answers about it, a suggested sheet from a real model, the live Cornerman, Windows, macOS. The five new tools of cage dev11 are not on the page Cages.
