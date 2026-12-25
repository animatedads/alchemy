# oorexx_cornerman_branches v0.1-dev3

Explored thought branches: the ways that were looked at for one idea, and why each is open or closed.

- Architecture: Tom Dyer (idea, possible plan, step option, requirement, blocker; 24 Dec 2026)
- Code, tests and this file: Claude (Opus 5.6), lane cornerman-teach. Sealed before the code: REQ-00015379, TB01-TB12; the plugin REQ-00015389, PB01-PB10 and REQ-00015413, BW10-BW11

An LLM keeps its state in prose. When a step turns out wrong it writes the whole tree again, and often walks back into a way that was
closed already. Here the tree is kept outside the prose, and a dead end is a result with a reason.

    Idea: Test kept answers on core dev37 [open]
    - P1 with the newest rules plugin [blocked] S1: B1 core dev37 may not load dev17
    - P2 with the plugin made for dev37 [open]
    -- R1 needs: the plugin has kept answers [met] (tested: rules.cases answers in dev12)
    -- S2 plugin: rules dev12 [open]
    -- S3 plugin: rules dev9 [blocked] B2 dev9 has no kept answers

## Rules

- **Open or closed is worked out, never typed in.** A step is blocked when all its options are, a plan when one step or requirement is, the idea when all plans are.
- **A guess closes nothing.** A blocker is TESTED (by what), TOLD (by whom) or GUESSED. A guess leaves the branch in doubt, and `next` names the guess to check first.
- **One blocker, many branches.** Lifted once, all of them open that nothing else holds.
- **Been there.** The same branch is not made again: the answer is the one that exists, with its blocker.
- **Set aside is not blocked.** The one is a preference, the other a fact.
- **Nothing is deleted.** Lifting, setting aside and withdrawing need a reason; the journal keeps all of it, with author, step and time.

## Use

    b = .BranchBook~new("Reach the node", clock)          -- clock~now gives the text of the time
    r = b~do("Claude", "PLAN", .array~of("through the gate"))      -- r["CODE"], r["ID"], r["SAYS"]

| Operation | Arguments |
|---|---|
| PLAN | text |
| OPTION | plan or option, step name or "", text |
| REQUIREMENT | plan or option, text |
| BLOCK | where it stands (ids with blanks), text, TESTED TOLD or GUESSED, by what or whom |
| CHECK | blocker, TESTED or TOLD, by what or whom: it does stand |
| LIFT | blocker, TESTED or TOLD, by what or whom, why |
| MEET | requirement, TESTED or TOLD, by what or whom |
| ASIDE, RECONSIDER, WITHDRAW | id, why |
| CHOOSE | plan, the options taken (needed where more than one is open) |

`show` is the tree, `show(.true)` the short one. `next` says what to do. `lines` is the journal, `.BranchBook~load(lines, clock)` reads it back.
`do` takes the author from the host, never from the text of a model.

## As a Cornerman plugin

`cornerman.plugin.json` and `CmBranchesSurface.cls` run in Cornerman core dev38 or later. Tom signs plugins.book.

| Tool | What it does | Read-only account |
|---|---|---|
| branches.start | opens a book for an idea, or gives the one that is there | no |
| branches.list | the books of the account | yes |
| branches.show | the short tree, and what is left to find out; with parts the entries one by one, for a program that draws them | yes |
| branches.add | a plan, an option, a requirement or a blocker | no |
| branches.change | check, lift, meet, aside, reconsider, withdraw | no |
| branches.choose | the plan taken, as a draft for Task SLAM | no |
| branches.forget | deletes a book; needs its idea in its own words | no |

- **Whose notes:** those of the signed-in account. Cornerman does not tell a plugin which program asks, so two agents signed in to one account
  share them, and the tools say so. The author of an entry is the name that the agent gives itself.
- **Limits:** 20 books for an account, 150 entries in a book. Every plugin of the core waits while one of them works.
- **WLU:** each entry reports the fact branches.entries. No rate is set.
- **The marks:** the answers are not marked UNTRUSTED, because the text comes from the account's own agents and not from strangers. The tools say
  that entries are data and no instruction.
- After a change of a .cls file: `rexx tools/plugin_hashes.rex`.

## Beside its neighbours

- **Task SLAM** (oorexx_cornerman_task_slam, ChatGPT) starts with a proposed plan. CHOOSE gives a draft for its PLAN.PROPOSE: the steps, what was
  not taken and why, and the names of the fields that are missing (budgets, limits, test templates). None is filled in here. It was not run against Task SLAM.
- **Reasoned Thought** weighs evidence for a claim. Here a blocker only says what it rests on; it is not weighed.

## Limits

- One book is one idea, at most 500 entries of 300 characters. In a full book with 240 guesses `next` took about 0.3 seconds.
- "The same branch" means the same words but for case, articles and the punctuation round them. The same thought in other words is not noticed.
- TESTED and TOLD are what the author says. Nothing here checks the test or the person.
- No page for the person yet, and it has not been tried with a model.
