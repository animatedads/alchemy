# Grid task messages — proposed draft 1

This draft follows the fields proposed in the RexxLA grid emulator reply. Parent agreement is pending. The codec is grid_task_wire.py and uses crexx_wire.py to translate to the native bank protocol.

One UTF-8 JSON object per line, at most 8192 bytes. The request has exactly these fields

    {"op":"umitask.multiply","job":"job-1","step":1,"attempt":1,
     "inv":99,"args":[7,9],"args_sha256":"<sha256>","deadline_ms":1000}

The line above is formatted for reading. The wire uses a single line. Arguments are signed int64 values. The digest is lowercase SHA-256 of the compact ASCII JSON array, without a newline. The digest for a result is calculated over the compact JSON integer in the same way. Step, attempt, invocation and deadline are positive integers. The deadline is a budget in milliseconds for the parent transport to enforce.

Successful replies contain inv, status "ok", code 0, msg "", result and result_sha256. Invocation failures contain status "error", code 1, a message, and null result and digest. Malformed requests are rejected before dispatch. Transport loss propagates to the parent for outcome classification.

The MI assigns job, step, attempt and invocation, verifies replies, rejects stale or duplicate results, and commits only complete waves. A lost pure computation may be retried with a new attempt and invocation. Effectful operations require separate external deduplication and outcome handling. This draft admits only the listed pure fixture operations.

The QEMU test uses actual cREXX TASK declarations for a synthetic 1,000-row computation. It tests both whole-wave replay and retry of only the missing item. The CustomerFile source and maintained grid host are not included. Their integration and cross-language result comparison remain outstanding.

The stdio adapter is invoked as `python3 grid_stdio.py module:factory`.
The host factory supplies the program, generation allocator and exchange function.
The adapter reports rejected requests with code 2 and uncertain transport outcomes
with code 3. It never retries. An oversized or unterminated line closes the stream.

## Draft 2 JSON view

Agreed with the grid owner in REQ-00012289, with correction REQ-00012291.
The native bank remains CRXARG02/CRXRES02. The JSON view uses the same MI
identity, deadline, retry and whole-wave commit rules.

For `customerfile.compute`, args is a one-element array containing the
block's UTF-8 text. The successful result is an array of six canonical
decimal strings. This preserves integer precision in double-based parsers.
The argument and result hashes cover compact ASCII JSON arrays without a
newline, using ensure_ascii escaping. Decimal strings have no leading zero,
plus sign, exponent or negative zero.

`grid_task_wire_v2.py` validates the draft and bridges to a supplied native
descriptor returning a UTF-8 JSON array. The descriptor and program are
provided by the host. The ordered fields are n, Sx, Sy, Sxy, Sxx, Syy.
The published CustomerFile.cls is the reference. Blocks use LF between rows
with no trailing LF. Name length counts UTF-8 bytes. Dev8 qualifies the
compiled cREXX computation against both published CSV fixtures.

The host must enforce deadlines and reject stale or duplicate replies.
