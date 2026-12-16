# RexxOS cREXX µMI 0.1-dev5

The native guest retains the dev3 bank lifecycle and adds length-delimited
string arguments and results. The original CRXARG01 integer protocol and
zero-argument RXBIN entry point remain supported.

## Protocol

CRXARG02 is followed by little-endian uint32 descriptor length and argument
count, the ASCII rxsignature descriptor, then each argument as uint32 type,
uint32 byte length and payload. Type 1 is a signed 64-bit integer, type 2 is
a cREXX string. The VM validates UTF-8. Strings may contain NUL and are
limited to 65536 bytes each. The entire argument frame is limited to 131072
bytes. Only required by-value arguments are supported. The descriptor must
match the supplied types.

Successful responses contain CRXRES02, uint32 type, uint32 length and the
value bytes. The outer UMIOUT01 bank response remains unchanged. Invalid
frames retire the guest without publishing a response. A failed procedure
invocation returns status 1 with no value.

crexx_wire.py supplies the host codec. The estate host still needs to register
the cREXX personality and use the codec. Floating point, logical slots,
structured errors and hardware KVM qualification remain open.

## Build and qualification

Build with the pinned cREXX checkout and extracted Python dev12 runtime
listed in PROVENANCE.txt.

    bash build.sh /path/to/CREXX /path/to/python-dev12 /path/to/build
    bash tests/run-host.sh /path/to/build
    python3 tests/test_strings_wire.py

Using the pinned QEMU and BIOS:

    python3 qualify-strings.py QEMU BIOS /path/to/build/artifacts/guest.bin
    python3 qualify.py QEMU BIOS /path/to/build/artifacts/guest.bin
    python3 qualify-legacy.py QEMU BIOS /path/to/build/artifacts/guest.bin

TCG qualification covers empty strings, embedded NUL, UTF-8, concatenation,
the 64 KiB boundary, malformed frames and the previous integer and legacy
paths. Logs are in evidence/. The string view uses the pinned VM's counted
string interface to handle empty strings without an allocated buffer.

## Grid integration

The published dev4 grid adapter and synthetic wave qualification are included. See GRID-PROTOCOL.md for the proposed parent protocol and outstanding estate integration. Run tests/run_autobuild.sh with CREXX_UMI_BASELINE_ARCHIVE pointing to the frozen baseline archive.
