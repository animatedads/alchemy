/* CageService.cls - the tools of Cornerman Cage.  The page and an LLM call the same ones.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.
 * call(request) -> reply.  request: tenant, requestId, tool, arguments, limits.  The core names the tenant; a caller never does. */
::options digits 20
::requires "CageDesign.cls"
::requires "CageLabs.cls"
::requires "CageStore.cls"
::class CageTools public                   /* the catalogue: data, not code.  tool effect title ; argument type least most default(* = must be given) = what it is */
::method lines class
  return .array~of( -
  "kinds READ Show what can be placed", -
  "designs READ List my networks", -
  "open WRITE Begin a network ; from text 0 16 ~ = empty, or an example: office, pair, ring, cloud, domain, terminals, web, site, service, sqlshop, till, tagteam; with a test sheet: build, 3am, blackout ; text text 0 60000 ~ = or the text of a model", -
  "read READ Read a network ; design text 2 8 * = from open or designs, such as d1 ; faults yes 0 1 0 = show also what the match breaks. It spoils the match, and every result says so from then on", -
  "place WRITE Place a machine ; design text 2 8 * = the network ; kind text 1 20 * = from kinds, such as linux ; name text 0 12 ~ = found for you when left out ; x int 0 4000 ~ = place on the board, to the right ; y int 0 4000 ~ = and down ; words text 0 200 ~ = the system, one of the choices that kinds gives ; vlan int 1 4094 ~ = the first VLAN when left out ; inside text 0 12 ~ = the name of a cloud, to start it there ; pair yes 0 1 0 = place two of it as a pair", -
  "wire WRITE Draw a cable ; design text 2 8 * = the network ; name text 1 12 * = a machine or a switch ; to text 1 16 * = a switch, or a port of it such as CORE2:7", -
  "unwire WRITE Take a cable away ; design text 2 8 * = the network ; cable text 1 40 * = its name, as read gives it", -
  "vlan WRITE Add, rename or remove a VLAN ; design text 2 8 * = the network ; id int 1 4094 * = its number ; name text 0 32 ~ = empty removes it", -
  "change WRITE Change a thing ; design text 2 8 * = the network ; name text 0 12 ~ = which one ; field text 1 8 * = name, address, vlan, words, x, y, or title for the network itself ; value text 0 200 ~ = the new one", -
  "user WRITE Make a user for people ; design text 2 8 * = the network ; name text 1 10 * = such as CLERK1; not a name that begins with Q ; on text 0 200 ~ = the machines, with blanks between; every machine that can have users when left out ; remove yes 0 1 0 = take the user away instead", -
  "pair WRITE Make two machines a pair ; design text 2 8 * = the network ; one text 1 12 * = the first, which will be primary ; two text 1 12 * = the second ; address text 0 15 ~ = goes with the primary; found for you ; apart yes 0 1 0 = take a pair apart instead", -
  "remove DESTRUCTIVE Remove a thing ; design text 2 8 * = the network ; name text 1 12 * = which one. What a cloud started goes with it", -
  "write WRITE Replace the whole text ; design text 2 8 * = the network ; text text 1 60000 * = the model", -
  "undo WRITE Undo the last change of the drawing ; design text 2 8 * = the network", -
  "delete DESTRUCTIVE Delete a network ; design text 2 8 * = the network", -
  "start WRITE Switch the network on ; design text 2 8 * = the network. It stands after some seconds: call state", -
  "state READ How does it stand? ; design text 2 8 * = the network", -
  "type WRITE Type at a machine ; design text 2 8 * = the network, which must run ; machine text 1 12 * = where ; lines text 1 20000 * = what: IOS at a switch, CL at an AS/400, bash, zsh or PowerShell at a computer, the provider's words at a cloud. Several lines are run one after the other", -
  "screen READ Look at a terminal ; design text 2 8 * = the network ; machine text 1 12 * = a 5250 or 3270 terminal ; connect text 0 40 ~ = the name or the address of an AS/400 to connect to first", -
  "key WRITE Press a key at a terminal ; design text 2 8 * = the network ; machine text 1 12 * = the terminal ; key text 2 8 ENTER = ENTER, F1 to F24, PAGEUP, PAGEDOWN, HELP, CLEAR; at a 3270 PF1 to PF24 and PA1 to PA3 ; fields text 0 20000 ~ = what is typed first: a JSON list of {row, col, text}", -
  "web WRITE Use a web browser ; design text 2 8 * = the network, which must run ; machine text 1 12 * = a PC with a web browser (kind browser) ; open text 0 500 ~ = an address to open first: a name or an address of this network, with a port, such as PROD:2001 ; back yes 0 1 0 = go back one page ; fields text 0 60000 ~ = what is typed then: a JSON list of {number, text}, the numbers from the last answer; for a box to tick the text is on or off ; click text 0 200 ~ = and then pressed: the number or the words of a link or a button; the number of a text field is Enter in it ; picture yes 0 1 0 = the page as a tree of elements too, for a program that draws it", -
  "break WRITE Break or mend something ; design text 2 8 * = the network ; action text 2 5 * = cut or mend a cable, off or on for the power of a machine, spoil for a bad cable ; what text 1 40 * = the cable or the machine ; fault text 0 60 ~ = with spoil: loss 20 7, latency 3, or another fault of the switch's cables", -
  "rewind WRITE Go back ; design text 2 8 * = the network ; count int 0 100000 ~ = how many steps; all of them when left out", -
  "check WRITE Add, change or remove a check ; design text 2 8 * = the network ; name text 1 80 * = what is right when it passes, such as: the web server reaches PROD ; machine text 0 12 ~ = where it is typed ; line text 0 2000 ~ = what is typed there. At a terminal: connect ADDRESS ; expect text 0 200 ~ = a text to look for in the answer, capitals as they are ; kind text 0 5 has = has: the answer holds the text; not: it does not; same: the answer is as it was before the faults of a match ; late yes 0 1 0 = it counts in a match only, as it is not true before ; remove yes 0 1 0 = take the check of that name away", -
  "sheet WRITE Write a part of the test sheet ; design text 2 8 * = the network ; part text 4 6 * = call, setup or faults ; lines text 0 40000 ~ = one for each line; the whole part is replaced, and nothing empties it. call: what the person is told. setup: steps that are done at each switching on. faults: steps that a match breaks things with. A step is NAME: what is typed there, or cut CABLE, or power off NAME", -
  "test WRITE Run the checks ; design text 2 8 * = the network, which must run ; from int 1 1000 1 = the number of the first check; when an answer has more, call again with from as next says", -
  "keep WRITE Keep what was built ; design text 2 8 * = the network, which must run ; only text 0 400 ~ = the numbers of the steps, such as 1 2 5; all when left out ; look yes 0 1 0 = only list them, with their numbers", -
  "play WRITE Begin or end a match ; design text 2 8 * = the network, which must run ; over yes 0 1 0 = end it, and the faults are gone", -
  "stop DESTRUCTIVE Switch the network off ; design text 2 8 * = the network. What was done in it is gone; the drawing stays")
::method names class; o = .array~new; do l over self~lines; o~append(l~word(1)); end; return o
::method lineOf class; use strict arg tool; do l over self~lines; if l~word(1) == tool then return l; end; return ""
::method effectOf class; use strict arg tool; return self~lineOf(tool)~word(2)
::method specs class                       /* -> .array of (name, type, least, most, default, about) */
  use strict arg tool; parse value self~lineOf(tool) with . ";" rest; o = .array~new; do while rest \== ""; parse var rest one " ; " rest; parse var one n t a z d " = " about; o~append(.array~of(n~strip, t, a, z, d~strip, about~strip)); end; return o
::method check class
  use strict arg tool, given; if self~lineOf(tool) == "" then call cageRefuse "NOT_FOUND", "there is no tool" tool~left(40); good = .directory~new
  do s over self~specs(tool)
    v = given[s[1]]; if v == .nil then do; if s[5] == "*" then call cageRefuse "INVALID_ARGUMENT", tool "needs" s[1]; v = s[5]; if v == "~" then v = ""; good[s[1]] = v; iterate; end
    v = v~string; if v == "" & s[5] == "~" then do; good[s[1]] = ""; iterate; end
    select case s[2]
      when "int" then do; if \v~datatype("W") | v~length > 12 then call cageRefuse "INVALID_ARGUMENT", s[1] "must be a whole number"; if v < s[3] | v > s[4] then call cageRefuse "INVALID_ARGUMENT", s[1] "must be from" s[3] "to" s[4]; v = v + 0; end
      when "yes" then do; if wordPos(v~lower, "0 1 true false") = 0 then call cageRefuse "INVALID_ARGUMENT", s[1] "must be true or false"; v = wordPos(v~lower, "1 true") > 0; end
      otherwise if v~length < s[3] | v~length > s[4] then call cageRefuse "INVALID_ARGUMENT", s[1] "must have" s[3] "to" s[4] "characters"
    end
    good[s[1]] = v
  end
  do k over given~allIndexes~sort; if \good~hasIndex(k) then call cageRefuse "INVALID_ARGUMENT", tool "has no argument" k~left(40); end; return good
::class CageService public
::attribute store get; ::attribute labs get
::method init                              /* cards, store, labs, where the sample shop and the examples are, a log or .nil */
  expose cards store labs home log answered; use strict arg cards, store, labs, home, log = .nil; answered = .directory~new
::method call unguarded
  expose log; use strict arg q; r = .directory~new; id = q["requestId"]~string; tenant = q["tenant"]~string; tool = q["tool"]~string; r["requestId"] = id; r["ok"] = .true; mine = .false; signal on syntax name no
  given = q["arguments"]; if given == .nil then given = .directory~new; a = .CageTools~check(tool, given); limits = .directory~new; limits["designs"] = 20; limits["running"] = 2; limits["minutes"] = 30; if q["limits"] \== .nil then do k over q["limits"]~allIndexes; if limits~hasIndex(k) & q["limits"][k]~datatype("W") then limits[k] = q["limits"][k]; end
  if .CageTools~effectOf(tool) \== "READ" then do; print = tool; do k over a~allIndexes~sort; print = print || "0A"x || k"="a[k]~string~c2x; end; old = self~claim(tenant, id, print); if old \== .nil then return old; mine = .true; end
  r["result"] = self~sendWith("DO_"tool, .array~of(tenant, a, limits)); signal off syntax; if mine then self~settle(tenant, id, r); self~note(tool, "OK", id); return r
no: w = cageWhy(condition("O")); r["ok"] = .false; e = .directory~new; e["code"] = w~code; e["detail"] = w~detail; e["requestId"] = id; if w~code == "INTERNAL" then do; self~note(tool, "INTERNAL" w~detail w~where, id); e["detail"] = "the cage builder failed. Quote request" id"."; end; else self~note(tool, w~code, id); r["error"] = e; if mine then self~settle(tenant, id, r); return r
::method note private; expose log; use strict arg tool, how, id; if log \== .nil then log~note(tool how "request" id)       /* never what was typed, nor a name */
::method claim private guarded             /* the same request twice is done once */
  expose answered; use strict arg tenant, id, print; k = tenant~c2x"."id~c2x; now = .DateTime~new~fullDate / 1000000; do x over answered~allIndexes; if answered[x][3] \== .nil & now - answered[x][2] > 900 then answered~remove(x); end; o = answered[k]; if o == .nil then do; answered[k] = .array~of(print, now, .nil); return .nil; end
  if o[1] \== print then call cageRefuse "CONFLICT", "this requestId was used for another call"; do while answered[k][3] == .nil; guard off; call SysSleep 0.05; guard on; end; return answered[k][3]
::method settle private guarded; expose answered; use strict arg tenant, id, r; k = tenant~c2x"."id~c2x; if answered~hasIndex(k) then do; answered[k][2] = .DateTime~new~fullDate / 1000000; answered[k][3] = r; end
/* ---- drawing ---- */
::method drawing private unguarded; expose cards store; use strict arg tenant, id; return .CageDesign~new(cards, store~load(tenant, id))
::method kept private unguarded            /* the new text is stored, and the whole design is the answer */
  expose store labs; use strict arg tenant, id, d, names = .nil, back = .true; store~save(tenant, id, d~text, back); r = d~about; r["sheet"] = d~sheet~about; r["design"] = id; r["canUndo"] = .CageYes~new(store~past(tenant, id)~items > 0); if names \== .nil then r["placed"] = names; l = labs~lab(tenant, id); s = "OFF"; if l \== .nil then s = l~state["state"]; r["running"] = s; return r
::method do_kinds unguarded; expose cards; o = .array~new; do c over cards~all; o~append(c~about); end; r = .directory~new; r["kinds"] = o; return r
::method do_designs unguarded
  expose store labs; use strict arg tenant, a, limits; o = .array~new; run = labs~running(tenant); do id over store~list(tenant); d = self~drawing(tenant, id); e = .directory~new; e["design"] = id; e["title"] = d~title; e["things"] = .CageNumber~new(d~about["things"]~items); e["running"] = .CageYes~new(run~hasItem(id)); o~append(e); end; r = .directory~new; r["designs"] = o; r["mostDesigns"] = .CageNumber~new(limits["designs"]); r["mostRunning"] = .CageNumber~new(limits["running"]); return r
::method do_open unguarded
  expose cards store home; use strict arg tenant, a, limits; if store~list(tenant)~items >= limits["designs"] then call cageRefuse "RATE_LIMITED", "there are" limits["designs"] "networks already. Delete one first"; t = a["text"]
  if a["from"] \== "" & a["from"]~strip~lower \== "empty" then do; f = a["from"]~lower; if \f~datatype("A") then f = "?"; t = cageRead(home"/examples/"f".cage"); if t == .nil then call cageRefuse "NOT_FOUND", "there is no example" a["from"]; end; d = .CageDesign~new(cards, t); d~sheet~unhide; id = store~newId(tenant); return self~kept(tenant, id, d)
::method do_read unguarded; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); if a["faults"] = 1 & d~sheet~faults~items > 0 then d~sheet~seen = .true; r = self~kept(tenant, a["design"], d, , .false); r["text"] = d~text(.false, "", a["faults"] \= 1); return r
::method do_place unguarded; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); n = d~place(a["kind"], a["name"], a["x"], a["y"], a["words"], a["vlan"], a["inside"], a["pair"] = 1); return self~kept(tenant, a["design"], d, n)
::method do_wire unguarded; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); n = d~wire(a["name"], a["to"]); return self~kept(tenant, a["design"], d)
::method do_unwire unguarded; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); d~unwire(a["cable"]); return self~kept(tenant, a["design"], d)
::method do_vlan unguarded; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); n = d~vlan(a["id"], a["name"]); return self~kept(tenant, a["design"], d)
::method do_change unguarded; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); n = d~change(a["name"], a["field"]~lower, a["value"]); return self~kept(tenant, a["design"], d, , wordPos(a["field"]~lower, "x y") = 0)
::method do_user unguarded; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); if a["remove"] = 1 then do; if d~noUser(a["name"]) = 0 then call cageRefuse "NOT_FOUND", "there is no user of that name in this design"; end; else n = d~user(a["name"], a["on"]); return self~kept(tenant, a["design"], d)
::method do_pair unguarded; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); if a["apart"] = 1 then d~part(a["one"]); else n = d~join(a["one"], a["two"], a["address"]); return self~kept(tenant, a["design"], d)
::method do_remove unguarded; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); d~remove(a["name"]); return self~kept(tenant, a["design"], d)
::method do_write unguarded; expose cards; use strict arg tenant, a, limits; old = self~drawing(tenant, a["design"]); new = .CageDesign~new(cards, a["text"]); new~sheet~unhide(old~sheet); return self~kept(tenant, a["design"], new)
::method do_undo unguarded; expose store cards; use strict arg tenant, a, limits; x = store~load(tenant, a["design"]); return self~kept(tenant, a["design"], .CageDesign~new(cards, store~undo(tenant, a["design"])))
::method do_delete unguarded; expose store labs; use strict arg tenant, a, limits; x = store~load(tenant, a["design"]); labs~stop(tenant, a["design"]); store~erase(tenant, a["design"]); r = .directory~new; r["deleted"] = a["design"]; return r
/* ---- running ---- */
::method do_start unguarded
  expose labs home; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); do p over d~problems; if p[3] = 1 then call cageRefuse "CONFLICT", p[2]; end; run = labs~running(tenant); if run~items >= limits["running"] & \run~hasItem(a["design"]) then call cageRefuse "RATE_LIMITED", "at most" limits["running"] "networks run at one time. Switch off" run[1] "("self~drawing(tenant, run[1])~title") first"
  labs~start(tenant, a["design"], d~text(.true, home"/sample/shop"), limits["minutes"]); return self~do_state(tenant, a, limits)
::method running private unguarded; expose labs store; use strict arg tenant, id; x = store~load(tenant, id); l = labs~lab(tenant, id); if l == .nil then call cageRefuse "CONFLICT", "this network is off. Switch it on first"; return l
::method do_state unguarded; expose labs store; use strict arg tenant, a, limits; x = store~load(tenant, a["design"]); l = labs~lab(tenant, a["design"]); r = .directory~new; if l == .nil then do; r["state"] = "OFF"; return r; end; s = l~state; do k over s~allIndexes; r[k] = self~typed(k, s[k]); end; return r
::method typed private unguarded; use strict arg k, v; if k == "count" then return .CageNumber~new(v); if k == "match" then return .CageYes~new(v = 1); return v
::method asked private unguarded           /* -> the answer of the network, or a refusal in its words */
  use strict arg tenant, a, q; x = self~running(tenant, a["design"])~ask(q); if x["ok"] \= 1 then call cageRefuse "INVALID_ARGUMENT", x["text"]~string; s = x["stand"]; r = .directory~new; r["text"] = x["text"]; do k over s~allIndexes; r[k] = self~typed(k, s[k]); end; return .array~of(r, x)
::method do_type unguarded; use strict arg tenant, a, limits; q = .directory~new; q["do"] = "type"; q["machine"] = self~word(a["machine"]); q["lines"] = a["lines"]~changeStr("0D"x, "")~makeArray("0A"x); return self~asked(tenant, a, q)[1]
::method word private unguarded; use strict arg n; n = n~upper~strip; if n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-:") > 0 then call cageRefuse "INVALID_ARGUMENT", "that is no name here"; return n
::method seen private unguarded            /* with the picture of a terminal */
  use strict arg tenant, a, q; b = self~asked(tenant, a, q); r = b[1]; r["lost"] = b[2]["lost"]; s = b[2]["screen"]; if r["lost"] == .nil then r["lost"] = ""; if s \== .nil then do; do k over .array~of("row", "col"); s[k] = .CageNumber~new(s[k]); end; do f over s["fields"]; do k over .array~of("row", "col", "length"); f[k] = .CageNumber~new(f[k]); end; do k over .array~of("hidden", "numeric"); f[k] = .CageYes~new(f[k] = 1); end; end; end; r["screen"] = s; return r
::method do_screen unguarded; use strict arg tenant, a, limits; q = .directory~new; q["do"] = "screen"; q["machine"] = self~word(a["machine"]); q["connect"] = a["connect"]; if q["connect"] \== "" then if q["connect"]~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-.") > 0 then call cageRefuse "INVALID_ARGUMENT", "that is no name and no address"; return self~seen(tenant, a, q)
::method do_web unguarded                  /* dev12: open, back, type, click, in this order, and the page that stands then */
  use strict arg tenant, a, limits; q = .directory~new; q["do"] = "web"; q["machine"] = self~word(a["machine"]); do k over .array~of("open", "click"); if a[k]~verify(xrange("00"x, "1F"x), "M") > 0 then call cageRefuse "INVALID_ARGUMENT", k "is one line"; q[k] = a[k]~strip; end; q["back"] = word("0 1", 1 + (a["back"] = 1)); q["picture"] = word("0 1", 1 + (a["picture"] = 1)); f = .array~new; if a["fields"] \== "" then f = self~typing(a["fields"]); q["fields"] = f
  b = self~asked(tenant, a, q); r = b[1]; w = b[2]["web"]; o = .array~new; do t over w["things"]; t["number"] = .CageNumber~new(t["number"]); t["secret"] = .CageYes~new(t["secret"] = 1); o~append(t); end; r["things"] = o; if a["picture"] = 1 & w~hasIndex("tree") then do; p = .directory~new; do k over .array~of("url", "title", "css", "tree"); p[k] = w[k]; end; r["picture"] = p; end; return r
::method typing private unguarded
  use strict arg t; signal on syntax name no; l = .json~fromJson(t); o = .array~new; if \l~isA(.array) | l~items > 200 then signal no; do x over l; e = .directory~new; if \x["number"]~datatype("W") then signal no; e["number"] = .CageNumber~new(x["number"]); e["text"] = x["text"]~string; o~append(e); end; return o
no: call cageRefuse "INVALID_ARGUMENT", "fields is a JSON list of objects with number and text"
::method do_key unguarded
  use strict arg tenant, a, limits; q = .directory~new; q["do"] = "key"; q["machine"] = self~word(a["machine"]); q["key"] = self~word(a["key"]); f = .array~new; if a["fields"] \== "" then f = self~fields(a["fields"]); q["fields"] = f; return self~seen(tenant, a, q)
::method fields private unguarded
  use strict arg t; signal on syntax name no; l = .json~fromJson(t); o = .array~new; if \l~isA(.array) | l~items > 200 then signal no; do x over l; e = .directory~new; do k over .array~of("row", "col"); if \x[k]~datatype("W") then signal no; e[k] = .CageNumber~new(x[k]); end; e["text"] = x["text"]~string; o~append(e); end; return o
no: call cageRefuse "INVALID_ARGUMENT", "fields is a JSON list of objects with row, col and text"
::method do_break unguarded; use strict arg tenant, a, limits; if wordPos(a["action"], "cut mend off on spoil") = 0 then call cageRefuse "INVALID_ARGUMENT", "the action is cut, mend, off, on or spoil"; q = .directory~new; q["do"] = "break"; q["action"] = a["action"]; q["what"] = self~word(a["what"]); q["fault"] = a["fault"]~translate(" ", "0A0D"x); return self~asked(tenant, a, q)[1]
::method do_rewind unguarded; use strict arg tenant, a, limits; q = .directory~new; q["do"] = "rewind"; n = a["count"]; if n == "" then n = 100000; q["count"] = .CageNumber~new(n); return self~asked(tenant, a, q)[1]
/* ---- the test sheet (dev11) ---- */
::method do_check unguarded; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); if a["remove"] = 1 then d~sheet~noCheck(a["name"]); else x = d~sheet~check(a["name"], a["machine"], a["line"], a["expect"], a["kind"], a["late"] = 1); return self~kept(tenant, a["design"], d)
::method do_sheet unguarded; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); old = .CageSheet~fromText(d~text); d~sheet~part(a["part"]~lower~strip, a["lines"]~changeStr("0D"x, "")~makeArray("0A"x)); d~sheet~unhide(old); return self~kept(tenant, a["design"], d)
::method do_test unguarded                 /* the checks as the design has them now; in a match, those with which it began */
  use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); if d~sheet~checks~items = 0 then call cageRefuse "CONFLICT", "the test sheet has no check yet. Add one with check"
  q = .directory~new; q["do"] = "test"; q["from"] = .CageNumber~new(a["from"]); q["sheet"] = d~sheet~lines~toString("L", "0A"x); b = self~asked(tenant, a, q); r = b[1]; r~remove("text"); o = .array~new; good = 0; bad = 0; skip = 0
  do x over b[2]["results"]; o~append(x); good += x["result"] == "passed"; bad += x["result"] == "failed"; skip += x["result"] == "skipped"; end
  r["results"] = o; r["passed"] = .CageNumber~new(good); r["failed"] = .CageNumber~new(bad); r["skipped"] = .CageNumber~new(skip); n = b[2]["next"]; r["more"] = .CageYes~new(n > 0); r["next"] = .CageNumber~new(n); r["checks"] = .CageNumber~new(d~sheet~checks~items); r["faultsWereRead"] = .CageYes~new(d~sheet~seen & d~sheet~faults~items > 0); return r
::method do_play unguarded; use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); q = .directory~new; q["do"] = "play"; q["over"] = word("0 1", 1 + (a["over"] = 1)); q["sheet"] = d~sheet~lines~toString("L", "0A"x); r = self~asked(tenant, a, q)[1]; r["call"] = d~sheet~call~toString("L", "0A"x); r["faultsWereRead"] = .CageYes~new(d~sheet~seen); return r
::method do_keep unguarded                 /* setup = the setup that it was switched on with, and what was built since then */
  use strict arg tenant, a, limits; d = self~drawing(tenant, a["design"]); q = .directory~new; q["do"] = "built"; x = self~asked(tenant, a, q)[2]; all = x["built"]; r = .directory~new; o = .array~new
  do i = 1 to all~items; e = .directory~new; e["number"] = .CageNumber~new(i); e["step"] = all[i]; o~append(e); end; if a["look"] = 1 then do; r["steps"] = o; r["notKept"] = .CageNumber~new(x["others"]); r["notKeptWhy"] = x["whys"]; return r; end
  want = .set~new; do n over a["only"]~changeStr(",", " ")~makeArray(" "); if n == "" then iterate; if \n~datatype("W") then call cageRefuse "INVALID_ARGUMENT", "only has the numbers of steps, such as 1 2 5"; if n < 1 | n > all~items then call cageRefuse "INVALID_ARGUMENT", "there is no step" n; want~put(n + 0); end
  cur = d~sheet~setup; ok = cur~items >= x["setup"]~items; do i = 1 to cur~items while ok; if i <= x["setup"]~items then ok = cur[i] == x["setup"][i]; else ok = all~hasItem(cur[i]); end
  if \ok then call cageRefuse "CONFLICT", "the setup was changed by hand since the network was switched on. Switch it off and on first, or write the setup with sheet"
  new = x["setup"]~copy; n = 0; do i = 1 to all~items; if a["only"] \== "" & \want~hasIndex(i) then iterate; new~append(all[i]); n += 1; end; if n = 0 then call cageRefuse "CONFLICT", "nothing was typed at a machine since the network was switched on"
  d~sheet~part("setup", new); r = self~kept(tenant, a["design"], d); r["kept"] = .CageNumber~new(n); r["notKept"] = .CageNumber~new(x["others"]); r["notKeptWhy"] = x["whys"]; return r
::method do_stop unguarded; expose labs store; use strict arg tenant, a, limits; x = store~load(tenant, a["design"]); labs~stop(tenant, a["design"]); r = .directory~new; r["state"] = "OFF"; return r
