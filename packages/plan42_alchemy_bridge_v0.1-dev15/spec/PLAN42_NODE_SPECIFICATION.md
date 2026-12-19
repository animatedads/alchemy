# Plan42 Node Specification
# Language-Independent Program Representation Format

Version: 1.2 (dev9, 18 Dec 2026)
Status: Draft

Architecture: Tom Dyer. 1.1 text: Plan42 framework authors. 1.2 additions
(section 7) and the corrected [PLANNED] markers: Claude (Opus 5.5).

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

### 4.5 STRUCT / RECORD  [PLANNED]
Named data structure definition (top-level node).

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
