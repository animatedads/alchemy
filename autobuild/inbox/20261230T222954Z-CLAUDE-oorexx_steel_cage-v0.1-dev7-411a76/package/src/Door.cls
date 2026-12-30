/* Door.cls - the way into a Steel Cage for an LLM, or for anybody who sends a tool's name and its arguments.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  It gives what a person there would see, never the cage's own knowledge, and it does not judge. */
::requires "Match.cls"
::class Door public
::attribute match get
::attribute calls get                     /* what was done, in words */
::constant most 12000
::method init
  expose match calls
  use strict arg file, root; match = .Match~new(file, root); calls = .array~new
::method job                              /* the call, and the plan of the network as it was drawn. The plan does not know of last evening */
  expose match
  t = match~call || "0A0A"x || "The network as it was planned:"; vlans = .array~new
  do l over match~cage~model
    parse var l l "#"; if l~strip == "" then iterate; parse value l~space with kind name rest; kind = kind~lower
    select case kind
      when "vlan" then vlans~append("VLAN" name "is" rest)
      when "switch" then t = t || "0A"x || name": the switch (Cisco IOS)"
      when "router" then t = t || "0A"x || name": the router. It has no console here. Its addresses:" self~addresses(rest)
      when "cloud" then t = t || "0A"x || name": a cloud account ("rest~word(1)"), reached by a private line," self~addresses(rest~subword(2)) || ". Behind it:" rest~word(7)
      when "in", "uses", "at" then nop
      when "cable" then t = t || "0A"x || "A trunk between the switches:" name~changeStr(":", " port ") "and" rest~word(1)~upper~changeStr(":", " port ")
      when "user" then t = t || "0A"x || name "is a user for people on" rest~upper~space"."
      when "pair" then t = t || "0A"x || name "and" rest~word(1)~upper "are a pair. The address" rest~word(2) "goes with the one that is primary."
      otherwise t = t || "0A"x || name":" match~cage~thing(name)~about","; if rest~word(2)~lower == "cloud" then t = t rest~word(1)", a machine in the cloud" rest~word(3)~upper; else t = t self~addresses(rest)
    end
  end
  return t || "0A"x || vlans~toString("L", ". ") || "."
::method addresses private; use strict arg r; o = ""; do while r~pos("vlan") > 0; parse var r ip "vlan" v "port" p r; if p~pos(":") > 0 then p = p~changeStr(":", " GigabitEthernet0/"); else p = "GigabitEthernet0/"p; o = o";" ip~strip "on" p; end; return o~substr(3)
::method call                             /* name, directory of arguments -> text */
  expose match calls
  use strict arg name, a; signal on syntax name wrong
  select case name
    when "type" then do
      m = self~known(a["machine"]); out = .array~new; if \a["lines"]~isA(.array) then return "lines is a list of texts."
      if match~cage~thing(m)~isA(.CiscoSwitch) then return self~short(self~run(m":" self~each(a["lines"])~toString("L", ";")))
      do l over self~each(a["lines"]); o = self~run(m":" l); if a["lines"]~items > 1 then out~append("> "l); if o \== "" then out~append(o); end
      return self~short(out~toString("L", "0A"x))
    end
    when "cable" then do; m = self~known(a["machine"]); if wordPos(a["action"], "pull plug") = 0 then return "The action is pull or plug."; w = "cut"; if a["action"] == "plug" then w = "mend"; ignore = self~run(w m); return "The cable of" m "is" word("out in", 1 + (w == "mend"))"."; end
    when "power" then do; m = self~known(a["machine"]); if wordPos(a["action"], "off on") = 0 then return "The action is off or on."; return self~run("power" a["action"] m); end
    when "start_again" then do; calls~append("start again"); ignore = match~rematch; return "All is as it was when the phone rang. What you did is undone."; end
    otherwise return "There is no tool" name"."
  end
wrong: return "The call could not be carried out:" condition("O")~message
::method run private; expose match calls; use strict arg step; calls~append(step); return match~do(step)
::method each private                     /* a line with line ends in it is several lines */
  use strict arg a; o = .array~new; do l over a; do p over l~string~makeArray("0A"x); if p~strip \== "" then o~append(p~strip("T", "0D"x)); end; end; return o
::method known private; expose match; use strict arg n; if n == .nil then raise syntax 93.900 array("which machine?"); n = n~upper~strip; t = match~cage~thing(n); if t~isA(.Router) then raise syntax 93.900 array(n "has no console here"); return n
::method short private; use strict arg t; if t == "" then return "(nothing)"; if t~length > self~most then return t~left(self~most) || "0A"x || "(cut here)"; return t
