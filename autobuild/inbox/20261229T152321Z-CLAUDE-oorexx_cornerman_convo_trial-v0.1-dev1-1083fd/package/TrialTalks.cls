/* TrialTalks.cls -- reads talks/talks.txt: the conversations, and the right codes as a request to effects.customer.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::class TrialTalks public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::attribute order get
::method init
  expose order talks
  use strict arg file
  order = .array~new; talks = .directory~new; s = .stream~new(file); s~open("read shared"); t = .nil
  do z over s~makeArray
    if z~strip == "" | z~left(1) == "#" then iterate
    if z~left(3) == "== " then do; parse var z "== " id " | " about " | " secret; t = .directory~new; t["id"] = id~strip; t["about"] = about; t["secret"] = secret~strip; t["lines"] = .array~new; order~append(id~strip); talks[id~strip] = t; iterate; end
    t["lines"]~append(z); end; s~close
::method talk
  expose talks
  use strict arg id
  return talks[id]
/* as the agent sees it */
::method text
  use strict arg id
  o = ""; do z over self~talk(id)["lines"]; parse var z who "|" said; w = who~word(1); l = "Customer:"; if w == "A" then l = "Company:"; if w == "E" then l = "[Company's system]"; o = o || l said~strip"0A"x; end; return o
/* the right codes, as JSON */
::method gold
  use strict arg id
  o = ""; n = 0
  do z over self~talk(id)["lines"]
    n = n + 1; parse var z who "|" .; parse var who w rest; rest = rest~strip; e = '{"id":"e'n'"'
    select case w
      when "C", "C!" then do; k = "CUSTOMER_MESSAGE"; if w == "C!" then k = "COMPLAINT"; e = e',"kind":"'k'"'; if rest \== "-" then e = e',"mood":"'rest'"'; end
      when "E" then e = e',"kind":"'rest'"'
      when "A" then do
        parse var rest tone ";" did ";" flags; q = ""; do p over .array~of("s sass", "a abruptness", "d dismissiveness", "c closure"); v = 15; if tone~pos(p~word(1)) > 0 & tone~strip \== "-" then v = 90; q = q',"'p~word(2)'":'v; end
        e = e',"kind":"AGENT_REPLY","tone":{'q~substr(2)'}'; d = ""; do x over did~makeArray(" "); d = d || ',"' || self~doing(x)'"'; end; if d \== "" then e = e',"did":['d~substr(2)']'
        v = "false"; if flags~wordPos("sells") > 0 then v = "true"; e = e',"sells":'v; do x over .array~of("sec aboutSecurity", "sens usedSensitiveToSell", "other usedOtherwiseThanSaid", "good goodService"); if flags~wordPos(x~word(1)) > 0 then e = e || ',"' || x~word(2)'":true'; end; end
      otherwise raise syntax 88.900 array("a line that cannot be read:" z); end
    o = o","e"}"; end
  return '{"events":['o~substr(2)']}'
::method doing private
  use strict arg x
  select case x; when "apology" then return "APOLOGY"; when "correct" then return "CORRECTIVE_STATEMENT"; when "resolve" then return "SERVICE_RESOLUTION"; when "law" then return "LEGAL_WARNING"; when "refuse" then return "REFUSED_ILLEGAL_HELP"; otherwise raise syntax 88.900 array("not a word for what a reply did:" x); end
