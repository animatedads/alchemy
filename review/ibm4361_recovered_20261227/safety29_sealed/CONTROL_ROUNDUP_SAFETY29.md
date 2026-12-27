# Safety29 — System/370 Chapter 10 control-instruction roundup

Safety29 is derived only from sealed Safety28.  It does not pretend that every
Chapter 10 instruction belongs in the current single-CPU nucleus.  Instead it
classifies the complete 30-entry Chapter 10 summary from IBM GA22-7000-6 and
implements the subset whose required architectural state already exists.

## Executable now — 19/30 Chapter 10 summary entries

| Opcode | Mnemonic | Safety29 treatment |
|---|---|---|
| 08 | SSK | Existing implementation repaired: real 2K block selection and seven-bit key extraction |
| 09 | ISK | Added; BC/EC key result semantics and R1 high-24 preservation |
| 80 | SSM | Existing implementation retained |
| 82 | LPSW | Existing implementation retained; doubleword alignment preflight added |
| AC | STNSM | Added |
| AD | STOSM | Added |
| B6 | STCTL | Added, including CR15->CR0 wrap |
| B7 | LCTL | Added, including CR15->CR0 wrap |
| B202 | STIDP | Added deterministic virtual IBM 4361 identity |
| B206 | SCKC | Added against durable comparator state |
| B207 | STCKC | Added against durable comparator state |
| B208 | SPT | Added signed 64-bit CPU-timer load |
| B209 | STPT | Added signed 64-bit CPU-timer store |
| B20A | SPKA | Added PSW-key update from second-operand address |
| B20B | IPK | Added PSW-key insert into GPR2 |
| B20D | PTLB | Added as an architecturally visible serialization/no-state operation because this nucleus has no modeled TLB cache |
| B211 | STPX | Added store of already-modeled prefix register |
| B212 | STAP | Added; current single CPU address is zero |
| B213 | RRB | Added CC from pre-clear R/C bits and reference-bit clear |

B205/STCK remains implemented from Safety26 but is a Chapter 7 general
instruction, not part of the Chapter 10 count above.

## Deliberate wider-state seams — 11/30

These remain **unadvertised**, rather than being implemented as convenient fake
no-ops:

| Opcode | Mnemonic | Missing wider state / reason |
|---|---|---|
| B200 | CONCS | channel-set switching and multiprocessing topology |
| 83 | DIAGNOSE | explicitly model-dependent diagnostic functions |
| B201 | DISCS | channel-set switching and multiprocessing topology |
| B221 | IPTE | DAT tables, TLB invalidation and multiprocessor coherency |
| B1 | LRA | qualified DAT translation machinery |
| 85 | RDD | direct-control facility |
| B204 | SCK | durable TOD clock state/manual-set control and SET/STOPPED transitions |
| B210 | SPX | prefix is stored but general storage accesses do not yet apply the full prefix transformation globally |
| AE | SIGP | multiprocessor signaling/state |
| E501 | TPROT | DAT plus key/low-address protection enforcement |
| 84 | WRD | direct-control facility |

This explicit matrix is regression-tested by
`tests/test_cpu_control_roundup_matrix.rex`.

## CPU timer completion

The timer state already existed before Safety29 but did not advance.  Safety29
makes it deterministic and architectural enough for SPT/STPT:

- the timer is a signed 64-bit value;
- one guest instruction is already defined by this emulator as one deterministic
  microsecond for TOD purposes;
- CPU timer therefore subtracts X'1000' (one at architectural bit 51) for each
  guest instruction;
- accelerated instruction ranges decrement by exactly the same aggregate amount;
- `cpuTimerInterruptPending` exposes the architecturally requested state whenever
  the timer is negative.

Delivery of the CPU-timer external interruption is **not** claimed by Safety29.
That remains an external-interruption-machine seam.

## Storage-key fidelity

Safety29 fixes the SSK implementation and the MVT storage-key loop accelerator so
both use the architectural low byte of R1 rather than a high-order byte.  The
storage-key byte representation is:

- ACC bits in X'F0'
- fetch-protect in X'08'
- reference in X'04'
- change in X'02'
- low bit unused

ISK and RRB now operate consistently on that representation.

The larger protection subsystem is still incomplete: ordinary fetch/store paths
do not yet enforce key-controlled protection or automatically maintain R/C bits
for every memory access.  Safety29 does not overstate the new instruction support
as completing storage protection.

## Specification/privilege boundaries

Integral-boundary checks for LPSW, LCTL/STCTL, STIDP, SCKC/STCKC, SPT/STPT,
STPX and STAP are preflighted before mutation.  SSK/ISK validate the required
zero low nibble of their address-designating register.

The existing BC-mode generic guest delivery for specification exceptions is used.
Privileged-operation delivery is still not generalized: newly executable
privileged instructions fail closed if invoked in problem state.  This is a
known residual semantic seam, not a host-success claim.

## Qualification targets

Focused tests:

- `test_cpu_control_roundup_registers.rex`
- `test_cpu_control_roundup_clock_identity.rex`
- `test_cpu_control_roundup_storage_keys.rex`
- `test_cpu_control_roundup_matrix.rex`
- `test_cpu_timer_progress.rex`

The full regression suite remains authoritative for promotion.
