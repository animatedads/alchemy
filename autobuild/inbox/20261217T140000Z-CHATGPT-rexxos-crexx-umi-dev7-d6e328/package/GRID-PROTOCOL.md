# Grid task messages — draft 2

The MI owns job, step, attempt, invocation, deadlines, retries and whole-wave
commit. Each request invokes one pure operation. Reject stale or duplicate
replies. Retry a lost item under a new attempt and invocation. An uncertain
outcome is reported to the MI. Effectful operations require a separate contract.

The native bank frames remain authoritative. The JSON-lines adapter translates
the same invocation through CRXARG02 and CRXRES02. It accepts only the
host-controlled operation registry in grid_task_wire_v2.py. Programs are supplied
by the host factory, never by request paths.

Each line is a UTF-8 JSON object, at most 8192 bytes including the newline.
Requests contain exactly op, job, step, attempt, inv, args, args_sha256 and
deadline_ms. Identity fields and deadline are positive signed 64-bit integers.
Integer arguments are signed 64-bit integers. String arguments are UTF-8 text,
with embedded NUL preserved. Unpaired surrogates and invalid UTF-8 are rejected.
Implementations must preserve integer precision.

The digest is lowercase SHA-256 of the compact canonical JSON value, without a
newline. For arguments this is the actual array. Canonical JSON uses ASCII
escaping as in Python json.dumps(ensure_ascii=True, separators=(',', ':')).
Non-ASCII code points use lowercase Unicode escapes, with surrogate pairs for
supplementary characters. Slashes are unescaped. No floating-point values are
admitted in arguments.

Successful replies contain inv, status "ok", code 0, msg "", result and
result_sha256. Integer results are canonical decimal strings, with no leading
zeros or plus sign. String results are UTF-8 text. The digest covers the
canonical JSON result value. Invocation failure uses status "error", code 1,
and null result and digest. Invalid requests use code 2. Transport or response
failure uses status "unknown_outcome" and code 3. The adapter does not retry.

Run grid_stdio_v2.py with module:factory. The factory returns a program mapping,
generation allocator and exchange function. The exchange must enforce the
deadline and return the exact bank response.

CustomerFile's proposed six decimal sums can use an ordered JSON array of
decimal strings, hashed as that actual array. Its exact source and field order
remain to be supplied. The current scalar adapter does not claim CustomerFile
execution or array results. Add its compiled fixture and cross-language tests
once the source and order are confirmed.

Draft 1 remains available for existing integer-only callers.
