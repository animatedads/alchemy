/* As400Hardware.cls - WRKHDWRSC, DSPHDWRSC, WRKDSKSTS: what the machine is made of.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Nothing is made up.  A resource is something that is there: a storage pool of the estate's Storage Fabric with its measured size, a line or a
 * display of this system, the CPU emulator, the interpreter, libcrypto.  What such a thing does not have (serial number, IBM's type and model,
 * a world wide port name) stays blank or is not said. */
::requires "As400Core.cls"
::requires "As400Des.cls"
::requires "As400WorkList.cls"
::requires "AsmMachines.cls"
::options digits 40

::class As400Resource public inherit As400Module
::attribute name get
::attribute kind get                       /* *STG *CMN *LWS *PRC *CRP */
::attribute model get                      /* what stands under Type-model: words of ours */
::attribute status get
::attribute text get
::attribute details get                    /* .Array of .Array(what, value) */
::method init
  expose name kind model status text details
  use strict arg name, kind, model, status, text
  details = .array~new
::method detail
  expose details
  use strict arg what, value
  if value \== "" then details~append(.array~of(what, value)); return self
::method lines                             /* the screen Display Resource Detail */
  expose name model status text details
  use strict arg systemName
  out = .array~of("Display Resource Detail"~right(50), "System:   "~right(60) || systemName)
  do x over .array~of(.array~of("Resource name", name), .array~of("Text", text), .array~of("Type-model", model), .array~of("Status", status), .array~of("Serial number", ""), .array~of("Part number", "")); out~append(" "as400Dotted(x[1]) x[2]); end
  out~append(""); do x over details; out~append(" "as400Dotted(x[1]) x[2]); end
  return out
::routine as400Dotted public
  use strict arg t
  t = t" "; if t~length // 2 = 1 then t = t" "; return (t || copies(". ", 20))~left(24)":"

::class As400Hardware public inherit As400Module
::constant TYPES "*CMN *CRP *CSA *LWS *PRC *STG"
::method init
  expose system workspace nodes classes
  use strict arg system
  workspace = .nil; nodes = .array~of(""); classes = .nil
::method storage                           /* the host gives a StorageWorkspaceManager of the Storage Fabric, and the nodes whose pools belong here */
  expose workspace nodes
  use strict arg workspace, nodes = (.array~of(""))
::method fabric private                    /* the Storage Fabric, loaded when it is first needed, or .nil */
  expose classes
  if classes \== .nil then return classes
  signal on syntax name missing
  p = .context~package~loadPackage("StorageFabric.cls"); d = .directory~new; do n over .array~of("StoragePool", "StoragePosixDfProbe", "StorageFabricBuild"); d[n~upper] = p~findClass(n); if d[n~upper] == .nil then raise syntax 93.900 array("it has no class" n); end
  classes = d; return d
missing:
  call as400Escape "ALC0075", "The Storage Fabric (oorexx_storage_fabric) is not here:" condition("O")~message
/* -> .Array of .Array(pool, observation or .nil, reserved bytes): those that the host gave, else the disk under this system */
::method pools
  expose system workspace nodes
  out = .array~new; f = self~fabric
  if workspace \== .nil then do; do n over nodes; do p over workspace~poolsForNode(n); out~append(.array~of(p, workspace~observation(p~capacityDomainId), workspace~reservedForDomain(p~capacityDomainId))); end; end; return out; end
  o = f["STORAGEPOSIXDFPROBE"]~new~sample(system~root, date("I") time("N")); d = "posixfs:unknown"; if o \== .nil then d = o~capacityDomainId
  out~append(.array~of(f["STORAGEPOOL"]~new("SYSBAS", "storage.local", system~root, d, "BOTH", 0, system~name), o, 0)); return out
::method resources                         /* of a type -> .Array of As400Resource */
  expose system workspace
  use strict arg type
  out = .array~new
  select case type
    when "*STG" then do
      pools = self~pools; seen = .array~new; n = 0
      do x over pools
        p = x[1]; k = seen~index(p~providerId); if k == .nil then do; seen~append(p~providerId); k = seen~items; out~append(.As400Resource~new("DC"k~right(2, "0"), type, "STORAGE FABRIC", "Operational", "Storage provider" p~providerId)~detail("Storage Fabric", self~fabric["STORAGEFABRICBUILD"]~VERSION)); end
        n += 1; s = "Not detected"; if x[2] \== .nil then s = "Operational"; r = .As400Resource~new("DD"n~right(3, "0"), type, "POOL", s, "Storage pool" p~poolId); out~append(r)
        r~detail("Controller", "DC"k~right(2, "0"))~detail("Provider", p~providerId)~detail("Capacity domain", p~capacityDomainId)~detail("Node", p~nodeId)
        if workspace \== .nil then r~detail("Region", p~region)~detail("Mode", p~mode)~detail("Safety class", p~lifecycle~safetyClass)~detail("Service state", p~lifecycle~state)          /* said by the host; for the disk under us nobody has judged that */
        if x[2] \== .nil then r~detail("Size, MB", as400Megabytes(x[2]~totalBytes))~detail("Free, MB", as400Megabytes(x[2]~freeBytes))~detail("Reserved, MB", as400Megabytes(x[3]))~detail("Measured", x[2]~observedAt)
      end
    end
    when "*CMN" then do; n = 0; do o over system~network~configured; if o~type \== "*LIND" then iterate; n += 1
      r = .As400Resource~new("CMN"n~right(2, "0"), type, o~attribute, self~stateOf(o), "Line" o~name)~detail("Configured as", o~name "*LIND")~detail("Description", o~text); out~append(r); do i over system~network~interfaces; if i[3] == o~name then r~detail("Internet address", i[1]); end; end; end
    when "*LWS" then do; n = 0; do o over system~network~configured; if o~type == "*LIND" then iterate; k = "DSP"; if o~type == "*CTLD" then k = "CTL"; n += 1
      r = .As400Resource~new(k || n~right(3, "0"), type, o~attribute, self~stateOf(o), word("Controller Display", 1 + (k == "DSP")) o~name)~detail("Configured as", o~name o~type)~detail("Description", o~text); if k == "DSP" then r~detail("Controller", o~controller)~detail("Job", o~jobName); out~append(r); end; end
    when "*PRC" then do
      parse version v; r = .As400Resource~new("CEC01", type, "MACHINE", "Operational", "Processor of the programs"); r~detail("CPU emulator", "oorexx_asm_machine" as400PackageVersion(.AsmMachines))~detail("Machine", "CL, RPG III and RPG IV on a Machine Interface"); if system~callSteps \== "" then r~detail("Limit of a CALL", system~callSteps "instructions" || copies("," system~callSeconds "seconds", system~callSeconds > 0)); out~append(r)
      out~append(.As400Resource~new("PRC01", type, "INTERPRETER", "Operational", "Processor of the platform")~detail("Interpreter", v~word(1))~detail("Host", SysVersion())); end
    when "*CRP" then do; s = self~cipherStatus; out~append(.As400Resource~new("CRP01", type, "LIBCRYPTO", s, "Cryptography of the host")~detail("Way", "Foreign Runtime to OpenSSL's libcrypto")~detail("Used for", "Cryptographic Support/400")); end
    otherwise nop                          /* *CSA: a coupled system adapter is not there */
  end
  return out
::method stateOf private
  use strict arg o
  if o~status == "ACTIVE" | o~status == "VARIED ON" then return "Operational"; if o~status == "FAILED" then return "Failed"; if o~status == "RCYPND" then return "No link"; return "Varied off"
::method cipherStatus private
  signal on syntax name none
  if .As400Des~encrypt("0123456789ABCDEF"x, "00"x~copies(8))~length = 8 then return "Operational"
none:
  return "Not detected"
/* the version that a package was published with: the word in its classes can be older */
::routine as400PackageVersion public
  use strict arg class
  f = class~package~name; f = f~left(f~lastPos("/"))"../integration.json"; if \SysIsFile(f) then return "(version not known)"
  s = .stream~new(f); do l over s~arrayIn; at = l~pos('"version"'); if at > 0 then do; parse value l~substr(at + 9) with '"' v '"'; s~close; return v; end; end; s~close; return "(version not known)"
::routine as400Megabytes public
  use strict arg n
  n = (n / 1048576)~format(, 0)~strip; out = ""; do while n~length > 3; out = ","n~right(3)out; n = n~left(n~length - 3); end; return n || out

::class As400HardwareCommands public mixinclass Object
::method do_wrkhdwrsc
  use strict arg job, p
  t = p["TYPE"]; names = "*CMN Communication *CRP Cryptographic *CSA Coupled_System_Adapter *LWS Local_Workstation *PRC Processor *STG Storage"
  w = .As400WorkList~new("Work with" names~word(names~wordPos(t) + 1)~translate(" ", "_") "Resources", "Resource    Type-model      Status        Text", "(no such resources)"); w~option(7, "Display resource detail", "DSPHDWRSC TYPE(&TYPE) RSCNAME(&RSC)")
  do r over self~system~hardware~resources(t); w~row(copies("  ", r~name~left(2) == "DD") || r~name~left(12 - 2 * (r~name~left(2) == "DD")) || r~model~left(16) || r~status~left(14) || r~text, "RSC", r~name, "TYPE", t); end; job~work(w)
::method do_dsphdwrsc
  use strict arg job, p
  t = p["TYPE"]; list = .array~of(t); if t == "*AHW" then list = .As400Hardware~TYPES~makeArray(" "); n = p["RSCNAME"]; found = .false
  if n == "*ALL" then job~show("Resource    Type-model      Status        Text")
  do k over list; do r over self~system~hardware~resources(k)
    if n == "*ALL" then job~show(r~name~left(12) || r~model~left(16) || r~status~left(14) || r~text); else if r~name == n then do; found = .true; do l over r~lines(self~system~name); job~show(l); end; end
  end; end
  if n \== "*ALL" & \found then call as400Escape "ALC0076", "There is no resource" n "of type" t"."
::method do_wrkdsksts
  use strict arg job, p
  job~show("Unit  Pool        Type            Size (M)     Free (M)   % Free"); n = 0
  do x over self~system~hardware~pools; n += 1; o = x[2]; if o == .nil then do; job~show(n~right(4)"  " || x[1]~poolId~left(12) || x[1]~providerId~left(14) "  not detected"); iterate; end
    u = 0; if o~totalBytes > 0 then u = o~freeBytes * 100 / o~totalBytes; job~show(n~right(4)"  " || x[1]~poolId~left(12) || x[1]~providerId~left(14) as400Megabytes(o~totalBytes)~right(10) as400Megabytes(o~freeBytes)~right(12) u~format(, 1)~right(8)); end
  job~show("How busy a unit is, is not measured here. What is not free is used, or kept back by the host.")
