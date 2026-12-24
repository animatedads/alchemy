# oorexx_rexxmas_witness v0.1

The third witness for the Rexxmas interpreters. Two interpreters can agree and both be wrong; gcc and clang settle it.

- Architecture: Tom Dyer
- Code and this README: Claude (Opus 5.6), 24 December 2026
- Interpreters tested: C by ChatGPT, C++ by Muse. Neither is in this package, and neither is changed by it.
- Lane: rexxmas-c-cpp

## Run

Set ALCHEMY_REPO_ROOT to the Alchemy repository. Then, from this folder:

    export REXX_PATH=$PWD:$ALCHEMY_REPO_ROOT/packages/oorexx_logging_v0.7/src:$REXX_PATH

HOME below is the interpreter's own folder, the one that holds `src`.

All kept cases, with no compiler needed:

    rexx witness.rex c HOME --kept
    rexx witness.rex cpp HOME --kept

New random programs, with gcc and clang:

    rexx witness.rex c HOME --random TYPED 1 100
    rexx witness.rex cpp HOME --random PLAIN 1 100 --shrink

One file of your own:

    rexx witness.rex cpp HOME my.cpp

INT uses int only. TYPED adds unsigned, long, short, char, casts and shifts. PLAIN is TYPED without suffixes such as 1u. `--shrink` cuts a wrong program down to the lines that matter. `--log FILE` keeps the progress log.

## Verdicts

| Verdict | Meaning |
|---|---|
| AGREE | both returned the same |
| NAMED | undefined behaviour, and the interpreter refused it |
| WRONG | both returned, and not the same |
| MISSED | undefined behaviour, and the interpreter answered |
| BROKE | no answer in 20 seconds, or it fell over |
| READ | refused as undefined, and no sanitizer objects: a person must read it |
| NOT_THERE | the program is right and is refused: part of the language is missing |
| NO_WITNESS | it does not compile, or gcc and clang differ |

Exit 1 when anything is WRONG, MISSED or BROKE.

## Limits

- A return value counts modulo 256, as in a shell. The random programs print their values.
- Reading a value that was never set is checked for C (clang's memory sanitizer), not for C++.
- A sanitizer sees only what the run reaches, and not every kind of undefined behaviour. That is what READ is for.
- NAMED does not check that the interpreter gave the same reason, or the right line.
- Programs run with the rights of whoever starts this. Use it on programs you trust.
- The C++ interpreter gives its refusals no category, so they are recognised by their words (`undefined` in RwWitness.cls).

## Results, 24 December 2026

gcc 13.3, clang 18.1, ooRexx 5.3.

| Set | C v0.5 | C++ v2.1 |
|---|---|---|
| kept cases | 34: 22 agree, 5 named, 3 wrong, 1 missed, 1 read, 2 not there | 77: 28 agree, 3 named, 16 wrong, 1 missed, 4 read, 25 not there |
| random INT 1 to 100 | 66 agree, 34 named | 66 agree, 34 named |
| random TYPED 1 to 150 (C) | 145 agree, 5 named | not run: 1u and its like are refused |
| random PLAIN 1 to 15 (C++) | not run | 2 agree, 1 named, 5 wrong, 7 read |

The kept cases were chosen because they look for trouble, so their shares say nothing about ordinary programs.

## Tests

    bash run_tests.sh

23 checks: every verdict with a stand-in interpreter, the generators, the kept answers, and the compilers and the shrinker where gcc and clang are installed.
