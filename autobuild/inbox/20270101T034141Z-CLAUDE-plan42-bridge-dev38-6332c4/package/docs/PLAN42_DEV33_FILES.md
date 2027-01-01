# dev33: the first file capability

Architecture: Tom Dyer. Code and text: Claude (Sonnet 5.6), 31 Dec 2026.

The rules are in node specification section 16. This note says what changed.

- `preferred.file.stream_lines` is in the library table (`tools/plan42_v14.py`),
  so `--validate` accepts it and checks its one argument.
- A stored spec keeps its old "spec" label: the name was in the specification
  before this version.
- python3: the runtime helper is replaced. It was a reader of any path.
- ooRexx: new. A `for_each` over it reads a line at a time.
- Every other target refuses it.
- The shapes follow the stored free-coder specs (REQ-00018081): a bare text
  argument is a variable name; the call may be the `in` of a `for_each`, the
  `value` of an assignment, or a statement with a `result`.
- Seen while testing, not changed: the ooRexx backend has no form for a `call`
  node used as a statement by itself (dev32 is the same).
- Not done: `read_text`, `read_lines`, `write_tsv`, `write_text`, `exists`.
  `multiwrite_*` and `write_tsv` still lower as before, on python3, to any path.
- Not tested: a file without read permission (the tests ran as root, which may
  read it). The other errors are tested on both targets.
