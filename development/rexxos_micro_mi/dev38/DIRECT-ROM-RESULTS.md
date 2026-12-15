# Direct µMI ROM commissioning — 2026-12-15
Architecture Tom Dyer. ROM implementation and independent guest readiness: MuSE.
Local synthetic witness and bank-adapter qualification: ChatGPT.

Architect supplied umi-bios.tar.gz:
SHA256 dbdf17c4479ab81665c610ca7c05cdffbdb8d1c457d1d5c3670bfb5852a8f776.
ROM SHA256 3abe2734b9de82f12c32a581b7ed6da6249c03dd3579220503bb078d4784cc1e.
Rebuilt with supplied assembly/linker/build script; cmp identical, 131072 bytes.
MuSE reports genuine Standard heap16/RAM40 four-worker readiness under
qemu-umi-nousb, 56.2 MiB total PSS vs earlier 70.6 MiB SeaBIOS/trampoline.
Not a controlled firmware-only comparison if QEMU executable differs;
real job completion not yet reported.

Local TCG on supplied earlier reduced QEMU 8.2.2 (not nousb):
- Protected-mode synthetic guest at 0x400010, -bios ROM, no -kernel,
  preloaded 40 MiB private CoW backing. BGCPOK, exit33, template SHA unchanged.
- Synthetic long-mode bootstrap maps existing bank GPAs. Exact committed
  bank-entry.cpp blob ae6128e7c12b2a66c9cdedb59fd0053653a85f45, linked with
  synthetic eh_host_main (49-byte fixture in, 64-byte fixture out).
  Actual two pc-dimm file backends, DOWN ROM and UP shared. Two independent
  generations: readiness, request publication, completion hold, acknowledgement,
  byte-exact reply, exit33, unchanged template. PASS 2/2, debug BGCP.
  No PCI enumeration, SeaBIOS, -kernel or trampoline. Host test driver Python
  commissioning only. No genuine interpreter or real ooRexx parent run here.
- Earlier reduced binary warned missing kvmvapic.bin in direct boot; did not
  prevent witness execution. Do not claim all option ROM dependencies eliminated
  in that earlier binary.
- Initial synthetic ELF entry aligned to 0x400020; rejected before launch,
  then separated boot section and verified exact 0x400010. Hardcoded ROM entry
  is a real compatibility constraint, not a general ELF loader.

Local evidence /tmp/umi-rom-mZzcH9 (bank-witness subdirectory).
ROM's Multiboot info memory fields are placeholders, not valid general memory
inventory. Current guest does not consume these for the demonstrated witness.
Before production, define boot record contract and check entry against pinned
ELF at bundle creation; avoid hardcoded misleading memory metadata.
Keep accepted SeaBIOS/trampoline candidate separate. Remaining gates: actual
native guest jobs, actual ooRexx parent, KVM and TCG, exact nousb artifact,
ABI2 witness, package integrity and Autobuilder. No production acceptance.
