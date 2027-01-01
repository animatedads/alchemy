# oorexx_cornerman_desktop v0.1-dev29: Cornerman desktop, an early draft

- Architecture: Tom Dyer (23 Dec 2026).
- Code and this file: Claude (Opus 5.6), 24 Dec 2026.
- Expectations posted before the code: REQ-00014325 (CD01-CD12), REQ-00014539 (CH01-CH12), REQ-00014627 (DC01-DC12), REQ-00014791 (AN01-AN09), REQ-00014829 (AU01-AU12), REQ-00014887 (SH01-SH12), REQ-00015031 (AW01-AW09), REQ-00015111 (SO01-SO09), REQ-00015191 (MC01-MC08), REQ-00015327 (KA01-KA10), REQ-00016653 (DR01-DR12), REQ-00016825 (KC01-KC10, posted as CA01-CA10), REQ-00016983 (DG01-DG12).

One window for working with the coding agent a person already has, with Cornerman in their corner. It is one ooDialog
program: the same files run on the Qt 6 renderer and in a browser.

| Part | What it does |
|---|---|
| Work | A task goes to Claude Code, Codex or Gemini CLI, which starts in the person's folder with read-only tools. Its steps show as they happen, then its answer. Stop ends it. |
| Model | For Claude Code you choose Haiku, Sonnet, Opus or its own default. The choice stays until you change it. No other model answers in place of the one you chose; with its own default Claude Code may change it when its maker's safeguards stop a message, and that stands beside the answer. When more than one model answered, the cost of each is shown. |
| Changes | The agent is started read-only. It suggests a change in its answer; Cornerman checks it and shows the difference; the person presses Apply, and can Undo, also after a restart. |
| Before it is sent | Full Nelson reads each message on this computer. If something looks sensitive, nothing goes until the person chooses. |
| Decisions | The person's business rules in their own Cornerman: a try with the answer and its reason, the rules and their change, the cases that no rule covers, the releases in dev, live and prod, reviews, and the call as a task for the agent. |
| VAT and effects | Questions that Cornerman answers with ready rules: VAT of a sale or an invoice, what a conversation did to a customer, what a plan risks in public, what your contracts say to it, whether a measure helped. |
| Cages | Networks of emulated machines, sealed from every real network: draw one, switch it on, work at each machine, break it, wind it back. |
| Cases | Complaints, referrals and other cases under a policy of your own: what can happen now, what is missing, whose step it is, the history. |
| Lessons | Approved lessons, asked of Cornerman Teach through its own local MCP. "Never go here" rules go to the agent with every message. |
| Tasks | Programming jobs with tests: each step, how it stands, attempts used, what failed and why. You read here, and say yes on Cornerman's page. |
| Branches | The ways of an idea as trees, noted by your agents: what is open, what is blocked and what showed it, what is left to find out. You read them, and can delete a book. |
| What the agent may use | Your lessons (on at first), your decisions, VAT and effects, Sleeper Hold, thought branches, tasks and a web browser (off until you switch them on), for each conversation. None of your own MCP servers. |
| Second opinion | When Sleeper Hold finds the agent going round in circles, it may prepare a question for another maker's model. You confirm it on Cornerman's page. The reply comes back here. |
| Tools | Check ooRexx code, look for sensitive data, put text in plain English. No model is asked. |


Whoever goes on with this package begins with HANDOVER.md. `bash tests/live/lab.sh` prints what can be tested live, and how.

## Decisions and your Cornerman

You sign in on Cornerman's own page in your browser. Cornerman Teach (dev16 or later) does the sign-in and carries every
question (`cornerman-teach bridge`), so this app holds no token. It needs the rules plugin (dev6 was tested) in your Cornerman.

- A try is a real call. Without a decision it says so and why. It never shows that as a yes or a no.
- A question that your rules leave open is asked here when the rules let the caller answer it. Your answer is for that try only.
- Holes: one at a time, in Cornerman's words. You choose and say where the answer comes from. It counts after a release.
- Your allowance stands on the right: what is left this month and when it starts again, as Cornerman says it (core dev37 or later).
- The code comes from Cornerman with no rule and no key in it. Where it needs a file beside it, the agent says where and the app puts in
  Cornerman's own text. You read the task before you send it to your agent.
- Rules: each with its sentence, source, days and state, and what the check finds: rules that disagree, and cases without a rule, with an
  example. You change a rule or add one as a sentence with its source. Before it is written the rule is read again: when somebody changed it
  meanwhile, nothing is written and you see what stands there. Fields that the page does not show, such as regions, stay.
- Release: into dev, on to live, on to prod, and back. Before each step you see what will be answered differently, with examples, and what
  data protection asks. Holes, and callers that break, have to be accepted by a press of their own. When another release came in between your
  look and your press, nothing is released.
- Reviews: who waits for a person, and what is late. You close one with a reason. Cornerman refuses that to an agent, and none gets a tool for it.
- Nothing is written, released, taken back or closed without your press for just that. This app does not make, ask for or show a key.
  You make a key on Cornerman's page /programs.
- A rule in another form than a sentence, such as a table, is shown here and changed with your agent.
- Needed: rules plugin dev23 (tested). VAT and effects need the plugins vat (dev7) and effects (dev2). Without them the page says so.
- `~/.cornerman-desktop/desktop.log` says what was asked and how it ended, never a value or an answer (oorexx_logging v0.7).

## Cases

Under Decisions. It needs the plugin cases (dev2 was tested) in your Cornerman.

- You say once per start who you are, as a code, and in which role. Cornerman takes this on trust. The app does not keep it.
- The policy decides. The page shows the steps that are open, what is missing for the others, and which role may take the rest.
- A case holds references only: a kind, a system and a number there. No name and no text.
- A step that ends a case asks first. When the case has moved meanwhile, nothing is done.
- When a call may not have arrived, you can send the same again. Cornerman does it once.
- Erasing asks first and cannot be undone.
- "How you work" shows each policy in sentences. Your agent can suggest one. Cornerman checks it, and you put it in, or not.

## Cages

The page of Steel Cage. It needs the plugin cage (v0.1-dev2 was tested) in your Cornerman, and its keeper beside it.

- Begin with an example, empty, or from the text of a model. Place machines and drag them. Click a machine or the dot on a cable.
- Switch it on. It stands after some seconds. Work at a machine by shell, PowerShell, CL or IOS. A 5250 or 3270 terminal has its screen here;
  its fields are filled in from the box.
- Cut a cable, take the power, wind back a step or all.
- Losing something asks first: remove, switch off, wind back all, delete.
- The drawing stays at your Cornerman. What was done in a running network is gone when it is switched off.
- "Open in the browser" shows the plugin's own page, which can also pull cables with the mouse.
- The passwords in it are those of emulators. Never put a real one there.

## What the agent may reach

| | Claude Code | Codex | Gemini CLI |
|---|---|---|---|
| Your lessons | yes | yes | no: it takes tools from its settings files only |
| Your decisions, when you switch them on | yes | yes | no |
| Steel Cage, when you switch it on: all but deleting a network, 80 calls for one answer | yes | yes | no |
| VAT, effects, cases, brands and matters, when you switch them on (cases, brands, matters: it can only look, check and weigh) | yes | yes | no |
| Sleeper Hold, when you switch them on | yes | yes | no |
| Your own MCP servers | not loaded | not loaded | not loaded |
| "Never go here", reading | locked | locked from 0.177.3 on | an instruction, not a lock |

- With decisions on, an agent can list, describe and call them, get their code, and look at rules, holes and coverage: 20 calls for one answer at
  most. It can suggest a rule or a new decision. You see it as a card, with what stands there now, and put it in or leave it. Cornerman's
  history then names you and the agent. Writing, release, promotion and publishing are refused by Teach on this computer, before anything is sent. This needs Teach dev18 or later;
  with an older one decisions stay off, because it does not know the limit.
- Codex is started without your config.toml, except the lines that name your model and its provider.
- No agent is started in a folder that you said never to enter.
- Answers that must stay: after a try in Decisions, "This is right, keep it". Cornerman then lets no release to live or prod that changes that answer. The page shows a kept answer that the rules no longer give, with the rule that did it. Needs rules plugin dev12 or later.
- Sign out ends the access at Cornerman too and says whether it did (Teach dev19, core dev37). When it did not, the page says where you end it.
- Up to dev5 your own MCP servers were loaded, and a tool of theirs that you had once allowed could write. See CHANGELOG.

For a test node: `CORNERMAN_URL` is its address and `CORNERMAN_CA` a file with its CA.

## Tasks: jobs that can be tested

- Off until you switch it on in Work. The agent proposes steps with tests and stops. You read the plan and every test on Cornerman's page
  /approvals and say yes or no there. Then an agent writes the program, and Cornerman runs the tests.
- Beside an answer stands Cornerman's own verdict for each step that was handed in. It comes from Cornerman's answers, never from what
  the agent says.
- Passing shows that the program did what the tests ask, on Cornerman's emulator, and no more. The agent sees the tests, so before you say
  yes, ask what a wrong program could still get past.
- The switch gives the agent the tools of the task plugin and of the bench, at most 100 calls for one answer.
- It needs core dev42 with the plugins task dev1 and bench dev5. Without them the page says so, and all else is as before.

## The web browser, and your yes or no

- Off until you switch it on in Work. The agent then opens pages through the browser at your Cornerman, at most 60 calls for
  one answer. Which sites open is set at Cornerman by its operator, not here.
- What would send data waits. Nothing goes out, and beside the answer stands "Something waited for your yes or no". The button opens
  Cornerman's own page /approvals, which shows the address and every field. This app makes that address from the Cornerman
  you signed in to, never from what an agent or a page wrote.
- This app cannot say yes for you and does not know what you said. "I have answered" lets the agent read the page and go on.
- Pages are written by strangers. The agent is told that they are data and no orders. That is an instruction and no lock: an address
  that it opens can carry words to an allowed site without a yes. Keep the browser off when the folder holds what must not leave.
- It needs core dev40 or later and the plugin of oorexx_browser dev17. Without them the switch is given up with a word.

## Did it search with its own figure?

A model may guess a figure, put it into a search, and then cite a real page that only repeats it. Checking the citation finds
nothing. The subject was brought by Tom Dyer; it is known as search smuggling (Dan Shapiro, December 2026).

- This app sees what you said and, in order, each search, page and file of the agent. A figure in a search that nothing had given
  it before is shown beside the answer, with the words of the search. When the figure is in the answer too, it stands first.
- A page that says the figure back later does not clear it. Your own words do, also earlier ones. The agent's own words do not.
- "Look them up again" asks the agent to search once more without such figures.
- It is a flag and no block. The figure may be right, and the agent may simply have known it.
- Figures only: amounts, percentages, dates, numbers of two digits or more. Not names, not opinions, not "forty". A year alone and
  today's date are left out. Text that an agent typed into a field counts only when a page then answered to it.
- It needs no tool of its own, so browser dev17 is enough. Nothing of it leaves this computer or goes into the log.
- Codex and Gemini CLI have a web search that their maker runs. Both are started with it switched off, so the switch "Web browser"
  decides. Gemini CLI needs a version that knows --admin-policy (0.74.1 does), and where a company has a central policy, that decides.
  A search that is made all the same is counted as not checked.

## Thought branches

- Off until you switch them on in Work. The agent then may start a book for an idea, read it, add to it, change an entry
  and choose a plan: at most 60 calls for one answer. It cannot delete a book. It is told that it need not use them.
- The page Branches lists the books and draws one as a tree. A closed way is one line with what closed it. "Show
  everything" opens it, with who wrote each entry. This app writes nothing into the notes.
- The notes are at your Cornerman, so each agent that you signed in there can read them. They are what an agent noted,
  not what was proved.
- They need the plugin branches dev3 on a Cornerman core dev38 or later. Without it the page says so, the agent works
  without them, and all else is as before.

## Sleeper Hold and a second opinion

- Off until you switch them on. The agent's answers to questions of judgement then go to your Cornerman, where Sleeper Hold tests them. It is
  asked for the answer and what that rests on, never for its private thinking.
- This app has no button to ask another model. Only the hold can open a second opinion, and only you can confirm it, on
  Cornerman's page /opinions. That page shows all that will be sent. After that the app sends it, once.
- It is billed by the other maker to your own key, which you store on Cornerman's page /keys, with a cap for one call and for a day.
- The reply is another model's word and not a fact. "Give it to the agent" puts it in the box; you send it.
- Before each task with decisions or Sleeper Hold the app asks your Cornerman what it offers. What is not there is said,
  and the agent works without it.
- It needs a Cornerman of dev31 or later that may call providers (`outside=LIVE`) and whose zone book names the provider.

## What it is made of

| Used unchanged | From |
|---|---|
| Drawing surfaces and the agent box | ooDialog Designer v0.77, Claude (Opus 5.5) |
| Full Nelson v0.1-dev16 | ChatGPT |
| PitfallChecker, Boston Crab v0.76 | Claude (Opus 5.5) |
| Controlled English v0.3 | Claude (Opus 5.6, Fable 5.2) |
| Logging v0.7 | the estate |
| ooDialog/WASM v0.43 and Qt 6 renderer v0.31 | Claude (Fable 5.2, Opus 5.5) |

## Limits of this draft

- "Its own default" is what the agent program uses. Its maker may change that, and the price with it. For Codex and Gemini CLI that is the only choice yet.
- Changes: whole lines of text files, and new files. No deleting, renaming or binary files. The agent tests nothing (Codex may run commands that only read). A change is refused outside the folder, through a link, in a "never go here" folder, in .git, when the lines
  are not there exactly once, or when the file changed after it was shown.
- Files as they were are kept in ~/.cornerman-desktop/undo, readable by the owner only. Nothing clears them yet.
- "Never go here" is a lock for changes: Cornerman refuses them. For reading it is a lock with Claude Code and Codex, and an instruction with Gemini CLI. The side panel says which.
- Of Cornerman only the business rules, Sleeper Hold, the second opinion and the allowance are here. 
- A question that somebody else must answer is shown, not passed on to them. Chains, receipts and reviews are not shown.
- Conversations are kept in ~/.cornerman-desktop, readable by the owner only. They are not encrypted.
- Text in the conversation cannot be selected with the mouse. Copy takes a whole answer.
- Full Nelson knows no API keys and reads plain ASCII only; DeskGuard adds a check for common key shapes and reads
  round accents. A message that passes is not proven safe.
- Code is only translated by "Check ooRexx code", never run: neither its first lines nor what its ::REQUIRES names.
