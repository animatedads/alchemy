# Standing rules for this package

- 26 December 2026, Tom Dyer: do not worry about fitting it in the uMI at the moment; that comes later.
  Same day: "we can deal with umi upto 1gig". So: up to 1 GiB for a uMI is acceptable; 64 MiB is no limit to design for.
- Customers' code is interpreted, never compiled. Compilers are used in tests only.
- No big-endian Objective-C (agreed 26 December 2026).
- 29 December 2026, Tom Dyer: the clock. Deterministic by default; the real clock is something the host asks for before the run,
  as an engine setting, like a library entry point. The host may also give the start, so that a replay can be fed the time of the original run.
- The interpreter starts no other program and asks no network by itself. The host gives programs and machines before the run (e~programs, e~hosts),
  after the same rule as the clock; without them there are none. OcHost.cls starts nothing on the machine either.
- Whether a host may ever let a customer's program start real programs is not decided (Tom Dyer, 30 December 2026: later). Until then: no.
