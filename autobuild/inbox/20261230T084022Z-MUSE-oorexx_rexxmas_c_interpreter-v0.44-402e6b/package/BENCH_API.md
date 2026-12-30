# Cornerman Bench C API 0.8

Architecture: Tom Dyer. Coding and this update: ChatGPT.
C sources are directly interpreted by ooRexx, never compiled.

## Local process

Run from the package or use an absolute path to the script (ooRexx r13938
with its json.cls and logicalwrapper.cls installed).

    rexx bench_api.rex

Send one JSON object per line on stdin; one JSON response per line on
stdout. A single process holds one session. Each request is {"id":1,
"op":"...", ...}; success is {"id":1,"ok":true,"data":...}.
Transport/configuration failures return ok:false and error. Guest C refusal
is a successful response with data.status="REFUSE", not a transport error.
Numbers in data are deliberately decimal strings retaining exact 64-bit C
values across JavaScript and MCP; null is JSON null. Non-ASCII or literal
backslash-u strings are represented as {"bytesHex":"..."} to avoid byte
loss. outputHex always contains exact output bytes. Send sourceHex for
byte-exact input (especially source containing literal Unicode escapes).
No JSON string or identifier is evaluated as ooRexx.

## MCP

    rexx /absolute/package/path/bench_api.rex mcp

Example configuration fragment for a host supporting local stdio servers:

    {
      "mcpServers": {
        "cornerman-bench-c": {
          "command": "rexx",
          "args": ["/absolute/package/path/bench_api.rex", "mcp"]
        }
      }
    }

The endpoint implements JSON-RPC 2.0 initialize (protocol 2024-11-05),
notifications/initialized (no response), ping, tools/list and tools/call.
It advertises 13 tools with input schemas. Each tool returns text content
containing JSON data; isError distinguishes tool failure from guest refusal.
No resources, prompts, auth, HTTP transport or multi-client sharing.
Tested against a live process using an independent Python JSON-RPC client,
not yet registered in a production MCP host or in the Cornerman MI.

## Operations

All use the same isolated session. MCP names are bench_c_ plus the operation
name exactly; arguments are the JSON operation fields without id or op.
Defaults listed below. Open replaces the session only after configuration
validates. State includes status, position, result, line, kind, depth,
live variables, outputHex, faultHits count, auditCount, auditBytes
(retained audit-journal bytes, v0.44; see README). Line, kind and
depth identify the last recorded boundary (not an active frame after return).

| Operation | Parameters and effect |
|---|---|
| open | source or sourceHex, input (default empty), headers, dummies, stepLimit (default 250000, at most 4000000; v0.44), traceLimit (100000), dialect (iso), standard (c17), dialectOptions (object) |
| finish | Execute to completion/refusal under current plans |
| step | Advance one interpreter boundary |
| rewind | step (1..100001); deterministic replay before operation |
| state | Inspect current paused/finished state |
| edit | label, value; typed edit at pre-statement pause; returns editId |
| removeEdit | editId; remove and replay; may pause at final prior boundary |
| clearEdits | Remove all operator edits and replay |
| faultPlan | plan (nine-column guarded fault rows); replace plan and finish |
| explore | catalog, cap=32, depth=2, includeAlloc=1, rowBudget=250000; baseline and scenario summaries |
| select | timeline=0, step=1; select baseline/branch and replay to boundary |
| inspect | field, optional timeline, first=1, count=50 (1..500) |
| why | event, optional timeline, count=32 (1..500); follow earlier event IDs |

Headers: [["api.h","int fetch(int *out);"]].
Dummies: [["fetch",1,[[0,[[1,10]]],[-5,[]]]]]; each sequence entry
[value,writes], sequence repeats final entry. A write row [argumentIndex,
integerValue] uses one-based argument index. Defaults and alternatives
support integer result or FAIL. For C pointer result use integer 0 for
NULL; arbitrary pointer fabrication is unsupported.

Example session (send each line separately):

    {"id":1,"op":"open","source":"#include <api.h>\nint main(){int n=0;if(fetch(&n))return -1;return n;}","headers":[["api.h","int fetch(int *out);"]],"dummies":[["fetch",1,[[0,[[1,10]]]]]]}
    {"id":2,"op":"finish"}
    {"id":3,"op":"explore","catalog":[["fetch","error",-5,[]]],"depth":2,"includeAlloc":0}
    {"id":4,"op":"inspect","field":"faultHits","timeline":1,"first":1,"count":10}
    {"id":5,"op":"select","timeline":1,"step":1}
    {"id":6,"op":"finish"}
    {"id":7,"op":"select","timeline":0,"step":1}
    {"id":8,"op":"finish"}

Expected returns are 10 (baseline), -1 (error), 10 (baseline replay).
Use inspect(field="variableTrace") for source-step snapshots; then rewind
to the desired numbered statement and use state.variables rows to select
an exact label. Use why(event=lastWriterId) to retrieve the writer and
earlier linked memory events; not every computation has complete dataflow
ancestry. For any alternative, the optional timeline selects a detached
capture without changing live execution. With no timeline, inspect and
why read the current session. Supported fields:
audit, trace, variableTrace, apiCalls, allocations, faultHits, edits,
variables, liveAllocations. first is one-based, total reports row count.
Audit and typed variable row formats are in README.

Explore stores baseline and scenario captures; select does not erase them.
Opening, editing, removing edits, clearing edits or explicitly replacing a
fault plan invalidates exploration. Fault plans are source/configuration-
specific; use captures from that same session. New explore replaces prior
exploration. Execution uses deterministic source replay, not a native
suspended stack. No arbitrary host side effects are modeled, and limits
on execution, recursion, memory, trace and scenario size remain active.
Run within the estate's isolated MI or equivalent supervision before
exposing to untrusted customers.


## Dialect selection (engine 0.17)

`open` accepts `dialect: "iso" | "ile" | "aix-openxl"`; default ISO.
ISO accepts `standard` (c90/c95/c99/c11/c17/c23). ILE and AIX accept
`dialectOptions`, an object with the module's documented uppercase keys,
and reject a separate `standard` key. Example (JSON or MCP arguments):

    {"source":"int main(){unsigned int x=0x12345678U;return ((unsigned char*)&x)[0];}","dialect":"aix-openxl","dialectOptions":{"CPU":"pwr10"}}

The state includes dialect, standard, abi, byteOrder and dialectOptions.
Engine 0.18 additionally reports plainCharSigned (1 or 0). AIX CHAR selects
signed or unsigned; ILE DFTCHAR controls actual plain-char signedness.
Rewind and scenario replay use the same trusted personality. Invalid
selections do not replace the session. AIX models the explicit 64-bit
integer subset with selectable plain-char signedness, not the entire native ABI; ILE remains
macro-only. No module name, path or arbitrary Rexx class may be supplied.


Engine 0.19 accepts AIX MODE "32" as well as "64". State now includes
pointerBytes and longBytes (decimal strings). The 32-bit integer ABI
identifier is aix-power32-integer; both AIX modes are big-endian. See
README for the modeled header identities and exact limitations.

Engine 0.20 and later default AIX plain char to unsigned in both modes;
explicit CHAR=signed overrides it, with the selected setting preserved
across rewind and capture. ISO plain-char default is unchanged.

### Native library provider host boundary (v0.23)

The existing JSON/MCP protocol is unchanged and does not accept a library,
native symbol, native pointer or provider object. Trusted ooRexx session
hosts may attach `CEngine~foreignProvider` before starting a
`CDebugSession`. The provider contract is `identity`, `beginRun`,
`invokeChecked(name,payload)` returning an integer carrier. Library
argument preparation and allowlist are owned by the C engine, not by
the guest or the transport. See README for the estate Foreign Runtime
adapter and replay adapter.

A captured audit includes FOREIGN_CALL (row 7 provider, row 8
length-prefixed hex inputs) and FOREIGN_RETURN (row 7 provider,
row 8 raw result, row 9 corresponding call audit ID). Row 5 identifies
the calling frame and library; row 6 is physical line. Return comparisons
are normalized to sign for the guest. `CForeignReplay~new(capture["audit"])`
constructs an offline provider, with a new cursor on each run. Its
"recorded:" identity distinguishes replay from native execution.
The debugger must not claim a recipe without a provider is a live
native replay. Existing plain worker recipes still execute source only.
