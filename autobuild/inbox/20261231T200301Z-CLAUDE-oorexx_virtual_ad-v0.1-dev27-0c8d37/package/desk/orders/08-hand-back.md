# Order 8: the report for the next model

No version. One hour.

1. `sh desk/desk.sh state`, and look with `desk.sh receipt ID` that every version you sent has its PASS.
2. Write `desk/HANDBACK.md`, one page:
   - a table: order, version, checks before and after, PASS or not
   - what was left out, and why
   - each decision in which you did it in another way than the order says, with the reason
   - your own errors that cost more than half an hour, one line each
   - faults in packages of other lanes, and the number of the request that you sent
   - what you would do next
3. It goes to main with the next version. If there is none, begin one with `next`, put only this file in, and send it.
4. Report to Tom: result, limits, own errors, score, next. Architecture, coding and update are named.

## Found by order 1

- The parameter binder (PsShell, lane steel-cage-machines) takes more positional arguments than a cmdlet has and says nothing. Real PowerShell refuses. Not repaired: not this package's file.
- msqlshim 0.22-dev3: WHERE with AND on a missing table drops the connection (REQ-00017907).
- The first planted fault of order 1 could not show (no README line uses that parameter). Replaced by -ReplicationFrequencyInMinutes of set-adreplicationsitelink.
- The README was wrong in three places: the scripts example asked a PowerShell 7 machine about a 5.1 rule; the certificate example left out the sign-on, the template right and the policy; netlogon.log lies on the controller that answered.
