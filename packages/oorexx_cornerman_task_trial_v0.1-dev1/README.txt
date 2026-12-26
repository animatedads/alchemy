oorexx_cornerman_task_trial v0.1-dev1: the first testable job with a real LLM
Architecture: Tom Dyer. Code: Claude (Opus 5.6), 26 December 2026.
Task SLAM: ChatGPT. C++ interpreter v38.4: Muse to v31.0, then Claude. The way of the script follows the Teach chat's branches trial.

RUN IT (as your ordinary user, not root)

bash ~/alchemy-autobuild/repo/packages/oorexx_cornerman_task_trial_v0.1-dev1/run-task-trial.sh

WHAT HAPPENS
1. Cornerman and the bench start on this computer. Only this computer can reach them.
2. Press Enter for the job of the kit, or type a job of your own.
3. Give an Anthropic API key, or press Enter to use the sign-in of Claude Code.
4. The model proposes a plan with tests. You read it, and type yes or no. After a no you say what should be different.
5. The model writes the program and hands it in. The tests decide. You see each attempt.
6. Ten more tests run that neither you nor the model has seen (only for the job of the kit).
7. The report is in Downloads. The folder in /tmp and both programs are gone.

COST: at most 8 turns and at most 2 dollars. The model is claude-haiku-5-5. Another one: put its name after the command.
STOP: Ctrl-C at any time.

CAUTION
- The bench does not offer C++ by itself, because the interpreter has given wrong answers without a word: v35.0 on 2 of 30 programs that were new to it (25 December 2026). This trial offers it, for this trial only. The report holds every program, so that each can be checked with g++.
- C is not used yet: the C interpreter v0.24 refuses const char * and any string such as "-" (REQ-00015769).
- The page names the C++ interpreter 33.0, because bench dev5 has that name fixed in it. v38.4 runs.
- One model, one job and one run show that the way works. They do not show how good a model is.
- With Claude Code's own sign-in, Claude Code keeps its usual record of the talk in ~/.claude.

NEEDS: ooRexx 5.3, Claude Code, curl, openssl, a C compiler (for the database library), and the packages in ~/alchemy-autobuild/repo of 26 December 2026 or later.
TESTS: ALCHEMY_REPO_ROOT=... bash tests/run_tests.sh
Expectations: REQ-00015755, addendum REQ-00015765.
