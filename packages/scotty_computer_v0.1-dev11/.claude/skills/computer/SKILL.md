---
name: computer
description: "Use the ooRexx Computer intention front-end for named search, governed jobs, exceptions and evidence."
---

Read `CLAUDE.md` and `AGENTS.md` in the Computer project before invoking effectful operations. Use `Computer help` and `Computer job help` to discover current syntax. Present exact argv, target, option order, exception policies and pending confirmations to the operator. A `job run` is only a preview until independently authorised. After execution use `Computer job result RUN_ID` and `Computer job explain RUN_ID`; never declare success merely because a child exited zero if any expected exception was raised or its observation was incomplete. If a run or plan was interrupted, start with `Computer job orphans` or `Computer job plan status PLAN_RUN_ID`; use `job stop`, `job plan resume` or `job plan rollback`, each previewed and confirmed. Never fall back to raw shell for a half-finished change.
