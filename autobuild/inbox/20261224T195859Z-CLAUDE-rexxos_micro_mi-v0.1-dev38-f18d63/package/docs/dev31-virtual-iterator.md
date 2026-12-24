# Native virtual slot enumeration (dev31)
Architecture: Tom Dyer. Native guest implementation and qualification: ChatGPT.

`VirtualIteratorNative.cpp` implements the five referenced SysFileIterator
entry points plus its internal findNextEntry against the exact pinned ooRexx
r13938 declarations. No OS directory handle, host path or stat calls are used.
The legacy opaque DIR pointer field holds a private allocated iterator state;
all memory is released on close, exhaustion or destructor. Allocation failure
returns an empty iterator, as does an invalid prefix. This is not an OS directory.

## Native profile
- Bind the immutable and work catalogues before starting enumeration.
- Enumerate at most 256 immutable resources and 64 present work/output slots.
  A declared but not activated output is excluded. Log banks are separate and
  not implicitly enumerated by this catalogue.
- Names are exact trusted logical resource names. A directory is a derived
  immediate prefix, not a stored object. A matching exact file wins over an
  implied directory of the same name. Prefix deduplication is case-sensitive.
- Root, repeated '/' and '.' are normalized; '..', drive syntax, tilde and
  control characters in search prefixes are refused. Prefix and pattern length
  bounded to 1023 bytes. No host search, symlink, or directory creation.
- Patterns support '*' and '?' against the immediate component (case-folding
  ASCII only when requested). Bracket expressions are not interpreted; no
  recursive glob syntax. Enumeration order is catalogue order, not sorted.
- Synthetic attributes give file/directory type, logical read/write mode and
  current slot length when the entry is selected. Other fields are zero, not
  real filesystem timestamps. An iterator is not a full immutable snapshot;
  mutations within one invocation may affect later selections. No guest
  activity yields within the adapter. Reset is quiesced by the caller, bumps
  the resource epoch and causes retained iterators to close on next access.
- Full portable SysFileTree requires seven remaining TreeFinder platform
  hooks, including output formatting. No claim that the high-level Rexx
  method has executed; its formatting and recursive traversal need testing.

## Reproduction
```
make native-iterator-check UPSTREAM=/absolute/path/to/verified-r13938
make -j4 all check
make eh-check
```
The iterator target runs the previous native names/slot/catalog/resource tests
and uses the genuine FileNameBuffer implementation with the existing isolated
probe error hook, not an interpreter. 1000 sanitizer suites and 1000 static
no-libc suites pass; standalone ELF has no undefined symbols. The first native
compile needed explicit allocator declarations because freestanding stdlib.h
omits them under this compiler. That failure is retained in evidence.

Controlled census: reuse the original 203 genuine dev18 upstream objects,
replace RexxUtilCommon with the dev23 portable profile, reuse unchanged earlier
adapter objects, rebuild current SysFile and iterator objects. Same inputs for
control and candidate except native-iterator.o. See tests/native_link_census.py
and previous dev28/dev30 instructions to obtain prerequisite adapter objects.
```
python3 tests/native_link_census.py /verified/objects /new/control \
  --native-names --rexxutil-object /verified/portable-profile.o \
  --portable-personality --native-semaphores --native-ctext --native-timers --native-calendar
python3 tests/native_link_census.py /verified/objects /new/candidate \
  --native-names --rexxutil-object /verified/portable-profile.o \
  --portable-personality --native-semaphores --native-ctext --native-timers --native-calendar --native-iterator
```
Before compiler archives: 76 -> 71 strong, one weak unchanged.
After compiler archives: 60 -> 55 strong, eight weak unchanged. No new names.
Both stages pass. Control symbol sets match dev30. Not a fresh compilation of
203 upstream objects, final link, QEMU run, full interpreter execution or
Autobuilder publication. Other adapter tests not rerun except dependency chain.
