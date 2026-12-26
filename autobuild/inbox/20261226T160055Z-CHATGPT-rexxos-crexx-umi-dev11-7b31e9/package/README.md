# RexxOS cREXX µMI 0.1-dev11

Freestanding cREXX RXVML worker with bounded logical slots. Inherits dev5
integer, string and legacy entry modes, and adds explicit slot bindings for
typed calls. The existing grid JSON-lines adapter remains available for its
integer operations.

## Slot protocol

The outer UMIIN001 header uses its slot count and reserved fields as in the
standard bank layout. Slot descriptors follow the argument frame, before the
A5 terminator. Each descriptor contains little-endian uint32 kind, name
length, capacity and data length, followed by the ASCII logical name and data.
Kinds are 1 input, 2 work and 3 output. At most 64 slots and 1 MiB combined
capacity are admitted. Input length equals capacity. Work and output start
empty. Names are unique, have no dot or dot-dot path segments and are never
resolved as filesystem paths.

CRXSLOT1 contains three uint32 values after the magic for the embedded
CRXARG02 length, binding count and destination name length. The embedded
request is followed by bindings of uint32 argument index and name length,
then name bytes, then the optional destination name. Bindings replace empty
string arguments with slot bytes. A result can be written to a work or output
slot. Output exports use the standard indexed present/length record. An
unwritten output is distinct from a written empty value. Capacity failure
returns invocation status 1 without exports.

The host must validate the returned records against its original admitted
slots. No persistent filesystem or external effects are exposed. Work slots
exist only for the single invocation. The VM does not expose a general mutable
slot object to cREXX code.

## Build and qualify

See PROVENANCE.txt for pinned inputs. Run build.sh with the upstream checkout,
extracted Python dev12 directory and a fresh build directory. Run
tests/run-host.sh with that build directory. tests/run_autobuild.sh uses
CREXX_UMI_BASELINE_ARCHIVE for the frozen QEMU/BIOS archive. It runs the
prebuilt guest under TCG and all wire tests. KVM, maintained estate host
integration, general floating point and structured errors remain unqualified.

## CustomerFile qualification

The compiled cREXX procedure customerfile.compute accepts one UTF-8 block
and returns six decimal strings as a JSON array. The fields are n, Sx, Sy,
Sxy, Sxx, Syy. Name length is measured in UTF-8 bytes. Blocks are LF-joined
without a final LF. CRLF and empty lines are also accepted. Amounts are
read from the first digit in the last comma-separated field, in pence,
truncated to two fractional digits. This fixture admits at most 100 rows
and amounts up to 100000 whole currency units per row. Invalid or excessive
input returns an invalid result, which the JSON bridge refuses.

The reference source and both published CSV fixtures are included in fixtures.
qualify-customerfile.py runs all 80 blocks on the shipped guest under BIOS3/TCG
and compares against an independent arithmetic implementation of the reference.
It also checks Unicode names, CRLF, empty blocks and zero amounts. This is a
source-derived comparison, not an execution of the ooRexx interpreter.

Run compile-customerfile.sh with the pinned cREXX build's bin directory to
verify the linked RXBIN. The build must include library.rxbin and rxcexits.rxbin.
The retained dev7–dev10 evidence files refer to their recorded guest builds.
The rebuilt dev11 guest regression result is in `evidence/dev11-regression.log`.

## MI service channel (dev11)

`service.c` registers the `UMISERVICE` ADDRESS function environment in each
RXVML context. A cREXX task can request an operation from its parent MI while
the invocation is running. The MI remains the authority for the operation
allowlist, job deadline, result and retry decision. The guest only exchanges
bytes through mailbox ABI 2's service pages: header at `0x3000`, data at
`0x4000`, with sequence, generation and invocation checked on every message.

The guest client implements the grid dev68 message codes and chunking:

- `1`: begin request with `operation length\n` followed by the first bytes;
- `2`: continue request bytes;
- `3`: request the next answer page.

Request data is capped at 1 MiB and answer data at 8 MiB. Service errors are
returned to RXVML as an `ERROR` condition. Function calls are dispatched by
the registered `UMISERVICE` ADDRESS function callback, where the function name
is the offered operation and its sole argument is the request byte string.
The matching parent must pass its `handler` to `UmiNativeHost~run`; without a
handler the service pages are not polled and service calls cannot complete.

The dev11 guest has been rebuilt from upstream cREXX commit
`cdeee3f830c87912593ebd64722d1f5ca2a93895`. Its service callback is compiled
into RXVML. Service-using RXBIN modules must be linked with cREXX's
`library.rxbin` and `rxcexits.rxbin`, which provide the ADDRESS environment
procedures. Ordinary jobs without the parent's availability marker continue without registering
the ADDRESS bridge.

Dev11's typed, strings, slots, legacy and CustomerFile workloads pass the
frozen BIOS3/TCG regression suite. The MI service call itself is not yet
end-to-end qualified: grid dev68 does not preset the service marker or permit
a handler for cREXX. The matching parent change and a cREXX service-call
witness are still required before claiming message support is published.

The draft 2 entry point is grid_stdio_v2.py module:factory. The factory supplies
the program, descriptor, generation allocator and exchange function. The MI
retains deadline, retry and whole-wave commit authority.

For the native bank, DOWN+0x1008 carries the generation and invocation from
the request. DOWN+0x1000, the ACK and the UP header carry the invocation.
Generation and invocation may differ. See REQ-00012461.

Dev7 Autobuilder tests passed but publication failed because its destination
already existed with different content. Dev8 uses a new destination.

Dev9 adds the byte-exact Adrian/Claude golden request and response to the native qualification, and clarifies that step is identity metadata.

Dev10 validates CustomerFile rows and amount syntax before dispatch. The native procedure also refuses malformed amounts and blocks exceeding 100 rows or 100000 whole currency units. Qualification includes maximum values and six native refusal cases.
