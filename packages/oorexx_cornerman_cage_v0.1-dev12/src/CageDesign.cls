/* CageDesign.cls - a network that is being drawn.  Its text is the model file of Steel Cage; where things stand on the board is in comment lines "#@ NAME x y".
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.
 * A person or an LLM says what; names, free addresses and free ports are found here.  What cannot stand is said by "problems" before anything starts. */
::requires "CageCards.cls"
::requires "CageSheet.cls"
::class CageDesign public
::constant MOST 40                         /* things in one design */
::constant PORTS 24
::attribute title
::attribute sheet get
::method init                              /* the lines of a model, or none */
  expose cards things order vlans trunks lines pairs ats title gates users sheet; use strict arg cards, text = ""; sheet = .CageSheet~new
  things = .directory~new; order = .array~new; vlans = .array~new; trunks = .array~new; lines = .array~new; pairs = .array~new; ats = .array~new; gates = .array~new; users = .array~new; title = ""; if text \== "" then self~read(text)
/* ---- the text ---- */
::method read private
  expose cards things order vlans trunks lines pairs ats title gates users sheet; use strict arg text; if text~length > 60000 then call cageRefuse "INVALID_ARGUMENT", "a design has at most 60,000 characters"; spots = .directory~new; row = .array~new; n = 0
  do l over text~changeStr("0D"x, "")~makeArray("0A"x)
    n += 1; if l~verify(xrange("20"x, "7E"x) || "09"x) > 0 & l~left(1) \== "#" then call cageRefuse "INVALID_ARGUMENT", "line" n "has a character that a model cannot have"
    if l~left(3) == "#@ " then do; parse var l . m x y .; if m == "title" then title = l~subword(3)~left(80)~strip; else do; m = m~upper; if \spots~hasIndex(m) then row~append(m); spots[m] = .array~of(x, y); end; iterate; end
    if l~left(2) == "#!" then do; sheet~take(l~substr(3)~strip, "line" n":"); iterate; end      /* dev11: the test sheet */
    parse var l l "#"; l = l~space; if l == "" then iterate; parse var l kind name rest; kind = kind~lower; w = "line" n":"
    if name == "" then call cageRefuse "INVALID_ARGUMENT", w kind "needs a name"
    select case kind
      when "vlan" then self~vlan(name, rest)
      when "cable" then trunks~append(.array~of(self~socket(name, w), self~socket(rest~word(1), w)))
      when "uses" then if \self~knownFile(name) then call cageRefuse "INVALID_ARGUMENT", w "no card has the class file" name
      when "in" then lines~append(.array~of(name~upper, rest))
      when "at" then do; parse var l . m ":" c; ats~append(.array~of(m~strip~upper, c~strip)); end
      when "gateway" then gates~append(self~address(name, w))
      when "pair" then do; parse upper var rest b a more; if a == "" then if things~hasIndex(name~upper) then if things[name~upper]~kind == "dc" then iterate      /* controllers copy from each other without it */
        pairs~append(.array~of(name~upper, b, self~address(a, w), more)); end
      when "user" then do; parse upper var rest on; users~append(.array~of(name~upper, on~space)); end
      when "router" then do
        t = things[name~upper]; if t == .nil then t = self~thing("router", name, w); do while rest \== ""; parse var rest ip "vlan" v "port" p rest; t~legs~append(.array~of(self~address(ip~strip, w), self~number(v~strip, w), self~socket(p~strip, w))); end
      end
      when "switch" then x = self~thing("switch", name, w)
      when "cloud" then do; t = self~thing("cloud", name, w); parse var rest prov ip "vlan" v "port" p range trusted; t~words = prov~lower; t~address = self~address(ip~strip, w); t~vlan = self~number(v~strip, w); t~port = self~socket(p~strip, w); t~range = range; t~trusted = trusted; end
      otherwise do
        c = cards~of(kind); if c == .nil then call cageRefuse "INVALID_ARGUMENT", w "nothing here is called" kind; t = self~thing(kind, name, w); t~address = self~address(rest~word(1), w)
        if rest~word(2)~lower == "cloud" then do; t~cloud = rest~word(3)~upper; t~words = self~plain(rest~subword(4), w); end
        else do; parse var rest . "vlan" v "port" p more; t~vlan = self~number(v~strip, w); p = p~strip; if p~words > 1 then do; more = p~subword(2) more; p = p~word(1); end; if p \== "-" then t~port = self~socket(p, w); t~words = self~plain(more~strip, w); end
      end
    end
  end
  was = order~copy; order~empty; do m over row; if things~hasIndex(m) then order~append(things[m]); end; do t over was; if \order~hasItem(t) then order~append(t); end      /* as it was drawn */
  i = 0; do t over order; i += 1; s = spots[t~name]; if s \== .nil then if s[1]~datatype("W") & s[2]~datatype("W") then do; t~x = s[1]; t~y = s[2]; iterate; end; t~x = 60 + (i - 1) // 6 * 170; t~y = 60 + (i - 1) % 6 * 150; end
::method address private; use strict arg a, w; if \self~isAddress(a) then call cageRefuse "INVALID_ARGUMENT", w "an address is four numbers with dots, not" a; return a
::method isAddress private; use strict arg a; if a~countStr(".") \= 3 then return .false; do p over a~makeArray("."); if \p~datatype("W") | p~length > 3 then return .false; if p < 0 | p > 255 then return .false; end; return .true
::method number private; use strict arg v, w; if \v~datatype("W") then call cageRefuse "INVALID_ARGUMENT", w "a VLAN is a number from 1 to 4094, not" v; if v < 1 | v > 4094 then call cageRefuse "INVALID_ARGUMENT", w "a VLAN is a number from 1 to 4094, not" v; return v + 0
::method plain private                     /* the words of a machine: nothing that names a file of the host */
  use strict arg t, w; if t~pos("/") > 0 | t~pos("#") > 0 | t~pos("..") > 0 | t~length > 200 then call cageRefuse "INVALID_ARGUMENT", w "the words of a machine have no slash, no # and at most 200 characters"
  if t~pos("$") > 0 | t~space~caselessPos("folder ") > 0 | t~space~caselessPos("databases in") > 0 | t~space~caselessPos("library ") > 0 then call cageRefuse "INVALID_ARGUMENT", w "the words of a machine name no folder and nothing of the computer it runs on (no $, no Folder, no Databases in, no Library)"      /* dev8 (B26) */
  return t
::method knownFile private; expose cards; use strict arg f; do c over cards~all; if c~uses == f then return .true; end; return .false
::method socket private                    /* "3" at the first switch, "CORE2:3" at another -> SWITCH:N */
  expose order; use strict arg p, w = "a port:"; if p~pos(":") > 0 then parse upper var p s ":" n; else do; n = p; s = ""; do t over order while s == ""; if t~kind == "switch" then s = t~name; end; end
  if \n~datatype("W") then call cageRefuse "INVALID_ARGUMENT", w "a port is a number or SWITCH:number, not" p; if n < 1 | n > self~PORTS then call cageRefuse "INVALID_ARGUMENT", w "a switch has the ports 1 to" self~PORTS; return s":"n + 0
::method thing private
  expose things order cards; use strict arg kind, name, w = ""; name = name~upper; c = cards~of(kind); long = 12; if c \== .nil then long = c~long
  if \name~left(1)~datatype("U") | name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-") > 0 | name~length > long | wordPos(name, "ON OFF") > 0 then call cageRefuse "INVALID_ARGUMENT", (w "a name of a" kind "begins with a letter and has at most" long "letters, digits and dashes, not" name~left(40))~strip
  if things~hasIndex(name) then call cageRefuse "CONFLICT", (w name "is there already")~strip; if order~items >= self~MOST then call cageRefuse "RATE_LIMITED", "a design has at most" self~MOST "things"
  t = .CageThing~new(kind, name); things[name] = t; order~append(t); return t
::method text                              /* for the store: with the places on the board */
  expose cards things order vlans trunks lines pairs ats title gates users sheet
  use strict arg ready = .false, shop = "", hide = .false   /* ready: the words in braces are filled in; hide: not what a match breaks */
  o = .array~new; if title \== "" then o~append("#@ title" title); do t over order; o~append("#@" t~name t~x t~y); end
  do t over order; if t~kind == "switch" then o~append("switch" t~name); end; do v over vlans; o~append("vlan" v[1] v[2]); end; do c over trunks; o~append("cable" c[1] c[2]); end
  do t over order; if t~kind == "router" then do; l = ""; do g over t~legs; l = l g[1] "vlan" g[2] "port" g[3]; end; o~append("router" t~name || l); end; end; do g over gates; o~append("gateway" g); end
  seen = .set~new; do t over order; c = cards~of(t~kind); if c \== .nil then if c~uses \== "" then if \seen~hasIndex(c~uses) then do; seen~put(c~uses); o~append("uses" c~uses); end; end
  do t over order; if t~kind == "cloud" then do; o~append(("cloud" t~name t~words t~address "vlan" t~vlan "port" t~socketText t~range t~trusted)~strip); do l over lines; if l[1] == t~name then o~append("in" l[1] l[2]); end; end; end
  do t over order; if wordPos(t~kind, "switch router cloud") > 0 then iterate; w = t~words; if ready then w = self~filled(w, shop); if t~cloud \== "" then o~append((t~kind t~name t~address "cloud" t~cloud w)~strip); else o~append((t~kind t~name t~address "vlan" t~vlan "port" t~socketText w)~strip); end
  do a over ats; o~append("at" a[1]":" a[2]); end; do p over pairs; o~append(("pair" p[1] p[2] p[3] p[4])~strip); end; do u over users; o~append("user" u[1] u[2]); end; o~appendAll(sheet~lines(hide)); return o~toString("L", "0A"x) || "0A"x
::method filled private; use strict arg w, shop; if w~pos("{dc}") > 0 then w = w~changeStr("{dc}", self~controllers); return w~changeStr("{shop}", shop)
::method controllers private; expose order; l = ""; do t over order; if t~kind == "dc" then l = l","t~address; end; return l~substr(2)
/* ---- what is free ---- */
::method vlanName private; expose vlans; use strict arg id; do v over vlans; if v[1] = id then return v[2]; end; return .nil
::method net private                       /* the network of a VLAN: that of what is in it already, else 10.0.VLAN */
  expose order; use strict arg id; do t over order; if t~kind == "router" then do g over t~legs; if g[2] = id then return self~subnet(g[1]); end; else if t~vlan = id & t~cloud == "" & t~address \== "" then return self~subnet(t~address); end; return "10."id % 256"."id // 256"."
::method subnet private; use strict arg a; return a~left(a~lastPos("."))
::method freeAddress private
  expose order pairs; use strict arg net, from = 10; used = .set~new; do t over order; if t~address \== "" then used~put(t~address); do g over t~legs; used~put(g[1]); end; end; do p over pairs; used~put(p[3]); end
  do i = from to 250; if \used~hasIndex(net || i) then return net || i; end; call cageRefuse "CONFLICT", "no address is free in" net"0"
::method holder                            /* who has a port, or "" */
  expose order trunks; use strict arg s; do t over order; if t~port == s then return t~name; do g over t~legs; if g[3] == s then return t~name; end; end; do c over trunks; if c[1] == s | c[2] == s then return self~trunkName(c); end; return ""
::method freePort private                  /* machines from port 1 up, the network's own cables from 24 down */
  use strict arg s, down = .false; do i = 1 to self~PORTS; n = i; if down then n = self~PORTS + 1 - i; if self~holder(s":"n) == "" then return s":"n; end; call cageRefuse "CONFLICT", s "has no free port"
::method switches private; expose order; r = .array~new; do t over order; if t~kind == "switch" then r~append(t); end; return r
::method nearest private                   /* the switch for a thing: the one nearest to it on the board that has a free port */
  use strict arg t; best = .nil; far = 1e18; do s over self~switches; d = (s~x - t~x) ** 2 + (s~y - t~y) ** 2; if d < far then if self~used(s~name) < self~PORTS then do; best = s; far = d; end; end; if best == .nil then return ""; return best~name
::method used private; use strict arg s; n = 0; do i = 1 to self~PORTS; n += self~holder(s":"i) \== ""; end; return n
::method trunkName; expose trunks; use strict arg c; a = c[1]~left(c[1]~pos(":") - 1); z = c[2]~left(c[2]~pos(":") - 1); n = 0; do x over trunks; if x[1]~abbrev(a":") & x[2]~abbrev(z":") then n += 1; if x == c then leave; end; if n > 1 then return a"-"z"-"n; return a"-"z
::method freeName private; expose things; use strict arg base; do i = 1 to 99; if \things~hasIndex(base || i) then return base || i; end; call cageRefuse "CONFLICT", "too many" base
::method get private; expose things; use strict arg n; t = things[n~upper~strip]; if t == .nil then call cageRefuse "NOT_FOUND", "there is no" n~left(min(40, n~length)) "in this design"; return t
/* ---- what a person does ---- */
::method vlan                              /* a new one, or a new name; an empty name for a VLAN that is there takes it away */
  expose vlans order; use strict arg id, name; id = self~number(id, ""); name = name~upper~translate("", " ")~space(1, "_"); if name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-") > 0 | name~length > 32 then call cageRefuse "INVALID_ARGUMENT", "the name of a VLAN has at most 32 letters, digits, dashes and _"
  if name == "" then do t over order; if t~vlan = id & t~cloud == "" then call cageRefuse "CONFLICT", t~name "is still in VLAN" id; do g over t~legs; if g[2] = id then call cageRefuse "CONFLICT", t~name "still has a leg in VLAN" id; end; end
  do i = 1 to vlans~items; if vlans[i][1] = id then do; if name == "" then vlans~delete(i); else vlans[i] = .array~of(id, name); return id; end; end
  if name == "" then call cageRefuse "NOT_FOUND", "there is no VLAN" id; if vlans~items >= 20 then call cageRefuse "RATE_LIMITED", "a design has at most 20 VLANs"; vlans~append(.array~of(id, name)); return id
::method place                             /* -> the names that were placed */
  expose cards order vlans things lines trunks pairs; use strict arg kind, name = "", x = "", y = "", words = "", vlan = "", inside = "", pair = .false
  c = cards~of(kind); if c == .nil then call cageRefuse "NOT_FOUND", "nothing here is called" kind~left(40); if c~reason \== "" then call cageRefuse "PLUGIN_UNAVAILABLE", c~title":" c~reason
  if pair then do; if c~pair == "" & kind~lower \== "switch" then call cageRefuse "INVALID_ARGUMENT", c~title "has no way to be a pair"; one = self~place(kind, name, x, y, words, vlan, inside); if x \== "" then x += 200; two = self~place(kind, "", x, y, words, vlan, inside)
    if kind~lower == "switch" then return one~~append(two[1]); a = self~get(one[1]); z = self~get(two[1]); if self~switches~items > 1 & z~port \== "" & a~port \== "" then if self~at(a~port) == self~at(z~port) then do s over self~switches; if s~name \== self~at(a~port) then do; z~port = self~freePort(s~name); leave; end; end
    if kind~lower == "as400" then self~join(one[1], two[1]); return one~~append(two[1]); end
  if name == "" then name = self~freeName(c~base); old = .nil; if self~switches~items > 0 then old = self~switches~lastItem
  t = self~thing(c~kind, name); t~x = self~spot(x, 80 + (order~items - 1) // 6 * 170); t~y = self~spot(y, 80 + (order~items - 1) % 6 * 150); signal on syntax name back
  if words == "" then t~words = c~standard; else t~words = self~plain(words, "")
  select case t~kind
    when "switch" then do; t~words = ""; if vlans~items = 0 then self~vlan(10, "OFFICE"); if old \== .nil then self~wire(old~name, t~name); do m over order; if m~port == "" & wordPos(m~kind, "switch router") = 0 & m~cloud == "" & m~vlan \== "" then m~port = self~freePort(t~name); end; end
    when "router" then do; t~words = ""; self~needSwitch(t); do v over vlans; self~leg(t, v[1]); end; end
    when "cloud" then self~cloudAt(t)
    otherwise do
      if c~first \== "" & words == "" then do; n = 0; do m over order; n += m~kind == t~kind; end; if n = 1 then t~words = c~first; end
      if t~words~pos("{dc}") > 0 & self~controllers == "" then call cageRefuse "CONFLICT", "place a domain controller first:" c~title "needs one"
      if inside \== "" then self~into(t, self~get(inside))
      else do; if vlans~items = 0 then self~vlan(10, "OFFICE"); if vlan == "" then vlan = vlans[1][1]; else do; vlan = self~number(vlan, ""); if self~vlanName(vlan) == .nil then self~vlan(vlan, "VLAN"vlan); end
        t~vlan = vlan; t~address = self~freeAddress(self~net(vlan)); s = self~nearest(t); if s \== "" then t~port = self~freePort(s); end
    end
  end
  return .array~of(t~name)
back: why = cageWhy(condition("O")); if things~hasIndex(t~name) then do; things~remove(t~name); order~removeItem(t); end; call cageRefuse why~code, why~detail
::method spot private; use strict arg v, d; if \v~datatype("W") then return d; return max(0, min(4000, v)) + 0
::method at private; use strict arg p; return p~left(max(0, p~pos(":") - 1))
::method needSwitch private; use strict arg t; if self~switches~items = 0 then call cageRefuse "CONFLICT", "place a switch first: a" t~kind "is plugged into one"
::method leg private; use strict arg r, id; do g over r~legs; if g[2] = id then return; end; a = self~net(id)"1"; r~legs~append(.array~of(self~freeAddress(self~net(id), 1), id, self~freePort(self~nearest(r), .true)))
::method cloudAt private                   /* a private line, a network behind it, and one group of rules */
  expose lines order; use strict arg t; self~needSwitch(t); if wordPos(t~words, "ibm aws azure gcp oci common") = 0 then call cageRefuse "INVALID_ARGUMENT", "a cloud is ibm, aws, azure, gcp or oci"
  n = 0; do m over order; n += m~kind == "cloud"; end; id = 98 + n; self~vlan(id, "CLOUDLINE"n); r = .nil; do m over order; if m~kind == "router" then r = m; end
  if r == .nil then do; k = self~place("router", "", max(0, t~x - 170), t~y); r = self~get(k[1]); end; self~leg(r, id); t~vlan = id; t~address = self~freeAddress(self~net(id), 2); t~port = self~freePort(self~nearest(t), .true); net = "10."99 + n; t~range = net".0.0/16"; t~trusted = "10.0.0.0/16"
  do l over .array~of("create-vpc" "site" net".0.0/16", "create-subnet front site" net".1.0/24 az-a private", "create-sg open site"); lines~append(.array~of(t~name, l)); end
  do p over .array~of(22, 23, 80, 443, 3389); lines~append(.array~of(t~name, "sg-rule open in allow tcp 10.0.0.0/16" p)); end; lines~append(.array~of(t~name, "sg-rule open in allow icmp 10.0.0.0/16 0-65535"))
::method into private                      /* a machine in a cloud: the cloud starts it, and it has no cable */
  expose lines; use strict arg t, c; if c~kind \== "cloud" then call cageRefuse "INVALID_ARGUMENT", c~name "is not a cloud"; sub = ""; do l over lines; if l[1] == c~name & l[2]~word(1) == "create-subnet" then do; sub = l[2]~word(2); range = l[2]~word(4); end; if l[1] == c~name & l[2]~word(1) == "create-sg" then group = l[2]~word(2); end
  if sub == "" then call cageRefuse "CONFLICT", c~name "has no subnet"; t~cloud = c~name; t~vlan = ""; t~address = self~freeAddress(self~subnet(range)); what = "vsi"; if t~kind == "windows" | t~kind == "adpc" | t~kind == "dc" then what = "windows"; if t~kind == "as400" then what = "powervs-ibmi"; lines~append(.array~of(c~name, "create-instance" t~name sub t~address group "az-a" what))
::method wire                              /* a cable from a thing to a switch: "CORE2" for any free port, or "CORE2:7".  Two switches: a trunk */
  expose trunks; use strict arg name, to; t = self~get(name); parse upper var to s ":" p; s = self~get(s); if s~kind \== "switch" then if t~kind == "switch" then do; x = s; s = t; t = x; p = ""; end; else call cageRefuse "INVALID_ARGUMENT", "a cable goes to a switch;" s~name "is none"
  if t == s then call cageRefuse "INVALID_ARGUMENT", "a cable has two ends"; if t~cloud \== "" then call cageRefuse "CONFLICT", t~name "is in the cloud" t~cloud "and has no cable"
  if t~kind == "switch" then do; c = .array~of(self~freePort(t~name, .true), self~freePort(s~name, .true)); trunks~append(c); return self~trunkName(c); end
  if p \== "" then do; q = self~socket(s~name":"p); h = self~holder(q); if h \== "" & h \== t~name then call cageRefuse "CONFLICT", "port" p "of" s~name "has the cable of" h; end; else q = ""
  if t~kind == "router" then do g over t~legs; g[3] = ""; g[3] = self~freePort(s~name, .true); end; else do; t~port = ""; if q == "" then q = self~freePort(s~name, t~kind == "cloud"); t~port = q; end; return t~name
::method unwire                            /* the cable is taken away */
  expose trunks things; use strict arg name; name = name~upper; do i = 1 to trunks~items; if self~trunkName(trunks[i]) == name then do; trunks~delete(i); return; end; end
  if name~pos(":") > 0 then do; parse var name r ":" k; t = self~get(r); if \k~datatype("W") then call cageRefuse "NOT_FOUND", "no cable" name; if k < 1 | k > t~legs~items then call cageRefuse "NOT_FOUND", "no cable" name; t~legs~delete(k); return; end
  t = self~get(name); if t~port == "" then call cageRefuse "NOT_FOUND", name "has no cable"; t~port = ""
::method join                              /* two machines become a pair */
  expose pairs cards; use strict arg a, z, address = ""; a = self~get(a); z = self~get(z); c = cards~of(a~kind); if a == z | a~kind \== z~kind | c~pair == "" | a~kind == "dc" then call cageRefuse "INVALID_ARGUMENT", a~name "and" z~name "cannot be made a pair"; if a~cloud || z~cloud \== "" | a~vlan \= z~vlan then call cageRefuse "CONFLICT", "both must be in one VLAN: the shared address belongs to one network"
  do p over pairs; if wordPos(a~name, p[1] p[2]) + wordPos(z~name, p[1] p[2]) > 0 then call cageRefuse "CONFLICT", p[1] "and" p[2] "are a pair already"; end; if address == "" then address = self~freeAddress(self~net(a~vlan), 100); else address = self~address(address, ""); pairs~append(.array~of(a~name, z~name, address, "")); return address
::method user                              /* a user for people, on machines of a kind that has them (dev6) */
  expose users cards order; use strict arg name, on = ""; name = self~userName(name); list = ""
  if on~strip == "" then do t over order; if cards~of(t~kind)~users \== "" then list = list t~name; end
  else do m over on~upper~makeArray(" "); t = self~get(m); if cards~of(t~kind)~users == "" then call cageRefuse "INVALID_ARGUMENT", t~name "is of a kind that has no users for people"; if wordPos(t~name, list) = 0 then list = list t~name; end
  if list == "" then call cageRefuse "INVALID_ARGUMENT", "no machine of this design can have a user for people"
  self~noUser(name); users~append(.array~of(name, list~strip)); return list~strip
::method userName private; use strict arg name; name = name~upper~strip; if name == "" | name~length > 10 | name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") > 0 | name~left(1)~datatype("W") then call cageRefuse "INVALID_ARGUMENT", "a user has a name of 1 to 10 letters and digits that begins with a letter"; if name~left(1) == "Q" then call cageRefuse "INVALID_ARGUMENT", "a name that begins with Q belongs to the system"; return name
::method noUser; expose users; use strict arg name; name = name~upper~strip; n = 0; do i = users~items to 1 by -1; if users[i][1] == name then do; users~delete(i); n += 1; end; end; return n
::method offUsers private                  /* a machine goes, or gets another name */
  expose users; use strict arg old, new = ""
  do i = users~items to 1 by -1; l = ""; do m over users[i][2]~makeArray(" "); if m == old then m = new; l = l m; end; l = l~space; if l == "" then users~delete(i); else users[i][2] = l; end
::method part; expose pairs; use strict arg n; n = n~upper; do i = pairs~items to 1 by -1; if pairs[i][1] == n | pairs[i][2] == n then pairs~delete(i); end
::method change                            /* name, address, vlan, words, x, y, title */
  expose things order pairs ats lines trunks title sheet; use strict arg name, field, value; if field == "title" then do; title = value~translate(" ", "0A0D"x)~strip~left(80)~strip; if title~verify(xrange("20"x, "7E"x)) > 0 then call cageRefuse "INVALID_ARGUMENT", "a title has plain letters"; return ""; end; t = self~get(name)
  select case field
    when "x" then t~x = self~spot(value, t~x); when "y" then t~y = self~spot(value, t~y)
    when "address" then do; if t~address == "" then call cageRefuse "INVALID_ARGUMENT", t~name "has no address of its own"; if t~cloud \== "" then call cageRefuse "CONFLICT", "the cloud gave" t~name "its address"; t~address = self~address(value~strip, ""); end
    when "vlan" then do; if t~vlan == "" then call cageRefuse "INVALID_ARGUMENT", t~name "is in no VLAN"; v = self~number(value, ""); if self~vlanName(v) == .nil then self~vlan(v, "VLAN"v); if v \= t~vlan then do; do p over pairs; if p[1] == t~name | p[2] == t~name then call cageRefuse "CONFLICT", t~name "is one of a pair; both stay in one VLAN"; end; t~vlan = ""; t~address = ""; a = self~freeAddress(self~net(v)); t~vlan = v; t~address = a; end; end
    when "words" then do; if wordPos(t~kind, "switch router cloud") > 0 then call cageRefuse "INVALID_ARGUMENT", "a" t~kind "has no words to change"; t~words = self~plain(value~space, ""); end
    when "name" then do
      if value~upper == t~name then return t~name; if t~cloud \== "" | t~kind == "cloud" then call cageRefuse "CONFLICT", "a cloud, and what it started, keeps its name"; u = self~thing(t~kind, value); order~delete(order~items); old = t~name; new = u~name; things~remove(old); t~name = new; things[new] = t
      do p over pairs; do i = 1 to 2; if p[i] == old then p[i] = new; end; end; do a over ats; if a[1] == old then a[1] = new; end; self~offUsers(old, new); sheet~rename(old, new)
      if t~kind == "switch" then do; do m over order; if self~at(m~port) == old then m~port = new || m~port~substr(m~port~pos(":")); do g over m~legs; if self~at(g[3]) == old then g[3] = new || g[3]~substr(g[3]~pos(":")); end; end; do c over trunks; do i = 1 to 2; if self~at(c[i]) == old then c[i] = new || c[i]~substr(c[i]~pos(":")); end; end; end
    end
    otherwise call cageRefuse "INVALID_ARGUMENT", "what can be changed is name, address, vlan, words, x, y and title, not" field~left(40)
  end
  return t~name
::method remove                            /* and every cable at it; what a cloud started goes with it */
  expose things order trunks lines pairs ats; use strict arg name; t = self~get(name); n = t~name; self~part(n); self~offUsers(n)
  if t~kind == "cloud" then do m over order~copy; if m~cloud == n then self~remove(m~name); end
  things~remove(n); order~removeItem(t); do i = lines~items to 1 by -1; if lines[i][1] == n then lines~delete(i); else if t~cloud == lines[i][1] & lines[i][2]~word(1) == "create-instance" & lines[i][2]~word(2)~upper == n then lines~delete(i); end; do i = ats~items to 1 by -1; if ats[i][1] == n then ats~delete(i); end
  if t~kind == "switch" then do; do m over order; if self~at(m~port) == n then m~port = ""; do i = m~legs~items to 1 by -1; if self~at(m~legs[i][3]) == n then m~legs~delete(i); end; end; do i = trunks~items to 1 by -1; if self~at(trunks[i][1]) == n | self~at(trunks[i][2]) == n then trunks~delete(i); end; end
/* ---- can it stand? ---- */
::method problems                          /* .array of (name, text, stops) */
  expose cards things order vlans trunks pairs lines gates users sheet; o = .array~new
  if self~switches~items = 0 then o~append(.array~of("", "There is no switch. Every network begins with one.", 1)); n = 0; do t over order; n += wordPos(t~kind, "switch router cloud") = 0; end; if n = 0 & order~items > 0 then o~append(.array~of("", "There is no machine yet.", 1))
  seen = .directory~new; ports = .directory~new; nets = .directory~new
  do t over order
    c = cards~of(t~kind); if c~reason \== "" then o~append(.array~of(t~name, t~name "cannot run yet:" c~reason, 1))
    if wordPos(t~kind, "switch router") = 0 & t~cloud == "" & t~port == "" then o~append(.array~of(t~name, t~name "has no cable. Draw one to a switch.", 1))
    all = .array~new; if t~address \== "" then all~append(.array~of(t~address, t~vlan, t~port)); do g over t~legs; all~append(g); end; if t~kind == "router" & all~items = 0 then o~append(.array~of(t~name, t~name "has no leg in any network.", 1))
    do a over all
      if seen~hasIndex(a[1]) then o~append(.array~of(t~name, t~name "and" seen[a[1]] "both have the address" a[1]".", 1)); else seen[a[1]] = t~name
      if a[3] \== "" then do; if ports~hasIndex(a[3]) then o~append(.array~of(t~name, t~name "and" ports[a[3]] "are both in port" a[3]".", 1)); else ports[a[3]] = t~name; if things[self~at(a[3])] == .nil then o~append(.array~of(t~name, t~name "is plugged into" self~at(a[3])", which is not there.", 1)); end
      if t~cloud == "" then do; if self~vlanName(a[2]) == .nil then o~append(.array~of(t~name, t~name "is in VLAN" a[2]", which is not there.", 1)); s = self~subnet(a[1]); if nets~hasIndex(a[2]) then do; if nets[a[2]] \== s then o~append(.array~of(t~name, t~name "is in another network than the rest of VLAN" a[2]": it has" a[1]", they have" nets[a[2]] || "x.", 0)); end; else nets[a[2]] = s; end
    end
    if t~cloud \== "" then if things[t~cloud] == .nil then o~append(.array~of(t~name, t~name "is in the cloud" t~cloud", which is not there.", 1)); if t~words~pos("{dc}") > 0 & self~controllers == "" then o~append(.array~of(t~name, t~name "needs a domain controller.", 1))
  end
  do c over trunks; do i = 1 to 2; if ports~hasIndex(c[i]) then o~append(.array~of(self~trunkName(c), "Port" c[i] "has the trunk and" ports[c[i]]".", 1)); else ports[c[i]] = self~trunkName(c); if things[self~at(c[i])] == .nil then o~append(.array~of("", "A trunk goes to" self~at(c[i])", which is not there.", 1)); end; end
  do u over users; do m over u[2]~makeArray(" "); if things[m] == .nil then o~append(.array~of(u[1], "The user" u[1]":" m "is not there.", 1)); else if cards~of(things[m]~kind)~users == "" then o~append(.array~of(m, "The user" u[1]":" m "is of a kind that has no users for people.", 1)); end; if u[1]~length > 10 | u[1]~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") > 0 | u[1]~left(1)~datatype("W") | u[1]~left(1) == "Q" | u[2] == "" then o~append(.array~of(u[1], "The user" u[1]": a name of 1 to 10 letters and digits that begins with a letter, not Q, and a machine.", 1)); end
  do p over pairs; do i = 1 to 2; if things[p[i]] == .nil then o~append(.array~of(p[i], "The pair" p[1] p[2]":" p[i] "is not there.", 1)); end; if seen~hasIndex(p[3]) then o~append(.array~of(p[1], "The address of the pair," p[3]", is that of" seen[p[3]]".", 1)); end
  routed = gates~items > 0; do t over order; if t~kind == "router" then routed = .true; end; if nets~items > 1 & \routed then o~append(.array~of("", "There is no router: machines in different VLANs do not reach each other.", 0))
  cables = .array~new; do t over order; if t~port \== "" then cables~append(t~name); do i = 1 to t~legs~items; cables~append(t~name":"i); end; end; do c over trunks; cables~append(self~trunkName(c)); end
  do h over sheet~hints(things, cables); o~append(.array~of("", h, 0)); end
  self~reachable(o); return o
::method reachable private                 /* switches that no cable joins */
  expose trunks; use strict arg o; all = self~switches; if all~items < 2 then return; seen = .set~of(all[1]~name); do until \more; more = .false; do c over trunks; a = self~at(c[1]); z = self~at(c[2]); if seen~hasIndex(a) \== seen~hasIndex(z) then do; seen~put(a); seen~put(z); more = .true; end; end; end
  do s over all; if \seen~hasIndex(s~name) then o~append(.array~of(s~name, s~name "is not joined to" all[1]~name". Draw a cable between them.", 0)); end
/* ---- for the page and for an LLM ---- */
::method about
  expose cards order vlans trunks pairs title
  d = .directory~new; d["title"] = title; a = .array~new
  do t over order; c = cards~of(t~kind); e = .directory~new; e["name"] = t~name; e["kind"] = t~kind; e["title"] = c~title; e["icon"] = c~icon; e["console"] = c~console; e["x"] = .CageNumber~new(t~x); e["y"] = .CageNumber~new(t~y); e["address"] = t~address; e["vlan"] = t~vlan; e["words"] = t~words; e["cloud"] = t~cloud; do p over pairs; if p[1] == t~name then do; e["partner"] = p[2]; e["shared"] = p[3]; end; if p[2] == t~name then do; e["partner"] = p[1]; e["shared"] = p[3]; end; end; a~append(e); end; d["things"] = a
  a = .array~new; do v over vlans; e = .directory~new; e["id"] = v[1]; e["name"] = v[2]; e["network"] = self~net(v[1])"0/24"; a~append(e); end; d["vlans"] = a; a = .array~new
  do t over order; if t~port \== "" then a~append(self~cable(t~name, t~name, t~port, t~vlan, t~address)); do i = 1 to t~legs~items; g = t~legs[i]; a~append(self~cable(t~name":"i, t~name, g[3], g[2], g[1])); end; end; do c over trunks; e = self~cable(self~trunkName(c), self~at(c[1]), c[2], "", ""); e["port2"] = c[1]; a~append(e); end; d["cables"] = a
  a = .array~new; go = .true; do p over self~problems; e = .directory~new; e["name"] = p[1]; e["text"] = p[2]; e["stops"] = .CageYes~new(p[3] = 1); if p[3] = 1 then go = .false; a~append(e); end; d["problems"] = a; d["ready"] = .CageYes~new(go & order~items > 0); return d
::method cable private; use strict arg n, from, port, vlan, address; e = .directory~new; e["cable"] = n; e["from"] = from; e["to"] = self~at(port); e["port"] = port; e["vlan"] = vlan; e["address"] = address; return e
::class CageThing public
::attribute kind get; ::attribute name; ::attribute x; ::attribute y; ::attribute address; ::attribute vlan; ::attribute port; ::attribute words; ::attribute cloud; ::attribute legs get; ::attribute range; ::attribute trusted
::method init; expose kind name x y address vlan port words cloud legs range trusted; use strict arg kind, name; x = 0; y = 0; address = ""; vlan = ""; port = ""; words = ""; cloud = ""; legs = .array~new; range = ""; trusted = ""
::method socketText; expose port; if port == "" then return "-"; return port
