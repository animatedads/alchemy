# oorexx_rexxmas_cpp_gate v0.1-dev2

New C++ programs every time, judged by g++ and clang++, against Muse's C++ interpreter. It opens or shuts the gate to
customers: 1,000 new programs and not one wrong answer without a warning.

- Architecture: Tom Dyer
- Code, patterns, tests and this file: Claude (Opus 5.6), 24 December 2026
- Built on oorexx_rexxmas_witness v0.2 (Claude (Opus 5.6), lane rexxmas-objc), whose random arithmetic it uses unchanged
- Interpreter tested: Muse's. It is not in this package and is not changed by it.
- Lane: `rexxmas-c-cpp`; questions about the gate to `cornerman-bench`

## Run

    export REXX_PATH=$PWD/src:$P/oorexx_rexxmas_witness_v0.2:$P/oorexx_logging_v0.7/src:...
    rexx gate.rex $P/oorexx_rexxmas_cpp_v16.0 --report report.md

`P` is the estate's `packages` folder. REXX_PATH also needs what the interpreter needs: oorexx_crypto and its packages.
g++ with its address and undefined sanitizers, and clang++, must be there.

`--programs N` (1000), `--seed S` (from the clock, so that nobody knows the programs before), `--log FILE`. The seeds are
printed: the same seeds give the same programs and the same result. Exit 0 open, 1 shut, 2 usage.

## Verdicts

| Verdict | Meaning | Shuts the gate |
|---|---|---|
| AGREE, NAMED | the same answer; undefined behaviour that was refused | |
| WRONG | another answer, and nobody is warned | yes |
| MISSED | undefined behaviour that was answered | yes |
| RECORD | `run` is right, `recordSession`, which the Bench uses, is not | |
| FALSE_UB | a right program refused as undefined | |
| BROKE | an ooRexx error comes through, or no answer in time | |
| NOT_THERE | a part of the language is missing | |

A program that the two compilers do not agree on is dropped and counted.

## How

`features.txt` has 48 patterns: classes, destructors, templates, containers, strings, exceptions, pointers, conversions
and more. Numbers and choices are filled in anew, lines are shuffled and left out. One program in four is arithmetic from
the witness, where undefined behaviour is wanted. Forty programs are compiled together, each in a namespace, and run one by one.

When a program fails, each of its lines is run by itself, so the report has each cause once with its smallest program.

A new pattern needs no code: add it to `features.txt`, whose first lines say how. No pattern may hold undefined behaviour.

## Checked

`sh run_tests.sh`: 20 checks. Every line of every pattern compiled alone: no undefined behaviour, and both compilers agree.
80 whole programs the same. A stand-in interpreter gets each verdict. Without the compilers that part is left out and said.

## Results, 24 December 2026, 1,000 new programs each

| Verdict | v16.0 | v24.0 | v26.0 | v27.0 | v30.0 |
|---|---|---|---|---|---|
| AGREE | 162 | 428 | 565 | 570 | 726 |
| NAMED | 48 | 40 | 46 | 47 | 45 |
| WRONG | 124 | 69 | 54 | 54 | 82 |
| MISSED | 0 | 0 | 0 | 0 | 0 |
| RECORD | 2 | 0 | 0 | 0 | 0 |
| BROKE | 115 | 40 | 0 | 0 | 50 |
| FALSE_UB | 155 | 70 | 32 | 16 | 17 |
| NOT_THERE | 394 | 353 | 303 | 299 | 73 |
| dropped, no judge | - | - | - | 14 | 7 |

v16.0 to v26.0 were judged by dev1, which counted overflow between constants as FALSE_UB.

The patterns probe the language on purpose. These shares say nothing about ordinary programs.

## Limits

- The output is compared, not the line or the reason of a refusal.
- Undefined behaviour is seen by g++'s sanitizers only, and only where the run comes by.
- g++ works some overflows away before its sanitizer can see them. New in dev2: overflow between constants is found by its
  warning, and the program is dropped. `b - 2147483647` used only as a condition still gets by, so look at a FALSE_UB that
  names an overflow before you call it the interpreter's mistake.
- New in dev2: a program without an answer for 20 seconds is stopped and is BROKE.
- A cause is a line of a pattern: two lines can have one cause, and one line two.
- Programs run with the rights of whoever starts the gate. They come from the patterns and do nothing outside themselves.
