# RexxOS cREXX µMI v0.1-dev2

Native rxlean guest with named integer procedure dispatch. The original
zero-argument RXBIN execution path remains available.

## Build

Run `bash build.sh /path/to/pinned/CREXX /path/to/python-dev13 /path/to/build`.
The upstream checkout must be clean and pinned at
cdeee3f830c87912593ebd64722d1f5ca2a93895. The Python dev13 archive
supplies the shared native runtime and math library. GCC, G++, binutils,
Python 3 and the usual shell utilities are required. Build output is kept
separate from source.

## Task protocol

The UMIIN001 argument field contains CRXARG01, a little-endian 32-bit
descriptor byte length, a 32-bit argument count, the ASCII rxsignature
descriptor, and signed little-endian 64-bit arguments. Only required
by-value .int arguments and .int results are accepted. Descriptor length
is capped at 256 bytes and argument count at 16. Nonzero logical slots
and reserved fields are refused. A successful typed result contains
CRXRES01 followed by a signed little-endian 64-bit integer in the
UMIOUT01 result payload. A failed lookup or invocation produces a
nonzero status and no result payload. Invalid frames retire the guest
with debug exit 17. A successful retirement uses exit 16. Generation,
invocation and acknowledgement checks are retained.

## Qualification

Run `python3 qualify.py QEMU BIOS GUEST_BIN` for typed calls and
`python3 qualify-legacy.py QEMU BIOS GUEST_BIN` for the legacy path.
The scripts require the pinned QEMU and BIOS from the supplied baseline.
TCG is the default. KVM is selectable with --accel kvm when available.
Evidence logs record the fresh source build and TCG runs.

## Limits

This is an integer-only development gate. Strings, floating point,
logical slots, structured error payloads and estate host integration
remain unqualified. The commissioning harness is not the estate host.
Hardware KVM qualification was unavailable in this environment.
