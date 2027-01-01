# Changelog

## 0.1-dev1 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

First draft: Work, Lessons, Tools; read-only agents; the check before sending; conversations kept on the computer.

## 0.1-dev2 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

An agent may suggest changes to files; the person applies, leaves or undoes them (DeskChanges, CH01-CH12, REQ-00014539).
A new answer is shown from its beginning. The stand-in agent used in tests is in tests/standin.

## 0.1-dev3 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

The side panel said that an agent cannot run commands. Codex, read-only, may run commands that only read. Wording only.

## 0.1-dev4 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

Decisions (DC01-DC12, REQ-00014627): sign-in to the person's Cornerman through Teach dev16; list, try, holes, code as a task.
A running log. A fault while drawing is said and logged; before, the page only stood still. The window fits a small screen:
before, it opened larger than 1280 x 800.

## 0.1-dev5 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

Open questions can be answered in Decisions (AN01-AN09, REQ-00014791). Buttons in a card go on to a second row when they do not fit.

## 0.1-dev6 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

FAULT MENDED, there since dev1: Claude Code and Codex were started with the person's own MCP servers. A tool there that the
person had once allowed could write, so "read-only" was not true. The decision at fault: only the agent's own tools were
limited, and no real agent program was run. Now no server but ours is loaded, and the real programs are part of the tests.
New (AU01-AU12, REQ-00014829): the agent may use the person's lessons and, when switched on, their decisions (Teach dev18).
"Never go here" is a lock for reading with Claude Code and Codex. No agent starts in such a folder.

## 0.1-dev7 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

Reasoning checks with Sleeper Hold, and a second opinion that the person confirms on Cornerman's page (SH01-SH12, REQ-00014887).
FAULT MENDED, there since dev6: Codex sent its first turn before our tools were ready, so an answer in one turn never saw the
lessons or decisions. Codex now waits for them. The decision at fault: the test asked for the tools from the second turn on.
FAULT MENDED, there since dev6: with Cornerman out of reach an agent lost its decisions and nobody was told. Now it is said.

## 0.1-dev8 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

First run with a real model, on Tom's computer. FAULT MENDED, there since dev7: the agent was told that Sleeper Hold checks its
reasoning, through a tool server named "reasoning". Anthropic's safeguards took that for a request for the model's own thinking
and stopped all three hard questions (reasoning_extraction). The hold needs the answer and what it rests on, and now only that
is asked for. The switch is called "Sleeper Hold". A stop by a maker's safeguards is said in words and not shown as an answer.
A second opinion keeps its lines apart, seen with the first real one.

## 0.1-dev9 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

The person chooses the model for Claude Code (Tom: "knock that down to haiku"); before, the app took its maker's default, unsaid.
FAULT MENDED, there since dev7: Haiku told the person to open an address, confirm, and "tell me, and I will send it". It cannot send.
It had followed the reply of opinion.prepare, which says so for other clients. The agent is now told that the app does this.

## 0.1-dev10 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

The month's allowance beside Decisions and Work, from Cornerman's own tool (core dev37), with links to its pages Usage and
Connected programs (AW01-AW09, REQ-00015031). The code of a decision comes with its client file: the agent says where it goes and
the app puts in Cornerman's own text, byte for byte. The words for a used-up allowance are plain now.
FAULT MENDED: the Decisions page said that it was ready an instant before it held the answer.

## 0.1-dev11 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

Sign out runs beside the window and says what happened at Cornerman: ended there too, or not and where the person ends it, with a link
(SO03, SO04, SO06, REQ-00015111). It needs Teach dev19 and core dev37; with an older Teach it says that Cornerman was not told.
MENDED in the tests: tests/live/person.sh of dev10 could not say Allow, and live_decisions.rex had not followed the app. That suite had
not been run for dev10.

## 0.1-dev12 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

FAULT MENDED, there since dev1: Claude Code runs a message that its maker's safeguards flag again, on another model unless told not to. In the
first real run 0.17 of 0.64 USD went to Opus 5 and the app named Opus 5.5 only; Tom's cost page showed it. Now a chosen model stays
(switchModelsOnFlag false, for this run only), a change under "its own default" is a step, and the cost is given for each model (MC01-MC08, REQ-00015191).

## 0.1-dev13 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

A change of model stands beside the answer. In dev12 it was only a step, and the steps are folded away when the answer comes. Seen in the window.

## 0.1-dev14 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

Answers that must stay, on the page of a decision: keep one after a try, see which the rules no longer give, take one away (rules plugin dev12;
KA01-KA08, REQ-00015327). A second opinion: the card shows the question that will be asked, and a provider outside the zone book is said when it is
prepared (core dev38, KA09). MENDED: for an instant after a sign-out the page had the end and not yet what became of the access at Cornerman.

## 0.1-dev15 (2026-12-25, Claude (Opus 5.6); architecture Tom Dyer)

Thought branches (BW01-BW11, REQ-00015413): the page Branches and a switch in Work. Beside an answer stands which book the
agent used. With core dev39 the agent prepares a second opinion with confirmBy client, so the core's reply no longer tells it
to give an address and to send: the prompt need not argue with it. An older core works as before.
The switch test knew only Claude Code 2.1.346. Version 2.1.358 starts on its own newer Opus whatever its settings file says,
so the refusing stand-in was never asked. The test refuses on both now; the app needed no change.

## 0.1-dev16 (2026-12-25, Claude (Opus 5.6); architecture Tom Dyer)

The web browser of Cornerman as a switch in Work, and what waits for the person's yes or no (WB01-WB10, REQ-00015483).
On the right, "Never go here" stands above the switches now: with all of them on, their explanations had pushed it out of
the window (since dev15 at the latest). The explanations are shorter.

## 0.1-dev17 (2026-12-26, Claude (Opus 5.6); architecture Tom Dyer)

Testable jobs: the page Tasks, a switch in Work, and Cornerman's verdicts beside the answer (TP01-TP11, REQ-00015759).
"Before it is sent" stands above the switches too. The switches and their words are what grows.
Found before publishing: a new method was called as one of the class under it, and every answer of an agent was lost. The live tests
of tasks passed all the same, because they did not look at the answer; the window showed it. They look at it now, and unit_names finds such
methods in general.

## 0.1-dev18 (2026-12-27, Claude (Opus 5.6); architecture Tom Dyer)

Beside an answer stands which searches held a figure that nothing had given the agent (SG01-SG10, REQ-00015801; DeskSearches.cls).
Figures are read by SearchRecord.cls of oorexx_browser dev18 (browser chat), used as it is.
FAULT MENDED, there since dev1: Codex was offered its maker's own web search, whatever the switch "Web browser" said. The
decision at fault: Claude Code was given a list of tools, and for Codex only its servers were looked at. It is switched off now.
FAULT MENDED, there since dev4: two questions to Cornerman at the same moment could wait for each other for ever, and the page stayed
at "Asking..." (DeskStart.cls). It is the nine failures of unit_service that dev6 could not explain. ooRexx's "address ... with input"
lets a program inherit the pipes of another one that starts at the same moment, so neither sees the end of its input.
`rexx tests/unit_starts.rex PLAIN` shows it with ooRexx alone.

## 0.1-dev19 (2026-12-27, Claude (Opus 5.6); architecture Tom Dyer)

Gemini CLI is started with its maker's own web search and page reader switched off, as Codex is since dev18 (gemini-no-web.toml, a rule
of Gemini CLI's own policy engine). The rule adds to the person's own rules. A central policy of a company comes before it.

## 0.1-dev20 (2026-12-27, Claude (Opus 5.6); architecture Tom Dyer)

- Tasks: "Show the tests" shows the driver of a test whole. dev19 with task dev2 left it out, so not all of a test was seen there.
- Tasks: each step names its language and platform, the bench's own caution stands with the tests, and a pass for IBM i or AIX says what it means.
- Work: when a site answers with an error, such as 404, the steps say so (browser dev21).
DV01-DV08, REQ-00016097.

## 0.1-dev21 (2026-12-28, Claude (Opus 5.6); architecture and rules Tom Dyer)

- Every "signal on" handler announces what it took: place, rc, sigl, condition and number of the error, in desktop.log (DeskFault.cls).
  More than half of them had been silent since the first versions.
- FAULT MENDED: a fault of the app was logged with the text of the error, and that text can hold what the person typed. Now the number is
  logged, not the text. DeskLog.cls had promised this from the start.
- No "+ 0" any more (one line). tests/unit_rules.rex holds the source against these rules and Boston Crab's pitfalls at every run.
SH01-SH07, REQ-00016373.

## 0.1-dev22 (2026-12-29, Claude (Opus 5.6); architecture and rules Tom Dyer)

- Decisions has four parts for each decision: Try it, Rules, Holes, Release. New are Rules (DeskRules.cls: see, change, add, take away) and
  Release (check, dev, live, prod, back, what will change, what data protection asks).
- Reviews of decisions about people: the list, what is late, closing one by the person.
- VAT and effects (DeskReady.cls): seven questions of the plugins vat and effects, with a form or an example, and the answer in words.
- An agent can suggest a rule or a decision (DeskPut.cls). It gets reading tools only; the person puts it in.
- A switch "VAT and effects" for each conversation, off at first.
- Pressing Decisions again leads back to the list. The page stays where it is when a question opens inside it.
- What the pages share for reading answers is in DeskReader.cls.
- The effect models are ChatGPT's; the plugins rules, effects and vat are the rules chat's (Claude). None was changed.
DR01-DR12, REQ-00016653. The Steel Cage page is not here: it waits for the plugin of the lane steel-cage (REQ-00016639, REQ-00016649).

## 0.1-dev23 (2026-12-29, Claude (Opus 5.6); architecture and rules Tom Dyer)

- Cases (DeskCases.cls): complaints, referrals and other cases, with the plugin cases of the effects chat (the model is ChatGPT's).
- An agent can suggest a policy with @@POLICY, and with the switch "VAT, effects, cases" look at cases. It gets no tool that changes one.
KC01-KC10, REQ-00016825.

## 0.1-dev24 (2026-12-29, Claude (Opus 5.6); architecture and rules Tom Dyer)

- Cages (DeskCages.cls): Steel Cage in the desktop, with a drawn board and terminals (DeskPage.cls: BOARD, SCREEN). The plugin is the steel-cage chat's (Claude);
  the machines are Muse's, Claude's and ChatGPT's. None was changed.
- A switch "Steel Cage" for each conversation, off at first.
- A plugin that is there but does not answer at the moment is said so, and not taken for a missing one.
- Cases: "there are more" of cases dev2 is not shown, because it can tell of a case that the role may not see.
DG01-DG12, REQ-00016983.

## 0.1-dev25 (2026-12-31, Claude (Opus 5.6); architecture and rules Tom Dyer)

The app itself is that of dev24. New is what the next person at the keyboard needs:
- HANDOVER.md: three days of work, with rules, commands, traps, and two pages designed (deadlines and promises; Brand).
- tests/live/lab.sh: one command for the test node, the live tests, the window, the kit and the submission. It takes the newest plugins by itself. Before, this was some twenty loose scripts that were in no package.
- The test node takes any plugin, in the core or in a host of its own, and the engines that the bench names itself.
- Recorded answers of cases dev5 (deadlines, promises) and brand dev1.

## 0.1-dev26 (2026-12-31, Claude (Opus 5.6); architecture and rules Tom Dyer)

Deadlines and promises in Cases (DL01-DL10, REQ-00018159), as designed in HANDOVER.md:
- "What is due": late, today, later, over all cases that the role may see.
- An open case shows its deadlines and promises. A promise can be made, kept, moved, and cancelled (asked first).
- Not in the design, added: a case that ends while a promise is open says so.
- An agent may read cases.due and cases.reminders. It cannot promise or settle.

## 0.1-dev27 (2026-12-31, Claude (Opus 5.6); architecture and rules Tom Dyer)

- Brands (DeskBrand.cls, BD01-BD09, REQ-00018183), reached from Decisions: the book of a brand, a check of a text against it, the brief for an occasion.
  The plugin is by Claude (Fable 5.2), lane brand-book, and is not changed. A claim is approved on Cornerman's page only.
- Differs from the seal in one point: the agent prepares a new brand as text and the person puts it in on Cornerman's page. The app has no way to put it in.
- A channel that the brand does not have is said, and the result is then not green: the plugin checks neither length nor fixed line for it and does not say so.
- live_suggest expected fourteen reading tools; dev26 had made them sixteen. The number in the test was old, the app was right.

## 0.1-dev28 (2027-01-01, Claude (Opus 5.6); architecture and rules Tom Dyer)

RS01-RS08, REQ-00018577:
- Cases, What is due: "Tell these people", from cases.reminders. The person presses "I have told them"; the app tells nobody.
- Ready questions: "May this go ahead, or should somebody look first?" (effects.security), with a card for each action.
- Brands: with brand dev2 the plugin's own words on channels are shown.
Mended:
- The steps of an agent that uses a brand had no plain words (the name brand_ was not turned into brand.). dev27 named the use of the brand tools as not tested; this was behind it.
- A suggestion that is put in showed its half result for a moment, because "asking" was cleared before the answer was taken in. Since dev22. No double writing was seen or could be provoked.
- The list of ready questions said that you write no rules for them. For contracts and for security you send your own.
- lab.sh counted a test that broke off as passed when no line said FAIL. Each test now has to reach its last line. The results of dev25 to dev27 were looked at again in their logs as far as they still stood; no broken-off run was among them.

## 0.1-dev29 (2027-01-01, Claude (Opus 5.6); architecture and rules Tom Dyer)

Matters (DeskMatters.cls, MS01-MS10, REQ-00018661), reached from Decisions:
- The matter sheet (plugin sheet): facts, decisions, what each needs. The person says that a fact holds or not, and who said so; the page names what falls and what stands again.
- Matters that were argued (plugin grounds), to read only. Tom Dyer's ruling of 31 December 2026 says which plugin is for what.
- An agent reads both, may weigh, revise and compare, and suggests a new sheet as a card (@@MATTER); the person puts it in.
- The switch for these tools is named "Cases, matters, VAT, more". Where it is on already, an agent can now read the kept matters too.
