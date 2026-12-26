# oorexx_cornerman_task v0.1-dev1

Task SLAM as a Cornerman plugin. A programming job becomes a plan with tests. A person seals it, an agent does the work, and
Cornerman runs the tests on Cornerman Bench and says whether the work passed. No agent gives a verdict.

- Architecture: Tom Dyer (26 December 2026: "converting programming jobs from an essay writing competition to a testable job")
- Engine: Task SLAM, ChatGPT (`oorexx_cornerman_task_slam` v0.1-dev6, used unchanged). C interpreter: ChatGPT
- The bench and `BranchPlan` (`oorexx_cornerman_branches_plan`): Claude (Opus 5.6), used unchanged
- This plugin, its tests and this file: Claude (Opus 5.6), Cornerman chat, lane `sleeper-hold`
- Sealed before the code: REQ-00015541 (TK01-TK20) and REQ-00015547 (TK21, TK22), in `tests/`

## What a passed step proves

That the program which was handed in passed the tests which the person sealed, on our emulator, without undefined behaviour on the way.
It proves no more:

- **Whoever writes the program sees the tests.** A program can be written to fit them alone. The person should read the tests at
  /approvals and ask what a wrong program could still get past.
- The tests are proposed by an agent. Good tests are the work of the plan, and the seal is the moment to ask for better ones.
- The emulator's language is a part of the real one. The bench's own cautions stand in the plan.
- Nothing here looks at style, speed or security.

## The way of a job

1. `task.propose` with the plan as one JSON text. Nothing can be worked on yet.
2. The person opens /approvals, reads every step and every test, and says yes or no. No tool can. A plan that was changed after
   it was shown is not sealed by the old page. After a no, exactly the same plan is not taken again.
3. `task.claim` gives an attempt, a fence and the tests of a step whose earlier steps have passed. An attempt lasts 60 minutes.
4. `task.submit` with the whole program. Cornerman runs all tests of the step at one time and answers `PASSED` or `FAILED`, with the
   first line that differs or the rule of the language that was broken.
5. After the last attempt the step is closed. The answer has the words for a TESTED blocker in the thought branches. A new plan for the
   same task names the old one as its parent and needs the person's yes again. All its steps are to be passed again.

`task.list` and `task.show` read. `task.check` asks for a verdict that the bench could not give at the time.

```
{"title": "Sort and add", "scope": "A small tool that sorts numbers and says their sum.",
 "steps": [{"id": "S1", "engine": "c", "attempts": 3,
            "text": "Read a count, then that many whole numbers. Print them in rising order, then the word sum and the sum.",
            "tests": [{"input": "4\n9\n-2\n7\n1\n", "expect": "-2\n1\n7\n9\nsum 15"}, {"input": "0\n", "expect": "sum 0"}]},
           {"id": "S2", "engine": "c", "after": ["S1"], "text": "Print done and end with 3.",
            "tests": [{"expect": "done", "exit": 3}]}],
 "not_taken": [{"id": "P2", "text": "Call the sort command", "state": "set aside", "why": "the tool must stand alone"}]}
```

`id`, `text`, `after` and `not_taken` are as `branches.choose` gives them. At most 10 steps, 10 tests for one step, 40 in all, 3500
characters in an input or an expected output: the page can show that much whole.

## The verdict

- Output is compared byte for byte, except newlines at its very end. `exit` is the value of main, 0 if left out.
- **Undefined behaviour is a failure also when the output is right.** So is a program that has not ended within the steps that the
  bench's operator allows (20,000 unless the operator says otherwise). The answer says so; a long job needs a higher limit there.
- **A gap of our emulator never counts against a program.** Only a refusal whose code names a fault of the program (`UB_...`,
  `USE_AFTER_FREE` and the like, `TaskJudge.cls`, FAULTS) is a failure. Any other gives `not judged`, with the line. Nothing is
  recorded, and the attempt goes on. The C interpreter has `scanf` from v0.18. With
  an older one, such as the v0.14 that the bench's own tests use, read with `getchar` or `fgets`.
- When the bench does not answer, the program is kept, and `task.check` gets the verdict later. Tests that are done stay done, and
  nothing runs twice for it. That is also the way when a step has more tests than the sessions that the bench's operator allows (10
  unless the operator says otherwise, with those that the person has open).
- One case costs the attempt although the program did nothing wrong: the bench did not answer at `task.submit`, and finds at
  `task.check` that it cannot run the program. The engine has no other way out. The answer says that this was the reason.

## The record

Each event is one entry in the plugin's store: its number, the mark of the entry before, and the core's mark (`context~seal`) over all of
it. A changed, missing or foreign entry stops every tool for that task, and nothing is written to it. A digest of each event
stands in the core's own journal too. What this does not show: that all entries of a task, with their count and marks, were put back
together to an earlier state, as restoring a snapshot does.

The engine asks for the form of an ALCHEMYTEST result (`alchemytest.testbox.result/1`). The verdict is written in that form, and its
field JUDGE says `cornerman bench`: it did not come from ALCHEMYTEST.

The record belongs to the account. It is erased with the account and goes along when the account moves (Cornerman dev42). There is no
tool to delete one task; an account keeps at most 50.

## Cost

The bench's steps (`bench.steps`) are charged to the person's one request, once for each run. Proposing, sealing, claiming and
reading run nothing. A meter `task.verdicts` counts verdicts; it costs nothing unless the WLU book rates it. The LLM's own work is the
person's own account and is not counted here.

## To run it

Cornerman dev42 or later, with this plugin (`plugin/task`, CORE_MI) and `bench` (OWN_MI) in the signed plugins.book. On the core's
REXX_PATH: `oorexx_cornerman_task_slam_v0.1-dev6` and `oorexx_cornerman_branches_plan_v0.1-dev1`. The engine takes SHA-256 only from the
estate's OpenSSL; on a node that runs on the ooRexx fallback, tasks answer that they cannot be kept.

`tools/make_manifest.rex` writes the manifest. `sh tests/run_tests.sh` runs all 22 expectations with Cornerman, the bench in its own
process and the C interpreter. The places are in the bench's process there; a node uses µMIs.

## Not in this version

- A real LLM has not used it yet: a stand-in took its place.
- Steps whose work is not one program with input and output, such as a change to a large code base.
- The thought branches are not read or written by themselves. The agent carries the draft over, until the branches plugin exports a book.
- Tests that the agent does not see, tests with faults put in (a malloc that fails), a limit in WLU for one task.
