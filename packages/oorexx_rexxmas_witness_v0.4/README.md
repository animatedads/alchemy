# oorexx_rexxmas_witness v0.4

The third witness for the Rexxmas interpreters. Two interpreters can agree and both be wrong; gcc and clang settle it.

- Architecture: Tom Dyer
- Code and this README: Claude (Opus 5.6), 24 December 2026
- Interpreters tested: C by ChatGPT, C++ by Muse. x86-64 machine: oorexx_asm_machine by Claude (Opus 5.6), lane rexxmas-asm. None is in this package, and none is changed by it.
- Lane: rexxmas-c-cpp

## Run

Set ALCHEMY_REPO_ROOT to the Alchemy repository. Then, from this folder:

    export REXX_PATH=$PWD:$ALCHEMY_REPO_ROOT/packages/oorexx_logging_v0.7/src:$REXX_PATH

The C++ interpreter needs the crypto package of the estate from v11 on. Without it every program is BROKE, "Could not find file crypto.cls":

    export REXX_PATH=$ALCHEMY_REPO_ROOT/packages/oorexx_crypto_v0.8.6/src:$REXX_PATH

HOME below is the interpreter's own folder, the one that holds `src`.

All kept cases, with no compiler needed:

    rexx witness.rex c HOME --kept
    rexx witness.rex cpp HOME --kept

New random programs, with gcc and clang:

    rexx witness.rex c HOME --random TYPED 1 100
    rexx witness.rex cpp HOME --random PLAIN 1 100 --shrink

Compiled C, its machine code run by oorexx_asm_machine:

    rexx witness.rex machine HOME --random TYPED 1 20 --with "gcc -O2" --with "clang -Os"

Here HOME is the folder of oorexx_asm_machine. Without `--with`, gcc and clang are used at -O0 -O1 -O2 -O3 and -Os. The compiler's output is loaded as it is; only a small printf (`machine/runtime.c`) is added.

One file of your own:

    rexx witness.rex cpp HOME my.cpp

INT uses int only. TYPED adds unsigned, long, short, char, casts and shifts. PLAIN is TYPED without suffixes such as 1u. `--shrink` cuts a wrong program down to the lines that matter. `--log FILE` keeps the progress log.

It says first which file it tests, with its SHA-256, and stops if that is not the one in HOME/src.

## Corrected in v0.4

v0.1 to v0.3 looked for the interpreter in HOME before HOME/src. The C++ packages from v11.0 on carry an old `CppInterpreter.cls` in their own folder, beside `src`; it is that of v11.0, to the byte, in v14.0, v15.0, v16.0 and v24.0. So what v0.3 reported as C++ v15.0 was v11.0. The C interpreter has no such copy: its results stand.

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
| UNDEFINED | machine code only: the C is undefined, so it was not run |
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

gcc 13.3, clang 18.1, ooRexx 5.3 built from GitHub.

With v0.4, in the evening. C++ v24.0 as submitted (src/CppInterpreter.cls, SHA-256 95411390c2c3..):

| Set | C v0.12 | C++ v15.0 and v16.0 | C++ v24.0 |
|---|---|---|---|
| kept cases of v0.3 | 34: none wrong | 114: 54 agree, 28 wrong, 2 missed | 114: 92 agree, 3 wrong, 1 missed |
| kept cases w01 to x12, new here | not run | not run | 34: 19 wrong, 4 refused though right |
| random INT | not run | not run | 40: none wrong |
| random TYPED | 40: none wrong | not run | 40: 3 wrong, 3 refused though right |
| random PLAIN | not run | not run | 40: 2 wrong, 3 refused though right |

The new cases were written to find what the five wrong random programs have in common, so most of them fail on purpose. They have two causes: `&`, `|` and `^` work on 32 bits whatever the type, and products of 64 bits are taken with 30 digits, where 39 are needed.

With v0.3, in the afternoon. The column C++ is v11.0, not v15.0 as v0.3 said:

| Set | C v0.8 | C++ v11.0 |
|---|---|---|
| kept cases of v0.2 | 34: none wrong | 77: 10 wrong, 1 missed, 12 not there (v2.1: 16, 1, 25) |
| kept cases v01 to v37, new here | not run | 37: 19 wrong, 1 missed, 7 refused though right, 4 not there |
| random INT | not run | 40: none wrong, 2 refused though right |
| random TYPED | 60: none wrong | 40: 5 wrong, 1 missed |
| random PLAIN | not run | 40: 5 wrong |

The cases v01 to v37 were written to find the causes of what the random programs showed, so most of them fail on purpose. oorexx_asm_machine v0.1-dev5: 12 random programs at gcc -O0 -O2 -Os and clang -O2 -O3, 60 runs, 55 agree, 5 undefined and not run, none refused; the CS prefix is modelled now.

The first versions, tested in the morning:

| Set | C v0.5 | C v0.6 | C++ v2.1 |
|---|---|---|---|
| kept cases | 34: 3 wrong, 1 missed | 34: none wrong | 77: 16 wrong, 1 missed, 25 not there |
| random INT | 100, none wrong | 40, none wrong | 100, none wrong |
| random TYPED | 150, none wrong | 50, none wrong | not run: 1u and its like are refused |
| random PLAIN | not run | not run | 15: 5 wrong, 7 read |

The kept cases were chosen because they look for trouble, so their shares say nothing about ordinary programs.

oorexx_asm_machine v0.1-dev1, 130 random programs at ten settings (gcc -O0 -O1 -O2 -O3 -Os, clang -O0 -Os, and clang -O1 -O2 -O3 with -falign-loops=1): 1,300 runs.

| Verdict | Runs |
|---|---|
| AGREE | 943 |
| UNDEFINED, not run | 300 |
| READ | 57 |
| WRONG | 0 |

All 57 are the machine being stricter than the processor: it refuses to use a register of which only some bits have a value, although the bits that have none do not reach the result. Without -falign-loops=1, clang -O1 to -O3 is refused, because the CS prefix (2E) in padding instructions is not modelled.

## Tests

    bash run_tests.sh

27 checks: every verdict with a stand-in interpreter, an old copy beside src, the generators, the kept answers, and, where they are installed, the compilers, the shrinker and one program on oorexx_asm_machine.
