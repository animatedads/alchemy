# oorexx_slam_controlled_english v0.3

A SLAM that does one job: technical English by controlled rules. It rewrites what it can prove safe,
asks the author what only the author knows, and lists what is still against a rule.

- Architecture: Tom Dyer (the exclusive SLAM; Question, Clarify, Response, Answer).
- Code: Claude (Opus 5.6) for v0.1; Claude (Fable 5.2) for v0.2; Claude (Opus 5.6) for v0.3. This file: Claude (Opus 5.6), 23 December 2026.
- What changed: CHANGES.md.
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

Maintenance text: FAA Advisory Circular 43.13-1B (aircraft inspection and repair; a US government work, in the public
domain), 6,459 sentences. Each batch was new to the code when it was run. Claude read every rewrite. "should" was
answered as "must" for all batches after the first.

| Batch | Code | Rewrites read | Wrong | Right |
|---|---|---|---|---|
| A, 2,000 sentences | v0.1 | 249 | 18, and one program fault | 93% |
| B, 1,000 sentences | faults of A corrected | 170 | 7 | 96% |
| C, 1,000 sentences | faults of B corrected | 145 | 5 | 97% |
| D, 1,000 sentences | v0.2 with the new rewrites | 174 | 3 | 98% |
| E, 1,000 sentences | faults of D corrected | 186 | 5 | 97% |
| F, 459 sentences | v0.3 as shipped | 78 | 0 found | see below |

Batch F was the last unseen part of the document. No fault in 78 does not mean none: a true rate of up to about 4% would
often give the same result. While batch E ran, one new test was failing and the new split did nothing, so E measures
v0.2's rewriting. After E its faults were corrected, all tests passed, the code was frozen, and F was run once. Two weak
rewrites were seen later in batches already read ("close. Tie securely", and one sentence that the PDF had garbled).
The counts leave out the change of "should" to "must", which is the author's answer.

The judge was Claude, who also wrote the code. No second reader has checked the rewrites. One document is not
all maintenance writing: this one is advice with many "should be" sentences, not a task card.

What it does not rewrite is the larger number. In batch A there were 897 passive findings in 2,000 sentences, and
about one sentence in eight had a question for the author. Roughly half of the passive instructions become commands
once "should" is answered; the rest are reported, not changed.

General text, v0.1: 2,000 unseen sentences of US government prose and Alchemy documents, 269 rewrites, 18 wrong (93%).
Against spaCy on 1,500 held-out sentences, one run: passive precision .956, recall .843; perfect .899 and .873;
progressive .946 and .745. Agreement with spaCy is agreement with another program, not with a person.

Approved words: Claude read 19 pages of the dictionary (about 1 in 15) and compared them by eye with the words in
the SLAM's output on general text. Of 2,942 words, 57% were approved, 11% were listed as not approved, and 31% were
not listed (most of them nouns). None of this is in the package. Without a word list the program cannot see it.

## Known limits

- Without a word list, rules 1.1 to 1.4 (approved words) are not checked, and the result says so.
- About one passive in six is missed.
- It reorders and divides sentences. It does not shorten a long sentence that is one statement.
- A phrasal verb is only a hint: the program has no list of them.
- It does not judge whether a sentence has one topic, whether a warning is true, or whether a procedure works.
- American spelling only. English only.

## Data

Word classes: WordNet 3.1, Princeton University (LICENSE-WordNet.txt). Plain replacements: Claude's own list,
begun from the US government's plainlanguage.gov (CC0). Test sentences: US government text (CC0), with spaCy's view;
500 sentences of FAA AC 43.13-1B (public domain); three procedures written by Gemini and supplied by Tom Dyer.
