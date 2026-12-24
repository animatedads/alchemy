# Plan42 dev24: the C route checked against C (24 Dec 2026)

Architecture: Tom Dyer. Code: Claude (Opus 5.5). This document: Claude
(Opus 5.5). The corpus is ChatGPT's (Rexxmas C interpreter v0.5).

Tom's instruction, 24 Dec 2026 11:06: "continue" (on the proposal to take the
three Rexxmas interpreters as inspiration: check the C route against the C
interpreter's corpus, repair what it shows, and measure undefined behaviour).
The meanings are section 13 of `spec/PLAN42_NODE_SPECIFICATION.md`; there is
no new node or field, and the label stays 1.8.

## 1. The check

oorexx_plan42_harvest 0.1-dev8, `bin/p42h_cwitness.rex`. ChatGPT's corpus
(`c-side-v05/shared`, 208 programs; `manifest.tsv` gives each the value main
returns, or the category under which the interpreter refuses it). For each
case, the program with main renamed by the macro and a main that prints the
whole value (the interpreter's own `native_oracle.sh` does the same); gcc
builds and runs it; c2plan42 lifts it; each target runs its lowering. With
`cinterp=`, the interpreter itself gives a third opinion. gcc agrees with the
manifest on all 137 defined cases.

## 2. Measured

| target | dev23: same | refused | silently wrong | stopped with an error | C does not compile | dev24: same | refused |
|---|---|---|---|---|---|---|---|
| python3 | 73 | 24 | 10 | 30 | | 87 | 50 |
| ooRexx | 78 | 3 | 2 | 54 | | 86 | 51 |
| Classic Rexx | 37 | 72 | 2 | 26 | | 40 | 97 |
| C | 0 | 134 | | | 3 | 0 | 137 |

dev23: 127 faults in the 137 defined cases across the four targets. dev24:
none; every target prints what gcc's program prints, or refuses loudly.

## 3. Faults repaired

| where | fault | cases |
|---|---|---|
| c2plan42 | a comparison, `&&`, `||`, `!` as a value gave a boolean, and `5 && 7` gave 7 | uint_wrap, pointer_null_equal and 6 more (python3 printed True) |
| c2plan42 | a C library call with no Plan42 form was a call to a routine no target defines | copy_ok, memset_ok, heap_basic and 24 more |
| c2plan42 | an inner block's variable assigned the outer one | shadow |
| c2plan42 | a file-scope object with no initialiser had no value | global_zero |
| c2plan42 | `(*f)(x)` with f a pointer to a function pointer called the cell | fn_heap |
| every backend | module variables were not shared with routines | global_mutation, multi_global (ooRexx: AB for 5) |
| ooRexx | constants were not visible in a ::routine | typedef_enum |
| Classic Rexx, ooRexx | `call name()`: a syntax error where a loud refusal was meant | 48 cases (Error 35.1) |
| python3 | an address-taken module variable's accessor was defined after the statement that needed it | global_pointer |
| C target | file-scope variables and function-pointer parameters written as C that does not compile | global_mutation, fn_callback |

## 4. Undefined behaviour: measured, not changed

The 71 cases the interpreter refuses (by its category). What dev24's targets
do with them:

| target | refused | stopped with an error | printed a value | nothing printed | timeout |
|---|---|---|---|---|---|
| python3 | 39 | 12 | 19 | | 1 |
| ooRexx | 39 | 12 | 18 | 1 | 1 |
| Classic Rexx | 61 | 2 | 6 | 1 | 1 |
| C | 71 | | | | |

C allows anything here, so no target is wrong. But some printed values are
ones C could never give, or come from the target language, not from C:

* `overflow.c` (UB_OVERFLOW): `int` arithmetic gives 2147483648 (python3 and
  ooRexx); signed arithmetic is not checked for overflow.
* `array_negative.c` (UB_BOUNDS): `a[-1]` gives the last element (Python's
  index from the end).
* UB_DANGLING (5 cases): a pointer to a variable whose block has ended still
  reads it.
* UB_UNINITIALIZED: an uninitialised local reads as None or 0.
* UB_SHIFT: a shift by the width or more gives a value.

Options, for Tom to choose:

1. Leave it. C allows any result, and a lift of a defined program is never
   affected.
2. Refuse at run time what is cheap to check, as the interpreters do: signed
   overflow at the C width, a negative or out-of-range index in a spec from
   C, a shift by the width or more, and a read of a local with no value.
   This costs every lowered C program a check on each signed operation and
   index.
3. Option 2, and track lifetimes, so that dangling pointers refuse too. This
   needs a lifetime for every cell in all three runtimes.

## 5. Not done

* A pointer one past a scalar is refused; C allows forming and comparing it.
* The C target refuses nearly everything (its routines are `void`).
* The corpus's REFUSE cases are reported, not judged (section 4).
* The C++ and Objective-C interpreters (Muse; Claude (Opus 5.6)) are not used
  yet; their parsers could become front ends in ooRexx.
