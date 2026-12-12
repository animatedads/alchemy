/* LedgerService.cls -- a resident service for the emulator's service scenarios (rexxos_grid_emulator v0.1-dev9).
   Architecture: Tom Dyer.  Written by Claude (Fable 5.2), 10 Dec 2026.
   A small ledger.  It has no checkpoint, replication, retry or failover code: it answers a request, says which
   requests act on the outside world, and can give and take back its state.  The estate does the rest. */
::class LedgerService public
::method init
  expose bal count
  bal=.directory~new; count=0
::attribute state get           /* all of the service's state as one string */
  expose bal count
  s=count
  do k over bal~allIndexes~sort; s=s k"="bal[k]; end
  return s
::attribute state set
  expose bal count
  use strict arg s
  bal=.directory~new
  parse var s count rest
  do w over rest~makeArray(" "); parse var w k "=" v; if k\=="" then bal[k]=v; end
::method effects                /* which requests act on the outside world */
  use strict arg request
  if request~word(1)=="notify" then return "EXTERNAL"
  return "NONE"
::method handle
  expose bal count
  use strict arg request, world
  parse var request verb who amount .
  if \bal~hasIndex(who) then bal[who]=0
  count+=1
  select
    when verb=="credit" then do; bal[who]+=amount; return "ok" who bal[who]; end
    when verb=="debit" then do
      if bal[who]<amount then return "refused" who bal[who]
      bal[who]-=amount
      return "ok" who bal[who]
    end
    when verb=="balance" then return "balance" who bal[who]
    when verb=="notify" then do   /* a statement goes out: it cannot be taken back */
      world~send("statement", who "has" bal[who] "after" count "requests")
      return "sent" who bal[who]
    end
    otherwise return "unknown" verb
  end
