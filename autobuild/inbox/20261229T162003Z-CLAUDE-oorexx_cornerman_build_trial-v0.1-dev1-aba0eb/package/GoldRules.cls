/* GoldRules.cls -- the right result of each policy in jobs/rules.txt, for the parameters p and the day d. HOLE: the policy does not say, or says two things.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::class GoldRules public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::method of class
  use strict arg id, p, d
  q = wordpos(id, "RQ1 RQ2 RQ3 RQ4"); if q > 0 then id = word("RN2 RN8 RH6 RH4", q)   /* the same jobs with the names in quotation marks */
  select case id
    when "RD1" then do; if p["category"] == "FOOD" then return "no"; if p["category"] == "ELECTRONICS" then do; if p["opened"] == "true" | p["days"] > 14 then return "no"; return "yes"; end; if p["days"] > 30 then return "no"; return "yes"; end
    when "RD2" then do; if p["amount"] >= 20000 then return "BOARD"; if p["amount"] < 1000 then return "TEAM_LEAD"; if p["department"] == "IT" & p["amount"] < 5000 then return "TEAM_LEAD"; return "MANAGER"; end
    when "RD3" then do; if p["zone"] == "C" then return "HOLE"; if p["zone"] == "A" & p["resident"] == "true" then return "FREE"; return "PAID"; end
    when "RD4" then do; if p["student"] == "false" then return 0; if d >>= "2027-01-01" then return 15; return 10; end
    when "RH1" then do; t = p["tags"]; if t~pos("HAZARDOUS") > 0 then return "ROAD"; if t~pos("FRAGILE") > 0 & t~pos("LIQUID") > 0 then return "COURIER"; return "POST"; end
    when "RH2" then do; sum = 0; wine = 0; do r over p["basket"]~substr(2, p["basket"]~length - 2)~makeArray(";"); parse var r c x q; sum = sum + x * q; if c == "WINE" then wine = wine + q; end; if wine > 6 then return "PAID"; if sum >= 50 then return "FREE"; return "PAID"; end
    when "RH3" then do; if p["down"] == "true" then return word("P3 P2 P1", wordpos(p["plan"], "FREE PRO ENTERPRISE")); if p["plan"] == "ENTERPRISE" & p["users"] > 100 then return "P3"; return "P4"; end
    when "RH4" then do; if p["amount"] > 500 & p["trusted"] == "true" then return "HOLE"; if p["amount"] > 500 then return "yes"; return "no"; end
    when "RH5" then do; t = p["temperature"]; if t < 2 then return "ALARM"; if t <= 8 then return "KEEP"; if p["goods"] == "VACCINE" then return "DISCARD"; if t <= 12 then return "CHECK"; return "DISCARD"; end
    when "RH6" then do; if p["country"] \== "DE" then return 9; if d >>= "2027-02-01" then return 6; return 5; end
    when "RH7" then do; if p["damaged"] == "true" then do; if p["amount"] <= 200 then return "AUTO"; return "MANUAL"; end; if p["amount"] > 50 | p["earlier"] >= 2 then return "MANUAL"; return "AUTO"; end
    when "RH8" then do; w = wordpos(p["level"], "BRONZE SILVER GOLD"); if w = 0 then return "HOLE"; return w; end
    when "RH9" then do; m = p["mietwert"]; if p["stammkunde"] == "true" then do; if m >= 1000 then return 200; return 0; end; if m <= 100 then return 0; if m >= 500 then return 200; return 50; end
    when "RH10" then do; if p["age"] >= 18 | (p["country"] == "DE" & p["drink"] == "BEER" & p["age"] >= 16) then return "yes"; return "no"; end
    when "RN1" then return word("30 60 70", wordpos(p["road"], "TOWN COUNTRY MOTORWAY"))
    when "RN2" then do; if p["product"] == "BEER" then return "B"; return "A"; end
    when "RN3" then do; if p["vip"] == "true" then return "FAST"; if p["lang"] == "CY" then return "WELSH"; return "MAIN"; end
    when "RN4" then return word("2 4 7", wordpos(p["sz"], "S M L"))
    when "RN5" then do; if p["mm"] < 1.6 then return "CHANGE"; if p["mm"] < 3 then return "SOON"; return "OK"; end
    when "RN6" then do; if p["t"] >= 40 then return "yes"; return "no"; end
    when "RN7" then do; if p["menge"] >= 100 then return 12; if p["menge"] >= 10 then return 5; return 0; end
    when "RN8" then return word("GREEN AMBER RED", 1 + (p["smoke"] == "true") + (p["heat"] == "true"))
    otherwise raise syntax 88.900 array("no right result for" id); end
