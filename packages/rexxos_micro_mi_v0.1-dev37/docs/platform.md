# µMI platform and acceptance gates

References: Rasen Falcon catalogue git 7f044fa945cc; rexxos-node-deploy 0.1-dev29 articles nd.platform, nd.noshell, nd.transport, nd.receiver, nd.leasekeys; rexxos-grid-emulator 0.1-dev20 emu.mishell, emu.attach.

| Gate | Required evidence |
|---|---|
| µ0 | QEMU serial boot marker from actual x86-64 guest; no Linux kernel |
| µ1 | real upstream interpreter executes image/boot.rex, with negative syntax/runtime tests |
| µ2 | class/concurrency/GC tests, bounded allocation, TLS and exception support; API server semantics verified |
| µ3 | immutable image plus separately supplied commissioned config; validate all G7 slots before registration |
| µ4 | two guest Ethernet interfaces exchange bounded frames via VirtIO |
| µ5 | existing XTP in-process named-service transaction with existing MU, including deadlines |
| µ6 | MU accepts new declared platform only after slot validation; uncommissioned or wrong-zone node refused |
| µ7 | ordinary ooRexx workload executes and returns a real result with existing job contracts |
| µ8 | mixed-grid tests, live/spare recovery, residency refusal, bounded retention and restart |

The G7 slot contract includes platform descriptor, identity, site, zone, label table, machine, ooRexx version, clock bridge, environment, classes, writable roots and NewShell MI runtime. Preserve `.local` names REXXOS.PLATFORM, REXXOS.MI, REXXOS.LABELS, NEWSHELL.MI.RUNTIME. No shell. Local native process execution is not an initial capability; advertise absence and place incompatible work elsewhere. Do not replace process isolation with unrestricted calls: enforce policy and capability at the image/job boundary.

No claims for boot time, full image size or runtime RAM are made until measured. The bootstrap ELF size does not include an interpreter or providers.
