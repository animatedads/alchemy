oorexx_cornerman_task_trial v0.1-dev2: the first testable job with a real LLM
Architecture: Tom Dyer. Code: Claude (Opus 5.6), 26 and 27 December 2026.
Task SLAM: ChatGPT. C++ interpreter v38.5: Muse to v31.0, then Claude. RPG IV and CL: Claude (Fable 5.2 and Opus 5.6). The way of the script follows the Teach chat's branches trial.

RUN IT (as your ordinary user, not root)

bash ~/alchemy-autobuild/repo/packages/oorexx_cornerman_task_trial_v0.1-dev2/run-task-trial.sh

WHAT HAPPENS
1. Cornerman and the bench start on this computer. Only this computer can reach them.
2. Choose the job: RPG IV (price one line of an order), C++ (add up money), or one of your own in C++.
3. Give an Anthropic API key, or press Enter to use the sign-in of Claude Code.
4. The model proposes a plan with tests. You read it, and type yes or no. After a no you say what should be different.
5. The model writes the program and hands it in. The tests decide. You see each attempt.
6. Ten more tests run that neither you nor the model has seen (only for the two jobs of the kit).
7. The report is in Downloads. The folder in /tmp and both programs are gone.

COST: at most 8 turns and at most 2 dollars. The model is claude-haiku-5-5. Another one: put its name after the command.
STOP: Ctrl-C at any time.

CAUTION
- The bench does not offer C++ by itself, because the interpreter has given wrong answers without a word: v35.0 on 2 of 30 programs that were new to it (25 December 2026). This trial offers it, for this trial only. The report holds every program, so that each can be checked with g++.
- The RPG is our own model, made from IBM's documents. 236 other programs were compared with a real IBM i, and these were not. Run a
  program on your own test partition before it is used.
- One model, one job and one run show that the way works. They do not show how good a model is.
- With Claude Code's own sign-in, Claude Code keeps its usual record of the talk in ~/.claude.

NEEDS: ooRexx 5.3, Claude Code, curl, openssl, a C compiler (for the database library), and the packages in ~/alchemy-autobuild/repo of 27 December 2026 or later.
TESTS: ALCHEMY_REPO_ROOT=... bash tests/run_tests.sh
Expectations: REQ-00015755, addendum REQ-00015765. The RPG job is new in dev2.
