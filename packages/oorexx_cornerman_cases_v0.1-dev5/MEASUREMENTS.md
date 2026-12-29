# Measurements, v0.1-dev5

dev5, 29 December 2026, Claude (Opus 5.6): a promise by within and unit, wanted by the worked example oorexx_cornerman_walkthrough. The judge covers it, seeds 401 and 402:
13,904 calls, 0 wrong.

---

# Measurements, v0.1-dev4

dev4, 29 December 2026, Claude (Opus 5.6). Reminders and their sender.

- Final code, seeds 301, 302 and 303: 20,457 calls against the separate judge, 0 wrong; 615 reminders came up in them.
- Eleven faults were planted in the reminders. The judge first missed four of them, because it met too few reminders. It got a part where promises are moved and
  reminders asked for again and again; then each was noticed.
- The judge found one fault in the code: a reminder about a promise that only a general rule allows was refused at publishing. Corrected.
- Real core dev44: 13 of 13. There bin/remind.rex ran over TLS: with a command that fails (everything comes again), with one that works (two arrived), with a second
  sender at the same time (refused), and once more (nothing left). The key was not in the process list and not in the log.
- cases.due over 1,000 cases with 2,000 deadlines: 0.14 s instead of 0.36 s, because a policy is now read once in a call.

Not covered: real mail, a real crontab, Windows and macOS.

dev3, 29 December 2026, Claude (Opus 5.6). Promises, deadlines and the list of what is due.

- Final code, seeds 101, 102 and 103: 28,732 calls against the separate judge, 0 wrong. 4,800 of them are dates alone: hours, days, working days with random holidays, months.
- Is the judge awake? Eleven faults were planted. Its first form missed four of them (holidays, the length of November, a promise that nobody may keep, the limit of a
  promise). It was made sharper, and then each was noticed.
- The sharper judge found a real fault: `more` was true when only something hidden from the role came next. So a role could learn that there is something hidden.
  cases.find of dev1 and dev2 has this fault too; both are corrected.
- With one case looked at for each page instead of 100 no list had a gap or anything twice.
- Real core dev44, over TLS and MCP: 11 of 11. Twelve programs that attach to one case at the same moment: twelve kept, in each of three runs. One core process.
- cases.due over 1,000 cases with 2,000 deadlines, 50 answers: 0.36 s, in memory and outside the core. 5,000 cases were not measured.

dev2, 29 December 2026: digests by OpenSSL only, or an error (RulesDigest.cls of oorexx_cornerman_rules v0.1-dev25). All else is dev1, whose figures follow.

Architecture: Tom Dyer. Test programs and text: Claude (Opus 5.6), 29 December 2026. Model: ChatGPT.

- Final code, seeds 31, 32 and 33: 36,391 calls against the separate judge, 0 wrong. Among them more than 8,000 random policies that must not be published.
- Is the judge awake? Six faults were planted one after the other: views by the old version, steps by the newest version, no check for an end, no check of who sees, the other
  rule at a tie, no check whether something can be attached. Each was noticed. The last one only after the judge was given many more policies.
- Real core dev44, over TLS and over MCP: 9 of 9. Slowest call 0.22 s inside the plugin, with the largest policy; a call of the example takes about 0.01 s.

Not covered: a real way of working of a real company; 5,000 cases in one account. One author wrote the package and the judge.
