Do explored thought branches help a small model?      Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026.

Run it as your ordinary user. It needs rexx, claude, curl and python3, and an Anthropic API key, which you type at a hidden prompt:

bash run-branches-trial.sh

Another model:

bash run-branches-trial.sh claude-opus-5-5

THE TASK: a building with 4 wings, 12 rooms and 48 cupboards. Doors need things that lie elsewhere. One cupboard has a folder with a code.
THREE WAYS: PLAIN has only the building. NOTES also has the branches tools. TOLD is asked to use them.
WHAT COUNTS: found or not; how many goes; "again", the goes that could tell nothing new; turns, tokens and cost.
WHAT IT DOES NOT SHOW: one model, three buildings, one run of each. A small difference means nothing. The notes may cost more than they save.
The branches plugin is the unchanged v0.1-dev3, the one to sign. The Cornerman around it is a small stand-in here; the real one is tested in the plugin's own package.
