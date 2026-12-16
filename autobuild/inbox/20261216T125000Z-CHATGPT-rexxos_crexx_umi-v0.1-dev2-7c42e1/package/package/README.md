# RexxOS cREXX µMI 0.1-dev2

A freestanding x86-64 cREXX worker for the RexxOS bank interface. The guest runs the upstream RXVML core against a compiled cREXX module. A generation admits one job, returns its result, waits for acknowledgement when requested and retires.

## Typed calls

The program field contains linked RXBIN 008. The optional argument field contains ASCII magic CRXARG01, little-endian uint32 descriptor length and argument count, descriptor bytes, then signed little-endian int64 arguments. Maximum descriptor length is 256 bytes and maximum argument count is 16. Supported signatures have required by-value .int arguments and a .int return. A successful result contains CRXRES01 followed by one signed little-endian int64. The outer UMIOUT01 carries status and length. Malformed or unsupported frames retire without publishing. Invocation failures publish status 1 with no result. Empty arguments retain the legacy entry-point mode.

Example descriptor: rxsig1|umitask.multiply|.int|a=.int,b=.int

This is a commissioning protocol. The estate UmiNativeHost must adopt the same framing and admission checks before deployment. The guest has no persistent filesystem, clock or network. Floating-point text conversion is deliberately unsupported in the freestanding shim. The 8 MiB arena is a reserved guest region; observed host PSS is a separate measure. KVM was not available for local qualification.

## Reproduction

The upstream source must be checked out at the commit in PROVENANCE.txt. Supply the extracted Python dev12 archive as the second argument. Run:

    ./build.sh /path/to/CREXX /path/to/python-dev12 /path/to/build

The source compiler tools can be obtained from the matching upstream Linux snapshot identified in PROVENANCE.txt. To reproduce the linked module:

    ./compile-task.sh /path/to/CREXX-linux-x64/bin

The source compilation check compares the resulting RXBIN byte for byte. The native build was independently repeated and both guest hashes matched. The commissioning harness uses the frozen BIOS 3 and QEMU baseline:

    python3 qualify.py /path/to/qemu-umi /path/to/umi-bios.bin artifacts/guest.bin
    python3 qualify-legacy.py /path/to/qemu-umi /path/to/umi-bios.bin artifacts/guest.bin

The Python harness is disposable test orchestration. Production placement, admission and recovery remain with the estate host.
