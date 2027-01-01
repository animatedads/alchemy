/* LinuxLab.cls -- a virtual Linux server made ready from a plain text file: which subsystems play nice, which are naughty.
 * Architecture: Tom Dyer ("decide which subsystems you want naughty and which ones are playing nice ... configurable for specific
 * configurations"). Coding: Claude (Opus 5.6), 1 January 2027.
 *
 *   machine  NAME
 *   system   debian12 | ubuntu2404 | leap156 | rocky9
 *   nice     SUBSYSTEM ...               started, with the genuine files of its packages
 *   stopped  SUBSYSTEM ...               installed and not started
 *   naughty  SUBSYSTEM [FAULT] [as PATH] a fault of the folder faults; without a name one is chosen by "dice"
 *   dice     NUMBER                      the same number gives the same choice; without it the clock chooses
 *   file     PATH from REAL-FILE         a configuration file of your own, before the machine is ready
 *   etc      REAL-FOLDER                 every file below it, to the same path on the machine (REAL-FOLDER/etc/... -> /etc/...)
 *   ldap     HOST BASE USER PASSWORD     an LDAP server that answers on the network
 *   run      REAL-FILE [as PATH]         a script, after the machine is ready
 * A fault is a shell script. It runs on the machine like any other, so the ledger has it, and who looks finds it.
 */
::requires "LinuxServices.cls"
::requires "rxunixsys" LIBRARY

::class LinuxFault public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute name; ::attribute about; ::attribute systems; ::attribute expect; ::attribute also; ::attribute text; ::attribute body
::method home class; return filespec("location", .context~package~name) || "../faults"
::method all class
  out = .array~new; call SysFileTree self~home || "/*.sh", "F.", "FO"
  names = .array~new; do i = 1 to f.0; names~append(filespec("name", f.i)); end
  do n over .ShellSystem~sortNames(names); out~append(self~new(n)); end
  return out
::method for class       /* the faults of a subsystem for a system */
  use strict arg subsystem, distro
  out = .array~new
  do f over self~all; if f~subsystem == subsystem, wordPos(distro, f~systems) > 0 then out~append(f); end
  return out
::method named class
  use strict arg n
  do f over self~all; if f~name == n then return f; end
  return .nil
::method init
  use strict arg file
  self~name = file~left(file~length - 3); self~text = .GenuineConfigs~read(.LinuxFault~home || "/" || file); self~about = ""; self~systems = ""; self~expect = ""; self~also = ""; self~body = ""
  do l over self~text~makeArray("0a"x)
    parse var l "# " k ": " v
    select
      when k == "about" & l~left(2) == "# " then self~about = v; when k == "systems" & l~left(2) == "# " then self~systems = v
      when k == "expect" & l~left(2) == "# " then self~expect = v; when k == "also" & l~left(2) == "# " then self~also = v
      otherwise self~body = self~body || l || "0a"x
    end
  end
::method subsystem; parse value self~name with s "." .; return s

::class LinuxLab public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute name
::attribute server
::attribute planted      /* Array of LinuxFault: what was done on purpose */
::attribute outputs      /* Array of (path, ShellResult) */

::method fromFile class
  use strict arg path
  t = .GenuineConfigs~read(path); if t == .nil then raise syntax 93.900 array("LinuxLab: no file" path)
  return self~new(t, filespec("location", path))

::method init
  expose server planted outputs name
  use strict arg text, here = ""
  planted = .array~new; outputs = .array~new; name = "box"; distro = ""; dice = ""
  lines = .array~new; n = 0
  do l over text~makeArray("0a"x)
    n = n + 1; l = l~translate(" ", "09"x || "0d"x)~space(1); if l == "" | l~left(1) == "#" then iterate
    parse var l k v; lines~append(.array~of(k~lower, v, n))
    select
      when k~lower == "machine" then name = v; when k~lower == "system" then distro = v; when k~lower == "dice" then dice = v
      when wordPos(k~lower, "nice stopped naughty file etc ldap run") = 0 then raise syntax 93.900 array("LinuxLab: line" n || ": I do not know the word" k)
      otherwise nop
    end
  end
  if distro == "" then raise syntax 93.900 array("LinuxLab: no line 'system'; there are" .LinuxServer~distros~makeString("L", " "))
  server = .LinuxServer~new(distro); server~spec = text
  if dice == "" then dice = time("L")~right(6)
  want = .directory~new
  do x over lines
    if wordPos(x[1], "nice naughty stopped") = 0 then iterate
    list = x[2]; if x[1] == "naughty" then list = x[2]~word(1)
    do s over list~makeArray(" ")
      if .Subsystem~known(s) == .nil then do; all = ""; do c over .Subsystem~all; all = all c~name; end; raise syntax 93.900 array("LinuxLab: line" x[3] || ": no subsystem" s || "; there are:" || all); end
      if \.LinuxServer~offers(distro)~hasItem(s) then raise syntax 93.900 array("LinuxLab: line" x[3] || ":" distro "has no" s || "; it has" .LinuxServer~offers(distro)~makeString("L", " "))
      if want~at(s) \== .nil, want[s] \== x[1] then raise syntax 93.900 array("LinuxLab: line" x[3] || ":" s "is" want[s] "and" x[1]); want[s] = x[1]
    end
  end
  do c over .Subsystem~all; if want~hasIndex(c~name) then ignore = server~add(c~name, want[c~name] \== "stopped"); end
  /* what belongs to the machine before it is ready */
  do x over lines
    select
      when x[1] == "file" then do; parse value x[2] with path " from " real; self~put(path, self~real(here, real), x[3]); end
      when x[1] == "etc" then do
        top = self~real(here, x[2])~strip("T", "/"); call SysFileTree top || "/*", "T.", "FSO"
        if t.0 = 0 then raise syntax 93.900 array("LinuxLab: line" x[3] || ": nothing in" top)
        do i = 1 to t.0; self~put(t.i~substr(top~length + 1), t.i, x[3]); end
      end
      when x[1] == "ldap" then do; parse value x[2] with host base user password; d = server~directories~at(host); if d == .nil then do; d = .directory~new; d["base"] = base; d["users"] = .directory~new; server~directories[host] = d; end; if user \== "" then d["users"][user] = password; end
      otherwise nop
    end
  end
  /* the services start again with these files */
  do s over server~subsystems~allItems; do u over s~units~makeArray(" "); if u \== "", server~unitRunning(u) then ignore = server~startUnit(u); end; end
  server~begin
  do x over lines
    if x[1] == "naughty" then do
      parse value x[2] with sub rest; as = "/root/maintenance.sh"; if rest~wordPos("as") > 0 then parse var rest rest "as " as; rest = rest~strip
      if rest == "" then do
        list = .LinuxFault~for(sub, distro); if list~items = 0 then raise syntax 93.900 array("LinuxLab: line" x[3] || ": no fault for" sub "on" distro)
        f = list[(dice + x[3]) // list~items + 1]
      end
      else do; f = .LinuxFault~named(sub || "." || rest); if f == .nil then raise syntax 93.900 array("LinuxLab: line" x[3] || ": no fault" sub || "." || rest); end
      if wordPos(distro, f~systems) = 0 then raise syntax 93.900 array("LinuxLab: line" x[3] || ": the fault" f~name "is for" f~systems)
      planted~append(f); outputs~append(.array~of(as, server~runScript(as, "#!/bin/bash" || "0a"x || f~body)))
    end
    if x[1] == "run" then do
      parse value x[2] with real " as " as; if as == "" then as = "/root/" || filespec("name", real)
      t = .GenuineConfigs~read(self~real(here, real)); if t == .nil then raise syntax 93.900 array("LinuxLab: line" x[3] || ": no file" real)
      outputs~append(.array~of(as, server~runScript(as, t)))
    end
  end
::method real class; use strict arg here, p; if p~left(1) == "/" then return p; return here || p
::method real; use strict arg here, p; return .LinuxLab~real(here, p~strip)
::method put
  expose server
  use strict arg path, real, n
  t = .GenuineConfigs~read(real); if t == .nil then raise syntax 93.900 array("LinuxLab: line" n || ": no file" real)
  node = server~world~node(path); mode = "0644"; if node \== .nil then mode = node["mode"]
  node = server~world~file(path, t, mode); node["owner"] = "root"; node["group"] = "root"; server~origin[path] = "your own file" real
