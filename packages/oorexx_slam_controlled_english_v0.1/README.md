# oorexx_slam_controlled_english v0.1

A SLAM that does one job: technical English by controlled rules. It rewrites what it can prove safe,
asks the author what only the author knows, and lists what is still against a rule.

- Architecture: Tom Dyer (the exclusive SLAM; Question, Clarify, Response, Answer).
- Code: Claude (Opus 5.6). This file: Claude (Opus 5.6), 22 December 2026.
- The package name is a working title. Tom Dyer has not chosen one yet.

## What it is not

It is not approved by, or connected with, ASD or the STEMG, and what it writes is not a statement of
compliance with ASD-STE100. Rule numbers are those of Issue 9, so that a reader can look them up there.
The descriptions are Claude's own. No text, example or dictionary entry of the standard is in this package.
ASD's copyright statement allows reproduction only to the groups it lists, or with written authority: anyone
who wants to load its dictionary must settle that with ASD first. The author is responsible for the text.

## Use

    rexx bin/simplify.rex manual.txt
    rexx bin/simplify.rex manual.txt answers=answers.txt words=mywords.txt

The file is not changed and nothing leaves the machine. From Rexx:

    r = .TechEnglish~new~work(text)          -- text edits findings clarify not_checked hang_on notice
    r = .TechEnglish~new~work(text, answers) -- a directory: answers["should"] = "must"

As a service: `TechEnglishMcp.cls`, operation `TECHENGLISH.WORK`, planned tool `english.simplify`. It is not
yet connected to any server.

## How it behaves

- Every change is recorded: rule, before, after.
- After each sentence is rewritten, its numbers, negatives and names are compared with the original. If they
  differ, the original comes back and the finding says so.
- Warnings and cautions are never rewritten. A change is suggested, with `applied` false.
- "should", "may" and "check" are questions, not guesses: `hang_on` is CLARIFY until they are answered.
- Findings carry how sure they are: exact, good or hint.

## Measured

| What | Text | Result |
|---|---|---|
| Rewrites, read one by one by Claude | 2,000 sentences the code had never seen | 269 changes, 18 wrong (93% right) |
| Passive voice, against spaCy | 1,500 held-out sentences, one run | precision .956, recall .843 |
| Perfect tense, against spaCy | same | precision .899, recall .873 |
| Progressive, against spaCy | same | precision .946, recall .745 |

119 of the 269 changes were contractions, all right; without those it is 132 of 150 (88%). The faults were then
corrected, so that batch is no longer unseen and no new figure is claimed. Most of the text was government
prose and Alchemy's own documents, not maintenance manuals. Agreement with spaCy is agreement with another
program, not with a person.

## Known limits

- Without a word list, rules 1.1 to 1.4 (approved words) are not checked, and the result says so.
- About one passive in six is missed.
- It does not judge whether a sentence has one topic, whether a warning is true, or whether a procedure works.
- American spelling only. English only.

## Data

Word classes: WordNet 3.1, Princeton University (LICENSE-WordNet.txt). Plain replacements: Claude's own list,
begun from the US government's plainlanguage.gov (CC0). Test sentences: US government text (CC0), with spaCy's view.
