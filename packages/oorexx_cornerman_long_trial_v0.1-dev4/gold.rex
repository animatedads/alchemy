/* gold.rex -- the right reading of each story, kept and changed day by day in a store in memory, against the answers that
 *  make_jobs.py worked out from its own lists. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
bad = 0; n = 0; id = ""; st = .nil; want. = ""
jobs = value("JOBS", , "ENVIRONMENT"); if jobs == "" then jobs = "jobs/long.txt"   /* JOBS names another file of stories */
do z over .stream~new(jobs)~makeArray
  select
    when z~left(3) == "== " then id = z~word(2)
    when z~left(3) == "-K " then do
      st = .MemoryStore~new; x = .GroundsJournal~ask(st, .MattersBench~day(1), "policy_put", '{"keepDays":90,"countFrom":"LAST_CHANGE"}')
      o = .GroundsJournal~ask(st, .MattersBench~day(1), "keep", z~substr(4)); f = .MattersBench~falls(st, .MattersBench~day(1), id); n = n + 1
      ok = (o["status"] = 200 & f == "NONE"); if \ok then bad = bad + 1; say id "day 1" word("DIFFERS same", 1 + ok) f
    end
    when z~left(3) == "-G " then want.id = z~subWord(3)
    when z~left(3) == "-A " then do
      d = z~word(2); o = .GroundsJournal~ask(st, .MattersBench~day(d), "add", z~subWord(3)); g = .MattersBench~falls(st, .MattersBench~day(d), id)~makeArray(" ")~sort~makeString("L", " "); n = n + 1
      ok = (o["status"] = 200 & g == want.id); if \ok then bad = bad + 1; say id "day" d word("DIFFERS same", 1 + ok) want.id
      if \ok then say "    " o["status"] g o["body"]~left(300)
    end
    otherwise nop
  end
end
say "GOLD" bad "differ of" n; exit bad > 0
::requires "MattersBench.cls"
::requires "MemoryStore.cls"
