# Dev32 — portable SysFileTree platform half
Architecture: Tom Dyer. Native implementation: ChatGPT.

The seven platform TreeFinder methods use logical slot names and synthetic
attributes. The actual pinned upstream RexxUtilCommon.cpp supplies construction,
options, mask parsing, recursive search, and stem/array result handling. No host
file discovery, process working directory, file time lookup, or permission
mutation. The original source was not edited.

* Virtual root is `/`. Names returned by TreeFinder are absolute logical names;
  the existing stream-name adapter removes the virtual root before lookup.
* `*` and `?` patterns in the final component, optional case-insensitivity;
  recursive search follows catalogue-derived prefixes. No bracket glob or
  wildcard directory components. `.` accepted, `..`, drive/tilde/backslash and
  control characters rejected. Adjusted search specification is bounded to
  1023 bytes. Unknown paths produce empty results.
* Directory/file, hidden (leading dot), and read-only filters use virtual
  attributes. Archive and system are false. Attribute changes are ignored,
  consistent with the upstream Unix TreeFinder, not reported as physical changes.
* Normal formatted output includes synthetic size and permission-display bits;
  long/short size formats supported. Missing time metadata is explicitly shown
  with zero-date placeholders (default `?` suffix), not a real timestamp.
  `O` name-only avoids this format. No real creation or modification time.
* Unactivated outputs are absent until opened; reset returns them to absent.

## Qualification
`make native-tree-check UPSTREAM=/absolute/verified/r13938` runs the iterator
and prior file/slot/catalogue/name tests, builds the genuine upstream common
file and our platform methods, and runs 1000 standalone static no-libc and 1000
host ASan/UBSan TreeFinder suites. The common file is linked with section GC;
object conversion and array/stem callbacks are fixtures, and the upstream
FileNameBuffer probe replaces only the interpreter memory error hook. The
static test also checks full heap recovery. ASan global instrumentation is
disabled for this focused host witness because it retains unrelated routine
registration sections; UBSan vptr disabled for the fixture. Tests exercise
actual common constructor/search/destructor, not the live Rexx interpreter.
Initial missing build version definitions, buffer RTTI and ASan global
retention failures are retained in evidence. Kernel all/check/eh-check passed.

Link comparison uses the two dev31 combined relocatable objects as the fixed
control, adding only the native-tree.o to each via `ld -r -m elf_x86_64`.
Native-support 71->64 strong, 1 weak unchanged; compiler-archives 55->48 strong,
8 weak unchanged. Exactly seven TreeFinder methods removed, no new names.
No fresh 203-unit compilation or final interpreter link. Census tool supports
`--native-tree` together with prior options. Deep recursive catalogue paths and
full interpreter exception semantics still need qualification; other unrelated
adapter tests not rerun. No production ABI2, QEMU run, or publication claim.
