# RexxOS cREXX µMI 0.1-dev10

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
The guest and its earlier evidence are unchanged from dev7.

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
