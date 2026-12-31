/* PayRun.cls -- a run(sf) job with effects that must happen once (rexxos_grid_emulator v0.1-dev30).
   Architecture: Tom Dyer.  Written by Claude (Opus 5.5), grid chat, 14 Dec 2026.
   For each of rows customers: a statement file through the Storage Fabric (create: idempotent, redone after a fault),
   and every fifth customer a payment batch to the bank (once: never simply redone; HELD after a fault until its
   outcome is known).  No retry, checkpoint or failover code: that is the estate's job. */
::class PayRun public
::method init
  expose count
  use arg data, rows
  count=rows; if \datatype(count, "W") then count=20
::method run
  expose count
  use arg sf
  do i=1 to count
    sf~create("payrun/statement"i~right(3, 0)".txt", "statement for customer" i": owed" i*17 "pence")
    if i//5=0 then sf~once("bank", "pay batch ending at customer" i)
  end
