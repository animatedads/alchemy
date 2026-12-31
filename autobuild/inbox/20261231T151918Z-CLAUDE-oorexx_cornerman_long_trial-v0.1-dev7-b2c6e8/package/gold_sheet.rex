/* gold_sheet.rex -- the same stories kept with the plugin sheet: each piece of news is turned into which fact holds now, and the decisions
 *  that fall are compared with the right answers of the file. A rebut, an undercut or a taken-back piece puts a fact out; a written support
 *  puts it in; a spoken word against a record changes nothing. Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31. */
bad = 0; n = 0; id = ""; st = .nil; want. = ""; now = "2027-01-04T09:00:00Z"
jobs = value("JOBS", , "ENVIRONMENT"); if jobs == "" then jobs = "jobs/sonnet5.txt"
do z over .stream~new(jobs)~makeArray
  select
    when z~left(3) == "== " then id = z~word(2)
    when z~left(3) == "-K " then do
      k = .json~new~fromJson(z~substr(4)); st = .MemoryStore~new
      x = .SheetDoor~ask(st, now, "policy_put", '{"keepDays":90,"countFrom":"LAST_CHANGE"}')
      r = .directory~new; r["matter"] = id; fs = .array~new; ds = .array~new
      do c over k["claims"]; f = .directory~new; f["id"] = c["id"]; f["says"] = c["says"]; f["have"] = "record of day 1"; f["holds"] = .JSONBoolean~true; fs~append(f); end
      do c over k["decisions"]; d = .directory~new; d["id"] = c["id"]; d["says"] = c["says"]; d["needs"] = c["restsOn"]; ds~append(d); end
      r["facts"] = fs; r["decisions"] = ds; o = .SheetDoor~ask(st, now, "keep", .json~new~toJson(r)); n = n + 1
      ok = (o["status"] = 200); if ok then ok = (falls(o) == "NONE"); if \ok then do; bad = bad + 1; say id "day 1 DIFFERS" o["body"]~left(300); end; else say id "day 1 same"
    end
    when z~left(3) == "-G " then want.id = z~subWord(3)
    when z~left(3) == "-A " then do
      day = z~word(2); a = .json~new~fromJson(z~subWord(3)); put = .directory~new
      if a["withdraw"] \== .nil then do e over a["withdraw"]; if e~left(2) == "E_" then put[e~substr(3)] = 0; end
      if a["then"] \== .nil then do e over a["then"]
        if e["kind"] == "REBUT" | e["kind"] == "UNDERCUT" then put[e["claim"]] = 0
        else if e["class"] == "DOCUMENTARY" then put[e["claim"]] = 1
      end
      g = want.id; body = ""; o = .nil
      if put~items > 0 then do
        r = .directory~new; r["matter"] = id; fs = .array~new
        do c over put~allIndexes~sort; f = .directory~new; f["id"] = c; if put[c] then f["holds"] = .JSONBoolean~true; else f["holds"] = .JSONBoolean~false; f["by"] = "news of day" day; f["have"] = "news of day" day; fs~append(f); end
        r["facts"] = fs; o = .SheetDoor~ask(st, now, "set", .json~new~toJson(r))
      end
      else o = .SheetDoor~ask(st, now, "read", '{"matter":"'id'"}')
      n = n + 1; got = "?"; if o["status"] = 200 then got = falls(o)
      if got == g then say id "day" day "same"; else do; bad = bad + 1; say id "day" day "DIFFERS" o["status"] got "want" g; end
    end
    otherwise nop
  end
end
say "GOLD" bad "differ of" n; exit bad > 0
falls: procedure
  use arg o
  d = .json~new~fromJson(o["body"]); out = .array~new
  do x over d["decisions"]; if x["state"] \== "STANDS" then out~append(x["id"]); end
  if out~items = 0 then return "NONE"
  return out~sort~makeString("L", " ")
::requires "RulesCrypto.cls"
::requires "SheetDoor.cls"
::requires "MemoryStore.cls"
::requires "json.cls"
