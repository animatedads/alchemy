/* test_faults.rex -- every fault on every system it is for: the machine is well before it; after it the fault is found, it is the one
 * that was meant, nothing else is reported, and its route names the line of the script that did it.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. */
t = .Tally~new
do d over .LinuxServer~distros
  do f over .LinuxFault~all
    if wordPos(d, f~systems) > 0 then call one t, d, f
  end
end
exit t~done
::requires "LinuxLab.cls"
::requires "Tally.cls"

::routine one
  use strict arg t, d, f
  signal on syntax name broke
  nice = ""
  do c over .Subsystem~all
    if d == "ubuntu2404", wordPos(c~name, "ldap docker") > 0 then iterate
    if c~name \== f~subsystem then nice = nice c~name
  end
  lab = .LinuxLab~new("system" d || "0a"x || "nice" || nice || "0a"x || "naughty" f~name~translate(" ", ".") "as /root/job.sh")
  s = lab~server; new = .array~new; do x over s~check; if \s~isShipped(x) then new~append(x); end
  hit = .nil; extra = ""; ids = ""
  do x over new
    ids = ids x~id
    if x~id == f~expect then do; if hit == .nil then hit = x; end
    else if wordPos(x~id, f~also) = 0 then extra = extra x~id
  end
  err = ""; do o over lab~outputs; err = err o[2]~err; end
  t~ok(d f~name "is found as" f~expect, hit \== .nil, ids err)
  t~ok(d f~name "and nothing that does not belong to it", extra == "", extra err)
  if hit == .nil then return
  st = s~stepFor(hit); where = "no step"; if st \== .nil then where = st~where
  t~ok(d f~name "has its route", where~pos("/root/job.sh line ") = 1, where)
  if st == .nil then return
  /* the line it names is a line of the script */
  n = where~word(3); l = ("#!/bin/bash" || "0a"x || f~body)~makeArray("0a"x); good = .false
  if n~datatype("W") then if n <= l~items then good = (l[n]~strip \== "")
  t~ok(d f~name "names a line of the script", good, where)
  return
broke:
  c = condition("O"); say "test_faults: rc" rc "sigl" sigl "condition" condition("C") "description" condition("D")
  t~ok(d f~name "runs", .false, c~message)
