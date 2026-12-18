/* umi-frame-exchange.rex IN OUT DEADLINE_MS WORK -- dev54: one UMIIN001 frame from file IN through the grid
   emulator's own bank transport to a fresh cREXX µMI guest (QEMU), the guest's UMIOUT01 frame written to OUT.
   For ChatGPT's cREXX grid adapter (rexxos_crexx_umi grid_stdio_v2.py), whose backend factory runs this for its
   exchange: tests/fixtures/crexx_bank_backend.py.  So one test drives the ooRexx parent (UmiJsonHost), ChatGPT's
   Python adapter and the real cREXX guest end to end, each written independently.
   Settings as for any cREXX bank guest: GRID_UMI_GUEST=bank, GRID_UMI_CREXX_BUNDLE, GRID_UMI_QEMU, GRID_UMI_ACCEL,
   GRID_UMI_BIOS.  Exit 0 with OUT written; otherwise exit 1, OUT not written, one line on stderr:
   "UMI-FRAME-EXCHANGE <STATUS>: <why>".
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), grid chat, 18 Dec 2026.  rexxos_grid_emulator v0.1-dev54. */
parse arg in out dl work .
if in=="" | out=="" | \datatype(dl, "W") | work=="" then call stop "USAGE", "umi-frame-exchange.rex IN OUT DEADLINE_MS WORK"
if \SysFileExists(in) then call stop "REFUSED", "no frame file" in
call gridInstallCrypto
frame=charin(in, 1, stream(in, "c", "query size")); call stream in, "c", "close"
signal on syntax name broke
c=.UmiNativeHost~new("XF.u1", work, 16, .nil, "crexx")
ignore=c~start
r=c~exchangeFrame(frame, dl)
if r["status"]\=="OK" then call stop r["status"], r["msg"]
call charout out".tmp", r["reply"], 1; call stream out".tmp", "c", "close"
address system "mv --" umiQuote(out".tmp") umiQuote(out)
exit 0
broke:
  c=condition("O")
  call stop "REFUSED", c["CODE"] (c["MESSAGE"]~string)~left(200)
stop:
  .error~lineout("UMI-FRAME-EXCHANGE" arg(1)":" arg(2))
  exit 1
::requires "UmiNativeHost.cls"
::requires "UmiJobs.cls"
::requires "GridEmulator.cls"
