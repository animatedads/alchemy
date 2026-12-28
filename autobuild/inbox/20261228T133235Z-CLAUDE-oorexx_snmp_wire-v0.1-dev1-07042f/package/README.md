# oorexx_snmp_wire 0.1-dev1

SNMP as bytes, for agents and managers in ooRexx: BER and the messages of version 1 and 2c. It is the part that oorexx_snmp v0.1-dev2 (objects, implementation maps, events) leaves open.
Whoever needs SNMP takes this and writes no codec of his own.

Architecture: Tom Dyer. Code: Claude (Opus 5.6). First written for AlchemyOS4 (oorexx_as400_platform 0.1-dev29), where it was checked with Net-SNMP 5.9.4: snmpget, snmpwalk, snmpbulkwalk, snmpset, snmptrapd.

| File | What it has | Needs |
|---|---|---|
| src/SnmpWire.cls | SnmpValue, SnmpBer, SnmpMessage, SnmpAgentWire, SnmpWireTransport, snmpNotification | nothing |
| src/SnmpTable.cls | SnmpTable: OIDs and values in the order of SNMP, for an agent | SnmpWire.cls |
| src/SnmpHostLink.cls | the UDP of the host, for a manager | socket.cls |

## An agent

`.SnmpAgentWire~new(view, door)~answer(bytes, from)` gives the bytes of the answer, or .nil: then nothing is sent. How the bytes come and go is yours: a socket, or a frame of the switch.

- view: `get(oid)` an SnmpValue or .nil; `next(oid)` the next OID or .nil; `knows(oid)` is there such an object, if not this instance; `set(oid, value, really)` "" or the name of an error. SnmpTable is one, or its subclass with `fill()`.
  At a SET every value is judged first (really is .false), then all are done.
- door: `rights(community, from)` "READ", "WRITE", "NONE", or .nil when nobody has that community; `refused(community, from)` hears of it. A method `broken(condition)`, if there is one, gets a fault of the view.
- A value: `.SnmpValue~new("GAUGE32", 1000)`. Types: INTEGER OCTETS NULL OID IPADDRESS COUNTER32 GAUGE32 TIMETICKS OPAQUE COUNTER64.

`rexx examples/small_agent.rex 1161`, then `snmpwalk -v2c -c alchemy 127.0.0.1:1161 .1`.

## A manager

    link = .SnmpHostLink~new("127.0.0.1", 1161)
    router = .SnmpAgent~new("router", .SnmpSession~new(.SnmpWireTransport~new(link, map, "alchemy"), map), map)

SnmpAgent, SnmpSession and map are those of oorexx_snmp. A link is any object with `ask(bytes)` that gives the bytes of the answer or .nil.
A trap: `snmpNotification(bytes, map)` gives its OID and its values for `router~acceptNotification`; one of version 1 gets the name that version 2 has.

## Limits

- No version 3: no users, no secrecy. A community can be read by everybody on the way.
- An answer has at most 1472 bytes: one Ethernet frame.
- SnmpTable~knows looks at the last part of an OID only. A table whose index has several parts wants its own method, or a missing row there is called a missing object.
- No file is named Snmp.cls here: that name belongs to oorexx_snmp.

## Tests

`rexx tests/test_wire.rex`: 58 checks. REXX_PATH: src, oorexx_snmp_v0.1-dev2/src, oorexx_event_runtime_v0.1-dev1/src. Three messages in it are as Net-SNMP sent them.
