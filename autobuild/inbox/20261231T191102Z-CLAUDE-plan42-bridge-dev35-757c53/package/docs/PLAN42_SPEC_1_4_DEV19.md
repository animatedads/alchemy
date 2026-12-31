# Plan42 node specification 1.4 (dev19, 22 Dec 2026)

Architecture: Tom Dyer. Code and this document: Claude (Opus 5.5), on dev18.

Tom's instruction, 22 Dec 2026: "expand the coverage of the specification so
that we have improved library, object operations, pointer ops etc".

The specification text is section 8 of `spec/PLAN42_NODE_SPECIFICATION.md`.
This document records why each node was added, what was measured, and what
is still not carried.

## 1. Evidence: what the front ends could not lift

Census of the harvest's pinned sources with the dev18 front ends
(`tools/py2plan42.py`, `tools/c2plan42.py` 0.5). A raw fallback is a
statement kept as source text because Plan42 had no node for something in it.

Python, 434 files lifted (2 of 436 fail to parse; unchanged):

| what | raw statements |
|---|---|
| raw fallbacks | 4,155 |
| expression statement with no form | 807 |
| unpacking assignment (`a, b = x`) | 564 |
| assignment whose value has no form | 540 |
| for loop with no form (nearly all: several loop variables) | 455 |
| return whose value has no form | 263 |
| augmented assignment (`x.y += 1`, `d[k] += 1`, `flags \|= 1`) | 145 |

Innermost cause inside those statements, counted once per statement:
bitwise operator 126, call through a value (`f(x)(y)`) 128, `yield` and
`await` 509, starred arguments 538.

Also: `isinstance`, `getattr`, `hasattr`, `type`, `setattr` and `super()`
were lifted, but as calls of Python builtins, which only python3 could
lower. Every method call (`xs.append(v)`, `d.get(k)`) was a direct message
on ooRexx, whatever the receiver.

C, 707 files:

| what | raw statements |
|---|---|
| raw fallbacks | 6,776 |
| address-of or dereference | 1,562 |
| sizeof, or an expression the parser could not resolve | 1,067 |
| bitwise operator | 803 |
| pointer arithmetic, pointer increment | 513 |
| assignment through a pointer | 323 |
| call through a pointer, function used as a value | 442 |
| integer division and modulo | 171 |
| compound assignment (`\|=`, `&=`, `<<=`, `/=`, `+=` on a pointer or member) | 222 |

## 2. What 1.4 adds

| group | nodes | section |
|---|---|---|
| bitwise, C integers | bit_and bit_or bit_xor bit_not shl shr wrap trunc_div trunc_mod | 8.1 |
| places and pointers | addr_of deref ptr_offset ptr_diff sizeof copy, struct (was planned) | 8.2 |
| routines as values | func_ref invoke | 8.3 |
| objects | is_instance has_attr get_attr set_attr type_of super_call | 8.4 |
| unpacking | unpack, for_each `vars` | 8.4 |
| library | 59 functions under preferred.string / list / dict / math | 8.5 |

Design decisions:

* **Pointers are places, not addresses.** A pointer names a variable, a
  list item or a record field. The model carries what C programs do with
  pointers to objects (out-parameters, walking an array, linked records) and
  refuses what depends on byte layout. A lowered program either computes
  what the C program computes or stops with a message; where C leaves the
  behaviour undefined (nil dereference, out of bounds) it stops.
* **C integers are explicit.** The C front end writes `wrap` where C
  converts to a narrower or differently signed type and after unsigned
  arithmetic, and `trunc_div` / `trunc_mod` for `/` and `%`. Signed
  overflow is undefined in C and is not wrapped.
* **The library reuses `impl_use preferred.*`**, the estate's existing form
  for cross-language functions (section 5), instead of a new node.
* **No guessing of types.** The Python front end maps a method to a library
  function only when the receiver is evidently text, a list or a dictionary.
  Otherwise the node stays `method`, python3 sends it as before, and ooRexx
  decides at run time from the receiver's class.

## 3. Faults found and fixed on the way

| fault (before dev19) | effect | fix |
|---|---|---|
| Rexx lowerings ran at 9 significant digits | 4294967295 + 1 printed 4.29496730E+9, no message | `::options digits 30` (ooRexx), `numeric digits 30` (Classic) |
| `preferred.string.` and `preferred.math.` matched any leaf | compatibility said native on every target; python3 emitted a call to a helper that did not exist | per-leaf table; an unlisted leaf is unknown and invalid |
| ooRexx sent library-named methods as direct messages | `d.items()` returned a count, `xs.remove(v)` removed by index, `xs.sort()` ordered numbers as text | `p42_send` |
| ooRexx assignment to a dotted name (`self.x = v`) | assigned a local variable `self_x` | a message `self~x = v` |
| ooRexx had no form for a `dict` display with computed entries | loud refusal | `p42_dict` |
| c2plan42 0.5 took an array's size for its value | `int a[5];` lifted as `a = 5` | arrays lift as lists of their size, zero filled |
| c2plan42 0.5 lifted `NULL` as the number 0 | a comparison with nil could not be true | the null pointer is nil |
| c2plan42 0.5 lifted `static` locals as plain locals | the value was reset on every call | kept raw, with the reason |
| c2plan42 0.5 lifted unsigned arithmetic as plain `add` | no wrap at 2**32 | `wrap` |

The last four were in my dev17 front end.

## 4. Measured after

Raw fallbacks, same files:

| language | dev18 | dev19 | change |
|---|---|---|---|
| Python (434 files) | 4,155 | 2,942 | -29% |
| C (707 files) | 6,776 | 4,325 | -36% |

Python, nodes now lifted (each counted once): 2,001 library calls by name
(41 different functions), 801 unpack, 875 is_instance, 194 get_attr,
187 type_of, 135 super_call, 134 invoke, 210 func_ref, 86 has_attr,
79 set_attr, 283 bitwise. A further 3,436 method calls carry a library
name with a receiver whose type is not evident; ooRexx resolves those at run
time.

C, nodes now lifted (each counted once): deref 7,028, copy 4,132,
addr_of 2,563, wrap 2,511, new (struct values) 2,455, nil 2,224,
ptr_offset 1,898, bitwise 1,696, trunc_div and trunc_mod 428, sizeof 347,
func_ref 249, ptr_diff 123, output (puts, simple printf) 106, invoke 70,
struct declarations 63.

Still raw in C, largest first: an expression the parser could not resolve
1,006 (parse-error recovery, mostly a header the harvest did not give the
parser), union member 429, goto 386, comma operator 366, pointer cast that
changes the pointee type 355, increment inside an expression 338,
assignment inside an expression 310, label 168, for loop with an empty
clause 115, switch 109.

Still raw in Python, largest first: expression statements 856 (mostly
`yield`, `await`, `*args` and `**kwargs` calls), relative, aliased or star
imports 616, assignment expressions 397, raise shapes 346, return
expressions 247.

## 5. Tests

| test | what it proves |
|---|---|
| conformance v14_bits, v14_pointers, v14_objects, v14_library | each node on run_plan42 python3 and ooRexx, plan42c python3, ooRexx; Classic Rexx carries v14_bits and refuses the other three loudly |
| tests/test_plan42_dev19.py (19 tests) | field validation, per-leaf library status, compatibility by target, loud pointer faults, the two Rexx fixes above |
| tests/test_plan42_frontend_roundtrip.py | tests/frontend/py_v14.py lifts with no raw fallback and lowers to the same output; csv_check now lifts with no embedded source |
| tests/test_plan42_c_frontend.py | tests/frontend/c_v14.c: the program gcc builds, its python3 lowering and its ooRexx lowering print the same 20 lines; what the model cannot carry stays raw with the reason |

Conformance totals: required routes 14 of 14 each. Bash 3 pass, 11 refuse.
C 2 pass, 10 refuse, 2 fail to compile (the C backend's own limits with
lists and classes; no output, so not a wrong answer).

## 6. Not done

* No Bash, C or Rust lowering of any 1.4 node. They refuse.
* Classic Rexx lowers 8.1 only: it has no objects.
* malloc, free and the string functions of libc are external calls. A C
  program that allocates does not run when lowered.
* Python generators (`yield`), `await`, starred arguments, step slices and
  format specifications in f-strings have no nodes.
* C switch, goto, the comma operator and `++` inside an expression have no
  nodes.
* The Python harvest was not re-run for this drop (about an hour); the
  figures above are from the census script over the same pinned files.
