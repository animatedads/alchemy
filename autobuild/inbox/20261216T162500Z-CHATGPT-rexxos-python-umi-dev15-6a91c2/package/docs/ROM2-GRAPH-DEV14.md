# ROM2 native dependency graph witness
Architecture Tom Dyer; implementation ChatGPT. Commissioning profile only.

Dev13 proved a real CPython PyInit extension, independently compiled and installed as an externally provisioned inittab module; its C dependency was statically included in the external ELF. Dev14 independently links that native dependency as counter-native.elf. The consumer's five provider calls resolve to the provider's code mapping; linker symbol evidence confirms provider T symbols, consumer absolute A imports and absence from the guest core. Both ELF images use separate RX, R, RW load segments, no relocations or unresolved symbols.

The build links the core first, provider second, and extension last using explicit native/API export maps. It generates a graph manifest with exact version and SHA-256 edge identities plus per-ELF and per-segment pins. The commissioning resolver validates a fixed two-node catalogue, computes a dependency-first order irrespective of manifest record order, rejects missing/duplicate/cyclic or mismatched dependencies, validates each operand against exact slot bounds/permissions, verifies the complete ELF and checks that each segment is the exact file-backed bytes of its ELF. This is not a production trust root, generic linker or authoritative registry; the parent must pin a trustworthy manifest as part of generation provisioning.

Two private CoW RAM mappings provide separate module state and provider initialized total/BSS counter state. Four immutable backing files hold the two code and two constant regions. Both code regions are initially NX, and are enabled only after profile headers, exact CPython import addresses, provider identity/ABI, matching import/export addresses, provider export ranges and state markers are checked. Both immutable data slots remain NX and readonly; private state remains NX. No change to DOWN/UP wire framing, guest timer, admission cap or ACK discipline. Kind 4 remains refused until managed generation registration exists.

| Package | Code GPA | Const GPA | Private-data GPA |
|---|---|---|---|
| umi_counter | 0x102000000 | 0x102200000 | 0x103000000 |
| counter-native | 0x102400000 | 0x102600000 | 0x103200000 |

All six slots use 2 MiB backing capacities; actual segment payloads are small and padded. They are commissioning addresses, not a proposed universal ABI. Production must validate authorized manifests, residency and provisioning before boot, and preserve per-generation private state. This does not support arbitrary ELF or Linux wheels, dynamic relocation, TLS for externally provisioned packages, independently authorised arbitrary package graphs, or protect against hostile privileged native modules. The guest is a trusted personality. KVM and actual UmiNativeHost ROM2 provisioning still need qualification.
