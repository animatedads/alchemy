# The time of one call of each plugin

Architecture: Tom Dyer. Programs and figures: Claude (Fable 5.2), 31 December 2026. Ordered by Tom Dyer at 11:11 ("Precisely. Go ahead").

At the plugin, without the core: no TLS, no sign-in, no routing. Those are the core's and are not in these figures.
One core of a shared 2.3 GHz Xeon, stores in memory, the mean of 100 or 200 calls after 3 calls to warm up. Milliseconds.

| call | mean | slowest |
|---|---|---|
| rules: a gateway call with 60 rules (tests/time_gateway.rex of the rules plugin) | 9.6 | 26.0 |
| vat.sale | 53.1 | 76.2 |
| vat.digital | 11.6 | 18.7 |
| vat.invoice | 5.4 | 14.9 |
| effects.customer | 3.9 | 20.5 |
| effects.reputation | 2.6 | 16.9 |
| effects.legal | 22.4 | 27.7 |
| effects.intervention | 9.9 | 18.1 |
| effects.security | 7.3 | 18.5 |
| cases.open | 8.5 | 10.7 |
| cases.attach, on a case with up to 100 pieces | 29.4 | 51.7 |
| cases.next, on a case with 100 pieces | 32.0 | 35.4 |
| cases.next, on a new case | 5.5 | 8.7 |
| sheet.keep, 3 facts and 3 decisions | 1.3 | 4.5 |
| sheet.set, 1 fact, on a sheet with a full history of 50 lines | 9.2 | 13.0 |
| sheet.read, the same sheet | 7.9 | 18.4 |
| sheet.set on a sheet of 100 facts and a chain of 100 decisions | 34.3 | 40.2 |
| grounds.weigh, the example | 4.0 | 6.3 |
| grounds.revise | 7.2 | 9.3 |
| grounds.compare | 6.7 | 10.6 |
| grounds.keep | 7.0 | 8.8 |
| grounds.matter | 7.3 | 9.6 |
| grounds.weigh with 50 claims, 300 pieces of evidence, 50 decisions | 315 | 341 |

Plugins: rules v0.1-dev27, vat v0.1-dev11, effects v0.1-dev7, cases v0.1-dev5, sheet v0.1-dev2, grounds v0.1-dev10, as on main.
Every usual call is under 60 ms. The one to watch is a large matter in grounds: its limits allow 200 claims and 1,000 pieces of
evidence, which was not measured and will take more than a second.
The clock is .DateTime: time("E") counts for one routine only and gave 0 across two methods in the first run.
The test of this package does not run these programs: each needs the path of its own plugin.
