# RexxOS cREXX µMI 0.1-dev4

A freestanding x86-64 worker running the pinned upstream cREXX RXVML core. The bank adapter is now independent of BIOS entry and can also run against hosted memory mappings with the real VM.

## Integration

bank.h exposes ready, execute and ack operations for a zero-initialized private state. The caller supplies disjoint, aligned 16 MiB DOWN/UP mappings. A generation accepts one invocation and retires. The parent owns immutable DOWN publication, fencing, placement, response collection, acknowledgement and exit verification.

crexx_wire.py provides request encoding and independent typed response validation for the existing estate host. It has no process launcher or placement authority. The codec currently supports required by-value signed int64 arguments and an int64 result. The linked RXBIN 008 program is limited to 256 KiB, with at most 16 arguments and a 256-byte descriptor. Empty arguments retain the legacy entry-point mode. Unsupported or malformed requests retire without publication. Failed procedure invocation returns status 1 without a value.

The estate UmiNativeHost still needs to call the codec and register the cREXX guest personality. This package supplies the adapter and codec for that integration. No production host has been modified. KVM qualification remains outstanding. The freestanding shim does not support floating-point text conversion.

## Rebuild and test

Supply the pinned upstream checkout and extracted Python dev12 reference described in PROVENANCE.txt.

    ./build.sh /path/to/CREXX /path/to/python-dev12 /path/to/build
    ./tests/run-host.sh /path/to/build
    python3 tests/test_wire.py
    ./compile-task.sh /path/to/CREXX-linux-x64/bin

The source compilation check reproduces the linked fixture. The host adapter test uses the actual hosted RXVML core. BIOS 3 and the frozen QEMU baseline are used for the guest tests.

    python3 qualify.py /path/to/qemu-umi /path/to/umi-bios.bin artifacts/guest.bin
    python3 qualify-legacy.py /path/to/qemu-umi /path/to/umi-bios.bin artifacts/guest.bin

The commissioning scripts are disposable test orchestration. The supplied guest binary was rebuilt from source and tested under TCG. Guest isolation does not establish a language-level sandbox.

The fixture now declares actual cREXX TASKs. GRID-PROTOCOL.md and grid_task_wire.py provide the proposed grid message format and a transport-injected adapter. The QEMU harness tests a lost reply and item-only retry against six workers. The workload is synthetic.
