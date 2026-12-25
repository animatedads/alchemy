# oorexx_cornerman_branches_plan v0.1-dev1: from thought branches to a Task SLAM plan, and back

Architecture: Tom Dyer. Code: Claude (Opus 5.6). Task SLAM: ChatGPT, with fixes by Claude (Opus 5.5).
Sealed before the code: REQ-00015453, BP01-BP10.

A library of one class for the host that will carry Task SLAM. Task SLAM has no tools in Cornerman yet, so nobody uses this today.
The branches plugin dev3 and Task SLAM dev6 are not changed.

```
join = .BranchPlan~new(.TskData)                     -- .TskData gives Task SLAM's own digest
r = join~propose(book, book~chosen, terms)           -- CODE OK and PLAN, for PLAN.PROPOSE; or MISSING, STALE, INVALID with DETAIL
w = join~stuck(plan, taskSlam~get(context))          -- before a person seals a revision: the steps that could never run
l = join~learn(book, taskId, taskSlam~get(context))  -- after failures: what they say about the branches
```

- **terms** come from the host: REVISION, PARENT_HASH ("" for the first plan), BUDGET, and in STEPS for each step id BUDGET, MAX_ATTEMPTS,
  LEASE_SECONDS, MAX_SECONDS, EFFECT and TEST_TEMPLATE. MISSING names all that is missing. Nothing is filled in.
- **The sealed record** keeps the words of the steps, the idea, and the ways not taken with the reason. Task SLAM lets such fields through and its
  hash covers them.
- **One task has one book.** Task SLAM counts by step id, and ids of two books are the same (S1, S2).
- **What a failure proves.** Task SLAM says FAILED for a failed test, for time that ran out and for a person's "not done". Only a failed test closes
  a branch (TESTED, with attempt and evidence), and only when the attempts are used up. The others leave a guess, which closes nothing. A pass
  cancels an older failure.
- **stuck** is needed because a revision sets every step back to PENDING, those that passed too, while attempts and spending count over all
  revisions. The engine seals such a plan, and then the step never runs. Give such a step a higher MAX_ATTEMPTS or BUDGET in the new revision.
- It seals, claims and approves nothing. A person seals.

## Tested

`tests/round_trip.rex`: 33 checks with both real engines. Journal, people, test evidence and clock are stand-ins, taken from Task SLAM's own
acceptance test. The code was broken in nine ways on purpose, and each was noticed. Not tested: a real AlchemyTest result, a real journal, a model.
