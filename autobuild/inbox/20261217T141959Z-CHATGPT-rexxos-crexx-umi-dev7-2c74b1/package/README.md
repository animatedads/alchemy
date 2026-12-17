# RexxOS cREXX µMI 0.1-dev6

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

## Dev7 changes

The host codec now rejects invalid UTF-8 for .string arguments before boot.
Embedded NUL remains valid. The pinned RXVML build also rejects invalid UTF-8.
The grid draft 2 codec carries one text argument and six decimal-string sums.
Its native bridge was tested with an identity fixture. CustomerFile source and
field-order agreement are still required for a cross-language comparison.

The typed, string, slot and legacy evidence was rerun against the exact
shipped guest SHA-256 748e4c33fe7b6b33bdee3c922502629ed96198a8e58a4415b4609c4729eb185b.
