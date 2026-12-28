# MVS JSON/XML boundary and service runtime v0.1

Architecture: Tom Dyer. Code: Muse.

JSON and XML stay on the host. MVS 3.8j TK5 sees fixed-width flat
records in EBCDIC, or flat-object JSON in BREXX/370. One runtime
registry exposes every MVS service identically over JSON and XML
envelopes: same operations, same errors, same correlation id.

## The code page trap, explicit

CP037 and CP1047 differ at exactly three printable characters
(verified against iconv IBM037/IBM1047):

| Char | CP037 | CP1047 |
|---|---|---|
| `[` | BA | AD |
| `]` | BB | BD |
| `^` | B0 | 5F |

`{` C0, `}` D0, `|` 4F, `<` 4C, `>` 6E are the same in both tables
(some 1047 variants put `|` at 6A — named, not assumed). So XML angle
brackets survive either code page and JSON brackets do not. The code
page is a required argument everywhere; unknown pages and non-ASCII
are refused by name (JSONB-001/002), never guessed or transliterated
silently. `Ebcdic~fromEbcdicLenient` shows mangling as `<BA>`.

## Parts

- `src/JsonBoundary.cls` — strict JSON parser/writer, EBCDIC
  CP037/CP1047, schema-driven JSON <-> flat record (string/integer/
  number-with-decimals/boolean/array OCCURS; overflow, extra
  decimals and missing fields refused, never truncated or rounded),
  COBOL copybook generator from the same schema, MAS gateway ops
  5120-5123 (1400-1403 hex, proposed JSON range after LDAP 1300s).
- `src/ServiceRuntime.cls` — XML codec (escaping, CDATA, attributes,
  repeated elements as arrays, typed text), `ServiceRegistry` with
  content negotiation (JSON in/XML out and vice versa, auto-detect,
  bad Accept/Content-Type refused), schema both ways
  (`describeJson`, `describeXsd`), behavioural stubs for
  mq put/get/depth, db2 exec, cics/kicks link, file write/read,
  job submit/status. Plug own work in by registering any handler
  answering `call(params,registry)`.
- `guest/JSONFLAT.rexx` — BREXX/370 classic-REXX flat-object parser/
  emitter. Nested values refused by name: they belong host-side.
- `examples/order-schema.json`, `examples/order.json` — 93-byte
  ORDER record with OCCURS lines.
- `demo_order.rex` — JSON order in, flat EBCDIC record, reply JSON,
  copybook, code page mangling shown.
- `demo_runtime.rex` — same MQ/DB2 services over both envelopes.

## Equivalence

`tests/run_runtime_tests.rex` runs every service operation as JSON
and as XML on fresh registries and compares canonical results
byte-semantically, including correlation id, stateful mq put/get,
and identical error codes (RT-2033 empty queue both formats).

## Tests

`sh run_tests.sh` — 41 boundary + 40 runtime + 6 guest checks,
ALL PASS. Guest source is exercised under ooRexx's classic subset;
it has not been run under BREXX/370 on TK5.

## Limits

- Printable ASCII only at the boundary; Unicode beyond it is refused
  named, transliteration is the caller's job.
- XML subset: no namespaces, DTD, or mixed content beyond #text;
  attributes are `@name`, repeated elements become arrays, text is
  typed (true/false/number) by shape.
- Service stubs are behavioural, in-process; wiring them to the real
  MQ/DB2/KICKS offworld gateways is the next step, handler interface
  is the seam.
- MAS op range 1400-14FF hex is a proposal, not yet agreed on a lane.
- Not submitted to Autobuild.
