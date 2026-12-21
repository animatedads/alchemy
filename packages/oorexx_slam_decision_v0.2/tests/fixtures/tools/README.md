# SLAM decision tests

Three sets of 500 synthetic questions, each with a separate answer key.

- Set 1: library circulation
- Set 2: parcel depot
- Set 3: conference booking

Each questions JSONL record contains id, context, request, question and options.
Each answers JSONL record contains id, skill and answer. Join by id.
Give the engine only the question records. Score the selected option against
the matching answer. Report overall accuracy and accuracy by skill.

The questions adapt decision skills from NVIDIA When2Call and Berkeley BFCL.
They share 20 templates across the three domains. These are original synthetic
tests and do not yield official benchmark scores. Arithmetic cases incorporate
the corrected occupancy and unique answer options.

Sources:
https://github.com/NVIDIA/When2Call
https://proceedings.mlr.press/v267/patil25a.html
