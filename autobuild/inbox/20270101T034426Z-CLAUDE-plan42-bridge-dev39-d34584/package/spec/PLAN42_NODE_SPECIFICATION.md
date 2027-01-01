# Plan42 Node Specification
# Language-Independent Program Representation Format

Version: 1.15 (dev37, 31 Dec 2026; c2plan42 0.16: dev32)
Status: Draft

Architecture: Tom Dyer. 1.1 text: Plan42 framework authors. 1.2 additions
(section 7), the corrected [PLANNED] markers, the 1.4 additions (section 8)
and the 1.5 additions (section 9): Claude (Opus 5.5). The 1.6 additions
(section 10): Claude (Fable 5.2). The 1.7, 1.8, 1.9 and 1.10 additions and the
dev24 and dev28 clarifications (sections 11 to 15): Claude (Opus 5.5).
The 1.11 to 1.15 additions (sections 16 to 20): Claude (Sonnet 5.6).

There is no 1.3 of this document. The string "1.3-candidate" names the
ooRexx source profile (plan42.oorexx/1, ChatGPT, docs/
PLAN42_COMPLEX_CONSTRUCTS_DEV13.md), which is a different thing: a
source-specific profile, not a version of these portable nodes.

This document specifies all valid node types in the Plan42 intermediate
representation. Each node is a JSON object with an "op" field that identifies
its type. Nodes form a tree: routines contain statement bodies, expressions
contain sub-expressions.

Backends (Python3, OORexx, Rust, Bash, etc.) render each node to idiomatic
target-language code. The spec is language-neutral; backends handle syntax.

---

## 1. TOP-LEVEL NODES (spec.nodes array)

### 1.1 CONST
Declares a module-level constant.

```json
{ "op": "const",
  "name": "SUPPORTED_LANGS",
  "value": {"op":"literal","value":["en","fr","de"]},
  "type": "list" }
```

Fields: name (str), value (expr), type? (type-hint)
Backends: Python `NAME = value`, OORexx `NAME = value`, Rust `const NAME: Type = value;`

### 1.2 IMPL
Declares a named implementation block. Not emitted directly; resolved when
referenced by IMPL_USE. Each language key in `implementations` contains the
rendering for that backend.

```json
{ "op": "impl",
  "name": "wik.extract_topics",
  "abstract": "Extract topic tags from a Wiktextract entry.",
  "params": ["entry"],
  "param_types": {"entry": "dict"},
  "return_type": "list",
  "implementations": {
    "python3":  {"type":"inline","inline":"_extract_topics({entry})"},
    "rust":     {"type":"inline","inline":"p42_extract_topics(&{entry})"},
    "generic":  {"type":"stub"}
  } }
```

Fields: name, abstract?, params?, param_types?, return_type?, implementations

### 1.3 ROUTINE
Declares a callable function/procedure.

```json
{ "op": "routine",
  "name": "extract_all_languages",
  "params": ["input_path","output_dir","target_langs","progress_interval"],
  "param_types": {"input_path":"str","output_dir":"str",
                  "target_langs":"list","progress_interval":"int"},
  "return_type": "void",
  "body": [ ...statements... ] }
```

Fields: name, params?, param_types?, return_type?, body (stmt array)

---

## 2. STATEMENT NODES (routine body, if/for/while body)

### 2.1 DECLARE
First assignment to a variable (introduces it to scope).

```json
{ "op": "declare", "name": "line_n", "type": "int",
  "value": {"op":"literal","value":0} }
```

Backends: Python `name = value`, Rust `let mut name: Type = value;`

### 2.2 ASSIGN
Re-assignment to an existing variable.

```json
{ "op": "assign", "name": "line_n",
  "value": {"op":"add","left":"line_n","right":{"op":"literal","value":1}} }
```

### 2.3 RETURN
Return from a routine, optionally with a value.

```json
{ "op": "return", "expr": {"op":"var","name":"buckets"} }
{ "op": "return" }
```

### 2.4 OUTPUT
Emit a value to stdout.

```json
{ "op": "output", "expr": {"op":"var","name":"message"} }
```

Backends: Python `print(expr)`, OORexx `say expr`, Rust `println!("{}", expr)`

### 2.5 IMPL_USE
Call a named implementation and optionally capture the result.

```json
{ "op": "impl_use",
  "name": "preferred.file.stream_lines",
  "args": ["input_path"],
  "result": "line_iter" }
```

`result` is omitted or null for void calls.

### 2.6 IF
Conditional branch. ELSE and ELIF not yet in spec; use nested IF.

```json
{ "op": "if",
  "cond": {"op":"eq","left":"entry","right":{"op":"nil"}},
  "body": [{"op":"continue"}] }
```

Fields: cond (expr), body (stmt array), else_body? (stmt array)
Front ends may also write then/else; plan42c accepts both spellings.

### 2.7 FOR_EACH
Iterate over a collection or iterator expression.

```json
{ "op": "for_each",
  "var": "raw_line",
  "in": {"op":"impl_use","name":"preferred.file.stream_lines",
         "args":["input_path"]},
  "body": [ ...statements... ] }
```

### 2.8 FOR_RANGE  [IMPLEMENTED: plan42c; conformance-tested dev9]
Numeric range loop.

```json
{ "op": "for_range",
  "var": "i",
  "from": {"op":"literal","value":0},
  "to":   {"op":"var","name":"count"},
  "step": {"op":"literal","value":1},
  "body": [ ...statements... ] }
```

Backends: Python `for i in range(from, to, step)`, Rust `for i in from..to`

### 2.9 WHILE  [IMPLEMENTED: plan42c; conformance-tested dev9]
Loop while condition holds.

```json
{ "op": "while",
  "cond": {"op":"var","name":"running"},
  "body": [ ...statements... ] }
```

Backends: Python `while cond:`, Rust `while cond { }`, OORexx `do while cond`

### 2.10 TRY  [IMPLEMENTED: plan42c; conformance-tested dev9]
Exception / error handling block.

```json
{ "op": "try",
  "body":    [ ...statements... ],
  "catches": [
    { "type": "IOError", "var": "e",
      "body": [{"op":"output","expr":"e"}] }
  ],
  "finally": [ ...statements... ] }
```

Backends: Python `try/except/finally`,
          Rust `match result { Ok(v) => ..., Err(e) => ... }` (via Result),
          OORexx `signal on / condition('O')`

### 2.11 RAISE  [IMPLEMENTED: plan42c; conformance-tested dev9]
Raise / throw an error.

```json
{ "op": "raise",
  "type": "ValueError",
  "message": {"op":"literal","value":"bad input"} }
```

### 2.12 MATCH  [IMPLEMENTED: plan42c; conformance-tested dev9]
Pattern match / select-when.

```json
{ "op": "match",
  "expr": {"op":"var","name":"op_code"},
  "arms": [
    {"pattern":"LITERAL", "body":[...]},
    {"pattern":"VAR",     "body":[...]},
    {"pattern":null,      "body":[...]}
  ] }
```

null pattern = default/otherwise arm.
Backends: Python `match/case` (3.10+) or if/elif chain,
          Rust `match`, OORexx `select/when/otherwise`

### 2.13 CONTINUE / BREAK
Loop control.

```json
{ "op": "continue" }
{ "op": "break" }
```

---

## 3. EXPRESSION NODES

Expressions appear in: value/expr/cond fields of statements, and args arrays.
Bare strings in args positions are treated as variable references (VAR).

### 3.1 LITERAL
A constant value.

```json
{"op":"literal","value":42}
{"op":"literal","value":"hello","type":"str"}
{"op":"literal","value":["en","fr"],"type":"list"}
{"op":"literal","value":{"a":1},"type":"dict"}
{"op":"literal","value":true,"type":"bool"}
```

type field disambiguates when value could be misread (e.g. "words" as var vs string).

### 3.2 NIL
The null/None/nil value.

```json
{"op":"nil"}
```

### 3.3 VAR
Explicit variable reference (preferred over bare string in args).

```json
{"op":"var","name":"handles"}
{"op":"var","name":"lang","type":"str"}
```

### 3.4 CAST
Type coercion.

```json
{"op":"cast","expr":{"op":"var","name":"count"},"to":"str"}
{"op":"cast","expr":{"op":"var","name":"raw"},  "to":"int"}
```

| to    | Python        | OORexx   | Rust                          |
|-------|---------------|----------|-------------------------------|
| str   | str(x)        | ''||x    | x.to_string()                 |
| int   | int(x)        | x+0      | x.parse::<i64>().unwrap_or(0) |
| float | float(x)      | x+0.0    | x.parse::<f64>().unwrap_or(0.0) |
| bool  | bool(x)       | x==1     | x != 0                        |
| list  | list(x)       | .Array~new | Vec::from(x)                |
| dict  | dict(x)       | .Directory~new | HashMap::from(x)      |

### 3.5 CONCAT
String concatenation. Backends use native idiom.

```json
{"op":"concat",
 "left":{"op":"var","name":"word"},
 "right":{"op":"literal","value":"\t","type":"str"}}
```

Backends: Python `str(l)+str(r)`, OORexx `l||r`, Rust `format!("{}{}",l,r)`

### 3.6 FORMAT  [IMPLEMENTED: plan42c; conformance-tested dev9]
Template string with named or positional slots. Preferred over nested CONCAT.

```json
{"op":"format",
 "template":"{word}\t{pos}\n",
 "args":{"word":{"op":"var","name":"word"},
         "pos": {"op":"var","name":"pos"}}}
```

Backends: Python `f"{word}\t{pos}\n"`,
          Rust   `format!("{}\t{}\n", word, pos)`,
          OORexx `word||'09'x||pos||'0a'x`

### 3.7 Binary operators
All take left and right expression fields.

| op  | meaning       | Python | OORexx | Rust |
|-----|---------------|--------|--------|------|
| ADD | addition      | +      | +      | +    |
| SUB | subtraction   | -      | -      | -    |
| MUL | multiply      | *      | *      | *    |
| DIV | divide        | /      | /      | /    |
| MOD | modulo        | %      | //     | %    |
| EQ  | equal         | ==     | =      | ==   |
| NEQ | not equal     | !=     | \=     | !=   |
| GT  | greater       | >      | >      | >    |
| LT  | less          | <      | <      | <    |
| GTE | greater/equal | >=     | >=     | >=   |
| LTE | less/equal    | <=     | <=     | <=   |
| AND | logical and   | and    | &      | &&   |
| OR  | logical or    | or     | \|     | \|\| |

### 3.8 NOT
Logical negation.

```json
{"op":"not","value":{"op":"var","name":"found"}}
```

### 3.9 IN  [IMPLEMENTED: plan42c; conformance-tested dev9]
Membership test.

```json
{"op":"in",
 "item": {"op":"var","name":"lang"},
 "collection": {"op":"var","name":"target_langs"}}
```

Backends: Python `item in collection`,
          Rust   `collection.contains(&item)`,
          OORexx `collection~hasIndex(item)` or `wordpos(item,collection)>0`

Replaces the Python-ism `collection.__contains__(item)` pattern.

### 3.10 INDEX
Subscript / element access.

```json
{"op":"index",
 "obj":   {"op":"var","name":"entry"},
 "index": {"op":"literal","value":"word","type":"str"}}
```

Backends: Python `obj[index]`, Rust `obj[&index]` / `obj.get(&index)`,
          OORexx `obj~at(index)`

### 3.11 SLICE  [IMPLEMENTED: plan42c; conformance-tested dev9]
Sub-sequence extraction.

```json
{"op":"slice",
 "obj":   {"op":"var","name":"items"},
 "from":  {"op":"literal","value":0},
 "to":    {"op":"literal","value":10}}
```

Backends: Python `obj[from:to]`, Rust `&obj[from..to]`,
          OORexx `obj~section(from+1, to-from)`

### 3.12 TERNARY  [IMPLEMENTED: plan42c; conformance-tested dev9]
Inline conditional expression.

```json
{"op":"ternary",
 "cond":  {"op":"gt","left":"score","right":{"op":"literal","value":0}},
 "then":  {"op":"var","name":"score"},
 "else":  {"op":"literal","value":0}}
```

Backends: Python `then if cond else else`,
          Rust   `if cond { then } else { else }`,
          OORexx conditional assignment pattern

### 3.13 LAMBDA  [IMPLEMENTED: plan42c; conformance-tested dev9]
Inline anonymous function, primarily for sort keys and map/filter.

```json
{"op":"lambda",
 "params": ["x"],
 "body":   {"op":"index","obj":"x","index":{"op":"literal","value":0}}}
```

Backends: Python `lambda x: body`,
          Rust   `|x| body`,
          OORexx closure or inline .do block (limited support)

### 3.14 IMPL_USE (expression form)
IMPL_USE may appear as an expression when it has a return value.

```json
{"op":"impl_use",
 "name":"preferred.data.jsonl_parse",
 "args":["raw_line"]}
```

### 3.15 METHOD
Object method call expression.

```json
{"op":"method",
 "obj":  {"op":"var","name":"entry"},
 "name": "get",
 "args": [{"op":"literal","value":"word"},{"op":"literal","value":""}]}
```

Note: Python-ism method names (__len__, __contains__, __bool__) are flagged
by the preflight checker. Use IN, LEN (planned), or CAST instead.

---

## 4. TYPE SYSTEM

Types are optional annotations on literals, declares, params, and routines.
Backends without static typing (Python, OORexx, Bash) use them for cast
generation only. Typed backends (Rust, Java, C++) require them for compilation.

### 4.1 Primitive types
str, int, float, bool, bytes

### 4.2 Collection types
list, dict, set, tuple

### 4.3 Typed collections  [PLANNED]
For Rust and Java backends, element types are needed.

```json
{"type": "list<str>"}
{"type": "dict<str,str>"}
{"type": "option<str>"}
```

### 4.4 NULLABLE  [PLANNED]
Marks a value as potentially absent.

```json
{"op":"declare","name":"ipa","type":"option<str>",
 "value":{"op":"nil"}}
```

Backends: Python `Optional[str]` (type hint only),
          Rust   `Option<String>`,
          OORexx `.nil` check pattern

### 4.5 STRUCT / RECORD  [IMPLEMENTED: plan42c python3 and ooRexx; conformance-tested dev19]
Named data structure definition (top-level node). Section 8.2 gives the
field list form, the value-copy rule and the lowering.

```json
{ "op": "struct",
  "name": "WordEntry",
  "fields": {
    "word":   "str",
    "pos":    "str",
    "topics": "list<str>",
    "ipa":    "option<str>"
  } }
```

Backends: Python `@dataclass`, Rust `struct`, OORexx `::class`

---

## 5. PREFERRED CAPABILITY REGISTRY

Preferred capabilities are cross-language standard library functions.
Backends provide native implementations; specs reference them by name.

| Name                              | Purpose                              |
|-----------------------------------|--------------------------------------|
| preferred.file.stream_lines       | Stream file as line iterator         |
| preferred.data.jsonl_parse        | Parse one JSONL line -> dict or nil  |
| preferred.ui.progress             | Emit progress tick to stderr         |
| preferred.file.multiwrite_open    | Open N files keyed by (lang, suffix) |
| preferred.file.multiwrite_write   | Write to one of the open handles     |
| preferred.file.multiwrite_close   | Flush and close all handles          |
| preferred.file.write_tsv          | Write dict or rows as TSV            |
| preferred.data.soundex_from_ipa   | Build soundex bucket index from IPA  |
| preferred.string.normalise_unicode| NFC normalise a unicode string       |
| preferred.data.soundex            | Soundex key for a string             |

Section 8.5 (1.4) adds the library table: preferred.string.*,
preferred.list.*, preferred.dict.* and preferred.math.*, one row per
function, with a status per target.

---

## 6. VERSIONING

The `op` field is the stable identity of each node type. New fields on existing
ops are always optional and backward-compatible. New ops are additive.

[PLANNED] nodes are specified here but not yet implemented in any backend.
Backends MUST emit `_p42_unresolved_impl(name)` (or equivalent loud failure)
for any op or impl they do not support, rather than silently generating wrong
code.


---

## 7. VERSION 1.2 ADDITIONS (dev9, 18 Dec 2026)

Every addition below is emitted by `tools/py2plan42.py` and rendered by
`tools/plan42c.py`. "Rexx" means both the ooRexx and the Classic Rexx
backends unless stated. A target that cannot carry a node must fail loudly
(compatibility issue plus `p42_unresolved_impl` in the output), never emit a
comment that looks generated.

### 7.1 Statements

| op | fields | Python | ooRexx | Classic Rexx |
|----|--------|--------|--------|--------------|
| expr | expr | expression statement | `obj~m(...)` / `call r ...` / discard | `call r ...` / discard |
| assert | cond, message? | `assert` | `if \(cond) then call p42_raise 'AssertionError', msg` | same |
| with | items [{context, var?}], body | `with` | refused loudly (fatal at run time; compatibility high) | same |
| pass | — | `pass` | `nop` | `nop` |
| delete | target | `del` | `drop name` for a plain variable; any other target refused loudly | same |
| import | module, names?, as? | `import` | refused loudly (fatal at run time; compatibility high) | same |
| raise | condition, message? (expr) | `raise C(msg)` | `p42_raise` (raises SYNTAX 98.900; the program ends with a non-zero rc) | `p42_raise` (`exit 98`) |
| try | body, catches, finally? | try/except/finally | per backend | per backend |

### 7.2 Expressions

| op | fields | notes |
|----|--------|-------|
| pow, floordiv | left, right | Rexx `**` and `%`. `%` truncates toward zero, Python `//` floors: they differ for negative operands. |
| is, is_not | left, right | Rexx `==` / `\==` (strict comparison) |
| list, tuple, set | items | non-literal displays |
| dict | entries [{key, value}] | non-literal display |
| list_comp, set_comp, gen_expr | expr, var, in, ifs | one generator only; Python native |
| dict_comp | key, value, var, in, ifs | one generator only; Python native |
| attribute | obj, name | ooRexx `obj~name` |
| cast | expr, to | front end maps `str() int() float() bool()`. Rexx `int` is `trunc()`, `float` is `p42_number()`; the `+ 0` coercion is not used. |
| len | expr | front end maps `len()`; Rexx `p42_len` |
| new | class, args | front end maps calls of classes defined in the same module |

### 7.3 Fields on existing nodes

* `kwargs` on call, method and new: `[{"name": n, "value": expr}]`. Python
  renders `n=value`. Every other target refuses (compatibility kind
  `keyword_arguments`, high) because it has no keyword arguments.
* `param_defaults` on routine and method: `{param: expr}`. Python
  `p = value`; ooRexx `use arg p = value`; Classic Rexx
  `if arg(i, 'O') then p = value`.
* `target` on assign may be a structured node (attribute or index).
  ooRexx: `obj[key] = v`, `obj~name = v`. Classic Rexx refuses.
  Unpacking (`a, b = x`) has no Plan42 form; the front end keeps it raw.
* ooRexx classes declare `::attribute n` for every `self.n` their methods
  use. Python `__init__` becomes ooRexx `init`.
* A literal string may contain line ends; Rexx backends emit them as
  `'0a'x` and `'0d'x` joined by concatenation.
* A JSON object literal is a `.Directory` on ooRexx (`p42_dict`).

### 7.4 Embedded source (front-end fallback)

A front end that cannot express a statement keeps it as an `impl` with
`"raw": true, "statement": true` and an `abstract` that says why. Python
renders the statements inline, in the caller's scope. Every other target
refuses. The compatibility status of a program with any embedded source is
`emulated` (Python) or `runtime_unresolved` (others), never `native`.

### 7.5 Semantic caveats a lower table must record

* Rexx `p42_ternary` evaluates both arms (Python evaluates one).
* Booleans: Classic Rexx prints `1`/`0`. ooRexx prints `True`/`False` when
  the printed or formatted expression is known to be boolean (a true/false
  literal, a comparison, `in`, `not`, `and`, `or`); a boolean held in a
  variable still prints `1`/`0`. Compare booleans, do not print them, in
  tests that span targets.
* Lists: ooRexx lists are `.Array` objects. `p42_index`, `p42_setindex`,
  `p42_slice` and `p42_iter` give Python's 0-based, negative-index and
  slice semantics; `print` and `str()` render lists and dictionaries as
  Python does (`p42_str`). Dictionary iteration order is the `.Directory`
  order, not insertion order. Classic Rexx keeps lists as blank-delimited
  words and has no method calls, so a list method (`append`) is refused
  loudly there.
* Text: `in` on text is a substring test; index and slice on text are by
  character (ooRexx).
* TRY on Rexx is lowered with SIGNAL ON SYNTAX. A TRY inside a loop, or a
  TRY with FINALLY whose body holds RETURN, BREAK or CONTINUE, is refused
  (SIGNAL would end the loop or skip the FINALLY); only the first catch is
  used; FINALLY runs before an uncaught condition stops the program.
* Integer division and modulo: from dev10 every backend floors and takes
  the divisor's sign, as Python does (p42_floordiv, p42_mod).
* Bash (dev10): every value is one word, so text that looks like an integer
  and an integer are the same value; `+` joins when either operand is known
  text (a literal, concat, format, index, slice, str()) and otherwise sums
  two integers. Lists and dictionaries are refused. A raise inside a
  try/finally stops the script before the finally runs.
* C (dev10): routines are void; return values, calls inside expressions,
  dictionaries and strings built outside output are refused.
* Rexx and Bash keep Python's short-circuit `and`/`or` and lazy ternary
  (dev10).

### 7.6 Evidence

`tests/plan42_conformance.rex` runs each case in `tests/conformance/cases.json`
through every route and compares output line for line. Required routes:
run_plan42 python3 and oorexx, plan42c python3, oorexx and classicrexx.
Bash and C are measured, not required (see docs/PLAN42_DEV9_CORE_FIXES.md).

---

## 8. VERSION 1.4 ADDITIONS (dev19, 22 Dec 2026)

Every node below is lowered by `tools/plan42c.py` (through
`tools/plan42_v14.py`) to python3 and ooRexx. Classic Rexx lowers 8.1 only.
Bash, C and Rust refuse every 1.4 node loudly. `--validate` checks the
fields of each 1.4 node (schema plan42.validate/3, `field_problems`).
A spec that uses a 1.4 node carries `"spec": "1.4"`.

Why these nodes: a census of what the front ends could not lift, over the
harvest's 434 Python files and 707 C files (docs/PLAN42_SPEC_1_4_DEV19.md).

### 8.1 Bitwise operators and C integer arithmetic (expressions)

| op | fields | meaning |
|----|--------|---------|
| bit_and, bit_or, bit_xor | left, right, width?, signed? | bitwise on whole numbers in two's complement |
| bit_not | value, width?, signed? | every bit inverted: -x - 1 without a width |
| shl, shr | left, right, width?, signed? | shift by a count of 0 or more; shr keeps the sign (floors) |
| wrap | expr, width, signed? | the value reduced to `width` bits, read as signed (default) or unsigned |
| trunc_div | left, right | quotient truncated toward zero (C `/` on whole numbers, Rexx `%`) |
| trunc_mod | left, right | remainder with the dividend's sign (C `%`, Rexx `//`) |

* `width` is 8, 16, 32 or 64. With a width the result is wrapped to it
  (`wrap`). Without one the numbers are unbounded, as in Python.
* `floordiv` and `mod` (1.2) floor and take the divisor's sign. `trunc_div`
  and `trunc_mod` are the C pair. -7 with 2: floordiv -4, mod 1,
  trunc_div -3, trunc_mod -1.
* A negative shift count, division by zero, or an operand that is not a
  whole number raises (ValueError, ZeroDivisionError, TypeError).
* Rexx: whole numbers are exact to 30 digits (`::options digits 30`,
  `numeric digits 30`). The Rexx default of 9 rounded 4294967295 + 1 to
  4.29496730E+9 without a message; that applied to every Rexx lowering
  before dev19. Bitwise operands on Rexx must be below 2**126 in size;
  larger raises OverflowError.

### 8.2 Places, pointers and records

A **place** holds a value: a variable, an item of a list, a field of a
record or object. A **pointer** is nil or names one place. This is a
reference model, not C's byte memory: there are no addresses, and a place is
read as what was stored in it.

| op | fields | meaning |
|----|--------|---------|
| addr_of | target | pointer to a place. target: a variable name, `index`, `attribute`, or `deref` (`&*p` is p) |
| deref | ptr | the value at the place. As an `assign` target: store there |
| ptr_offset | ptr, offset | pointer `offset` items further along the same list (offset may be negative) |
| ptr_diff | left, right | number of items between two pointers into one list |
| sizeof | type, bytes?, abi? | size of a C type or object in bytes, as computed for the ABI named in `abi` |
| copy | expr | value copy: a record or list is copied with the records and lists it holds; pointers in it are shared |
| struct (top level) | name, fields | a record type. fields: `[{"name", "type", "count"?, "default"?}]` (the 1.1 `{name: type}` form is still read) |

* Pointers compare with eq and neq (same place), and with lt, lte, gt, gte
  when both point into one list. A pointer is true; nil is false.
* A pointer one past the last item may be formed and compared. Reading or
  storing through a pointer outside its list raises IndexError.
* `ptr_offset` on a pointer to a variable or field raises TypeError unless
  the offset is 0. Dereferencing nil raises ValueError; dereferencing a
  value that is not a pointer (text, a number) raises TypeError.
* Field types: int, float, str, bool, list, dict, the name of another
  struct (the field holds a record of its own), or anything else (nil, for
  a pointer). `count` makes the field a list of that many values.
* `new` with a struct's name takes the fields in order; missing fields get
  the type's zero value.
* `assign` whose value is a `copy`: when the target already holds a record
  of the same struct, that record takes the fields and keeps its identity,
  so pointers to it and to its fields stay valid (C struct assignment).
* `sizeof` is lowered as the recorded `bytes`; compatibility reports it as
  `abi_dependent` (low). Without `bytes` every target refuses it.
* Outside the model, and kept raw by the C front end: unions, a pointer
  cast that changes the pointee type, conversions between pointers and
  integers (other than the null pointer), bit-fields as places, pointer
  arithmetic on text. malloc and free are ordinary external calls: no
  target lowers them.

Lowering. python3: `_P42Ptr`; a local variable whose address is taken gets
a get/set pair (`nonlocal`), a module variable one with `global`. ooRexx:
`.P42Ptr`; a local variable whose address is taken lives in a `.P42Var`
for the whole routine (a loop variable cannot, and is refused); a struct is
a class under `.P42Record`.

### 8.3 Routines as values (expressions)

| op | fields | meaning |
|----|--------|---------|
| func_ref | name | the routine of that name, as a value |
| invoke | callee, args?, kwargs? | call the routine a value holds |

ooRexx: `func_ref` is the package's Routine object; `invoke` of anything
that is not one raises TypeError.

### 8.4 Object operations and unpacking

| op | kind | fields | meaning |
|----|------|--------|---------|
| is_instance | expr | obj, class | true when obj is an instance of the class (a name, or a list of names: any of them) or of a subclass |
| has_attr | expr | obj, name | true when the object has that attribute or method |
| get_attr | expr | obj, name, default? | the attribute of that name; the default, or AttributeError, when absent |
| set_attr | stmt | obj, name, value | set the attribute of that name |
| type_of | expr | expr | the class of a value |
| super_call | expr | name, args?, kwargs? | call the parent class's method of that name on self |
| unpack | stmt | targets, value | assign the items of a collection to that many places; a different count raises ValueError |
| for_each | stmt | vars (in place of var) | each item is unpacked into the variables |

* ooRexx answers `is_instance` for classes the spec defines and for
  `dict`. Numbers and text are one type in Rexx, and list, tuple and set
  are all arrays, so `int`, `str`, `list` and the like are refused loudly
  rather than guessed.
* On ooRexx a class name used as a value is the class object (`.Name`).
  An assignment to a dotted name (`self.x = v`) is a message
  (`self~x = v`); before dev19 it assigned a local variable `self_x`.
* A dictionary display with computed entries (`dict`, 1.2) now lowers on
  ooRexx (`p42_dict`); it was refused.

### 8.5 The library table

Library functions are `impl_use` of a `preferred.` name (section 5). The
families preferred.string, preferred.list, preferred.dict and
preferred.math now have one row per function. A name under those families
that is not in the table is **unknown** on every target and makes the spec
invalid. (Before 1.4 the prefixes preferred.string. and preferred.math.
reported "native" for any leaf on every target, and python3 emitted a call
to a helper that did not exist.)

Meanings are Python's. Positions are 0-based. The first argument is the
value worked on (for `join`, the separator). python3: native. ooRexx:
runtime routines, emitted only when used. Every other target: refused.

| name | arguments | returns | meaning |
|---|---|---|---|
| preferred.dict.clear | 1 | nil | remove every key (changes the dictionary) |
| preferred.dict.copy | 1 | dict | new dictionary with the same keys and values |
| preferred.dict.get | 2-3 | value | value for a key, or a default (nil when not given) |
| preferred.dict.items | 1 | list | list of [key, value] pairs (same order as keys) |
| preferred.dict.keys | 1 | list | list of the keys (insertion order on Python; unordered on ooRexx) |
| preferred.dict.pop | 2-3 | value | remove a key and return its value, or a default |
| preferred.dict.setdefault | 3 | value | value for a key, first storing a default when the key is absent |
| preferred.dict.update | 2 | nil | copy every key of another dictionary in (changes the dictionary) |
| preferred.dict.values | 1 | list | list of the values (same order as keys) |
| preferred.list.all | 1 | bool | true when every item is true |
| preferred.list.any | 1 | bool | true when any item is true |
| preferred.list.append | 2 | nil | add one item at the end (changes the list) |
| preferred.list.clear | 1 | nil | remove every item (changes the list) |
| preferred.list.copy | 1 | list | new list with the same items |
| preferred.list.count | 2 | int | number of items equal to a value |
| preferred.list.enumerate | 1-2 | list | list of [position, item] pairs, positions from 0 or a start |
| preferred.list.extend | 2 | nil | add every item of another collection at the end (changes the list) |
| preferred.list.index | 2 | int | 0-based position of the first item equal to a value |
| preferred.list.insert | 3 | nil | insert an item before a 0-based position (changes the list) |
| preferred.list.max | 1 | value | largest item of a collection |
| preferred.list.min | 1 | value | smallest item of a collection |
| preferred.list.pop | 1-2 | value | remove and return the last item, or the item at a position |
| preferred.list.remove | 2 | nil | remove the first item equal to a value (changes the list) |
| preferred.list.reverse | 1 | nil | reverse the list in place |
| preferred.list.reversed | 1 | list | new list with the items in reverse order |
| preferred.list.sort | 1 | nil | sort the list in place, ascending (all numbers or all text) |
| preferred.list.sorted | 1 | list | new sorted list of a collection's items |
| preferred.list.sum | 1 | number | sum of the numbers in a collection |
| preferred.list.zip | 2 | list | list of [a, b] pairs, as long as the shorter collection |
| preferred.math.abs | 1 | number | absolute value |
| preferred.math.ceil | 1 | int | smallest whole number not below x |
| preferred.math.floor | 1 | int | largest whole number not above x |
| preferred.math.gcd | 2 | int | greatest common divisor of two whole numbers |
| preferred.math.max | 2-8 | number | largest of two or more numbers |
| preferred.math.min | 2-8 | number | smallest of two or more numbers |
| preferred.string.capitalize | 1 | text | first character upper case, the rest lower case |
| preferred.string.chr | 1 | text | one-character text for a code (0-127 on Rexx) |
| preferred.string.count | 2 | int | number of non-overlapping occurrences |
| preferred.string.endswith | 2 | bool | true when text ends with the suffix |
| preferred.string.find | 2 | int | 0-based position of the first occurrence, or -1 |
| preferred.string.isalnum | 1 | bool | true when text is one or more letters or digits |
| preferred.string.isalpha | 1 | bool | true when text is one or more letters (A-Z, a-z on Rexx) |
| preferred.string.isdigit | 1 | bool | true when text is one or more digits 0-9 |
| preferred.string.isspace | 1 | bool | true when text is one or more white space characters |
| preferred.string.join | 2 | text | the texts of a list joined by a separator (separator first) |
| preferred.string.ljust | 2-3 | text | text padded on the right to a width |
| preferred.string.lower | 1 | text | text in lower case |
| preferred.string.lstrip | 1-2 | text | text without leading white space (or the given characters) |
| preferred.string.ord | 1 | int | code of a one-character text (0-127 on Rexx) |
| preferred.string.replace | 3 | text | text with every occurrence of old replaced by new |
| preferred.string.repr | 1 | text | text of a value as source would write it |
| preferred.string.rjust | 2-3 | text | text padded on the left to a width |
| preferred.string.rstrip | 1-2 | text | text without trailing white space (or the given characters) |
| preferred.string.split | 1-2 | list | list of the parts of text: split at runs of white space, or at each separator |
| preferred.string.splitlines | 1 | list | list of the lines of text, without line ends |
| preferred.string.startswith | 2 | bool | true when text starts with the prefix |
| preferred.string.strip | 1-2 | text | text without leading and trailing white space (or the given characters) |
| preferred.string.upper | 1 | text | text in upper case |
| preferred.string.zfill | 2 | text | text padded on the left with zeros to a width, after any sign |

* Order: a Python dictionary keeps insertion order; an ooRexx Directory
  does not. Sort keys before printing them in tests that span targets.
* `enumerate` and `zip` give pairs for `for_each` with `vars`; print a
  `list` of them, not the result itself.
* Text functions on Rexx are per byte: `ord`, `chr`, `isalpha` and case
  changes cover ASCII, and `ord`/`chr` above 127 raise.
* `sort`, `sorted`, `min` and `max` of a collection need all numbers or all
  text; a mix raises TypeError.

**Methods.** A `method` node whose name is one of the library's
(append, capitalize, clear, copy, count, endswith, extend, find, get, index, insert, isalnum, isalpha, isdigit, isspace, items, join, keys, ljust, lower, lstrip, pop, remove, replace, reverse, rjust, rstrip, setdefault, sort, split, splitlines, startswith, strip, update, upper, values, zfill) is lowered on ooRexx through `p42_send`: when the receiver is a
String, an Array or a Directory the library function runs; any other
receiver gets the message. A direct message would be silently wrong:
`Directory~items` is a count, `Array~remove` takes an index,
`Array~insert` takes its arguments the other way round, and `Array~sort`
orders numbers as text. python3 sends the method as before.

The Python front end writes the `impl_use` form when the receiver is
evidently text, a list or a dictionary (a literal, a display, or a local
variable every binding of which is one), and for builtins the module never
rebinds (`sorted`, `min`, `max`, `sum`, `abs`, `any`, `all`, `reversed`,
`ord`, `chr`, `repr`, `enumerate`, `zip`). Otherwise it keeps `method`.

### 8.6 Evidence

* Conformance cases v14_bits, v14_pointers, v14_objects and v14_library
  (`tests/conformance/v14/`), required on run_plan42 python3 and ooRexx
  and on plan42c python3, ooRexx and Classic Rexx (which must refuse the
  last three loudly).
* `tests/frontend/py_v14.py`: lifts with no raw fallback; python3 and
  ooRexx lowerings print what the original prints.
* `tests/frontend/c_v14.c`: compiled with the host C compiler; its lift,
  lowered to python3 and to ooRexx, prints what the compiled program prints.

---

## 9. VERSION 1.5 ADDITIONS (dev20, 22 Dec 2026)

Lowered by `tools/plan42c.py` through `tools/plan42_v14.py`. A spec that
uses a node of this section carries `"spec": "1.5"`; `--validate` (schema
plan42.validate/4) lists a node newer than the spec's own label under
`label_problems` and the spec is then invalid.

### 9.1 Loops

| op | fields | meaning |
|----|--------|---------|
| until | cond, body | **tests before the body**: repeat while the condition is false. No pass when it is true on entry |
| do_while | cond, body | the body runs, then the condition is tested; repeat while it is true. `continue` goes to the test |

`until` was in the vocabulary since 1.0 without a definition, and the
targets disagreed: python3, C and Bash tested before the body, the two Rexx
targets after it (`DO UNTIL`), so a Rexx lowering ran the body once more
when the condition was true on entry. From dev20 every target tests before
the body. `do_while` is the loop that tests afterwards (C `do { } while`).

Targets: `until` all; `do_while` python3, ooRexx, Classic Rexx.

### 9.2 Allocation (extends the pointer model of 8.2)

| op | kind | fields | meaning |
|----|------|--------|---------|
| alloc | expr | type, count | a fresh list of `count` zero values of `type`; a pointer to the first |
| free | stmt | ptr | release what `alloc` gave; `free` of nil does nothing |

* `type`: a struct name (each item is a record of its own), `int`, `float`,
  `str`, `bool`, or anything else (nil, for pointers).
* After `free` the list is empty: a read or store through any pointer into
  it raises IndexError. `free` of a pointer that is not the one `alloc`
  returned raises TypeError. A negative count raises ValueError.
* The C front end writes `alloc` for `malloc(sizeof(T))`,
  `malloc(n * sizeof(T))` and `calloc(n, sizeof(T))` converted to `T *`.
  An allocation of bytes, or of a size that is not a whole number of `T`,
  stays an external call; `realloc` stays an external call.

Targets: python3, ooRexx.

### 9.3 Arguments, slices and raise (python3 only)

| op | kind | fields | meaning |
|----|------|--------|---------|
| spread | expr | expr | inside call arguments or a list, tuple or set display: every item of the collection, in place |
| slice_step | expr | obj, from?, to?, step | every `step`-th item from `from` up to `to`; a negative step walks backwards |
| raise_value | stmt | expr, cause? | raise the exception object the expression gives, optionally naming its cause |

* A `kwargs` entry whose name is `"**"` spreads a dictionary as keyword
  arguments.
* `param_kinds` on a routine or method: `{name: "vararg" | "kwarg" |
  "kwonly"}` for a parameter that takes the rest of the positional
  arguments, the rest of the keyword arguments, or may only be passed by
  keyword. Before dev20 `def f(*rest)` was lowered as `def f(rest)`.
* `slice_step` is a node of its own, and not a `step` field on `slice`, so
  that a target which cannot step refuses it instead of ignoring the step.

Every other target refuses these: ooRexx and Classic Rexx loudly at run
time; compatibility reports them high.

### 9.4 What the C front end now guarantees (c2plan42 0.7)

* `for (i = a; i < b; i += s)` is `for_range` only when `i` is a local
  scalar whose address is never taken, the body does not assign it, and the
  limit has the same value on every pass. `for_range` reads its limit once;
  C reads it on every pass.
* The value a C loop leaves in its variable is the first one that failed
  the test; `for_range` leaves the last one used. When that value can be
  read later, an assignment of C's value follows the loop, or the loop is
  written as `while`.
* `++`, `--` and assignments inside an expression are moved out to
  statements before or after it, only when the variable is a local scalar
  whose address is never taken, the effect is not under `&&`, `||` or `?:`,
  and the variable appears nowhere else in the expression.
* `switch` is an `if`/`elif` chain when no case falls through and no
  `break` inside a case is nested in another statement.
* Everything else stays a raw fallback with the reason.

### 9.5 Evidence

* Conformance cases v15_loops (python3, ooRexx, Classic Rexx), v15_memory
  (python3, ooRexx) and v15_python (python3; the Rexx targets must refuse).
* `tests/frontend/c_v15.c`: linked list with malloc and free, switch, loops
  with several clauses, effects inside expressions, do-while with continue,
  a loop variable read after its loop, a limit changed inside the loop. The
  program gcc builds, its python3 lowering and its ooRexx lowering print
  the same 20 lines.

## 10. VERSION 1.6 ADDITIONS (dev21, 23 Dec 2026)

Lowered by `tools/plan42c.py` through `tools/plan42_v14.py`. A spec that
uses a node or field of this section carries `"spec": "1.6"`.

### 10.1 BLOCK and LEAVE

| op | kind | fields | meaning |
|----|------|--------|---------|
| block | stmt | name, body | run the body |
| leave | stmt | name | end the nearest enclosing `block` of that name; go on after it |

* `leave` must be inside a `block` of its name in the same routine.
  `--validate` reports any other `leave` under `field_problems`.
* `leave` may sit inside loops and other blocks: it ends them all, up to
  and including its block.
* `break`, `continue` and `return` inside a block keep their meaning: a
  block is not a loop.
* A name may be used again by a block after or inside another; `leave`
  ends the nearest one.

Lowering. python3: a block with every `leave` directly in it, and with no
`break` or `continue` that goes to a loop outside it, is a loop that runs
once and `leave` is `break`; any other block is `try` and `leave` raises
`_P42Leave(name)`, which the block of that name catches. ooRexx: `do label
p42_blk_<name>` and `leave p42_blk_<name>`. Classic Rexx: a loop that runs
once, `do p42_blk_<name> = 1 to 1`; a block that a `break` or `continue`
would have to pass through is refused there. C and Bash: refused.

On python3 `_P42Leave` is a BaseException: `except Exception` does not
catch it. A bare `except:` or `except BaseException:` between a `leave` and
its block would; the C front end, which is what writes these nodes, never
writes a `try`.

### 10.2 Unions (extends STRUCT, 4.5 and 8.2)

A `struct` node with `"union": true` is a record with one live member.

* A store to a member makes it the live member.
* A read of the live member gives its value. A read of any other member
  raises: C would give the live member's bytes read as another type, and
  Plan42 does not model bytes.
* A union nothing has stored to reads as zero-filled storage: the first
  read of a member gives that member's zero value and makes it live.
* `new` with one argument stores it to the first member (C's `{v}`).
* Copy and assignment copy the live member only.

Targets: python3, ooRexx.

### 10.3 Generators, await, formats, imports (python3 only)

| op | kind | fields | meaning |
|----|------|--------|---------|
| yield | expr | expr? | give a value to the caller of a generator; its value is what the caller sends back |
| yield_from | expr | expr | yield every value of another generator |
| await | expr | expr | wait for an awaitable |
| format_value | expr | expr, conv?, spec? | the text `format(value, spec)`; `conv` is `r`, `s` or `a` (repr, str, ascii) and is applied first |
| walrus | expr | name, expr | bind the name and give the value (`:=`) |
| import_from | stmt | names, module?, level? | `from <level dots><module> import ...`; `names` is `["*"]` or a list of `{name, as?}` |
| bytes | expr | hex | a bytes value; `hex` is two hexadecimal digits per byte |
| ellipsis | expr | | the value `...` |

`yield`, `await` and `walrus` were lowered by the python3 backend before
dev21, but were in no document and no front end wrote them. A spec that
uses them needs no newer label than before; the other nodes of this table
need `"spec": "1.6"`.

Fields on existing nodes:

* `decorators` on `routine`, `method` and `class`: a list of expressions,
  outermost first. A method whose decorators include `staticmethod` takes
  no `self`.
* `flags: ["async"]` on `routine` (a `method` had it already).
* `import` nodes are written one per module, so `import a, b as c` is two.

Every other target refuses these. A routine or method that a target cannot
carry (decorators, async, or the `param_kinds` of 9.3) refuses when it is
called: ooRexx, Classic Rexx, C and Bash each write the refusal as the
first statement of the routine. Before dev21 Classic Rexx, C and Bash wrote
such a routine without it. A class ooRexx cannot carry (decorators, more
than one parent, class keywords) makes the ooRexx program refuse before
anything runs.

### 10.4 Faults in the lowering that dev21 repairs

Present since the June framework and dev9; found on 23 Dec 2026.

* Decorators were recorded as text under `python` and the python3 lowering
  did not write them: `@functools.lru_cache`, `@property`, `@staticmethod`,
  `@dataclass`, `@contextmanager` and every project decorator were lost.
* A static method was written with a `self` parameter added.
* `async def` at module level was written as `def`.
* A class with several bases was written with the first one only, and
  `metaclass=` and other class keywords were not written.
* A display of constants was lifted as one LITERAL through JSON: a tuple
  or a set became a list (`(1, 2)` was `[1, 2]`), `{1: v}` became
  `{"1": v}`, and a tuple key became its text. A bytes constant was lifted
  as text (`b"x"` was `"x"`), `...` as the text `"Ellipsis"`. Now only a
  constant JSON holds as it is becomes a LITERAL; tuples, sets and
  dictionaries with other keys are TUPLE, SET and DICT nodes; bytes and
  `...` have nodes; a complex number stays raw.
* A parameter named `_` or `__` was renamed `_p42_value` (twice: a
  duplicate parameter).
* `from __future__ import x` was written after the helpers, where Python
  rejects it; it is now written with the imports at the top.
* A raw statement of several lines was written with the source file's
  indentation on every line after the first. It is now written relative to
  its own first line; a raw statement that does not parse at its recorded
  column is refused, not guessed at.
* An empty SET was written `{}`, which is an empty dictionary.
* Of the 434 Python files of the harvest targets, the python3 lowering of
  289 compiled before these repairs; 433 compile after them (the last one
  held `return (yield)` written without its parentheses, also repaired).

### 10.5 What the C front end now guarantees (c2plan42 0.8)

* **Parse errors.** After an error libclang guesses: an undeclared function
  is `int f()`, an unknown type name is `int`, and a statement it cannot
  read is dropped. After the first missing header it reported nothing
  more. 0.4 to 0.7 lifted the guesses: `return scale_it(x) / 2;` with
  `scale_it` undeclared was lifted as an integer division. From 0.8 the
  file is parsed with keep-going, and these stay raw: a statement an error
  is in; a block the parser dropped a statement from; a function with an
  error before its body; a declaration an error is in, and every use of it
  or of a type named through it.
* A forward `goto` to a label that is a statement of an enclosing block,
  reached only by gotos before it in that block, is `block` and `leave`.
  A backward goto, a goto into a block, and a computed goto stay raw.
* A `switch` whose cases fall through, or that breaks from inside a nested
  statement, is a `block`: one `if` per group of cases, a flag that says a
  group above was entered and did not break, and `leave` for each break.
  The default must be the last group.
* `continue` in a `for` loop that is not a counted loop: the body is a
  `block` that `continue` leaves, and the loop's step follows it.
* A union with a record or pointer member is a `struct` with `"union":
  true`. A union of numbers only stays raw: such a union is there to read
  one member's bytes as another.
* A struct or union declared inside another and named only by its field is
  named `<outer>_<field>`.

### 10.6 Evidence

* Conformance cases v16_blocks (python3, ooRexx, Classic Rexx), v16_union
  (python3, ooRexx) and v16_python (python3; the Rexx targets must refuse).
* `tests/frontend/c_v16.c`: the goto-out idiom, a goto out of a loop, a
  switch with fall-through and a nested break, a switch inside a loop,
  continue in a for loop with two variables, a union with record and
  pointer members. The program gcc builds, its python3 lowering and its
  ooRexx lowering print the same 20 lines.
* `tests/frontend/c_missing_header.c`: every routine that touches an
  undeclared function or an unknown type is raw.
* `tests/frontend/py_v16.py`: decorators, a static method, a property, a
  dataclass, async and await, generators, f-string formats, `:=`, aliased
  and star imports. Its python3 lowering prints what the program prints.

---

## 11. VERSION 1.7 ADDITIONS (dev22, 24 Dec 2026)

Found by running each Python target's own tests on its python3 lowering
(sphere plan42-harvest, gap G15). Each item below was a silent change of
meaning: the lowering compiled and gave a different result. A spec that uses
a node or field of this section carries `"spec": "1.7"`.

### 11.1 NEG and POS

| op | kind | fields | meaning |
|----|------|--------|---------|
| neg | expr | value | the value with its sign changed, `-x` |
| pos | expr | value | `+x` |

Before 1.7 the Python front end wrote `-x` as `sub(0, x)` and dropped `+x`.
In Python these differ: `0 - x` needs an `int.__sub__` that knows the type
of `x` (a `timedelta` has none: pyyaml's timestamp constructor raised
TypeError), and `+x` calls `__pos__`, which can change the value
(`+Counter(...)` drops counts below one; `+Decimal(...)` rounds to the
context's precision). A numeric literal is still folded: `-1` is a literal.

Lowering. python3: `(-x)` and `(+x)`. Every other target: `neg` is
`sub(0, x)` and `pos` is `x`, as before, because these targets have only
numbers there.

### 11.2 Fields on existing nodes

* `annotation` on `declare`: the Python annotation as written, as text. The
  python3 lowering writes it verbatim; other targets ignore it. Before 1.7
  any annotation other than a basic type was written as `Any`.
* `bind: false` on `declare`: the declaration names a variable and binds no
  value (Python's `x: T` with no `= value`). The python3 lowering writes
  `x: T` and nothing else; every other target writes nothing. Before 1.7 it
  became `x: Any = None`, which binds the name: in a class with `__slots__`
  naming the same attribute that is a ValueError at class creation (click's
  `Exit.exit_code`), and in a dataclass it gives the field a default.
* `augmented` on `assign`: the binary operator of an augmented assignment
  (`add` for `+=`, and so on; the bitwise names of 8.1 included). `value`
  is still the plain form, `left op right`, for targets without in-place
  operators. The python3 lowering writes `target op= right`. In Python these
  differ: on a list `+=` extends the same object and takes any iterable;
  `x = x + y` raises TypeError for a tuple on the right and, for a list,
  binds a new list, so a loop walking the old one does not see the new items
  (more-itertools `factor`: `todo += (fact, n // fact)` inside `for n in
  todo`).

### 11.3 Changes that need no new label

* RAISE `message` and ASSERT `message` are expression slots, as every target
  but python3 already read them: a bare string there is a name. The python3
  lowering wrote it as a string (click: `raise Exit(code)` became
  `raise Exit('code')`).
* A Python `raise f(a)` with one argument is RAISE; with no argument, or more
  than one, it is RAISE_VALUE, which keeps the call. Before, `raise f()` was
  RAISE with no message and lowered to `raise f`: right for a class, wrong
  for a call that returns an exception (tenacity: `raise
  self.last_attempt.result()`).
* Python's builtin `zip`, `enumerate` and `reversed`, and the dictionary
  methods `keys`, `values` and `items`, are no longer lifted as the library
  functions of the same name. Those library functions give lists; Python's
  give lazy iterators or views. `zip(count(), ...)` over an infinite
  iterator never ended (more-itertools), and a dictionary view sees later
  changes to the dictionary. They stay ordinary calls.
* A Python class body runs top to bottom. The Python front end records the
  order of methods and other statements in `python.body_order` (`m` for the
  next method, `r` for the next statement of `python.residual_body`), and
  the python3 lowering follows it. Before, every method was written first,
  so a default that names a class attribute named it before it existed
  (structlog: `parameters=_all_parameters`). A writer that does not know
  `body_order` writes the old layout.
* A raw Python statement taken from an `elif` reads `if`, not `elif`. Before,
  the raw text did not parse on its own, the python3 lowering could not use
  it, and the branch was lost (dateutil `_parsetz`).
* The python3 lowering imports `pathlib.Path` and `typing.Any` only where
  the output reads the name without binding it. Before, it imported both
  into every module, which a program can see (click's
  `test_light_imports`). A call to an unresolved implementation always has
  its helper and raises NotImplementedError; it was a NameError when no
  other runtime helper was needed.

### 11.4 Evidence

* `tests/frontend/py_v17.py`: negation and `+` on a `timedelta`, a
  `Decimal` and a `Counter`; an annotation-only attribute beside
  `__slots__`; a dataclass with a `ClassVar`; `raise Exit(code)`; `raise
  make()`; `assert x, why`; `+=` on a list inside a loop that walks it,
  with `|=`, `//=`, `**=`, `^=` and `<<=`; a class body that uses a class
  attribute as a default; a raw `elif`; zip over an infinite iterator; a
  dictionary view. Its python3 lowering prints what the program prints.
* Behaviour check (oorexx_plan42_harvest 0.1-dev6, `p42h_behaviour.rex`):
  the nine third-party Python targets of the harvest, each at its pinned
  commit, run their own tests on a copy whose library modules are the
  python3 lowering. On dev22 every test that passes on the source passes on
  the lowering, in all nine.

---

## 12. VERSION 1.8 ADDITIONS (dev23, 24 Dec 2026)

Found by running CPython's own tests, with an interpreter built from the
harvest's pinned commit (3.15.3), on the python3 lowering of the standard
library targets, and by cases written beside them. As in section 11, each was
a silent change of meaning. A spec that uses a node or field of this section
carries `"spec": "1.8"`.

### 12.1 Fields and values on existing nodes

* `param_kinds` value `posonly` on `routine` and `method`: the parameter
  comes before Python's `/` and cannot be passed by keyword. The python3
  lowering writes the `/` after the last one; every other target ignores it
  (their parameters are positional). Before 1.8 the `/` was dropped, and
  `f(a=1)` was accepted where the source raises TypeError.
* `strict: true` on `concat`: Python's `+` with a text operand. The other
  operand is not made text: `'get' + None` raises TypeError, as in the
  source (configparser relies on it to reject a key). The python3 lowering
  writes `(a + b)`; every other target ignores the field and concatenates as
  before. Without `strict`, `concat` still coerces both sides to text, which
  is what Rexx's `||` means.
* `lazy: true` on `import` and `import_from`: Python 3.15's `lazy import`
  (PEP 810). The module is loaded when a name from it is first used. The
  python3 lowering writes `lazy`; before 1.8 the import was eager.
* `entry` on the spec: the name of the routine the program starts at, or
  `null` for a program with no entry. Without the field, the entry is the
  routine named `main`, as before 1.8. Every backend asks the same rule
  (`Backend.entry_node`), so one spec has one meaning on every target. The
  Python front end writes `"main"` when the module's guard is exactly `if
  __name__ == "__main__": main()`, and `null` otherwise: a module that
  defines `main` and never calls it does nothing when run, and before 1.8
  every target called that `main`. A spec with `entry: null` and a routine
  named `main` is labelled 1.8 (an older reader would call it); without such
  a routine the field changes nothing and adds no label.

### 12.2 Changes that need no new label

These use Python metadata (`python.*` and `source.*`), which other targets
ignore, as `python.body_order` does (11.3).

* `python.param_annotations` on `routine` and `method`: each parameter's
  annotation as written; `python.returns` (already recorded) is written as
  the return annotation. Before, the python3 lowering dropped both, so
  `typing.get_type_hints`, `functools.singledispatch` on an annotation, and
  any tool that reads `__annotations__` saw none.
* The python3 lowering writes `from __future__ import annotations` only when
  the program has it. Before, every module got it, which makes every
  annotation text; a dataclass or `get_type_hints` can see the difference.
  The writer's own annotations are builtin names and `Any`, which need it no
  more than they need importing.
* `python.doc` on `routine`, `method` and `class`, and `source.docstring` on
  the spec: the docstring as written, or null. The python3 lowering writes
  exactly that, and no docstring where there was none. Before, the cleaned
  text was written, a definition without a docstring got "Python function
  `f` converted to a Plan42 routine.", and a module's docstring was replaced
  by the writer's header with the source text pasted in unescaped
  (`json`'s doctests ran `\\` as `\`). `__doc__` is read by doctest,
  argparse and click help, and `-OO`.
* A method lifted from Python has its whole parameter list: the python3
  lowering no longer adds `self` when the first parameter has another name. A
  function in a class body may be a helper called while the class body runs
  (fractions: `_operator_fallbacks(monomorphic_operator, fallback_operator)`
  gained `self`, and the module did not import). A method from another front
  end still gains `self`.
* A Python program keeps its own entry (with `entry`, 12.1). When its guard
  is exactly `if __name__ == "__main__": main()`, the python3 lowering writes
  that back; any other guard is lifted with the module, and nothing is
  added. Before, an
  argparse parser with no arguments was put in front of `main()`, refusing
  every argument, and a lifted guard ran `main` a second time (`python -m
  json.tool --tab` failed on the second run).

### 12.3 Evidence

* `tests/frontend/py_v18.py`: positional-only parameters, a text `+` with
  `None` and a number, parameter and return annotations, `singledispatch` on
  an annotation, a class-body helper, docstrings present and absent, a raw
  module docstring with a backslash and a doctest, and a program's own entry
  guard with an argument. Its python3 lowering prints what the program
  prints; dev22's lowering gets every line wrong.
* Behaviour check (oorexx_plan42_harvest 0.1-dev7): CPython 3.15.3 built
  from commit 3c3c05ec04b6 runs its own tests (unittest, doctests included)
  on the lowering of csv, json, configparser, argparse, logging, textwrap,
  hashlib (with hmac and base64) and statistics (with fractions); the front
  end reads them with the same interpreter, whose grammar has `lazy import`.
* Conformance cases lifted_lists and lifted_scalars: their Python sources,
  `tests/frontend/py_lists.py` and `py_scalars.py`, defined `main` and never
  called it, so as Python they printed nothing while every target printed
  the case's lines. Each source now has the guard, prints the case's lines
  as Python, and is re-lifted (`entry: "main"`).

---

## 13. MEANINGS MADE PRECISE IN DEV24 (no new label)

Found by running ChatGPT's Rexxmas C corpus (208 C programs with the result
main returns, or the reason C gives none) through the C route, against the
program gcc builds (oorexx_plan42_harvest 0.1-dev8, `bin/p42h_cwitness.rex`).
Nothing here adds a node or a field; specification 1.8 stands.

### 13.1 Module variables of a C program

In a spec whose `source.language` is `c`, a top-level `declare` is one
variable that every routine shares: what a routine assigns, every other
routine and the entry read. Each target writes it so:

* python3: a routine that assigns it declares it `global`;
* Classic Rexx: every routine exposes it (`procedure expose`, with the
  constants);
* ooRexx: it lives in the directory `.p42g`, which the program sets up
  first; a `::routine` sees no variable of the program's prolog;
* C: a routine that uses it refuses when called (the C target writes no
  file-scope variables).

Before dev24 no target shared them: python3 made a local of an assigned one
(`UnboundLocalError`), ooRexx and Classic Rexx read the variable's name as
text (`a + b` gave `AB`), and the C target wrote C that did not compile. A
spec from any other front end keeps its module names as before: a Python
function that assigns a module name without `global` makes a local of its
own.

On ooRexx the constants of every program (`const`) also live in `.p42g`:
they were not visible in a `::routine` either (an enumerator read as its own
name).

### 13.2 The C front end (c2plan42 0.9)

* A comparison, `&&`, `||` and `!` used as a value are the int 0 or 1
  (`cast` int around the truth value); where Plan42 wants a condition (`if`,
  `while`, `do_while`, `until`, `ternary`, `assert`, and the operands of
  `and`, `or`, `not`) there is no cast. An operand of `&&`, `||` or `!` that
  is not itself a truth value is compared with zero (a pointer with nil).
  Before, `return a == b` gave a boolean (python3 printed `True`) and
  `5 && 7` gave 7.
* A call to a function that a system header declares and the translation
  unit does not define, and that the front end does not lift as something
  else (`printf` and `puts` as OUTPUT, `abs`, `malloc` and `calloc` of
  typed objects, `free`, `assert`), stays raw with the reason "C library
  function NAME has no Plan42 form". Before, it was a CALL to a routine no
  target defines, and every target failed when it ran (`memcpy`, `memset`,
  `malloc` of bytes, `strcat`, a `printf` with `%g`). A function of the
  program's own other files is still a CALL.
* Plan42 has one scope per routine; C has one per block. A variable declared
  where an outer variable of the same name is visible (in an inner block, a
  parameter or a local over a file-scope name) is renamed: `x`, `x__2`.
  Before, `{ int x = 9; }` assigned the outer `x`.
* A file-scope object with no initialiser is zero, as C makes it (an int 0,
  a pointer nil, arrays and structs of zeros). Before, it had no value.
* `(*f)(x)` is `f(x)` only when `f` is itself a function pointer; with `f` a
  pointer to a function pointer, the pointer is read first.

### 13.3 Backends

* Classic Rexx and ooRexx write `call name args`, never `call name(args)`:
  that is a syntax error, and a refused raw part stopped with Error 35.1
  instead of reaching its loud refusal.
* python3 defines the accessors of address-taken module variables before
  the module's statements, so that a file-scope initialiser may take an
  address (`int *p = &a;`).
* The C target writes each routine's definition with the parameter types of
  its prototype (they could disagree, and the C did not compile), and a
  routine that calls through a function pointer or names a function as a
  value refuses when called.

### 13.4 What still refuses

On these targets the C route refuses, loudly, what it cannot carry: the C
library calls above, static local variables, text as bytes (`char`
buffers from `malloc`, byte copies), and a pointer one past a scalar (C
allows forming and comparing it; Plan42's pointers point into lists). The C
target refuses every routine whose result is used in an expression (its
routines are `void`).

### 13.5 Evidence

* `tests/test_plan42_dev24.py`, with `tests/frontend/rexxmas_c/` (22 cases
  of ChatGPT's corpus, copied unchanged): every case prints what gcc's
  program prints, or refuses, on python3, ooRexx, Classic Rexx and C.
* The whole corpus with `p42h_cwitness.rex`: of the 137 cases with a defined
  result, dev23 had 127 faults across the four targets (14 silently wrong
  answers, 110 errors that were not refusals, 3 C programs that did not
  compile); dev24 has none: python3 87 the same and 50 refused, ooRexx 86
  and 51, Classic Rexx 40 and 97, C 0 and 137.

---

## 14. VERSION 1.9 ADDITIONS (dev25, 24 Dec 2026)

Proposed by the dev24 measurement: c2plan42 0.9 kept C library calls with no
Plan42 form raw, and in the C harvest three well-defined ones made most of
that raw share (fprintf 2,653 fragments, exit 1,247, putchar 620). Accepted
by Tom Dyer, 24 Dec 2026 12:36. A spec that uses a node or field of this
section carries `"spec": "1.9"`.

### 14.1 Fields on OUTPUT

| field | values | meaning |
|---|---|---|
| stream | `"stdout"` (default), `"stderr"` | where the text goes |
| newline | `true` (default), `false` | `false`: the text is written as it is, with no line end added; it carries its own |

Lowering. python3: `print(x, end='', file=sys.stderr)` as the fields say.
ooRexx: `say`, `call charout , x`, `.error~lineout(x)`, `.error~charout(x)`.
Classic Rexx: `call charout , x` for `newline: false`; `stream: "stderr"` is
refused (Regina and ooRexx name standard error differently). Rust:
`print!`, `eprintln!`, `eprint!`. C and Bash: refused.

### 14.2 EXIT

| op | kind | fields | meaning |
|---|---|---|---|
| exit | stmt | code? | end the program now, with this status (0 when absent) |

Output written before it is kept. Lowering. python3: `sys.exit(code)`.
ooRexx: EXIT in a `::routine` only returns from it, so EXIT raises SYNTAX
98.900 with the additional data `P42EXIT` and the code, and the program's
SYNTAX handler ends the program with that code; a Plan42 `try` lowered to
ooRexx between them would catch it (no front end writes a `try` and an
`exit` together today: C has no `try`, and a Python `sys.exit` stays a
call). Classic Rexx: `exit code` (its routines are internal; EXIT ends the
program). Rust: `std::process::exit`. C and Bash: refused (a Bash function
may run in a subshell).

### 14.3 The C front end (c2plan42 0.10)

* `exit(n)` is EXIT.
* `putchar(c)`, `fputc(c, f)` and `putc(c, f)` are OUTPUT of one character
  with `newline: false` (a character literal as text; any other int through
  `preferred.string.chr`).
* `fputs(s, f)` is OUTPUT of `s` with `newline: false`.
* `fprintf(f, fmt, ...)` is OUTPUT of a FORMAT with `newline: false`, under
  the same rule for `fmt` as `printf` (only `%d %i %u %c %s %%`, with
  length modifiers).
* `printf` that writes exactly one line keeps its 0.6 form; any other line
  structure (none, or several) is OUTPUT with `newline: false`.
* `f` must be `stdout` or `stderr`; a call with any other stream stays raw.
* A string literal is the text the compiler sees (libclang's spelling of
  the literal, adjacent pieces joined and macros expanded), read as UTF-8
  bytes. A literal whose bytes are not UTF-8, a prefixed literal (`L`, `u`,
  `U`, `u8`) and `__FILE__` (its text depends on how the compiler is
  called) stay raw. Before 0.10 a literal that a macro in another file
  supplied was lifted as `""`.
* (c2plan42 0.11, dev26) An integer, floating or character literal is the
  value libclang's evaluator gives it: unsigned where its type is, a
  character literal as the int C gives it (`'\xff'` is -1 where `char` is
  signed). Before 0.11 the literal's first token was read; a literal that a
  macro in another file supplies (`N`, `INT_MAX`, `EXIT_FAILURE`) has none,
  and an integer was lifted as `0`.
  A `long double` literal and a floating literal that is not finite stay
  raw.

### 14.4 Evidence

* `tests/frontend/c_v19.c`: text with and without line ends on both
  streams, from `main` and from a nested routine, and `exit(3)` two calls
  deep. On python3 and ooRexx the lowering's standard output, standard
  error and exit status are those of the program gcc builds; Classic Rexx
  refuses at its first write to standard error.

---

## 15. VERSION 1.10 ADDITIONS (dev28, 24 Dec 2026)

Found while checking what the free-coder Rosetta runs need (24 Dec 2026).
Text and C strings were not one meaning on every target.

### 15.1 Comparison on Rexx (no new node; a lowering rule)

`eq`, `neq`, `lt`, `lte`, `gt` and `gte` have Python's meaning on every
target. Numbers compare by value, and text compares by code point.

Rexx `=` and `<` do not do this. They compare as numbers when both sides look
like numbers. Otherwise they pad the shorter text with blanks. So in Rexx
`" a" = "a"` and `"1.0" = "1"` are true, and in Python both are false.
Before dev28, Classic Rexx and ooRexx lowered `eq` as `=`.

From dev28 the lowering is:

* A text literal on either side: strict comparison (`==`, `\==`, `<<`,
  `<<=`, `>>`, `>>=`).
* A number literal on either side: Rexx's numeric comparison, as before.
* Otherwise `p42_cmp` decides at run time. Two numbers compare by value, and
  any other strings compare strictly. On ooRexx, a value that is not a
  string uses its own class's operators, so `P42Ptr` orders pointers into
  one list.

Rexx cannot tell the text `"1"` from the number 1. Two variables that hold
number-like texts (`"1.0"` and `"1"`) still compare as numbers on Rexx.

### 15.2 C strings (new library functions)

| name | args | returns | meaning |
|---|---|---|---|
| preferred.c.bytes | 1 | value | a C string literal used as a value: a pointer to element 0 of a new list of the text's UTF-8 bytes as C char codes, then 0 |
| preferred.c.text | 1 | text | the text a C char pointer or char array points at: its bytes up to the first 0, read as UTF-8 |

A C string is a list of char codes ending in 0. The codes are signed where
`char` is signed, as for gcc on x86-64. A `char *` is a pointer into that
list.

`preferred.c.text` fails loudly when there is no 0 before the end of the
list, and when the bytes are not UTF-8. A spec that uses either function
carries `"spec": "1.10"`.

Lowering:

* python3: `_p42_c_bytes`, `_p42_c_text`.
* ooRexx: `p42_c_bytes`, `p42_c_text`.
* Classic Rexx, C and Bash refuse. The first two have no pointers to lists.

### 15.3 The C front end (c2plan42 0.12)

* A string literal that becomes a pointer (`const char *s = "cd"`, an
  argument, a return value, an element of an array of pointers) is
  `preferred.c.bytes`. Before, it was Plan42 text. Then `s[0]` was the text
  `"c"`, where C gives 99, and a comparison with `'c'` was false without a
  message.
* A char array initialised from a string literal (`char a[8] = "ab"`, also
  inside an initialiser list or a struct) is the list of its char codes,
  padded with 0 to the array's size. Before, it was text: writing `a[0]`
  failed, and reading `a[1]` gave text.
* Where C reads a char pointer as text (`puts`, `fputs`, a `%s` conversion),
  the argument is `preferred.c.text` of it. A string literal written there
  stays text.
* `strcmp(a, b)` compared with 0 (`==`, `!=`, `<`, `<=`, `>`, `>=`, either
  way round), and `strcmp(a, b)` as a truth value (`!strcmp(...)`,
  `if (strcmp(...))`), compare the two texts. C compares as `unsigned char`;
  for UTF-8 that is code point order, which is how Plan42 compares text. Any
  other use of `strcmp` stays raw, because only the sign of its result is
  defined.

Before 0.12, `puts(buf)` for a char array printed Plan42's pointer object
(`<_P42Ptr ...>` on python3, `a P42PTR` on ooRexx) without a message.

### 15.4 dev29 (c2plan42 0.13; no new node)

* Rexx: `eq` and `neq` with `nil` on either side are identity (`==`,
  `\==`). Before, they went through `p42_cmp`, which gave the same answer
  more slowly.
* An assignment or `++`/`--` inside an expression whose target is not a
  local scalar (`p->v`, `a[i]`, `*p`, a file-scope variable) is moved out of
  the expression when nothing else in it can see the place change. That
  means the place is computed without effects, and no call runs beside it.
  A call inside an assigned value runs with that assignment. The value the
  expression uses is the place read again after the store, which is the
  value C gives the assignment. `return o->v = x`, `a.next = b.prev = NULL`
  and `n = (v = g++)` lift. `f(p->n++)` stays raw: C finishes the increment
  before the call, and `f` may read `p->n`.
* A local moved out of an expression is read under its name in the spec.
  0.12 used its C spelling, so an inner `x` renamed `x__2` read the outer
  `x`: `{ int x = 5; y = x++ + 10; }` gave 11.

### 15.5 dev30 (c2plan42 0.14; no new node)

* **Loop conditions with effects.** A `while` or `for` condition whose
  effects must run on every pass, and only where C runs them, becomes tests
  at the top of the loop body, in a `while true` loop:
  * `A && B` becomes A's tests, then B's.
  * `A ? B : 0` is treated the same way. jq's `jv_array_foreach` and
    `jv_object_foreach` macros write this form.
  * `X, Y` becomes X as statements, then Y's tests.
  * A true constant needs no test.
  * Anything else has its effects moved out, then
    `if not value: break`.

  A `continue` in a `for` body still runs the step before the next tests.
* **`(void)` casts.** `(void)e` in a comma list is `e`. cJSON_Utils writes
  `(void)(a = a->next), b = b->next` in `for` steps.
* **Struct tags.** A struct tag is in its own name space in C. In the
  targets a record is a name like any other. A tag that equals a variable,
  parameter or function name of the file gets `_rec` added, so `struct n`
  and `int n` no longer collide (python3 raised "int object is not
  callable").

### 15.6 dev31 (c2plan42 0.15; no new node)

* `memset(&x, 0, sizeof x)` as a statement, for the library's `memset`, is
  `x = ` the zero value of x's type: records field by field, arrays element
  by element, 0, 0.0 and nil. All bits zero is that value on the targets
  Plan42 models. The destination may be `&x`, an array, or a pointer
  variable `p` (meaning `*p`). The byte count must be the size of the whole
  object, and the place must be computed without effects. Any other
  `memset` stays raw.
* A `sizeof` written by a macro in another file has no tokens; libyaml's
  `EVENT_INIT` macros write `sizeof(yaml_event_t)` this way. It lifts as
  `sizeof` when the evaluator's value equals the operand's size.
  `alignof` gives the operand's alignment. When size and alignment are
  equal, the value is the same either way.

### 15.7 dev32 (c2plan42 0.16; no new node)

* `x = A ? B : C` as a statement, where B or C has effects (dtoa's
  `w = xa > xa0 ? *--xa : 0`, musl's `c = shgetc(f)`), is
  `if A: x = B else: x = C`. Each branch's effects are moved out as in any
  statement, and A's are moved out as in an if condition. Three conditions
  must all hold: the `?:` has x's type, the place x is computed without
  effects, and x names no variable that B or C changes.
* The same assignment inside a larger expression (`(c = shgetc(f)) >= 0`
  in a loop condition) is moved out as one effect, as that `if` statement.
  Nothing else in the expression may call a function, or mention a
  variable that the branches change.
* `A ? B : C` as a statement (its value unused; musl's `shunget`) is
  `if A: B's statements else: C's`. A branch with no effect and no call,
  such as `(void)0`, is no statement. glibc's `assert` keeps its own form.
* `(void)e` as a statement is e's statements. c2plan42 0.15 and earlier
  ran an assignment or ++/-- in e twice (BUG-058).


## 16. VERSION 1.11 ADDITIONS (dev33, 31 Dec 2026): FILES

A plan names files only inside a folder that the caller of the program gives,
in the environment variable `PLAN42_FILE_ROOT`. Without it every file call is
refused.

| Name | Arguments | Gives |
|---|---|---|
| preferred.file.stream_lines | PATH | the lines of the file, in order |

### 16.1 preferred.file.stream_lines

`{"op":"impl_use","name":"preferred.file.stream_lines","args":[PATH]}`, as the
`in` of a `for_each`, as the `value` of an assignment, or with a `result` that
a later `for_each` reads. A bare text argument names a variable; a literal path
is a `literal` node. Every loop over a stored result reads the lines again from
the start.

- PATH is a text, relative to the folder.
- It gives the lines in order, without the line end (LF or CRLF). A last line
  with no line end counts. An empty file gives no lines. At the end of the file
  the loop ends.
- The file is UTF-8. A byte order mark is not removed.
- python3 reads a line at a time. ooRexx reads a line at a time in a
  `for_each`; with a `result` it reads the whole file first.

The program stops, and the text of the error is one of:

| Text | When |
|---|---|
| `no file folder: set PLAN42_FILE_ROOT` | the caller gave no folder |
| `path leaves the folder: PATH` | PATH is absolute, has a `..` part, or a link leads out |
| `file not found: PATH` | there is no such file |
| `file not readable: PATH` | it is a directory, or may not be read |
| `not UTF-8: PATH` | a line is not UTF-8 (lines before it have been given) |

Targets: python3 and ooRexx (Linux; ooRexx uses `realpath`). Every other target
refuses the capability by name.

Changed from 1.10: python3 used to lower this name to a reader of any path,
which kept the line ends and replaced bad bytes. ooRexx had no form for it.

The other file capabilities of the registry (`multiwrite_*`, `write_tsv`) are
not part of 1.11. They were unchanged then; `write_tsv` changed in 1.15
(section 20).

## 17. VERSION 1.12 ADDITIONS (dev34, 31 Dec 2026): READ A WHOLE FILE

| Name | Arguments | Gives |
|---|---|---|
| preferred.file.read_text | PATH | the whole text of the file |

The folder rule, the meaning of PATH, the targets and the error texts are those
of section 16. The text is unchanged: line ends and a byte order mark stay. An
empty file gives an empty text. A file that is not UTF-8 stops the program with
`not UTF-8: PATH` before any of it is given. `stream_lines` is as in 1.11.

## 18. VERSION 1.13 ADDITIONS (dev35, 31 Dec 2026): A FILE AS A LIST OF LINES

| Name | Arguments | Gives |
|---|---|---|
| preferred.file.read_lines | PATH | a list of the lines of the file |

The folder rule, the meaning of PATH, the targets and the error texts are those
of section 16, and a line is what section 16 says it is. The whole file is read
before the list is given, so a file that is not UTF-8 gives no lines. An empty
file gives an empty list. It is a list: it has a length and can be indexed.

## 19. VERSION 1.14 ADDITIONS (dev36, 31 Dec 2026): EXISTS AND WRITE A TEXT FILE

| Name | Arguments | Gives |
|---|---|---|
| preferred.file.exists | PATH | true when there is a file or folder there |
| preferred.file.write_text | PATH, TEXT, REPLACE (optional) | nothing |

The folder rule and the meaning of PATH are those of section 16. A path that
leaves the folder is refused by both, also a link that leads out to a file that
is not there yet.

`write_text` writes TEXT as UTF-8, unchanged. Without REPLACE, or with REPLACE
false, an existing file stops the program and is not touched. A plan replaces a
file only by giving REPLACE as true. REPLACE is true or false; anything else
stops the program. The folder for the file must exist: it is not made.

| Text | When |
|---|---|
| `file exists: PATH` | the file is there and REPLACE is not true |
| `folder not found: PATH` | the folder for the file is not there |
| `file not writable: PATH` | it is a folder, or may not be written |

TEXT must be a text. python3 refuses a number; ooRexx cannot tell a number from
a text and writes it.

## 20. VERSION 1.15 ADDITIONS (dev37, 31 Dec 2026): WRITE A TAB-SEPARATED FILE

| Name | Arguments | Gives |
|---|---|---|
| preferred.file.write_tsv | PATH, ROWS, REPLACE (optional) | nothing |

The folder rule, REPLACE and the error texts are those of section 19.

- ROWS is a list: one line for each row. A row that is a list gives its cells
  with a tab between them; any other row is one cell.
- ROWS is a dict: one line for each key, `key TAB value`, keys sorted. A value
  that is a list is joined with blanks.
- Every line ends with LF. An empty list gives an empty file.
- A text in place of ROWS is refused. So is a cell that is nil, is a list or a
  dict, or holds a tab or a line end. Nothing is written then.

Changed from 1.14: the order was (ROWS, PATH) in python3 and in the registry,
the file could be anywhere, its folder was made, and it was replaced without a
word. All 15 stored uses that free-coder found write (PATH, ROWS).

One difference: a dict whose keys all look like numbers is sorted by number in
ooRexx, which cannot tell a number from a text. python3 sorts text keys as
text.
