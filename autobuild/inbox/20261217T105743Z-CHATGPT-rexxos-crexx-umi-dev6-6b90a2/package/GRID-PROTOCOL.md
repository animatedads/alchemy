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
