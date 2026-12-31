# The time of one call of each decision plugin, at usual sizes and at the limits

Architecture: Tom Dyer. Programs and figures of 31 December 2026, morning: Claude (Fable 5.2). Largest requests, the core's share and
this package: Claude (Sonnet 5.6), 31 December 2026.

Machine: 2 cores of a shared Intel Xeon at 2.30 GHz, Linux, Open Object Rexx 5.3.0 (build of 20 December 2026). Another run on the
same machine can differ by a quarter or more: the largest grounds request took between 650 and 930 ms in four runs.

Plugins, as on main: rules v0.1-dev27, vat v0.1-dev11, effects v0.1-dev7, cases v0.1-dev6, grounds v0.1-dev10, sheet v0.1-dev2.

## At the plugin

Without the core: no TLS, no sign-in, no routing. Stores in memory. Mean and slowest after 3 calls to warm up. Milliseconds.
`sh run.sh` gives these figures again.

### Usual calls

| call | calls | mean | slowest |
|---|---|---|---|
| rules: gateway call, 60 rules | 100 | 9.8 | 15.5 |
| vat.sale | 100 | 54.4 | 71.0 |
| vat.digital | 100 | 13.0 | 28.0 |
| vat.invoice | 100 | 5.4 | 15.3 |
| effects.customer | 100 | 2.7 | 10.4 |
| effects.reputation | 100 | 1.8 | 8.1 |
| effects.legal | 100 | 16.9 | 23.4 |
| effects.intervention | 100 | 9.4 | 20.7 |
| effects.security | 100 | 6.6 | 18.8 |
| cases.open | 100 | 8.3 | 10.9 |
| cases.attach, up to 100 things on the case | 100 | 29.9 | 48.2 |
| cases.next, 100 things | 100 | 34.1 | 38.0 |
| cases.next, a new case | 100 | 5.4 | 8.0 |
| grounds.weigh, the example | 200 | 3.8 | 4.8 |
| grounds.revise | 200 | 11.6 | 15.5 |
| grounds.compare | 200 | 8.5 | 13.4 |
| grounds.keep | 200 | 6.8 | 9.2 |
| grounds.matter | 200 | 7.1 | 9.2 |
| sheet.keep, 3 facts and 3 decisions | 200 | 1.2 | 3.4 |
| sheet.set, 1 fact | 200 | 7.2 | 8.3 |
| sheet.read | 200 | 6.1 | 12.8 |

### Large and largest requests

| call | calls | mean | slowest | answer, bytes |
|---|---|---|---|---|
| rules: gateway call, 1,000 rules (the most in one list) | 20 | 143 | 198 | |
| vat.sale, 200 lines (the most) | 20 | 65 | 83 | 12,920 |
| vat.invoice, 200 lines | 20 | 18 | 27 | 622 |
| cases.next, 300 things on the case (the most) | 20 | 88 | 100 | 730 |
| cases.get, 300 things | 20 | 191 | 234 | 132,962 |
| grounds.weigh, 50 claims, 300 pieces of evidence | 20 | 320 | 345 | 53,639 |
| grounds.weigh, 200 claims, 200 decisions, 693 pieces of evidence | 20 | 828 | 929 | 197,385 |
| sheet.set, 100 facts, a chain of 100 decisions | 50 | 23 | 27 | 18,421 |
| sheet.keep, 200 facts, 200 decisions in one chain (the most) | 20 | 84 | 89 | 28,681 |
| sheet.set, the first fact of that chain | 20 | 44 | 48 | 33,321 |
| sheet.read, the same | 20 | 27 | 29 | 30,539 |

No call took 2 seconds.

**A limit that cannot be reached.** grounds says 1,000 pieces of evidence, and also that a request has at most 65,536 bytes. With 200
claims and 200 decisions 693 pieces fit. `class` is required, so 1,000 pieces alone are more than 64 KB too.

## The core's share

The same request at three depths, in the real core oorexx_cornerman v0.1-dev44, 50 calls after 3, two runs (both shown).
`core/make.py` makes the copies that measure this.

| request | the plugin's door | through the core in process (MCP) | over TLS with a key | of that, up to the end of the handshake |
|---|---|---|---|---|
| sheet.read | 3.8 / 2.6 | 51 / 45 | 106 / 98 | 16 / 14 |
| grounds.weigh | 7.6 / 10.0 | 59 / 62 | 95 / 114 | 4 / 12 |
| vat.sale | 72 / 58 | 118 / 116 | 170 / 154 | 15 / 14 |

So the core adds about 45 to 60 ms to a call over MCP, which is more than most of these plugins need themselves. Over TLS, on the
same machine, a further 35 to 55 ms, with a new connection for each call. The MCP and TLS figures are of the same operation and not of
the same bytes: the sheet read by each of the three holds a slightly different history. Why the core takes this long was not looked into.
The core belongs to lane sleeper-hold and was not changed.

## Not measured

- A real network. Loopback only.
- Several callers at once.
- The core's share for rules, effects and cases.
- The plugins with their stores in sqlite, apart from what the core figures include.
- grounds revise, compare and keep at their limits; effects at its limits; rules with large tables or chains; 200 sheets or matters in
  one account; a case with a long history of promises and deadlines.
- Whether a smaller machine or the machine of a real node is slower.
