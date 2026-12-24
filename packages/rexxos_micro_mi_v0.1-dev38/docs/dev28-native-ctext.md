# Dev28: fixed native C text, rounding and diagnostics

Architecture: Tom Dyer. Implementation and evidence: ChatGPT.

Five real C ABI functions (`abs`, `floor`, `localeconv`, `strerror`, `strtok`) and two genuine upstream typed routine entries (`SysVersion`, `SysGetErrorText`) now resolve locally. The latter report the µMI platform/version and native error catalogue, not the host OS. No additional dependencies or host services.

- Locale is fixed to C: decimal point '.', no grouping, no monetary locale. No setlocale.
- Binary64 floor uses bit decomposition; finite values, subnormals, signed zero, infinities and quiet NaN payloads are covered. No floating-point environment or signalling-NaN exception semantics promised.
- abs has explicit INT_MIN preservation for the otherwise undefined input.
- strtok has standard non-reentrant cursor semantics; current core callers tokenize build dates without yielding. `umi_reset_ctext()` clears the cursor; invocation coordinator must call it after quiescence before workspace reuse. Not yet wired into lifecycle. No interleaved strtok sequences supported.
- Error text uses a bounded native errno catalogue. Unknown code: generic C strerror, empty SysGetErrorText. Not a complete host strerror implementation; semaphore compatibility return codes are a separate namespace.

## Qualification

`make native-ctext-check UPSTREAM=/absolute/verified/r13938` runs 10,000 suites under UBSan and 10,000 suites in a standalone no-libc ELF (zero undefined symbols); the hosted witness also compares floor with libm on 200,000 generated binary64 bit patterns, skipping nonfinite values and testing special values separately. Typed routines use the real r13938 ABI with a string-object fixture, not a running interpreter. `make -j4 all check eh-check` and native-personality-check/native-logs-check/native-macro-check/native-queue-check/native-semaphore-check passed. Source tree inventory verified; no fresh compile of all upstream units.

Controlled fresh adapter link using the same 203 verified upstream dev18 objects and dev23 profile object in both links:

```
python3 tests/native_link_census.py /verified/203/objects /new/control --native-names --rexxutil-object /verified/profile/candidate.o --portable-personality --native-semaphores
python3 tests/native_link_census.py /verified/203/objects /new/candidate --native-names --rexxutil-object /verified/profile/candidate.o --portable-personality --native-semaphores --native-ctext
```

Both relocatable stages pass. Before compiler archive resolution 90 -> 83 strong unresolved, one weak unchanged; after compiler archive resolution 74 -> 67 strong, eight weak unchanged. Seven removed, none added. The initial cross-check also incrementally links the exact prior dev24 combined objects. Current adapter builds include the updated files; the native console/ROM features remain separate from this interpreter link census. No final interpreter link, QEMU run, new ROM/console test run, or publication receipt.

Outstanding: general floating-point conversion and formatted I/O, calendar clock, entropy and process/host calls, timers, lifecycle, enumeration, final linking and mailbox integration.
