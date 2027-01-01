/* CageLabs.cls - the networks that run.  Each is a folder and a process of its own, which the keeper (bin/keeper.rex) starts and seals.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.
 * This side runs no program and opens no socket: it writes files and reads them.  So it may be in an MI without a shell, and the keeper elsewhere at the same folder. */
::options digits 20
::requires "CageCore.cls"
::class CageLabs public
::constant WAIT 55                         /* seconds for one answer */
::method init; expose root labs; use strict arg root; labs = .directory~new; call SysMkDir root"/labs"
::method keeperIsThere; expose root; t = cageReadSoon(root"/keeper"); if t == .nil then return .false; return abs(.DateTime~new~fullDate / 1000000 - t~word(1)) < 20
::method key private; use strict arg tenant, design; return tenant~c2x"-"design
::method start                             /* the model goes into a folder with a name that nobody can guess; the file "start" goes in last */
  expose root labs; use strict arg tenant, design, model, minutes
  if \self~keeperIsThere then call cageRefuse "PLUGIN_UNAVAILABLE", "nothing here can start a network now: the keeper does not answer"
  self~stop(tenant, design); r = .stream~new("/dev/urandom"); r~open("read"); id = r~charIn(, 16)~c2x~lower; r~close; f = root"/labs/"id; if SysMkDir(f) \= 0 then call cageRefuse "INTERNAL", "no folder for the network"
  labs[self~key(tenant, design)] = .CageLab~new(f); ok = cageWrite(f"/model", model) & cageWrite(f"/start", minutes); if \ok then call cageRefuse "INTERNAL", "no folder for the network"
::method lab; expose labs; use strict arg tenant, design; return labs[self~key(tenant, design)]
::method running                           /* the designs of a tenant that run or are starting */
  expose labs; use strict arg tenant; o = .array~new; h = tenant~c2x"-"; do k over labs~allIndexes~sort; if k~abbrev(h) then if wordPos(labs[k]~state["state"], "STARTING UP") > 0 then o~append(k~substr(h~length + 1)); end; return o
::method count; expose labs; n = 0; do l over labs~allItems; n += wordPos(l~state["state"], "STARTING UP") > 0; end; return n
::method stop; expose labs; use strict arg tenant, design; k = self~key(tenant, design); l = labs[k]; if l \== .nil then do; l~stop; labs~remove(k); end; return ""
::method stopAll; expose labs; do l over labs~allItems; l~stop; end; labs~empty; return ""
::class CageLab public
::method init; expose f number since; use strict arg f; number = 0; since = time("F") % 1000000
::method state unguarded                   /* STARTING, UP, FAILED (with "why"), STOPPED */
  expose f since; t = cageReadSoon(f"/state.json"); d = .directory~new; d["state"] = "STARTING"; d["why"] = ""
  if t == .nil then do; if \SysIsFileDirectory(f) then d["state"] = "STOPPED"; else if SysIsFile(f"/start") & time("F") % 1000000 - since > 30 then do; d["state"] = "FAILED"; d["why"] = "nobody started it within 30 seconds"; end; return d; end
  signal on syntax name no; j = .json~fromJson(t); do k over j~allIndexes; d[k] = j[k]; end; return d
no: return d
::method ask guarded                       /* one at a time */
  expose f number; use strict arg q; s = self~state["state"]; if s == "STARTING" then call cageRefuse "CONFLICT", "it is still starting"; if s \== "UP" then call cageRefuse "CONFLICT", "this network does not run"
  number += 1; q["n"] = number; me = f"/req."number".json"; if \cageWrite(me, cageJson(q)) then call cageRefuse "CONFLICT", "this network does not run"; t0 = time("E")
  do forever
    t = cageRead(f"/ans.json"); if t \== .nil then do; a = .json~fromJson(t); if a["n"] = number then do; call SysFileDelete me; return a; end; end
    if time("E") - t0 > .CageLabs~WAIT then call cageRefuse "RATE_LIMITED", "no answer within" .CageLabs~WAIT "seconds. It goes on working; look again later, or rewind"
    if \SysIsFileDirectory(f) then call cageRefuse "CONFLICT", "this network has stopped"; call SysSleep 0.03
  end
::method stop; expose f; if SysIsFileDirectory(f) then x = cageWrite(f"/stop", "stop")
