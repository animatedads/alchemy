/* CageMachine.cls -- a virtual Linux or Windows machine for Steel Cage.
 * Architecture: Tom Dyer (a virtual machine that a person or an LLM can use
 *   safely: the in-box behaviour as real as it can be, the interactions with
 *   the rest of the virtual infrastructure correct).
 * Coding: Claude (Fable 5.2), 2026-12-28.
 *
 * One machine is two parts that already existed:
 *   - a world: ShellWorld (Linux, with bash) or WinPC (Windows, with
 *     PowerShell). File system, environment, services, the shell language.
 *   - a network card: a VirtualHost of oorexx_cisco_switch (code: Muse),
 *     plugged into the virtual switch.
 * This file joins them. A network tool typed in the shell is answered by the
 * card and so by the switch, router and cloud. Nothing real is touched.
 *
 * A machine is of one of four kinds: linux (bash), mac (zsh, BSD tools,
 * launchd, Homebrew), aix (the Korn shell, the System Resource Controller)
 * or windows (PowerShell).
 *
 * MachineRoom      the machines of one network, found by name and by address
 * CageMachine      one machine
 * CageSession      a session at a prompt; goes into host~setShellSessionClass
 * LinuxNet         the network door of a ShellWorld (world~net)
 * MacNet           the same door for a Mac: the BSD forms of the tools
 * AixNet           the same door for AIX
 * WinNet           the network tools of a WinPC, as a PsShell module
 *
 * What is not modelled is said, with status 126 (Linux) or "is not
 * modelled" (PowerShell). See README.md for the list.
 */
::requires "ShellExec.cls"
::requires "PsShell.cls"
::requires "VirtualHosts.cls"
::requires "CageSql.cls"
::requires "CageHttp.cls"
::requires "PsLocal.cls"
::requires "CageAccounts.cls"
::requires "CageUnits.cls"
::requires "CageFirewall.cls"
::requires "CagePsSystem.cls"
::requires "CagePsTasks.cls"

/* ------------------------------------------------------------------ room */
::class MachineRoom public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-28"

::method init
  expose machines services seats
  machines = .array~new; services = .array~new; seats = .array~new

/* THE REMOTING DOOR. A Windows box that is not one of this room's machines (a domain controller of another package) can
   take PowerShell remoting from the machines of the room. It registers a seat, an object that answers:
     host                              its card: ipAddress and name. The card must answer a TCP connect on port 5985.
     remoteMay(fromMachine)            "" when the user of fromMachine may come in, else the words of the refusal ("Access is denied.")
     remoteBlock(fromMachine, stmts, args)   run the statements of a script block there -> Array of (Array of values, error text)
     remoteLine(fromMachine, line)     one line typed in a session (Enter-PSSession) -> its output as text
     remoteCwd                         the current directory there, for the prompt
   A CageMachine answers remoteMay and remoteBlock itself, so the cmdlets ask every target the same questions. */
::method addRemoteSeat
  expose seats
  use strict arg seat
  do m over .array~of("HOST", "REMOTEMAY", "REMOTEBLOCK", "REMOTELINE", "REMOTECWD")
    if \seat~hasMethod(m) then raise syntax 93.900 array("MachineRoom: a remote seat must answer" m~lower)
  end
  seats~append(seat)

::method seatAt
  expose seats
  use strict arg ip
  do s over seats
    if s~host~ipAddress == ip then return s
  end
  return .nil

/* a server on a card whose work is done on another activity (CageMySql.cls): it answers pump */
::method addService
  expose services
  use strict arg service
  services~append(service)

::method removeService
  expose services
  use strict arg service
  services~removeItem(service)

/* carry onto the switch what the servers have written */
::method pump
  expose services
  do s over services~copy; s~pump; end

::method machines
  expose machines
  return machines

/* a Linux machine on a card. context: the words ShellWorld~fromContext reads, e.g. "Debian 12 with bash." */
::method linux
  expose machines
  use strict arg host, context = "Ubuntu 24.04 with bash."
  m = .CageMachine~new(self, host, "linux", context)
  machines~append(m)
  return m

/* an Apple machine on a card. context: e.g. "macOS 15 with zsh." or "a MacBook with macOS Sequoia." */
::method mac
  expose machines
  use strict arg host, context = "macOS 15 with zsh."
  m = .CageMachine~new(self, host, "mac", context)
  machines~append(m)
  return m

/* an AIX machine on a card. context: e.g. "AIX 7.3 with ksh." */
::method aix
  expose machines
  use strict arg host, context = "AIX 7.3 with ksh."
  m = .CageMachine~new(self, host, "aix", context)
  machines~append(m)
  return m

/* a Windows machine on a card. context: e.g. "Windows 11 with PowerShell 7.4." */
::method windows
  expose machines
  use strict arg host, context = "Windows Server 2022 with Windows PowerShell 5.1."
  m = .CageMachine~new(self, host, "windows", context)
  machines~append(m)
  return m

::method byIp
  expose machines
  use strict arg ip
  do m over machines
    if m~host~ipAddress == ip then return m
  end
  return .nil

::method byHost
  expose machines
  use strict arg host
  do m over machines
    if m~host == host then return m
  end
  return .nil

/* ------------------------------------------------------------------ machine */
::class CageMachine public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-28"
::attribute room
::attribute host        /* the network card: a VirtualHost */
::attribute kind        /* linux, mac, aix or windows */
::attribute world       /* ShellWorld or WinPC */
::attribute restarted   /* .true: reboot was typed; every session on this machine ends */
::attribute loginHow    /* set by sudo -i and su: "logout", or "exit" and the folder to stay in */
::attribute login       /* set by ssh without a command: Array of (machine, user); the session takes it */
::attribute loginName   /* set by Enter-PSSession: the name as it was typed, which PowerShell shows in the prompt */
::attribute talk        /* set by a program that stays at a prompt of its own (sqlcmd): the session gives it the lines (v0.1-dev38) */
::attribute typed       /* the line a person typed, while it runs; "" when no person waits (a script, a test that calls run) */
::attribute remotingGate   /* .nil, or an object that answers mayRemote(fromMachine, thisMachine) -> "" or the words of the refusal.
                              Another package (a virtual Active Directory) sets it to say who may come in by PowerShell remoting.
                              If the gate also answers arrive(fromMachine, thisMachine) and depart(fromMachine, thisMachine), it is told
                              when a block or a session from that machine begins and ends here, so that it can make the guest the
                              user of this machine for that time and put the old state back after. */
::attribute remoteGuest    /* the machine whose block or session is here now, or .nil */
::attribute resolver       /* .nil, or an object that asks DNS for this machine with a record type: lookup(name, type) -> an Array
                              (for A the addresses; for SRV lines "priority weight port host"; for other types lines of text), or
                              one of the words NXDOMAIN, NO-DNS, SERVFAIL. The card of the switch asks for addresses only, so
                              without a resolver Resolve-DnsName -Type SRV says that it is not modelled. A virtual Active Directory
                              has such an object (its AdNet). */

/* every card that has a machine: CageSession finds its machine through it */
::method table class
  expose table
  if \var("TABLE") then table = .identityTable~new
  return table

::method of class
  use strict arg host
  return self~table~at(host)

::method init
  expose room host kind world users ps
  use strict arg room, host, kind, context
  self~login = .nil; self~loginName = ""; self~loginHow = ""; self~talk = .nil; self~typed = ""; self~remotingGate = .nil; self~remoteGuest = .nil; self~resolver = .nil
  users = .set~new
  if kind \== "windows" then do
    world = .ShellWorld~fromContext(context)
    if world~programs == .nil then world~programs = .ShellProgramDoor~new      /* every machine can run a file by its path */
    if kind == "mac" then do
      if world~distro \== "macos" then raise syntax 93.900 array("CageMachine: the words of a mac must name macOS:" context)
      world~net = .MacNet~new(self)
    end
    else if kind == "aix" then do
      if world~distro \== "aix" then raise syntax 93.900 array("CageMachine: the words of an aix machine must name AIX:" context)
      world~net = .AixNet~new(self)
      world~env["HOSTNAME"] = host~name~lower
    end
    else do
      world~net = .LinuxNet~new(self)
      world~file("/etc/hostname", host~name~lower || "0a"x); world~env["HOSTNAME"] = host~name~lower
    end
    users~put("root"); users~put(world~user)
    self~addUser(host~defaultUser)
    self~becomeUser(host~defaultUser)
  end
  else do
    world = .WinPC~fromContext(context)
    world~net = .WinNet~new(self)
    world~env["COMPUTERNAME"] = host~name~upper
    users~put(host~defaultUser~lower)
    ps = .PsShell~new(world)
    ps~keep = .true
    ps~addModule(world~net); ps~addModule(.CagePsSystem~new(self)); ps~addModule(.CageTaskCmdlets~new(self))
  end
  .CageMachine~table[host] = self
  host~setShellSessionClass(.CageSession, "CageSession")

::method name
  expose host
  return host~name

/* linux and mac: a Unix, with a ShellWorld */
::method unix
  expose kind
  return kind \== "windows"

/* where the home directories are */
::method homeOf
  expose kind
  use strict arg user
  if kind == "mac" then do
    if user == "root" then return "/var/root"
    return "/Users/" || user
  end
  if kind == "windows" then return self~world~home
  if kind == "linux" then do; h = .CageAccounts~homeOf(self~world, user); if h \== "" then return h; end
  if user == "root" then do
    if kind == "aix" then return "/"          /* the home of root on AIX is the root directory */
    return "/root"
  end
  return "/home/" || user

::method string
  expose host kind
  return "CageMachine" host~name kind host~ipAddress

/* Is a TCP port open, seen from this machine: OPEN, REFUSED or TIMEOUT.
   A card of oorexx_cisco_switch v3.5 makes a real handshake first, so a
   server that speaks bytes (a domain controller, a database) answers. A card
   before v3.5, or a target that knows only the word tcp-syn, is asked with
   the word. */
::method tcpProbe
  expose host
  use strict arg ip, port
  return cageTcpProbe(host, ip, port)

/* A machine's own names. "localhost" and 127.x are this machine: the wire has no loopback, so what is asked of them is
   asked of the machine's own address. */
::routine cageResolve public
  use strict arg host, name
  if name~lower == "localhost" then return "127.0.0.1"
  if name~left(4) == "127." then return name
  return host~resolveName(name)

::routine cageOwn public
  use strict arg host, ip
  if ip~left(4) == "127." then return host~ipAddress
  return ip

/* the same, for a box that is not a CageMachine: its card, an address, a port */
::routine cageTcpProbe public
  use strict arg host, ip, port
  ip = cageOwn(host, ip)
  refused = .false
  if host~hasMethod("connect") then do
    conn = host~connect("", ip, port, , .ProbeHandler~new)
    if \conn~isA(.String) then do
      do 25 while conn~state == "SYN-SENT"; ignore = host~advanceTick; end
      if conn~state == "ESTABLISHED" then do
        ignore = host~tcpClose(conn)
        do 4; ignore = host~advanceTick; end
        return "OPEN"
      end
      if conn~closeReason == "reset by peer" then refused = .true
    end
  end
  r = host~tcpConnect(ip, port)
  if r~pos("TCP CONNECTED") > 0 then return "OPEN"
  if refused | r~pos("refused") > 0 then return "REFUSED"
  return "TIMEOUT"

/* the PowerShell of a Windows machine: add a module to it (oorexx_virtual_ad does) */
::method powershell
  expose ps
  return ps

/* a program that is put on this machine and that goes through its card (CageIbmi.cls puts isql there):
   tool answers run(door, exec, argv, io) and returns the exit status */
::method addTool
  expose tools
  use strict arg name, tool
  if \var("TOOLS") then tools = .directory~new
  tools[name] = tool

::method tool
  expose tools
  use strict arg name
  if \var("TOOLS") then return .nil
  return tools~at(name)

::method toolNames
  expose tools
  if \var("TOOLS") then return ""
  return tools~allIndexes~sort~makeString("L", " ")

::method users
  expose users
  return users

::method addUser
  expose users world kind
  use strict arg user
  if kind \== "windows" then do
    users~put(user)
    if kind == "linux" then self~accountFor(user)
    if user \== "root", \world~exists(self~homeOf(user)) then self~makeHome(user)
  end
  else users~put(user~lower)

/* a person of the model is a person of /etc/passwd, and may use sudo */
::method accountFor private
  expose world
  use strict arg user
  n = world~node("/etc/passwd"); if user == "root" | n == .nil | world~node("/etc/group") == .nil then return
  rows = .CageAccounts~table(world, "/etc/passwd"); if .CageAccounts~find(rows, user) \== .nil then return
  uid = 999; do r over rows; if r[3] >= 1000, r[3] < 60000 then uid = max(uid, r[3]); end; uid = uid + 1
  rows~append(.array~of(user, "x", uid, uid, "", "/home/" || user, "/bin/bash")); .CageAccounts~keep(world, "/etc/passwd", rows)
  groups = .CageAccounts~table(world, "/etc/group"); groups~append(.array~of(user, "x", uid, ""))
  do g over groups; if g[1] == "sudo" | g[1] == "wheel" then if g[4] == "" then g[4] = user; else g[4] = g[4] || "," || user; end
  .CageAccounts~keep(world, "/etc/group", groups)

::method hasUser
  expose users kind
  use strict arg user
  if kind == "windows" then return users~hasIndex(user~lower)
  return users~hasIndex(user)

/* the Linux world is one user's at a time: who types now */
::method becomeUser
  expose world kind
  use strict arg user
  if kind == "windows" then return
  if world~user == user then return
  world~user = user
  home = self~homeOf(user)
  if \world~exists(home) then self~makeHome(user)
  world~env["USER"] = user; world~env["LOGNAME"] = user; world~env["HOME"] = home
  world~cwd = home

/* A world has one current directory. A login from outside starts in the
   user's home; enter gives back what to hand to leave when it ends. */
/* May the user of that machine come in here by PowerShell remoting? "" or the words of the refusal.
   Without a gate: the user of the asking machine must be a user of this one (passwords are not modelled). */
::method remoteMay
  use strict arg from
  return self~remoteMayAs(from, "")
/* the same question with the name that was typed at the other machine (FILESRV, filesrv.shop.example, 10.0.10.51; "" when it is
   not known). A gate that answers mayRemoteAs(from, to, typed) gets the name; a gate that answers only mayRemote is asked as before. */
::method remoteMayAs
  use strict arg from, typed
  gate = self~remotingGate
  if gate \== .nil then do
    if gate~hasMethod("MAYREMOTEAS") then return gate~mayRemoteAs(from, self, typed)
    return gate~mayRemote(from, self)
  end
  if self~hasUser(from~host~defaultUser) then return ""
  return "Access is denied."

/* run the statements of a script block here for that machine -> Array of (values, error text) */
::method remoteBlock
  use strict arg from, stmts, args
  self~remoteArrive(from)
  before = self~enter(from~host~defaultUser)
  signal on syntax name out                 /* a refusal ("not modelled") passes through, but the guest leaves first */
  got = self~powershell~runBlock(stmts, args)
  self~leave(before)
  return got
out:
  self~leave(before)
  raise propagate

::method remoteArrive
  use strict arg from
  self~remoteGuest = from
  g = self~remotingGate
  if g \== .nil then if g~hasMethod("ARRIVE") then g~arrive(from, self)

::method remoteDepart
  from = self~remoteGuest
  if from == .nil then return
  self~remoteGuest = .nil
  g = self~remotingGate
  if g \== .nil then if g~hasMethod("DEPART") then g~depart(from, self)

/* Put the files of a real folder into the machine: loadFolder("C:\tools", "/real/folder"), or ("/opt/tools", "/real/folder").
   Every file of that folder, and of the folders in it, is read as it is (bytes) and written at the same place below the path of
   the machine. On a Unix-like machine the files may be executed (mode 0755). -> how many files. A folder that is not there: -1. */
/* a home belongs to its user and is closed to the others: 0700 on Debian 12, 0750 on Ubuntu, from general knowledge */
::method makeHome private
  expose world kind
  use strict arg user
  home = self~homeOf(user); world~mkdir(home); if kind \== "linux" then return
  n = world~node(home); n["owner"] = user; n["group"] = user; n["mode"] = "0700"; if world~system~name == "Ubuntu" then n["mode"] = "0750"

::method loadFolder
  expose world kind
  use strict arg there, here
  if \SysIsFileDirectory(here) then return -1
  sep = "/"; if kind == "windows" then sep = "\"
  call SysFileTree here || "/*", "found.", "FSO"
  n = 0
  do i = 1 to found.0
    rel = found.i~substr(here~length + 2)
    s = .stream~new(found.i)
    if s~open("read") \== "READY:" then iterate
    data = s~charIn(1, s~chars); s~close
    to = there~strip("T", sep) || sep || rel~changeStr("/", sep)
    if kind == "windows" then world~file(to, data); else world~file(to, data, "0755")
    n = n + 1
  end
  return n

::method enter
  expose world kind
  use strict arg user
  if kind == "windows" then do
    /* a remote PowerShell session starts in the Documents folder of the user */
    before = .array~of(user, world~cwd)
    world~cwd = world~home
    if world~isDir(world~home || "\Documents") then world~cwd = world~home || "\Documents"
    return before
  end
  before = .array~of(world~user, world~cwd)
  self~becomeUser(user)
  world~cwd = self~homeOf(user)
  return before

::method leave
  expose world kind
  use strict arg before
  if kind == "windows" then do; world~cwd = before[2]; self~remoteDepart; return; end
  self~becomeUser(before[1])
  world~cwd = before[2]

/* run one line as a user; returns the shell's result: out, err, status */
::method run
  expose world kind ps
  use strict arg line, user = ""
  /* What the shells do not model they raise, so that the decision engine
     hangs on. At a prompt that is an answer like any other: said, status 126
     (Linux) or 1 (PowerShell), and the session goes on. */
  signal on syntax name refused
  if kind \== "windows" then do
    if user \== "" then self~becomeUser(user)
    return .ShellExec~new(world)~run(line)
  end
  return ps~run(line)
refused:
  co = condition("O"); msg = ""
  if co~additional~items > 0 then msg = co~additional[1]~string
  if msg~pos("is not modelled") = 0 then do
    say "CageMachine~run: unexpected condition rc" co~rc "sigl" co~position "condition" condition("C") "description" condition("D") "message" co~message
    raise propagate
  end
  if kind \== "windows" then do
    r = .ShellResult~new
    r~out = ""; r~err = msg || "; nothing was done" || "0a"x; r~status = 126; r~effects = world~effects; r~world = world
    return r
  end
  r = .PsResult~new
  r~out = ""; r~err = msg || "0a"x; r~status = 1; r~effects = world~effects
  return r

/* The power of a Unix machine goes off or comes back (Steel Cage: "power off NAME"). Jobs and servers are gone; files stay;
   units that are enabled come up again. The same for the servers of other class files is theirs to do. */
::method power
  expose world kind
  use strict arg on
  if kind == "windows" then do          /* its clock may be one of another package, which knows no power */
    c = world~clock; if on then .CageTasks~started(self); else if c \== .nil then if c~hasMethod("OFF") then c~off = .true; return; end
  world~clock~off = \on
  if \on then do
    do pid over world~procs~allIndexes
      if world~procs[pid]~hasIndex("ender") then do; world~procs[pid]["ender"]~end; world~procs~remove(pid); end
    end
    world~late = ""; if world~net~hasMethod("NGINX") then world~net~nginx~powerLost; if kind == "linux" then .CageUnits~powerLost(world)
    if self~host~hasMethod("WALL") then if self~host~wall \== .nil then self~host~wall~tables = .nil          /* nobody saved the rules of iptables */
  end
  else do; if world~net~hasMethod("NGINX") then world~net~nginx~powerBack; if kind == "linux", world~system~commandSet~at("systemctl") == .CageSystemctl then .CageUnits~powerBack(world); end

::method session
  expose host kind
  use strict arg user = ""
  if kind == "linux" then return host~newSession(user, "bash", .BashSession)
  if kind == "mac" then return host~newSession(user, "zsh", .BashSession)
  if kind == "aix" then return host~newSession(user, "ksh", .BashSession)
  return host~newSession(user, "powershell", .PowerShellSession)

/* the owner of a connection that is opened only to see whether the port answers */
::class ProbeHandler public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-28"
::method onConnect; return "ok"
::method onData; return "ok"
::method onPeerClose; return "ok"
::method onClose; return "ok"

/* ------------------------------------------------------------------ session */
/* What a person or an LLM types into. One line in, the text of the answer
   out. After "ssh host" the lines go to the other machine until "exit". */
/* A PowerShell session that stays (New-PSSession), as a remote seat. On a machine of the room it has a PowerShell of its own with
   the modules of that machine, and its own current directory. On a seat of another package it passes everything to that seat. */
::class PsSessionSeat public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-30"
::attribute id
::attribute name
::attribute label        /* the computer as it was typed */
::attribute state        /* Opened, Broken, Closed */
::attribute objects      /* the PsObj that people hold of this session */
::method become
  use strict arg state
  self~state = state
  do o over self~objects
    o~set("State", state); if state == "Opened" then o~set("Availability", "Available"); else o~set("Availability", "None")
  end
::method init
  expose target from shell cwd
  use strict arg id, name, label, target, from
  self~id = id; self~name = name; self~label = label; self~state = "Opened"; self~objects = .array~new
  shell = .nil; cwd = ""
  if target~isA(.CageMachine) then do
    shell = .PsShell~new(target~world); shell~keep = .true
    do m over target~powershell~modules; shell~addModule(m); end
    cwd = target~world~home
    if target~world~isDir(cwd || "\Documents") then cwd = cwd || "\Documents"
  end
::method host; expose target; return target~host
::method remoteMay; expose target; use strict arg asker; return target~remoteMay(asker)
::method remoteMayAs; expose target; use strict arg asker, typed; if target~hasMethod("REMOTEMAYAS") then return target~remoteMayAs(asker, typed); return target~remoteMay(asker)
/* for Copy-Item -ToSession and -FromSession: (the WinPC of the other machine or .nil, the directory of the session, the words of a
   refusal). The port is asked first, as for a block: a session whose machine is gone is Broken. */
::method copyDoor
  expose target from shell cwd
  not = "Cannot perform operation because the runspace is not in the 'Opened' state. Current state of the runspace is '"
  if self~state == "Opened" then do
    if from~hasMethod("TCPPROBE") then r = from~tcpProbe(target~host~ipAddress, 5985); else r = cageTcpProbe(from~host, target~host~ipAddress, 5985)
    if r \== "OPEN" then self~become("Broken")
  end
  if self~state \== "Opened" then return .array~of(.nil, "", not || self~state || "'.")
  if shell == .nil then return .array~of(.nil, "", "NM:Copy-Item with a session at a box of another package")
  return .array~of(target~world, cwd, "")
/* may the person of this session change something there? The modules of that machine are asked, with the guest at the door */
::method mayChange
  expose target from shell
  use strict arg kind, name
  if shell == .nil then return .true
  target~remoteArrive(from); signal on syntax name out
  r = shell~mayChange(kind, name); target~remoteDepart; return r
out: target~remoteDepart; raise propagate
::method remoteCwd
  expose target shell cwd
  if shell == .nil then return target~remoteCwd
  return cwd
/* the session's own directory is put in for the work and taken out after, as the machine has one directory for all */
::method remoteBlock
  expose target shell cwd
  use strict arg asker, stmts, args
  if shell == .nil then return target~remoteBlock(asker, stmts, args)
  target~remoteArrive(asker); was = target~world~cwd; target~world~cwd = cwd
  signal on syntax name out
  got = shell~runBlock(stmts, args)
  cwd = target~world~cwd; target~world~cwd = was; target~remoteDepart
  return got
out:
  cwd = target~world~cwd; target~world~cwd = was; target~remoteDepart
  raise propagate
::method remoteLine
  expose target shell cwd
  use strict arg asker, line
  if shell == .nil then return target~remoteLine(asker, line)
  target~remoteArrive(asker); was = target~world~cwd; target~world~cwd = cwd
  signal on syntax name out
  r = shell~run(line)
  cwd = target~world~cwd; target~world~cwd = was; target~remoteDepart
  return r~out || r~err
out:
  cwd = target~world~cwd; target~world~cwd = was; target~remoteDepart
  raise propagate

/* What a session needs of a machine, for a remote seat that is not a CageMachine: the lines of Enter-PSSession go to the seat. */
::class SeatMachine public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-29"
::attribute loginHow
::attribute login
::attribute loginName
::attribute talk
::attribute typed
::method init
  expose seat from
  use strict arg seat, from
  self~login = .nil; self~loginName = ""; self~loginHow = ""; self~talk = .nil; self~typed = ""
::method kind; return "windows"
::method host; expose seat; return seat~host
::method world; return self                       /* the session asks world~cwd for the prompt */
::method cwd; expose seat; return seat~remoteCwd
::method enter; use strict arg user; return .nil
::method leave; use strict arg before
::method broken; expose seat; if seat~hasMethod("BECOME") then seat~become("Broken")     /* the session of lines lost its machine */
::method run
  expose seat from
  use strict arg line, who = ""
  r = .PsResult~new; r~err = ""; r~status = 0; r~effects = .array~new
  signal on syntax name said
  r~out = seat~remoteLine(from, line)
  if r~out \== "", r~out~right(1) \== "0a"x then r~out = r~out || "0a"x
  return r
said:                                             /* what the seat does not model is said at the prompt, as on a machine */
  c = condition("O"); msg = c~message
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  r~out = msg || "0a"x; r~status = 1
  return r

::class CageSession public subclass VirtualShellSession
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-28"
::attribute status      /* the exit status of the last line */

::method init
  expose stack dialog
  use arg host, user, shellName
  dialog = .nil
  self~init:super(host, user, shellName)
  m = .CageMachine~of(host)
  who = user
  if who = "" | who = .nil then who = host~defaultUser
  stack = .array~of(.array~of(m, who))
  self~status = 0

/* the machine the lines go to now */
::method machine
  expose stack
  return stack[stack~items][1]

::method who
  expose stack
  return stack[stack~items][2]

::method depth
  expose stack
  return stack~items

/* the name a remote PowerShell session was entered by, as it was typed */
::method label
  expose stack
  top = stack[stack~items]
  if top~items >= 4, top[4] \== "" then return top[4]
  return top[1]~host~name

::method prompt
  expose dialog
  if dialog \== .nil then return dialog~prompt        /* a program that holds the keyboard: sqlcmd's "1> " */
  m = self~machine; who = self~who
  if m~kind == "mac" then do
    /* zsh on a Mac: %n@%m %1~ %# */
    w = m~world; dir = w~cwd; home = w~env~at("HOME")
    if home \== .nil, dir == home then dir = "~"
    else if dir \== "/" then dir = dir~substr(dir~lastPos("/") + 1)
    mark = "%"; if who == "root" then mark = "#"
    return who || "@" || m~host~name~lower dir mark || " "
  end
  if m~kind == "aix" then do
    /* the Korn shell of AIX: PS1 is "$ ", and "# " for root */
    if who == "root" then return "# "
    return "$ "
  end
  if m~kind == "linux" then do
    w = m~world; dir = w~cwd
    home = w~env~at("HOME")
    if home \== .nil then do
      if dir == home then dir = "~"
      else if dir~left(home~length + 1) == home || "/" then dir = "~" || dir~substr(home~length + 1)
    end
    mark = "$"; if who == "root" then mark = "#"
    return who || "@" || m~host~name~lower || ":" || dir || mark || " "
  end
  if self~depth > 1 then return "[" || self~label || "]: PS" m~world~cwd || "> "       /* a remote session: Enter-PSSession */
  return "PS" m~world~cwd || "> "

::method execute
  expose stack dialog
  use arg line
  line = line~strip
  if line == "" & dialog == .nil then return ""
  self~host~recordShell(self~user, self~shellName, line)
  m = self~machine; who = self~who
  if stack~items > 1 then do
    if m~kind == "windows" then do
      /* before every line of a remote session the port of WinRM is asked from the machine before it: when the cable is cut or the
         machine is off the session ends, and the prompt is that of the machine before. The words are from general knowledge of
         PowerShell (it tries for up to 4 minutes; the wait is not modelled). */
      back = stack[stack~items - 1][1]
      if back~hasMethod("TCPPROBE") then if back~tcpProbe(m~host~ipAddress, 5985) \== "OPEN" then do
        name = self~label
        if dialog \== .nil then do; dialog~drop; dialog = .nil; end
        if m~hasMethod("BROKEN") then m~broken
        m~leave(stack[stack~items][3]); stack~delete(stack~items); self~status = 1
        return "WARNING: The network connection to" name "has been interrupted. Attempting to reconnect for up to 4 minutes..." || "0a"x ||,
               "WARNING: Attempting to reconnect to" name "..." || "0a"x ||,
               "WARNING: The reconnection attempt to" name "failed. Attempting to disconnect the session..." || "0a"x ||,
               "WARNING: Computer" name "has been successfully disconnected." || "0a"x ||,
               "The line was not run:" line
      end
      if dialog == .nil & (line~caselessEquals("exit") | line~caselessEquals("Exit-PSSession")) then do
        m~leave(stack[stack~items][3]); stack~delete(stack~items); self~status = 0
        return ""
      end
    end
    else if dialog == .nil & (line == "exit" | line == "logout") then do
      self~status = 0
      return self~goodbye
    end
  end
  if dialog \== .nil then do
    text = dialog~line(line)
    if dialog~done then do; self~status = dialog~status; dialog = .nil; end
    if text~right(1) == "0a"x then text = text~left(text~length - 1)
    return text
  end
  m~talk = .nil; m~typed = line
  r = m~run(line, who)
  m~typed = ""
  if m~talk \== .nil then do; dialog = m~talk; m~talk = .nil; end
  self~status = r~status
  text = r~out || r~err
  if stack~items > 1, r~isA(.ShellResult) then if r~left == .true then text = text || self~goodbye          /* "echo bye; exit" */
  if m~hasMethod("RESTARTED") then if m~restarted == .true then do          /* the sessions on it end; the one of the console begins again */
    m~restarted = .false; gone = ""
    do while stack~items > 1
      top = stack[stack~items]; if top[1] \== m then leave
      how = ""; if top~items > 4 then how = top[5]; ip = m~host~ipAddress; if how == "", m~kind \== "windows" then gone = gone || "Connection to" ip "closed by remote host." || "0a"x || "Connection to" ip "closed." || "0a"x
      m~leave(top[3]); stack~delete(stack~items)
    end
    if stack[stack~items][1] == m then do; m~world~cwd = m~homeOf(self~who); if m~kind == "windows" then m~powershell~forget; end
    text = text || gone
  end
  if m~login \== .nil then do
    there = m~login; m~login = .nil
    there~append(there[1]~enter(there[2]))
    there~append(m~loginName); m~loginName = ""; how = m~loginHow; m~loginHow = ""; there~append(how)
    if how~word(1) == "exit" then m~world~cwd = how~subword(2)
    stack~append(there)
  end
  if text~right(1) == "0a"x then text = text~left(text~length - 1)
  return text

/* the innermost session ends: ssh, or a shell of sudo or su */
::method goodbye private
  expose stack
  top = stack[stack~items]; m = top[1]; how = ""; if top~items > 4 then how = top[5]
  m~leave(top[3]); stack~delete(stack~items)
  if how \== "" then return how~word(1)
  return "logout" || "0a"x || "Connection to" m~host~ipAddress "closed."

/* ------------------------------------------------------------------ Linux network door */
::class LinuxNet public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-28"

::method init
  expose machine
  use strict arg machine

::method machine
  expose machine
  return machine

/* the commands this door answers in place of "not modelled" */
::method answers
  expose machine
  use strict arg name
  if machine~tool(name) \== .nil then return .true
  if name == "nginx" then return self~nginx~installed
  if name == "ufw" then do; p = machine~world~packages; if p == .nil then return .false; return p~isInstalled("ufw"); end
  if name == "iptables" then do; p = machine~world~packages; if p == .nil then return .false; return p~isInstalled("iptables"); end
  return wordpos(name, "ping ip ss dig nslookup host ifconfig route hostname ssh scp curl wget mysql nc reboot poweroff shutdown halt") > 0

/* ss: who listens, with the number of the process. Only root sees those of other users, and without -p nobody is named */
::method sockets private
  expose machine
  use strict arg w, text, argv
  asked = .false; do a over argv~section(2); if a~left(1) == "-", a~pos("p") > 0 then asked = .true; end
  l = machine~host~listeners; list = .CageProcesses~list(w); out = .array~new
  do row over text~makeArray("0a"x)
    k = row~pos("users:(("); if k = 0 then do; if \asked then row = row~changeStr("Process", ""); out~append(row~strip("T")); iterate; end
    port = row~word(5); port = port~substr(port~lastPos(":") + 1); parse var row . '(("' name '"' .; row = row~left(k - 1)~strip("T"); who = .nil; h = l~at(port)
    do p over list
      if who \== .nil then leave
      if p["comm"] == "sshd", port = 22 then who = p; if p["comm"] == "nginx", p["ppid"] = 1, name == "nginx" then who = p
      if h \== .nil then do; if w~procs~hasIndex(p["pid"]) then if w~procs[p["pid"]]~at("ender") == h then who = p; do u over w~services~allItems; if u~at("ender") == h, u~at("pid") == p["pid"] then who = p; end; end
    end
    if asked, who \== .nil then if w~user == "root" | who["user"] == w~user then row = row~left(max(k - 1, row~length + 1)) || 'users:(("' || who["comm"] || '",pid=' || who["pid"] || ",fd=3))"
    out~append(row)
  end
  return out~makeString("L", "0a"x)

/* nginx (CageHttp.cls): what apt-get, systemctl and the command do */
::method nginx
  expose machine nginx
  if \var("NGINX") then nginx = .CageNginxUnit~new(machine)
  return nginx
::method packagesChanged
  use strict arg exec
  self~nginx~packagesChanged
::method unitChanged
  use strict arg exec, io, unit, verb
  if unit \== "nginx.service" then return 0
  return self~nginx~unitChanged(io, verb)

/* Muse's clean-room bash session does the network part of each command */
::method muse
  expose machine museSession
  if \var("MUSESESSION") then museSession = .BashSession~new(machine~host, machine~world~user, "bash")
  return museSession

::method out
  use strict arg io, text
  if text \== "", text~right(1) \== "0a"x then text = text || "0a"x
  io[1]~write(text)

::method err
  use strict arg io, text
  io[2]~write(text || "0a"x)

::method rest
  use strict arg argv, from = 2
  t = ""
  do i = from to argv~items; t = t argv[i]; end
  return t~strip

::method run
  expose machine
  use strict arg exec, argv, io
  name = argv[1]
  host = machine~host
  if machine~tool(name) \== .nil then return machine~tool(name)~run(self, exec, argv, io)
  select
    when name == "hostname" then do
      if argv~items > 1 then do
        if argv[2] == "-I" | argv[2] == "-i" then do; self~out(io, host~ipAddress); return 0; end
        return self~refuse(exec, argv, io)
      end
      self~out(io, host~name~lower); return 0
    end
    when name == "ping" then return self~ping(exec, argv, io)
    when name == "ssh" then return self~ssh(exec, argv, io)
    when name == "reboot" then do
      if argv~items > 1 then return self~refuse(exec, argv, io)
      if exec~world~user \== "root" then do; self~err(io, "Call to Reboot failed: Interactive authentication required."); return 1; end
      if \host~hasMethod("WALL") then return self~refuse(exec, argv, io)
      machine~power(.false); machine~power(.true); machine~restarted = .true; return 0
    end
    when wordpos(name, "poweroff shutdown halt") > 0 then do; if name == "shutdown", argv~items = 3, argv[2] == "-r", argv[3] == "now" then do; argv = .array~of("reboot"); return self~run(exec, argv, io); end
      self~err(io, name || ": not modelled from inside of the machine. The cage has the switch: power off" host~name~upper || ", power on" host~name~upper || ". reboot works here"); return 126; end
    when name == "ufw" then return .CageUfw~new~run(exec, argv, io)
    when name == "iptables" then return .CageIptables~new~run(exec, argv, io)
    when name == "scp" then return self~scp(exec, argv, io)
    when name == "mysql" then return self~mysql(exec, argv, io)
    when name == "nc" then return self~nc(exec, argv, io)
    when name == "curl" | name == "wget" then return self~fetch(exec, argv, io)
    when name == "nginx" then return self~nginx~command(self, exec, argv, io)
    when name == "host" | name == "nslookup" then return self~lookup(exec, argv, io)
    when name == "ip" then do
      if argv~items = 3, wordpos(argv[2], "-br -brief") > 0, wordpos(argv[3], "a addr address") > 0 then do
        self~out(io, "lo"~left(16) "UNKNOWN"~left(14) "127.0.0.1/8 " || "0a"x || "eth0"~left(16) "UP"~left(14) host~ipAddress || "/" || host~prefixLength); return 0
      end
      if argv~items < 2 then do; self~err(io, "Usage: ip [ OPTIONS ] OBJECT { COMMAND | help }"); return 255; end
      if wordpos(argv[2], "addr a address route r link") = 0 then return self~refuse(exec, argv, io)
      if argv~items > 2, wordpos(argv[3], "show list") = 0 then return self~refuse(exec, argv, io)
      self~out(io, self~muse~cmdIp(self~rest(argv))); return 0
    end
    when name == "dig" then do
      if argv~items = 2 then if argv[2]~lower == "localhost" then return self~refuse(exec, argv, io)   /* the card's dig knows DNS only */
      self~out(io, self~muse~cmdDig(self~rest(argv))); return 0
    end
    when name == "ss" then do; self~out(io, self~sockets(exec~world, self~muse~cmdSs(self~rest(argv)), argv)); return 0; end
    when name == "ifconfig" then do
      if argv~items > 2 then return self~refuse(exec, argv, io)
      self~out(io, self~muse~cmdIfconfig(self~rest(argv))); return 0
    end
    when name == "route" then do
      if argv~items > 1, argv[2] \== "-n" then return self~refuse(exec, argv, io)
      self~out(io, self~muse~cmdRoute(self~rest(argv))); return 0
    end
    otherwise return self~refuse(exec, argv, io)
  end

/* nc -z [-v] [-w SECONDS] host port: is the port open? Without -z: what comes in goes to the port, and the answer is shown; for that it
   needs -w, -q or -N, because without them a real nc holds the keyboard. Listening (-l) is not modelled. */
::method nc
  expose machine
  use strict arg exec, argv, io
  scan = .false; verbose = .false; words = .array~new; i = 2; ends = .false
  do while i <= argv~items
    a = argv[i]
    if a == "-w" | a == "-q", i < argv~items then do; i = i + 1; ends = .true; end
    else if a == "-N" then ends = .true
    else if a~left(1) == "-", a~length > 2, a~right(1) == "w", a~substr(2, a~length - 2)~verify("zvn") = 0, i < argv~items then do; i = i + 1; ends = .true; if a~pos("z") > 0 then scan = .true; if a~pos("v") > 0 then verbose = .true; end
    else if a~left(1) == "-", a~length > 1 then do
      if verify(a~substr(2), "zvn") > 0 then return self~refuse(exec, argv, io)
      if a~pos("z") > 0 then scan = .true
      if a~pos("v") > 0 then verbose = .true
    end
    else words~append(a)
    i = i + 1
  end
  if (\scan & \ends) | words~items \= 2 then return self~refuse(exec, argv, io)
  name = words[1]; port = words[2]
  if \port~datatype("W") then return self~refuse(exec, argv, io)
  if port < 1 | port > 65535 then return self~refuse(exec, argv, io)
  ip = cageResolve(machine~host, name)
  if ip~left(1) == "%" then do; self~err(io, 'nc: getaddrinfo for host "' || name || '" port' port || ': Name or service not known'); return 1; end
  shown = name; if ip \== name then shown = name "(" || ip || ")"
  state = machine~tcpProbe(ip, port)
  if state == "OPEN" then do
    known = .directory~of(.array~of(22, "ssh"), .array~of(25, "smtp"), .array~of(53, "domain"), .array~of(80, "http"), .array~of(389, "ldap"), -
                          .array~of(443, "https"), .array~of(1433, "ms-sql-s"), .array~of(3306, "mysql"))
    service = known~at(port + 0); if service == .nil then service = "*"
    if verbose then self~err(io, "Connection to" shown port "port [tcp/" || service || "] succeeded!")
    if \scan then do
      client = .CageHttpClient~new(machine); text = io["in"]; r = client~raw(name, port, text)
      if r == .nil then do; self~err(io, "nc: what the server at port" port "says is not modelled"); return 126; end
      io[1]~write(r)
    end
    return 0
  end
  why = "Connection timed out"; if state == "REFUSED" then why = "Connection refused"
  to = name; if ip \== name then to = name "(" || ip || ")"
  if verbose then self~err(io, "nc: connect to" to "port" port "(tcp) failed:" why)
  return 1

/* mysql: the client is class MySqlCommand of CageSql.cls; the same client serves a Windows machine */
::method mysql
  expose machine
  use strict arg exec, argv, io
  args = .array~new; do i = 2 to argv~items; args~append(argv[i]); end
  r = .MySqlCommand~run(machine, args, machine~world~user)
  if r["refused"] then return self~refuse(exec, argv, io)
  if r["out"] \== "" then io[1]~write(r["out"])
  if r["err"] \== "" then io[2]~write(r["err"])
  return r["status"]

/* a form of a network command that this door does not model: said, noted, 126 */
::method refuse
  use strict arg exec, argv, io
  return .UnmodelledCommand~new~run(exec, argv, io)

::method ping
  expose machine
  use strict arg exec, argv, io
  target = ""; i = 2
  do while i <= argv~items
    a = argv[i]
    if a == "-c" | a == "-W" | a == "-i" | a == "-w" then do; i = i + 2; iterate; end
    if a~left(1) == "-" then do
      if a~left(2) == "-c", a~length > 2 then do; i = i + 1; iterate; end
      return self~refuse(exec, argv, io)
    end
    target = a; i = i + 1
  end
  if target == "" then do; self~err(io, "ping: usage error: Destination address required"); return 2; end
  words = self~rest(argv); own = machine~host~ipAddress
  loop = cageResolve(machine~host, target)~left(4) == "127."       /* this machine itself: asked at its own address */
  if loop then words = words~changeStr(target, own)
  text = self~muse~cmdPing(words)
  if loop then text = text~changeStr(own, "127.0.0.1")
  if text~pos("Name or service not known") > 0 then do; self~err(io, text); return 2; end
  /* the card adds the switch's own reasoning after the statistics: a real
     ping does not know it, so it stops at the statistics line */
  keep = .array~new
  do l over text~makeArray("0a"x)
    keep~append(l)
    if l~pos("packet loss") > 0 then leave
  end
  ok = text~pos(" 0% packet loss") > 0
  body = keep~makeString("L", "0a"x)
  if \ok then body = body~changestr("---" target, "0a"x || "---" target)
  self~out(io, body)
  if ok then return 0
  return 1

::method lookup
  expose machine
  use strict arg exec, argv, io
  name = argv[1]
  if argv~items \= 2 then return self~refuse(exec, argv, io)
  if argv[2]~left(1) == "-" then return self~refuse(exec, argv, io)
  host = machine~host; target = argv[2]
  ip = cageResolve(host, target)
  server = host~dnsServer
  if name == "host" then do
    if ip~left(1) == "%" then do; self~out(io, "Host" target "not found: 3(NXDOMAIN)"); return 1; end
    self~out(io, target "has address" ip); return 0
  end
  head = "Server:" || "0909"x || server || "0a"x || "Address:" || "09"x || server || "#53" || "0a0a"x
  if ip~left(1) == "%" then do
    self~out(io, head || "** server can't find" target || ": NXDOMAIN" || "0a"x); return 1
  end
  self~out(io, head || "Non-authoritative answer:" || "0a"x || "Name:" || "09"x || target || "0a"x || "Address:" ip || "0a"x)
  return 0

/* python3 -m http.server [PORT] [--directory DIR] [--bind ADDRESS]: a job, started with & */
::method httpServer
  expose machine
  use strict arg exec, argv, io
  w = exec~world; port = 8000; root = w~cwd; i = 4
  do while i <= argv~items
    a = argv[i]; v = ""; if a~pos("=") > 0, a~left(2) == "--" then parse var a a "=" v
    select
      when a == "-d" | a == "--directory" then do; if v == "" then do; i = i + 1; v = argv~at(i); if v == .nil then return self~refuse(exec, argv, io); end; root = v; end
      when a == "-b" | a == "--bind" then do
        if v == "" then do; i = i + 1; v = argv~at(i); if v == .nil then return self~refuse(exec, argv, io); end
        if v \== "0.0.0.0", v \== machine~host~ipAddress then return self~refuse(exec, argv, io)
      end
      when datatype(a, "W") then port = a + 0
      otherwise return self~refuse(exec, argv, io)
    end
    i = i + 1
  end
  if port < 1 | port > 65535 then return self~refuse(exec, argv, io)
  if port < 1024, w~user \== "root" then do; self~err(io, "PermissionError: [Errno 13] Permission denied"); return 1; end
  root = w~abs(root)
  version = ""; if .ShellSystem~hasData(w) then version = .CmdPython~version(w)
  s = .CageHttpServer~new(machine, port, root, io[2], "python3", version)
  if \exec~stay(s, argv) then do
    self~err(io, "python3 -m http.server goes on until it is stopped, and a server that holds the keyboard is not modelled; nothing was done. Start it with & at the end")
    return 126
  end
  if s~start \== "" then do; exec~stayNot; self~err(io, "OSError: [Errno 98] Address already in use"); return 1; end
  /* into a file Python keeps this line back until it ends, and a server that is killed never writes it */
  if \io[1]~label~abbrev("file:"), \io[1]~label~abbrev("pipe:") then io[1]~write("Serving HTTP on 0.0.0.0 port" port "(http://0.0.0.0:" || port || "/) ..." || "0a"x)
  return 0

/* curl and wget: one request over the card (CageHttp.cls). Not modelled: https, -v, the progress lines that curl writes
   when its output goes to a file without -s, and the messages of wget without -q (both are mostly times). */
::method fetch
  expose machine
  use strict arg exec, argv, io
  tool = argv[1]; wget = (tool == "wget"); w = exec~world; nl = "0a"x
  url = ""; o = .directory~new; fields = .array~new; data = .nil; method = ""; i = 2
  flags = "sSfLIikgq"; valued = "oXHdwmAeu"; if wget then do; flags = "q"; valued = "OP"; end
  longs = "--silent=s --show-error=S --fail=f --location=L --head=I --include=i --insecure=k --output=o --request=X --header=H --data=d --write-out=w --max-time=m --connect-timeout=m --user-agent=A --referer=e --user=u --remote-name=O --data-raw=d"
  if wget then longs = "--quiet=q --output-document=O --directory-prefix=P --spider=z"
  if \wget then flags = flags || "O"
  do while i <= argv~items
    a = argv[i]; i = i + 1
    if a~left(1) \== "-" | a == "-" then do; if url \== "" then return self~refuse(exec, argv, io); url = a; iterate; end
    if a~left(2) == "--" then do
      parse var a n "=" v; k = ""
      do x over longs~makeArray(" "); parse var x ln "=" lk; if ln == n then k = lk; end
      if k == "" then return self~refuse(exec, argv, io)
      if pos(k, valued) = 0 then do; o[k] = 1; iterate; end
      if a~pos("=") = 0 then do; if i > argv~items then return self~refuse(exec, argv, io); v = argv[i]; i = i + 1; end
      a = "-" || k; list = k
    end
    else do; list = a~substr(2); v = .nil; end
    do while list \== ""
      k = list~left(1); list = list~substr(2)
      if pos(k, flags) > 0 then do; o[k] = 1; iterate; end
      if pos(k, valued) = 0 | k == "u" then return self~refuse(exec, argv, io)
      if v == .nil then do; if list \== "" then v = list; else do; if i > argv~items then return self~refuse(exec, argv, io); v = argv[i]; i = i + 1; end; end
      list = ""
      select
        when k == "H" then fields~append(v)
        when k == "d" then do
          if v~left(1) == "@" then do; n = w~node(v~substr(2)); if n == .nil then return self~refuse(exec, argv, io); v = n["data"]~changeStr(nl, "")~changeStr("0d"x, ""); end
          if data == .nil then data = v; else data = data || "&" || v
        end
        otherwise o[k] = v
      end
    end
  end
  if url == "" then do
    if wget then do; self~err(io, "wget: missing URL" || nl || "Usage: wget [OPTION]... [URL]..." || nl || nl || "Try `wget --help' for more options."); return 1; end
    self~err(io, "curl: (2) no URL specified"); return 2
  end
  if wget, \o~hasIndex("q") then do; self~err(io, "wget: its messages without -q are not modelled; nothing was done. Use wget -q"); return 126; end
  exec~world~effect("network", url)
  method = "GET"; if data \== .nil then method = "POST"; if o~hasIndex("I") then method = "HEAD"; if o~hasIndex("z") then method = "HEAD"; if o~hasIndex("X") then method = o["X"]
  hops = 0; out = ""
  do forever
    if url~pos("://") = 0 then url = "http://" || url
    parse var url scheme "://" rest; parse var rest rest "#" .
    k = rest~verify("/?", "M"); target = "/"; if k > 0 then do; target = rest~substr(k); rest = rest~left(k - 1); if target~left(1) == "?" then target = "/" || target; end
    parse var rest name ":" port; if port == "" then port = 80
    if scheme~lower \== "http" | \datatype(port, "W") | rest~pos("@") > 0 then return self~refuse(exec, argv, io)
    send = .array~new; given = ""; do f over fields; parse var f n ":" .; given = given n~lower; end
    at = name; if port \= 80 then at = name || ":" || port
    agent = tool; ver = ""; if w~packages \== .nil then if w~packages~catalogue \== .nil then if w~packages~catalogue~has(tool) then parse value w~packages~catalogue~version(tool) with ver "-" .
    if ver \== "" then agent = tool || "/" || ver; if wget then agent = "Wget" || agent~substr(5); if o~hasIndex("A") then agent = o["A"]
    if wordpos("host", given) = 0 then send~append("Host:" at)
    if wordpos("user-agent", given) = 0 then send~append("User-Agent:" agent)
    if wordpos("accept", given) = 0 then send~append("Accept: */*")
    if o~hasIndex("e") then send~append("Referer:" o["e"])
    if wget then send~append("Connection: Keep-Alive")
    send~appendAll(fields); body = ""
    if data \== .nil, method \== "GET", method \== "HEAD" then do
      body = data; send~append("Content-Length:" body~length)
      if wordpos("content-type", given) = 0 then send~append("Content-Type: application/x-www-form-urlencoded")
    end
    client = .CageHttpClient~new(machine)
    r = self~oldService(name, port, target, method)
    if r == .nil then r = client~request(method, name, port, target, send, body)
    if r == .nil then do
      if wget then return 4
      quiet = o~hasIndex("s") & \o~hasIndex("S")
      select case client~why
        when "name" then do; if \quiet then self~err(io, "curl: (6) Could not resolve host:" name); return 6; end
        when "connect" then do
          if \quiet then self~err(io, "curl: (7) Failed to connect to" name "port" port || ": Could not connect to server")
          return 7
        end
        when "nobody" then do
          if \quiet then if o~hasIndex("m") then self~err(io, "curl: (28) Connection timed out after" o["m"] * 1000 "milliseconds"); else self~err(io, "curl: (28) Failed to connect to" name "port" port || ": Connection timed out")
          return 28
        end
        when "noHttp" then do; if \quiet then self~err(io, "curl: (1) Received HTTP/0.9 when not allowed"); return 1; end
        when "empty" then do; if \quiet then self~err(io, "curl: (52) Empty reply from server"); return 52; end
        otherwise do
          if o~hasIndex("m") then do; if \quiet then self~err(io, "curl: (28) Operation timed out after" o["m"] * 1000 "milliseconds with 0 bytes received"); return 28; end
          self~err(io, tool || ":" name "port" port "took the request and says nothing; the real one would wait on"); return 126
        end
      end
    end
    if r["status"] >= 300, r["status"] < 400, r["fields"]~hasIndex("location"), (wget | o~hasIndex("L")) then do
      if o~hasIndex("i") | o~hasIndex("I") then out = out || r["head"]~makeString("L", "0d0a"x) || "0d0a0d0a"x
      hops = hops + 1; if hops > 50 then do; if wget then return 8; self~err(io, "curl: (47) Maximum (50) redirects followed"); return 47; end
      to = r["fields"]["location"]; if to~left(1) == "/" then to = "http://" || at || to; url = to
      if method == "POST", r["status"] < 307 then do; method = "GET"; end
      iterate
    end
    leave
  end
  bad = r["status"] >= 400
  if wget then do
    if bad then return 8
    if o~hasIndex("z") then return 0
    file = o["O"]; if file == .nil then do; parse var target file "?" query; file = file~substr(file~lastPos("/") + 1); if file == "" then file = "index.html"; if query \== "" then file = file || "?" || query; if o~hasIndex("P") then file = o["P"] || "/" || file; end
    if file == "-" then do; io[1]~write(r["body"]); return 0; end
    if \o~hasIndex("O") then do; base = file; k = 0; do while w~node(file) \== .nil; k = k + 1; file = base || "." || k; end; end
    sink = exec~openFile(file, .false); if sink~isA(.String) then do; self~err(io, sink); return 3; end
    sink~write(r["body"]); return 0
  end
  if bad, o~hasIndex("f") then do
    if \o~hasIndex("s") | o~hasIndex("S") then self~err(io, "curl: (22) The requested URL returned error:" r["status"])
    st = 22
  end
  else do
    st = 0
    if o~hasIndex("i") | o~hasIndex("I") then out = out || r["head"]~makeString("L", "0d0a"x) || "0d0a0d0a"x
    if method \== "HEAD" then out = out || r["body"]
  end
  sink = io[1]
  if o~hasIndex("O") then do; parse var target file "?" .; file = file~substr(file~lastPos("/") + 1); if file == "" then do; self~err(io, "curl: (23) Failed writing received data to disk/application"); return 23; end; o["o"] = file; end
  if o~hasIndex("o") then if o["o"] \== "-" then do
    sink = exec~openFile(o["o"], .false); if sink~isA(.String) then do; self~err(io, "curl: (23) Failure writing output to destination"); return 23; end
  end
  sink~write(out)
  if o~hasIndex("w") then do
    f = o["w"]~changeStr("\n", nl)~changeStr("\t", "09"x)
    ct = r["fields"]["content-type"]; if ct == .nil then ct = ""
    f = f~changeStr("%{http_code}", r["status"])~changeStr("%{response_code}", r["status"])~changeStr("%{content_type}", ct)~changeStr("%{size_download}", r["body"]~length)~changeStr("%{num_redirects}", hops)
    f = f~changeStr("%{url_effective}", url)~changeStr("%{method}", method)~changeStr("%{exitcode}", st)
    if f~pos("%{") > 0 then do; self~err(io, "curl: -w" substr(f, f~pos("%{"), f~pos("}", f~pos("%{")) - f~pos("%{") + 1) "is not modelled"); return 126; end
    io[1]~write(f)
  end
  return st

/* A service of Muse's card that nobody has written a server for (addService only): its token is asked for in the card's own way. */
::method oldService private
  expose machine
  use strict arg name, port, target, method
  if port \= 80 then return .nil
  ip = cageOwn(machine~host, cageResolve(machine~host, name)); if ip~left(1) == "%" then return .nil
  m = machine~room~byIp(ip); if m == .nil then h = .nil; else h = m~host~listeners~at(80)
  if h \== .nil then if \h~isA(.VirtualServiceHandler) then return .nil
  out = machine~host~httpGet(ip, target)
  if out~left(1) == "%", out~pos("404") = 0 then return .nil
  r = .directory~new; r["fields"] = .directory~new
  if out~left(1) == "%" then do; r["status"] = 404; r["reason"] = "Not Found"; r["head"] = .array~of("HTTP/1.1 404 Not Found"); r["body"] = ""; return r; end
  parse var out . . . . token
  r["status"] = 200; r["reason"] = "OK"; r["head"] = .array~of("HTTP/1.1 200 OK", "Content-Type: text/plain", "Content-Length:" token~length); r["body"] = token || "0a"x; r["fields"]["content-type"] = "text/plain"
  return r

/* ssh [-p port] [-l user] [user@]host [command ...]
   The connection is a real TCP connection attempt through the virtual
   network. Keys and passwords are not modelled: a user that the other
   machine knows is let in. */
::method ssh
  expose machine
  use strict arg exec, argv, io
  port = 22; user = exec~world~user; dest = ""; i = 2
  do while i <= argv~items
    a = argv[i]
    if dest \== "" then leave
    select
      when a == "-p" then do; port = argv[i + 1]; i = i + 2; end
      when a == "-l" then do; user = argv[i + 1]; i = i + 2; end
      when a == "-i" | a == "-o" then i = i + 2
      when a == "-q" | a == "-T" | a == "-t" | a == "-4" then i = i + 1
      when a~left(1) == "-" then return self~refuse(exec, argv, io)
      otherwise do; dest = a; i = i + 1; end
    end
  end
  if dest == "" then do; self~err(io, "usage: ssh [-p port] [-l login_name] destination [command]"); return 255; end
  if dest~pos("@") > 0 then parse var dest user "@" dest
  command = self~rest(argv, i)
  target = self~peer(exec, argv, io, "ssh", dest, user, port)
  if target~isA(.String) then return target
  if command == "" then do
    machine~login = .array~of(target, user)
    if target~kind == "linux" then self~out(io, "Linux" target~host~name~lower target~host~osVersion "x86_64")
    return 0
  end
  before = target~enter(user)
  rr = target~run(command, user)
  target~leave(before)
  io[1]~write(rr~out); io[2]~write(rr~err)
  return rr~status

/* the machine at the other end of an ssh connection, or the exit status when there is none: the reason has then been said */
::method peer
  expose machine
  use strict arg exec, argv, io, tool, dest, user, port
  host = machine~host
  ip = cageOwn(host, cageResolve(host, dest))
  if ip~left(1) == "%" then do
    self~err(io, "ssh: Could not resolve hostname" dest || ": Name or service not known"); return 255
  end
  exec~world~effect("network", tool user || "@" || dest)
  r = machine~tcpProbe(ip, port)
  if r \== "OPEN" then do
    why = "Connection timed out"
    if r == "REFUSED" then why = "Connection refused"
    self~err(io, "ssh: connect to host" dest "port" port || ":" why); return 255
  end
  target = machine~room~byIp(ip)
  if target == .nil then do
    self~err(io, tool || ": not modelled here: the machine at" ip "answers on port" port || ", but it is not a machine of this room; nothing was done")
    exec~world~notes~append(.array~of("command", argv~makeString("L", " ")))
    return 126
  end
  if target~kind == "windows" then do
    self~err(io, tool || ": not modelled here: a Windows machine at the other end of ssh; nothing was done")
    exec~world~notes~append(.array~of("command", argv~makeString("L", " ")))
    return 126
  end
  if \target~hasUser(user) then do
    self~err(io, user || "@" || dest || ": Permission denied (publickey,password)."); return 255
  end
  return target

/* scp [-r] [-q] [-P port] from ... to: one end is here, the other is [user@]host:path. The bytes go over the same connection
   attempt as ssh. A progress line, -p, patterns in a path of the other machine, and a copy between two other machines are
   not modelled. The words are those of OpenSSH 9 from general knowledge; they were not compared with it. */
::method scp
  expose machine
  use strict arg exec, argv, io
  port = 22; deep = .false; ops = .array~new; i = 2
  do while i <= argv~items
    a = argv[i]
    select
      when a == "-P", i < argv~items then do; i = i + 1; port = argv[i]; end
      when a == "-i" | a == "-o", i < argv~items then i = i + 1
      when a == "-r" then deep = .true
      when a == "-q" then nop
      when a~left(1) == "-" then return self~refuse(exec, argv, io)
      otherwise ops~append(a)
    end
    i = i + 1
  end
  if \port~datatype("W") then return self~refuse(exec, argv, io)
  if ops~items < 2 then do; self~err(io, "usage: scp [-rq] [-P port] source ... target"); return 1; end
  last = self~scpEnd(ops[ops~items]); froms = .array~new; far = .nil
  do k = 1 to ops~items - 1
    x = self~scpEnd(ops[k]); froms~append(x)
    if x[1] == "" then iterate
    if far \== .nil then if far[1] \== x[1] | far[2] \== x[2] then return self~refuse(exec, argv, io)
    far = x
    if x[3]~verify("*?[", "M") > 0 then return self~refuse(exec, argv, io)
  end
  if last[1] \== "" then do
    if far \== .nil then return self~refuse(exec, argv, io)
    far = last
  end
  else do x over froms
    if far == .nil | x[1] == "" then return self~refuse(exec, argv, io)      /* a copy with no other machine in it, or a mixture */
  end
  user = far[2]; if user == "" then user = exec~world~user
  target = self~peer(exec, argv, io, "scp", far[1], user, port)
  if target~isA(.String) then do
    if target = 255 then self~err(io, "scp: Connection closed")
    return target
  end
  up = last[1] \== ""; st = 0; load = .array~new
  /* everything is read first and written afterwards: the two ends can be the same machine */
  if \up then before = target~enter(user)
  w = exec~world; if \up then w = target~world
  do x over froms
    path = self~scpPath(w, x[3], up); node = w~node(path)
    if node == .nil then do
      if up then self~err(io, 'scp: stat local "' || x[3] || '": No such file or directory')
      else self~err(io, "scp:" x[3] || ": No such file or directory")
      st = 1; iterate
    end
    if node["type"] == "d", \deep then do
      if up then self~err(io, 'scp: local "' || x[3] || '" is not a regular file')
      else self~err(io, "scp: download" x[3] || ": not a regular file")
      st = 1; iterate
    end
    why = "r"; if node["type"] == "d" then why = "rx"; if w~whyNot(path, why) \== "" then do
      if up then self~err(io, 'scp: local "' || x[3] || '": Permission denied'); else self~err(io, 'scp: remote open "' || w~abs(path) || '": Permission denied')
      st = 1; iterate
    end
    base = w~abs(path); parts = .array~new
    if node["type"] == "d" then do q over w~walk(base)
      n = w~node(q); if n == .nil then iterate
      parts~append(.array~of(q~substr(base~length + 1), n["type"], n["data"], n["mode"]))
    end
    else parts~append(.array~of("", "f", node["data"], node["mode"]))
    load~append(.array~of(.ShellPath~baseOf(base), parts))
  end
  if \up then target~leave(before)
  if load~items = 0 then return st
  if up then before = target~enter(user)
  w = exec~world; if up then w = target~world
  owner = w~user
  to = w~abs(self~scpPath(w, last[3], \up)); isDir = w~isDir(to); shown = last[3]
  if \isDir & (froms~items > 1 | shown~right(1) == "/") & \(deep & froms~items = 1) then do
    if froms~items > 1 then self~err(io, "scp:" shown || ": No such file or directory")
    else self~err(io, 'scp: dest open "' || shown || '": No such file or directory')
    if up then target~leave(before)
    return 1
  end
  do x over load
    goal = to; if isDir then goal = to~strip("T", "/") || "/" || x[1]
    if \w~isDir(.ShellPath~parentOf(goal)) then do
      self~err(io, 'scp: dest open "' || shown || '": No such file or directory'); st = 1; iterate
    end
    do q over x[2]
      full = goal || q[1]; old = w~node(full)
      why = ""; if q[2] \== "d" | old == .nil then why = w~whyNot(full, "w")
      if why == "Permission denied" then do; if up then self~err(io, 'scp: dest open "' || full || '": Permission denied'); else self~err(io, 'scp: open local "' || full || '": Permission denied'); st = 1; iterate; end
      if q[2] == "d" then do
        if old == .nil then w~mkdir(full)
      end
      else do
        if old \== .nil then if old["type"] == "d" then do; self~err(io, 'scp: dest open "' || full || '": Failure'); st = 1; iterate; end
        ignore = w~file(full, q[3])
      end
      if old \== .nil then iterate
      /* a new file is the user's own; its mode is that of the source under a umask of 022 */
      n = w~node(full); n["owner"] = owner; n["group"] = owner
      if q[2] \== "d" then do
        m = q[4]~right(3, "0"); t = m~left(1)
        do d over .array~of(m~substr(2, 1), m~substr(3, 1)); if d // 4 >= 2 then d = d - 2; t = t || d; end
        n["mode"] = "0" || t
      end
    end
  end
  if up then target~leave(before)
  return st

/* -> host, user, path; host "" for a path of this machine */
::method scpEnd
  use strict arg text
  k = text~pos(":"); slash = text~pos("/")
  if k < 2 | (slash > 0 & slash < k) then return .array~of("", "", text)
  host = text~left(k - 1); user = ""
  if host~pos("@") > 0 then parse var host user "@" host
  return .array~of(host, user, text~substr(k + 1))

/* a path of the other machine starts in the home of the user; ~ is that home too. here: the shell has done that already */
::method scpPath
  use strict arg world, path, here
  if here then return path
  if path == "" | path == "~" then return world~cwd
  if path~left(2) == "~/" then return world~cwd || path~substr(2)
  return path

/* ------------------------------------------------------------------ Mac network door */
/* The network tools of a Mac are the BSD ones: other words, other output,
   other exit statuses. ip and ss are not there at all (zsh: command not
   found). The forms and texts are from the manual pages and from general
   knowledge of macOS; they were not compared with a Mac. */
::class MacNet public subclass LinuxNet
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-29"

::method answers
  use strict arg name
  if self~machine~tool(name) \== .nil then return .true
  return wordpos(name, "ping ifconfig netstat route nc host nslookup dig hostname ssh scp curl networksetup scutil mysql") > 0

::method run
  use strict arg exec, argv, io
  name = argv[1]
  host = self~machine~host
  if self~machine~tool(name) \== .nil then return self~machine~tool(name)~run(self, exec, argv, io)
  select
    when name == "ping" then return self~ping(exec, argv, io)
    when name == "ifconfig" then do
      if argv~items > 2 then return self~refuse(exec, argv, io)
      if argv~items = 2, argv[2] \== "en0", argv[2] \== "lo0", argv[2] \== "-a" then do
        self~err(io, "ifconfig: interface" argv[2] "does not exist"); return 1
      end
      t = ""; tab = "09"x; nl = "0a"x
      if argv~items = 1 | argv[2] \== "en0" then t = "lo0: flags=8049<UP,LOOPBACK,RUNNING,MULTICAST> mtu 16384" || nl || tab || "inet 127.0.0.1 netmask 0xff000000" || nl
      if argv~items = 1 | argv[2] \== "lo0" then do
        t = t || "en0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500" || nl || tab || "ether" self~ether || nl
        if host~ipAddress \== "" then t = t || tab || "inet" host~ipAddress "netmask 0x" || self~hexMask "broadcast" self~broadcast || nl
        state = "active"; if wordpos(host~linkState, "notconnect varied-off") > 0 then state = "inactive"
        t = t || tab || "status:" state || nl
      end
      self~out(io, t); return 0
    end
    when name == "netstat" then do
      if argv~items \= 2 | (argv[2] \== "-rn" & argv[2] \== "-nr") then return self~refuse(exec, argv, io)
      nl = "0a"x
      t = "Routing tables" || nl || nl || "Internet:" || nl || "Destination        Gateway            Flags               Netif Expire" || nl
      if host~gateway \== "" then t = t || "default"~left(18) host~gateway~left(18) "UGScg"~left(19) "en0" || nl
      t = t || "127"~left(18) "127.0.0.1"~left(18) "UCS"~left(19) "lo0" || nl
      t = t || host~ipAddress~left(18) self~ether~left(18) "UHLWIi"~left(19) "lo0" || nl
      self~out(io, t); return 0
    end
    when name == "route" then do
      if argv~items = 4, argv[2] == "-n", argv[3] == "get", argv[4] == "default" then do
        if host~gateway == "" then do; self~err(io, "route: writing to routing socket: not in table"); return 1; end
        nl = "0a"x
        self~out(io, "   route to: default" || nl || "destination: default" || nl || "       mask: default" || nl || "    gateway:" host~gateway || nl || "  interface: en0" || nl || "      flags: <UP,GATEWAY,DONE,STATIC,PRCLONING,GLOBAL>" || nl)
        return 0
      end
      return self~refuse(exec, argv, io)
    end
    when name == "networksetup" then do
      if argv~items = 3, argv[2] == "-getdnsservers" then do
        if argv[3] \== "Ethernet" then do; self~out(io, argv[3] "is not a recognized network service." || "0a"x || "** Error: The parameters were not valid."); return 4; end
        if host~dnsServer == "" then self~out(io, "There aren't any DNS Servers set on Ethernet.")
        else self~out(io, host~dnsServer)
        return 0
      end
      if argv~items = 2, argv[2] == "-listallnetworkservices" then do
        self~out(io, "An asterisk (*) denotes that a network service is disabled." || "0a"x || "Ethernet"); return 0
      end
      return self~refuse(exec, argv, io)
    end
    when name == "nc" then return self~nc(exec, argv, io)
    when name == "scutil" then return self~refuse(exec, argv, io)
    otherwise return self~run:super(exec, argv, io)       /* host nslookup dig hostname ssh curl: the same tools */
  end

::method ether
  m = self~machine~host~macAddress~changestr(".", "")~lower
  t = ""
  do i = 1 to m~length by 2; t = t || ":" || m~substr(i, 2); end
  return t~substr(2)

::method maskOf
  host = self~machine~host
  if host~hasMethod("mask") then return host~mask
  return "255.255.255.0"

::method hexMask
  t = ""
  do part over self~maskOf~makeArray("."); t = t || part~d2x(2)~lower; end
  return t

::method broadcast
  ip = self~machine~host~ipAddress~makeArray("."); mask = self~maskOf~makeArray(".")
  t = ""
  do i = 1 to 4; t = t || "." || bitOr(ip[i]~d2c, bitXor(mask[i]~d2c, "ff"x))~c2d; end
  return t~substr(2)

/* ping of a Mac: 0 a reply came, 2 none came, 68 the name is unknown */
::method ping
  use strict arg exec, argv, io
  target = ""; i = 2
  do while i <= argv~items
    a = argv[i]
    if a == "-c" | a == "-t" | a == "-W" | a == "-i" then do; i = i + 2; iterate; end
    if a~left(1) == "-" then return self~refuse(exec, argv, io)
    target = a; i = i + 1
  end
  if target == "" then do; self~err(io, "usage: ping [-c count] [-t timeout] [-W waittime] host"); return 64; end
  host = self~machine~host
  ip = cageResolve(host, target)
  if ip~left(1) == "%" then do; self~err(io, "ping: cannot resolve" target || ": Unknown host"); return 68; end
  nl = "0a"x
  ok = host~ping(cageOwn(host, ip))~pos("PING OK") > 0
  t = "PING" target "(" || ip || "): 56 data bytes" || nl
  if ok then t = t || "64 bytes from" ip || ": icmp_seq=0 ttl=64 time=0.512 ms" || nl
  t = t || nl || "---" target "ping statistics ---" || nl
  if ok then t = t || "1 packets transmitted, 1 packets received, 0.0% packet loss" || nl || "round-trip min/avg/max/stddev = 0.512/0.512/0.512/0.000 ms" || nl
  else t = t || "1 packets transmitted, 0 packets received, 100.0% packet loss" || nl
  self~out(io, t)
  if ok then return 0
  return 2

/* nc -z host port: is the port open */
::method nc
  use strict arg exec, argv, io
  words = .array~new; scan = .false
  do i = 2 to argv~items
    a = argv[i]
    if a == "-z" | a == "-vz" | a == "-zv" then scan = .true
    else if a == "-v" | a == "-G" | a == "-w" then do; if a \== "-v" then i = i + 1; end
    else if a~left(1) == "-" then return self~refuse(exec, argv, io)
    else words~append(a)
  end
  if \scan | words~items \= 2 then return self~refuse(exec, argv, io)     /* a conversation through nc is not modelled */
  host = self~machine~host; target = words[1]; port = words[2]
  ip = cageResolve(host, target)
  if ip~left(1) == "%" then do; self~err(io, "nc: getaddrinfo: nodename nor servname provided, or not known"); return 1; end
  r = self~machine~tcpProbe(ip, port)
  if r == "OPEN" then do
    names = .directory~new; names[22] = "ssh"; names[80] = "http"; names[443] = "https"; names[389] = "ldap"; names[3306] = "mysql"; names[23] = "telnet"; names[53] = "domain"
    svc = names[port]; if svc == .nil then svc = "*"
    self~err(io, "Connection to" target "port" port "[tcp/" || svc || "] succeeded!"); return 0
  end
  why = "Operation timed out"; if r == "REFUSED" then why = "Connection refused"
  self~err(io, "nc: connectx to" target "port" port "(tcp) failed:" why)
  return 1

/* ------------------------------------------------------------------ AIX network door */
/* The network tools of AIX. ip and ss are not there (ksh: ip:  not found.).
   The texts are from IBM's AIX 7.3 Commands Reference where it shows them
   and from general knowledge where it does not; no AIX was compared. */
::class AixNet public subclass MacNet
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-29"

::method answers
  use strict arg name
  if self~machine~tool(name) \== .nil then return .true
  return wordpos(name, "ping ifconfig host nslookup hostname ssh scp") > 0

::method run
  use strict arg exec, argv, io
  name = argv[1]
  host = self~machine~host
  if self~machine~tool(name) \== .nil then return self~machine~tool(name)~run(self, exec, argv, io)
  select
    when name == "ping" then return self~ping(exec, argv, io)
    when name == "ifconfig" then do
      if argv~items \= 2 | wordpos(argv[2], "-a en0 lo0") = 0 then return self~refuse(exec, argv, io)
      nl = "0a"x; t = ""; pad = copies(" ", 8)
      if argv[2] \== "lo0" then do
        t = "en0: flags=1e084863,480<UP,BROADCAST,NOTRAILERS,RUNNING,SIMPLEX,MULTICAST,GROUPRT,64BIT,CHECKSUM_OFFLOAD(ACTIVE),CHAIN>" || nl
        if host~ipAddress \== "" then t = t || pad || "inet" host~ipAddress "netmask 0x" || self~hexMask "broadcast" self~broadcast || nl
        t = t || pad || " tcp_sendspace 262144 tcp_recvspace 262144 rfc1323 1" || nl
      end
      if argv[2] \== "en0" then t = t || "lo0: flags=e08084b,c0<UP,BROADCAST,LOOPBACK,RUNNING,SIMPLEX,MULTICAST,GROUPRT,64BIT,LARGESEND,CHAIN>" || nl || pad || "inet 127.0.0.1 netmask 0xff000000 broadcast 127.255.255.255" || nl
      self~out(io, t); return 0
    end
    when name == "host" then do
      if argv~items \= 2 then return self~refuse(exec, argv, io)
      ip = cageResolve(host, argv[2])
      if ip~left(1) == "%" then do; self~err(io, "host: 0827-801 Host name" argv[2] "does not exist."); return 1; end
      self~out(io, argv[2] "is" ip); return 0
    end
    when name == "hostname" then do
      if argv~items > 1 then return self~refuse(exec, argv, io)
      self~out(io, host~name~lower); return 0
    end
    otherwise return self~run:super(exec, argv, io)       /* nslookup and ssh: the same tools */
  end

/* ping of AIX: 0 a reply came, 1 none came or the name is unknown */
::method ping
  use strict arg exec, argv, io
  target = ""; i = 2
  do while i <= argv~items
    a = argv[i]
    if a == "-c" | a == "-w" | a == "-i" then do; i = i + 2; iterate; end
    if a~left(1) == "-" then return self~refuse(exec, argv, io)
    target = a; i = i + 1
  end
  if target == "" then do; self~err(io, "usage: ping [-c Count] [-w timeout] host"); return 1; end
  host = self~machine~host
  ip = cageResolve(host, target)
  if ip~left(1) == "%" then do; self~err(io, "0821-062 ping: host name" target "NOT FOUND"); return 1; end
  nl = "0a"x
  ok = host~ping(cageOwn(host, ip))~pos("PING OK") > 0
  t = "PING" target || ": (" || ip || "): 56 data bytes" || nl
  if ok then t = t || "64 bytes from" ip || ": icmp_seq=0 ttl=255 time=0 ms" || nl
  t = t || nl || "---" target "ping statistics ---" || nl
  if ok then t = t || "1 packets transmitted, 1 packets received, 0% packet loss" || nl || "round-trip min/avg/max = 0/0/0 ms" || nl
  else t = t || "1 packets transmitted, 0 packets received, 100% packet loss" || nl
  self~out(io, t)
  if ok then return 0
  return 1

/* ------------------------------------------------------------------ Windows network tools */
/* PsRemoting -- the PowerShell remoting cmdlets as a module of their own (v0.1-dev24): Invoke-Command, Enter-PSSession,
   Exit-PSSession, New-PSSession, Get-PSSession, Remove-PSSession. A CageMachine of kind windows has it through its WinNet.
   A Windows box of another package (a domain controller) can have it too:   itsShell~addModule(.PsRemoting~new(owner))
   The owner is the box that asks. It answers:
     host        its card: name, ipAddress, defaultUser, resolveName(name)
     room        the MachineRoom: byIp(ip), seatAt(ip)
   and it may answer:
     tcpProbe(ip, port)       else the card is asked by the routine cageTcpProbe
     login= and loginName=    for Enter-PSSession; without them Enter-PSSession says that it is not modelled at this box
   The targets ask the owner for owner~host~defaultUser (CageMachine~remoteMay) or what their gate wants to know. */
::class PsRemoting public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-30"

::method init
  expose machine sessions nextSession
  use strict arg machine
  do m over .array~of("HOST", "ROOM")
    if \machine~hasMethod(m) then raise syntax 93.900 array("PsRemoting: the owner must answer" m~lower)
  end
  sessions = .array~new; nextSession = 0

::method owner
  expose machine
  return machine

::method probe
  expose machine
  use strict arg ip, port
  if machine~hasMethod("TCPPROBE") then return machine~tcpProbe(ip, port)
  return cageTcpProbe(machine~host, ip, port)

::method cmdlets; return self~class~cmdlets
::method cmdlets class                     /* the table needs no machine: WinNet reads it before it has one */
  expose table
  if var("TABLE") then return table
  table = .directory~new
  table["enter-pssession"] = "computername credential session id"
  table["exit-pssession"] = ""
  table["invoke-command"] = "computername scriptblock argumentlist credential session filepath asjob hostname throttlelimit inputobject"
  table["new-pssession"] = "computername credential name"
  table["get-pssession"] = "computername name id"
  table["remove-pssession"] = "session id name computername"
  return table

::method natives; return ""

/* ---- PowerShell sessions that stay (New-PSSession). A session has a PowerShell of its own on the other machine, so what one
   block sets the next block of the same session finds, and another session does not. */
::method sessions
  expose sessions
  return sessions

/* the PsObj a person holds in $s */
::method sessionObject
  use strict arg seat
  o = .PsObj~new("pssession")
  o~set("Id", .PsN~new(seat~id)); o~set("Name", seat~name); o~set("ComputerName", seat~label); o~set("ComputerType", "RemoteMachine")
  o~set("State", seat~state); o~set("ConfigurationName", "Microsoft.PowerShell")
  avail = "None"; if seat~state == "Opened" then avail = "Available"
  o~set("Availability", avail)
  o~set("_seat", seat); o~set("_first", .PsTrue); o~set("_last", .PsTrue)
  seat~objects~append(o)                     /* the object a person holds follows the state of the session */
  return o

/* several sessions are shown as one table */
::method sessionTable
  use strict arg list
  do i = 1 to list~items
    list[i]~set("_first", psB(i = 1)); list[i]~set("_last", psB(i = list~items))
  end
  return list

/* the sessions that a cmdlet names: -Session, the pipeline, -Id, -Name, -ComputerName, or a positional value that is a session */
::method sessionsOf
  expose sessions
  use strict arg shell, b, cmdlet
  out = .array~new
  given = b["named"]~at("session")
  if given == .nil then do x over b["pos"]
    if psKind(x) == "obj" then if x~type == "pssession" then do; given = b["pos"]; leave; end
    if psKind(x) == "arr" then do; given = x; leave; end
  end
  if given == .nil, b["input"] \== .nil then given = b["input"]
  if given \== .nil then do
    wrong = cmdlet || ": Cannot bind parameter 'Session'. Cannot convert the value to type System.Management.Automation.Runspaces.PSSession."
    do x over shell~enum(given)
      if psKind(x) \== "obj" then shell~perr(wrong)
      if x~type \== "pssession" then shell~perr(wrong)
      out~append(x~get("_seat"))
    end
    return out
  end
  do s over sessions
    hit = .false
    if b["named"]~hasIndex("id") then do v over shell~enum(b["named"]["id"]); if shell~str(v) = s~id then hit = .true; end
    else if b["named"]~hasIndex("name") then do v over shell~enum(b["named"]["name"]); if shell~str(v)~caselessEquals(s~name) then hit = .true; end
    else if b["named"]~hasIndex("computername") then do v over shell~enum(b["named"]["computername"]); if shell~str(v)~caselessEquals(s~label) then hit = .true; end
    if hit then out~append(s)
  end
  return out

/* is the session still usable? A session whose other machine no longer answers is Broken, as in PowerShell */
::method sessionOpen
  expose machine
  use strict arg shell, b, seat, cmdlet
  if seat~state == "Opened" then do
    if self~probe(seat~host~ipAddress, 5985) \== "OPEN" then seat~become("Broken")
  end
  if seat~state == "Opened" then return .true
  shell~cmdErr(b, "Cannot perform operation because the runspace is not in the 'Opened' state. Current state of the runspace is '" || seat~state || "'.")
  return .false

::method run
  expose machine sessions nextSession
  use strict arg shell, name, b
  select
    when name == "exit-pssession" then return .array~new          /* at a prompt that is not remote it does nothing; in a remote session CageSession takes it */
    when name == "new-pssession" then do
      names = shell~p(b, "computername", 1)
      if names == .nil then shell~nm("New-PSSession without -ComputerName (a session to this machine)")
      out = .array~new
      do one over shell~enum(names)
        target = self~remote(shell, b, one, "New-PSSession")
        if target == .nil then iterate
        if target == machine then shell~nm("New-PSSession to the machine itself")
        nextSession = nextSession + 1
        label = "Runspace" || nextSession; if shell~pc~dialect == "ps51" then label = "Session" || nextSession
        if b["named"]~hasIndex("name") then label = shell~str(b["named"]["name"])
        seat = .PsSessionSeat~new(nextSession, label, shell~str(one), target, machine)
        sessions~append(seat); out~append(self~sessionObject(seat))
      end
      return self~sessionTable(out)
    end
    when name == "get-pssession" then do
      out = .array~new
      if b["named"]~hasIndex("id") | b["named"]~hasIndex("name") | b["named"]~hasIndex("computername") then list = self~sessionsOf(shell, b, "Get-PSSession")
      else list = sessions
      do s over list
        if s~state == "Opened" then if self~probe(s~host~ipAddress, 5985) \== "OPEN" then s~become("Broken")
        out~append(self~sessionObject(s))
      end
      return self~sessionTable(out)
    end
    when name == "remove-pssession" then do
      list = self~sessionsOf(shell, b, "Remove-PSSession")
      do s over list
        s~become("Closed")
        do i = sessions~items to 1 by -1; if sessions[i] == s then sessions~delete(i); end
      end
      return .array~new
    end
    when name == "enter-pssession", (b["named"]~hasIndex("session") | b["named"]~hasIndex("id") | psKind(shell~p(b, "computername", 1)) == "obj") then do
      list = self~sessionsOf(shell, b, "Enter-PSSession")
      if list~items \= 1 then shell~perr("Enter-PSSession: Cannot bind parameter 'Session': exactly one session is needed.")
      seat = list[1]
      if \machine~hasMethod("LOGIN=") then shell~nm("Enter-PSSession at a box that has no session of lines")
      if \self~sessionOpen(shell, b, seat, "Enter-PSSession") then return .array~new
      machine~login = .array~of(.SeatMachine~new(seat, machine), machine~host~defaultUser)
      if machine~hasMethod("LOGINNAME=") then machine~loginName = seat~label
      return .array~new
    end
    when name == "enter-pssession" then do
      target = self~remote(shell, b, shell~p(b, "computername", 1), "Enter-PSSession")
      if target == .nil then return .array~new
      if target == machine then shell~nm("Enter-PSSession to the machine itself")
      if \machine~hasMethod("LOGIN=") then shell~nm("Enter-PSSession at a box that has no session of lines")
      if target~isA(.CageMachine) then do; target~remoteArrive(machine); machine~login = .array~of(target, machine~host~defaultUser); end
      else machine~login = .array~of(.SeatMachine~new(target, machine), machine~host~defaultUser)
      if machine~hasMethod("LOGINNAME=") then machine~loginName = shell~str(shell~p(b, "computername", 1))
      return .array~new
    end
    when name == "invoke-command" then do
      block = b["named"]~at("scriptblock"); names = b["named"]~at("computername")
      do x over b["pos"]
        if psKind(x) == "block" then do; if block == .nil then block = x; end
        else if names == .nil then names = x
      end
      if block == .nil then shell~perr("Invoke-Command: Parameter set cannot be resolved using the specified named parameters.")
      if psKind(block) \== "block" then shell~nm("Invoke-Command -ScriptBlock that is not written as { }")
      do k over .array~of("filepath", "asjob", "hostname", "throttlelimit", "inputobject")
        if b["named"]~hasIndex(k) then shell~nm("Invoke-Command -" || k)
      end
      args = .array~new
      if b["named"]~hasIndex("argumentlist") then args = shell~enum(b["named"]["argumentlist"])
      if b["named"]~hasIndex("session") then do
        /* in sessions that stay: each has its own variables on the other machine */
        b["pos"] = .array~new
        out = .array~new
        do seat over self~sessionsOf(shell, b, "Invoke-Command")
          if \self~sessionOpen(shell, b, seat, "Invoke-Command") then iterate
          got = self~sendBlock(shell, seat, block~stmts, args)
          do y over got[1]
            if psKind(y) == "obj" then y~set("PSComputerName", seat~label)
            out~append(y)
          end
          if got[2] \== "" then shell~fail(got[2]~strip("T", "0a"x))
        end
        return out
      end
      if names == .nil then return shell~invoke(block~stmts, .PsNull, args)        /* no computer: the block runs here */
      out = .array~new
      do one over shell~enum(names)
        target = self~remote(shell, b, one, "Invoke-Command")
        if target == .nil then iterate
        if target == machine then do; do y over shell~invoke(block~stmts, .PsNull, args); out~append(y); end; iterate; end
        got = self~sendBlock(shell, target, block~stmts, args)
        do y over got[1]
          if psKind(y) == "obj" then y~set("PSComputerName", shell~str(one))
          out~append(y)
        end
        if got[2] \== "" then shell~fail(got[2]~strip("T", "0a"x))
      end
      return out
    end
    otherwise shell~nm("the cmdlet" name)
  end

/* the machine of this room that a remoting cmdlet names, after the checks that WinRM makes; .nil after an error was reported.
   The error texts are from general knowledge of Windows PowerShell remoting. */
::method remote
  expose machine
  use strict arg shell, b, name, cmdlet
  if name == .nil then shell~perr(cmdlet || ": Cannot validate argument on parameter 'ComputerName'. The argument is null or empty.")
  name = shell~str(name)
  if b["named"]~hasIndex("credential") then shell~nm(cmdlet "-Credential (passwords are not modelled)")
  if wordpos(name~lower, "localhost . 127.0.0.1" machine~host~name~lower) > 0 then return machine
  host = machine~host
  ip = host~resolveName(name)
  unreachable = "[" || name || "] Connecting to remote server" name "failed with the following error message : WinRM cannot complete the operation. Verify that the specified computer name is valid, that the computer is accessible over the network, and that a firewall exception for the WinRM service is enabled and allows access from this computer."
  if ip~left(1) == "%" then do; shell~cmdErr(b, unreachable); return .nil; end
  if self~probe(ip, 5985) \== "OPEN" then do; shell~cmdErr(b, unreachable); return .nil; end
  target = machine~room~byIp(ip)
  if target == .nil then target = machine~room~seatAt(ip)             /* a box of another package that registered a seat */
  else if target~kind \== "windows" then shell~nm(cmdlet "to a machine that is not Windows")
  if target == .nil then shell~nm(cmdlet "to" name || ": the machine at" ip "answers on port 5985, but it is not a machine of this room and has no remote seat in it")
  if target~hasMethod("REMOTEMAYAS") then no = target~remoteMayAs(machine, name); else no = target~remoteMay(machine)
  if no \== "" then do
    shell~cmdErr(b, "[" || name || "] Connecting to remote server" name "failed with the following error message :" no); return .nil
  end
  return target

/* send a block to a machine or a seat. While it runs there, $using:name reads the variables of the shell that sent it. */
::method sendBlock
  expose machine
  use strict arg shell, target, stmts, args
  was = .local~psUsingShell; .local~psUsingShell = shell
  signal on syntax name back
  got = target~remoteBlock(machine, stmts, args)
  .local~psUsingShell = was
  return got
back:
  .local~psUsingShell = was
  raise propagate

::method display
  use strict arg shell, obj
  nl = "0a"x
  if obj~type == "pssession" then do
    /* one session a table; the columns are those of PowerShell 7 (with Transport) or of Windows PowerShell 5.1 */
    seven = shell~pc~dialect \== "ps51"
    h = " Id Name            "; d = " -- ----            "; r = shell~str(obj~get("Id"))~right(3) obj~get("Name")~left(15) || " "
    if seven then do; h = h || "Transport "; d = d || "--------- "; r = r || "WSMan     "; end
    h = h || "ComputerName    ComputerType    State         ConfigurationName     Availability"
    d = d || "------------    ------------    -----         -----------------     ------------"
    r = r || obj~get("ComputerName")~left(15) "RemoteMachine  " obj~get("State")~left(13) "Microsoft.PowerShell " obj~get("Availability")~right(12)
    s = r || nl
    if psTruthy(obj~get("_first")) then s = nl || h || nl || d || nl || s
    if psTruthy(obj~get("_last")) then s = s || nl
    return s
  end
  return .nil

/* what fetch of LinuxNet needs of its shell, for curl.exe */
::class WinText
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::attribute text
::method init; self~text = ""
::method write; use strict arg t; self~text = self~text || t
::class WinCurlWorld
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method init; expose pc; use strict arg pc
::method world; return self
::method packages; return .nil
::method user; expose pc; return pc~env["USERNAME"]
::method notes; return .array~new
::method effect; expose pc; use strict arg a, b; pc~effect(a b)
::method node; expose pc; use strict arg p; return pc~node(p)
::method openFile
  expose pc
  use strict arg p, append
  if p == "/dev/null" | p~lower == "nul" then return .WinText~new
  if pc~isDir(p) then return p || ": Permission denied"
  return .WinFileSink~new(pc, p)
::class WinFileSink
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::method init; expose pc p; use strict arg pc, p
::method write; expose pc p; use strict arg t; pc~file(p, t)

::class WinNet public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-28"

::method init
  expose machine remoting
  use strict arg machine
  remoting = .nil

/* the remoting cmdlets are a module of their own (PsRemoting), so that a Windows box of another package can have them too.
   It is made when it is first asked for: a subclass may start with no machine (WinNet~new(.nil)) as long as no cmdlet is run,
   as it could before v0.1-dev24. */
::method remoting
  expose remoting machine
  if remoting == .nil then remoting = .PsRemoting~new(machine)
  return remoting

::method sessions
  return self~remoting~sessions

::method machine
  expose machine
  return machine

/* the door is there: WinPC~net is this object. PsShell asks it as a module. */
::method cmdlets
  expose table
  if var("TABLE") then return table
  table = .directory~new
  table["test-connection"] = "targetname computername count delay quiet! tcpport timeoutseconds ipv4! buffersize detailed! traceroute! repeat! mtusize! resolvedestination! source"
  table["test-netconnection"] = "computername port informationlevel"
  table["resolve-dnsname"] = "name type server"
  table["get-netipaddress"] = "addressfamily interfacealias"
  table["get-netadapter"] = "name"
  table["get-netroute"] = "addressfamily"
  table["invoke-webrequest"] = "uri method body headers outfile contenttype useragent timeoutsec maximumredirection usebasicparsing! skiphttperrorcheck! passthru! credential proxy sessionvariable websession"
  table["invoke-restmethod"] = table["invoke-webrequest"]
  do k over .PsRemoting~cmdlets~allIndexes; table[k] = .PsRemoting~cmdlets[k]; end
  t = .PsLocal~cmdlets; do k over t~allIndexes; table[k] = t[k]; end
  t = .CagePsFirewall~cmdlets; do k over t~allIndexes; table[k] = t[k]; end
  return table

/* another module with the same cmdlet comes first: that of a virtual Active Directory knows how to say who asks */
::method yields
  use strict arg low
  return low == "invoke-webrequest" | low == "invoke-restmethod" | low~pos("-localuser") > 0 | low~pos("-localgroup") > 0 | low~pos("-netfirewall") > 0

/* net user and net localgroup, for PsShell~localAccounts */
::method localAccounts
  use strict arg shell, words
  return .PsLocal~new~net(shell, words)

/* Test-Connection: an echo goes over the card; no time is measured, so the latency is 0 */
::method testConnection private
  expose machine
  use strict arg shell, b
  n = b["named"]; host = machine~host; do k over .array~of("detailed", "traceroute", "repeat", "mtusize", "source", "resolvedestination"); if n~hasIndex(k) then shell~nm("Test-Connection -" || k); end
  who = shell~p(b, "targetname", 1); if n~hasIndex("computername") then who = n["computername"]; if who == .nil, b["input"] \== .nil then who = b["input"]; if who == .nil then shell~nm("asking at the keyboard for -TargetName")
  times = 4; if n~hasIndex("count") then times = shell~str(n["count"]); size = 32; if n~hasIndex("buffersize") then size = shell~str(n["buffersize"]); quiet = shell~has(b, "quiet"); out = .array~new
  if machine~world~dialect == "ps51", \quiet then shell~nm("the table of Test-Connection of Windows PowerShell 5.1 (-Quiet is)")
  do t over shell~enum(who)
    t = shell~str(t); ip = cageOwn(host, cageResolve(host, t)); if t~lower == "localhost" then ip = host~ipAddress
    if ip~left(1) == "%" then do; if quiet | n~hasIndex("tcpport") then out~append(.PsFalse); if \quiet then shell~cmdErr(b, "Testing connection to computer '" || t || "' failed: Cannot resolve the target name."); iterate; end
    if n~hasIndex("tcpport") then do; out~append(psB(machine~tcpProbe(ip, shell~str(n["tcpport"])) == "OPEN")); iterate; end
    all = .false
    do k = 1 to times
      ok = host~ping(ip)~pos("PING OK") > 0; if ip == host~ipAddress then ok = .true; if ok then all = .true; if quiet then iterate
      o = .PsObj~new("pingstatus"); o~set("Ping", .PsN~new(k)); o~set("Source", machine~world~env["COMPUTERNAME"]); o~set("Destination", t); at = ip; if t~lower == "localhost" then at = "127.0.0.1"; o~set("Address", at); o~set("DisplayAddress", at); o~set("Latency", .PsN~new(0)); o~set("Status", word("TimedOut Success", 1 + ok)); o~set("BufferSize", .PsN~new(size)); o~set("_first", psB(k = 1)); out~append(o)
    end
    if quiet then out~append(psB(all))
  end
  return out

/* Invoke-WebRequest and Invoke-RestMethod over the card (CageHttpClient). The words of PowerShell 7 were read from 7.4.6 on
   Linux; those that Windows itself says (refused, no such host) and those of 5.1 are from general knowledge. */
::method webRequest
  expose machine
  use strict arg shell, low, b
  named = b["named"]; uri = shell~p(b, "uri", 1); if uri == .nil then shell~nm("asking at the keyboard for -Uri")
  do k over .array~of("credential", "proxy", "sessionvariable", "websession"); if named~hasIndex(k) then shell~nm("-" || k "of" low); end
  old = (machine~world~dialect == "ps51"); url = shell~str(uri); method = "GET"; if named~hasIndex("method") then method = shell~str(named["method"])~upper
  body = ""; type = ""; x = named~at("body")
  if x \== .nil then do
    if psKind(x) == "str" then body = x
    else if psKind(x) == "obj", wordpos(x~type, "hashtable ordered") > 0 then do k over x~keys
      if body \== "" then body = body || "&"; body = body || k || "=" || self~escaped(shell~str(x~get(k)))
    end
    else shell~nm("a -Body of this kind")
    if method == "GET" then shell~nm("-Body with the method GET")
    type = "application/x-www-form-urlencoded"
  end
  if named~hasIndex("contenttype") then type = shell~str(named["contenttype"])
  extra = .array~new; h = named~at("headers"); if h \== .nil then do k over h~keys; extra~append(k || ":" shell~str(h~get(k))); end
  agent = "Mozilla/5.0 (Windows NT 10.0) PowerShell/7.4"; if old then agent = "Mozilla/5.0 (Windows NT) WindowsPowerShell/5.1"; if named~hasIndex("useragent") then agent = shell~str(named["useragent"])
  hops = 0
  do forever
    if url~pos("://") = 0 then url = "http://" || url
    parse var url scheme "://" rest; parse var rest rest "#" .; k = rest~verify("/?", "M"); target = "/"; if k > 0 then do; target = rest~substr(k); rest = rest~left(k - 1); end; if target~left(1) == "?" then target = "/" || target
    if scheme~lower \== "http" then shell~nm(low "with" scheme || "://")
    parse var rest name ":" port; if port == "" then port = 80; if \datatype(port, "W") then shell~perr("Invalid URI: Invalid port specified.")
    at = name; if port \= 80 then at = at || ":" || port
    send = .array~of("Host:" at, "User-Agent:" agent)~~appendAll(extra); if body \== "" | method == "POST" then do; send~append("Content-Type:" type); send~append("Content-Length:" body~length); end
    machine~world~effect("network" url)
    client = .CageHttpClient~new(machine); r = client~request(method, name, port, target~changeStr(" ", "%20"), send, body)
    if r == .nil then select
      when client~why == "name" then do; if old then shell~perr("The remote name could not be resolved: '" || name || "'"); shell~perr("No such host is known. (" || name || ":" || port || ")"); end
      when client~why == "noHttp" then shell~perr("The server returned an invalid or unrecognized response.")
      when client~why == "nobody" then do; if old then shell~perr("Unable to connect to the remote server"); shell~perr("A connection attempt failed because the connected party did not properly respond after a period of time, or established connection failed because connected host has failed to respond. (" || name || ":" || port || ")"); end
      when client~why == "connect" then do; if old then shell~perr("Unable to connect to the remote server"); shell~perr("No connection could be made because the target machine actively refused it. (" || name || ":" || port || ")"); end
      when client~why == "empty" then shell~perr("The response ended prematurely.")
      otherwise shell~nm("waiting for" at || ": it took the request and says nothing. That")
    end
    if r["status"] >= 300, r["status"] < 400, r["fields"]~hasIndex("location") then do
      hops = hops + 1; if hops > 50 then shell~nm("more than 50 redirections")
      to = r["fields"]["location"]; if to~left(1) == "/" then to = "http://" || at || to; url = to
      if method == "POST", r["status"] < 307 then do; method = "GET"; body = ""; end
      iterate
    end
    leave
  end
  if r["status"] >= 400, \shell~has(b, "skiphttperrorcheck") then do
    if old then shell~perr("The remote server returned an error: (" || r["status"] || ")" r["reason"] || ".")
    shell~perr("Response status code does not indicate success:" r["status"] "(" || r["reason"] || ").")
  end
  ct = r["fields"]["content-type"]; if ct == .nil then ct = ""; parse lower var ct kind ";" .; kind = kind~strip
  if named~hasIndex("outfile") then if \shell~mayChange("file", machine~world~norm(shell~str(named["outfile"]))) then shell~perr(b["name"] || ": Access to the path '" || machine~world~norm(shell~str(named["outfile"])) || "' is denied.")
  if named~hasIndex("outfile") then do; machine~world~file(shell~str(named["outfile"]), r["body"]); if \shell~has(b, "passthru") then return .array~new; end
  text = kind~left(5) == "text/" | wordpos(kind, "application/json application/javascript application/xml application/xhtml+xml") > 0 | kind~right(5) == "+json" | kind~right(4) == "+xml" | kind == ""
  if low == "invoke-restmethod" then do
    /* as 7.4.6 does: whatever reads as JSON is JSON, also when it says that it is plain text; a list comes as one thing. XML: no */
    if kind~pos("xml") > 0 | r["body"]~strip~left(1) == "<" then shell~nm("Invoke-RestMethod with an answer in XML or HTML (Invoke-WebRequest and .Content give its text)")
    if \text then shell~nm("Invoke-RestMethod with an answer of the type" kind)
    v = .PsJson~new(shell, old)~parsed(r["body"]); if v == .nil then v = r["body"]
    return .array~of(v)
  end
  names = "200 OK 201 Created 202 Accepted 204 NoContent 400 BadRequest 401 Unauthorized 403 Forbidden 404 NotFound 405 MethodNotAllowed 500 InternalServerError 501 NotImplemented 502 BadGateway 503 ServiceUnavailable"
  k = wordpos(r["status"], names); desc = r["reason"]; if \old, k > 0 then desc = names~word(k + 1)
  o = .PsObj~new("webresponse"); o~set("StatusCode", .PsN~new(r["status"] + 0)); o~set("StatusDescription", desc)
  if text then o~set("Content", r["body"]); else do; a = .array~new; do c over r["body"]~makeArray(""); a~append(.PsN~new(c2d(c))); end; o~set("Content", a); end
  o~set("RawContentLength", .PsN~new(r["body"]~length))
  h = .PsObj~new("hashtable"); do i = 2 to r["head"]~items; parse value r["head"][i] with n ":" v; h~set(n, v~strip); end; o~set("Headers", h)
  return .array~of(o)
::method escaped
  use strict arg t
  out = ""
  do c over t~makeArray(""); if datatype(c, "A") | pos(c, "-_.~") > 0 then out = out || c; else if c == " " then out = out || "+"; else out = out || "%" || c~c2x; end
  return out

/* curl.exe of Windows: the same program as on Linux; the files are those of this machine */
::method curl
  expose machine
  use strict arg shell, words
  argv = .array~of("curl")~~appendAll(words); io = .directory~new; io[1] = .WinText~new; io[2] = .WinText~new
  st = .LinuxNet~new(machine)~fetch(.WinCurlWorld~new(machine~world), argv, io)
  if st == 126 then shell~nm("curl" words~makeString("L", " "))
  if io[2]~text \== "" then shell~said(io[2]~text)
  shell~exitOf(st); t = io[1]~text; if t == "" then return .array~new; if t~right(1) == "0a"x then t = t~left(t~length - 1)
  list = .array~new; do l over t~makeArray("0a"x); list~append(l~strip("T", "0d"x)); end
  return list

::method serviceChanged
  expose machine
  use strict arg name, status
  if machine~host~service(name) \== .nil then ignore = machine~host~setServiceStatus(name, status)

::method natives
  expose machine
  /* and the programs that were put on this machine (machine~addTool), where they answer runNative */
  return "ping ipconfig nslookup hostname netstat curl" machine~toolNames

::method muse
  expose machine museSession
  if \var("MUSESESSION") then museSession = .PowerShellSession~new(machine~host, machine~host~defaultUser, "powershell")
  return museSession

::method lines
  use strict arg text
  return text~makeArray("0a"x)

::method runNative
  expose machine
  use strict arg shell, exe, words
  rest = words~makeString("L", " ")
  host = machine~host
  if machine~tool(exe) \== .nil then return machine~tool(exe)~runNative(shell, words)
  select
    when exe == "hostname" then do; shell~exitOf(0); return .array~of(host~name); end
    when exe == "curl" then return self~curl(shell, words)
    when exe == "netstat" then do
      /* the ports that this machine listens on, TCP only; connections that are open are not listed */
      w = rest~lower
      if wordpos(w, "-an -a -na") = 0 then shell~nm("netstat" rest)
      ports = .array~new
      do k over host~listeners~allIndexes; ports~append(k); end
      list = .array~of("", "Active Connections", "", "  Proto  Local Address          Foreign Address        State")
      do p over ports~sortWith(.NumericComparator~new)
        list~append("  TCP    " || ("0.0.0.0:" || p)~left(23) || "0.0.0.0:0"~left(23) || "LISTENING")
      end
      shell~exitOf(0); return list
    end
    when exe == "ipconfig" then do
      if words~items > 0, words[1]~lower \== "/all" then shell~nm("ipconfig" rest)
      shell~exitOf(0); return self~lines(self~muse~cmdIpconfig(rest))
    end
    when exe == "nslookup" then do
      if words~items \= 1 then shell~nm("nslookup" rest)
      ip = cageResolve(host, words[1])
      head = .array~of("Server:  UnKnown", "Address: " host~dnsServer, "")
      if ip~left(1) == "%" then do
        shell~exitOf(1)
        head~append("*** UnKnown can't find" words[1] || ": Non-existent domain"); return head
      end
      shell~exitOf(0)
      head~append("Non-authoritative answer:"); head~append("Name:   " words[1]); head~append("Address: " ip); head~append("")
      return head
    end
    when exe == "ping" then do
      target = ""; i = 1
      do while i <= words~items
        w = words[i]
        if w~lower == "-n" | w~lower == "-w" | w~lower == "-l" then do; i = i + 2; iterate; end
        if w~left(1) == "-" | w~left(1) == "/" then shell~nm("ping" rest)
        target = w; i = i + 1
      end
      if target == "" then shell~nm("ping with no target")
      if cageResolve(host, target)~left(4) == "127." then -
        text = self~muse~cmdPing(host~ipAddress)~changeStr(host~ipAddress, "127.0.0.1")
      else text = self~muse~cmdPing(target)
      keep = .array~new
      do l over self~lines(text)
        if l~left(1) == "%" then leave          /* the switch's own reasoning: a real ping does not know it */
        if l~pos(":DROP") > 0 | l~pos("DROP ") = 1 then leave
        keep~append(l)
      end
      if text~pos("could not find host") > 0 then shell~exitOf(1)
      else if text~pos("Received = 1") > 0 then shell~exitOf(0)
      else shell~exitOf(1)
      return keep
    end
    otherwise shell~nm("the program" exe)
  end

::method run
  expose machine
  use strict arg shell, name, b
  if .PsRemoting~cmdlets~hasIndex(name) then return self~remoting~run(shell, name, b)
  if name~pos("-localuser") > 0 | name~pos("-localgroup") > 0 then return .PsLocal~new~run(shell, name, b)
  if name~pos("-netfirewall") > 0 then return .CagePsFirewall~new~run(shell, name, b, machine~host)
  host = machine~host
  select
    when name == "invoke-webrequest" | name == "invoke-restmethod" then return self~webRequest(shell, name, b)
    when name == "test-connection" then return self~testConnection(shell, b)
    when name == "test-netconnection" then do
      target = shell~p(b, "computername", 1)
      if target == .nil then target = "internetbeacon.msedge.net"
      target = shell~str(target)
      port = shell~p(b, "port"); brief = .false; if b["named"]~hasIndex("informationlevel") then do; il = shell~str(b["named"]["informationlevel"])~lower; if il == "quiet" then brief = .true; else shell~nm("Test-NetConnection -InformationLevel" il); end
      if brief then do
        ip = cageResolve(host, target); if ip~left(1) == "%" then do; shell~fail("WARNING: Name resolution of" target "failed"); return .array~of(.PsFalse); end
        if port == .nil then return .array~of(psB(host~ping(cageOwn(host, ip))~pos("PING OK") > 0)); ok = machine~tcpProbe(ip, shell~str(port)) == "OPEN"; if \ok then shell~fail("WARNING: TCP connect to (" || ip ":" shell~str(port) || ") failed"); return .array~of(psB(ok))
      end
      o = .PsObj~new("testnetconnection")
      o~set("ComputerName", target)
      ip = cageResolve(host, target)
      if ip~left(1) == "%" then do
        shell~fail("WARNING: Name resolution of" target "failed")
        o~set("RemoteAddress", .PsNull); o~set("InterfaceAlias", "Ethernet"); o~set("SourceAddress", host~ipAddress)
        o~set("PingSucceeded", .PsFalse)
        if port \== .nil then do; o~set("RemotePort", port); o~set("TcpTestSucceeded", .PsFalse); end
        return .array~of(o)
      end
      o~set("RemoteAddress", ip)
      if port \== .nil then o~set("RemotePort", port)
      o~set("InterfaceAlias", "Ethernet"); o~set("SourceAddress", host~ipAddress)
      if port == .nil then do
        o~set("PingSucceeded", psB(host~ping(cageOwn(host, ip))~pos("PING OK") > 0))
        return .array~of(o)
      end
      ok = machine~tcpProbe(ip, shell~str(port)) == "OPEN"
      if \ok then do
        /* as the real cmdlet: when TCP fails it tries a ping and reports both */
        shell~fail("WARNING: TCP connect to (" || ip ":" shell~str(port) || ") failed")
        o~set("PingSucceeded", psB(host~ping(cageOwn(host, ip))~pos("PING OK") > 0))
      end
      o~set("TcpTestSucceeded", psB(ok))
      return .array~of(o)
    end
    when name == "resolve-dnsname" then do
      target = shell~p(b, "name", 1)
      if target == .nil then shell~perr("Cannot bind argument to parameter 'Name' because it is null.")
      target = shell~str(target)
      type = "A"; if b["named"]~hasIndex("type") then type = shell~str(b["named"]["type"])~upper
      if b["named"]~hasIndex("server") then shell~nm("Resolve-DnsName -Server")
      if machine~resolver \== .nil then return self~resolveWith(shell, b, machine~resolver, target, type)
      /* the card asks for an address and nothing else: another type would get the answer to another question */
      if type \== "A" then shell~nm("Resolve-DnsName -Type" type "on a machine without a resolver for record types")
      ip = cageResolve(host, target)
      if ip~left(1) == "%" then do
        shell~cmdErr(b, target ": DNS name does not exist"); return .array~new
      end
      o = .PsObj~new("dnsrecord")
      o~set("Name", target); o~set("Type", "A"); o~set("TTL", .PsN~new(300)); o~set("Section", "Answer"); o~set("IPAddress", ip)
      return .array~of(o)
    end
    when name == "get-netipaddress" then return self~lines(self~muse~cmdNetIpAddress(""))
    when name == "get-netadapter" then return self~lines(self~muse~cmdNetAdapter(""))
    when name == "get-netroute" then return self~lines(self~muse~cmdNetRoute(""))
    otherwise shell~nm("the cmdlet" name)
  end

/* Resolve-DnsName through the machine's resolver, which asks with the type that was named */
::method resolveWith
  use strict arg shell, b, resolver, target, type
  if wordpos(type, "A SRV") = 0 then shell~nm("Resolve-DnsName -Type" type)
  got = resolver~lookup(target, type)
  out = .array~new
  if got~isA(.String) then do
    select
      when got == "NXDOMAIN" then shell~cmdErr(b, target ": DNS name does not exist")
      when got == "NO-DNS" then shell~cmdErr(b, target ": This operation returned because the timeout period expired")
      otherwise shell~cmdErr(b, target ": DNS server failure")
    end
    return out
  end
  if got~items = 0 then do; shell~cmdErr(b, target ": DNS record does not exist"); return out; end
  n = 0
  do line over got
    n = n + 1
    o = .PsObj~new("dnsrecord"); o~set("Name", target); o~set("Type", type); o~set("TTL", .PsN~new(600)); o~set("Section", "Answer")
    if type == "A" then o~set("IPAddress", line~word(1))
    else do
      parse var line pri wt port to .
      if to~right(1) == "." then to = to~left(to~length - 1)
      o~set("NameTarget", to); o~set("Priority", .PsN~new(pri)); o~set("Weight", .PsN~new(wt)); o~set("Port", .PsN~new(port))
      o~set("_first", psB(n = 1)); o~set("_last", psB(n = got~items)); o~set("_width", .PsN~new(max(target~length, 4) + 1))
    end
    out~append(o)
  end
  return out

/* the default display, as the console shows these objects */
::method display
  use strict arg shell, obj
  nl = "0a"x
  if obj~type == "testnetconnection" then do
    t = nl
    do k over obj~keys
      t = t || k~left(16) || " :" shell~str(obj~get(k)) || nl
    end
    return t || nl
  end
  if obj~type == "pssession" then return self~remoting~display(shell, obj)
  if obj~type == "pingstatus" then do          /* the table of PowerShell 7.4.6, read from the real one; the star for silence is general knowledge */
    s = ""; if psTruthy(obj~get("_first")) then s = nl || "   Destination:" obj~get("Destination") || nl || nl || "Ping Source           Address                   Latency BufferSize Status" || nl || "                                                   (ms)        (B)" || nl || "---- ------           -------                   ------- ---------- ------" || nl
    at = obj~get("DisplayAddress"); ms = shell~str(obj~get("Latency")); if obj~get("Status") == "TimedOut" then do; at = "*"; ms = "*"; end
    s = s || shell~str(obj~get("Ping"))~right(4) obj~get("Source")~left(16) at~left(25) ms~right(7) shell~str(obj~get("BufferSize"))~right(10) obj~get("Status") || nl
    return s
  end
  if obj~type == "dnsrecord", obj~get("Type") == "SRV" then do
    /* several records are one table: the first has the heading, the last the empty line */
    name = obj~get("Name"); w = max(name~length, 4) + 1; s = ""
    if psTruthy(obj~get("_first")) then s = nl || "Name"~left(w) "Type   TTL   Section    NameTarget                     Priority Weight Port" || nl || -
      "----"~left(w) "----   ---   -------    ----------                     -------- ------ ----" || nl
    s = s || name~left(w) "SRV    " || shell~str(obj~get("TTL"))~left(5) "Answer     " || obj~get("NameTarget")~left(30) shell~str(obj~get("Priority"))~left(8) shell~str(obj~get("Weight"))~left(6) shell~str(obj~get("Port")) || nl
    if psTruthy(obj~get("_last")) then s = s || nl
    return s
  end
  if obj~type == "dnsrecord" then do
    name = obj~get("Name"); w = max(name~length, 4) + 1
    return nl || "Name"~left(w) "Type   TTL   Section    IPAddress" || nl || -
      "----"~left(w) "----   ---   -------    ---------" || nl || -
      name~left(w) obj~get("Type")~left(6) shell~str(obj~get("TTL"))~left(5) obj~get("Section")~left(10) obj~get("IPAddress") || nl || nl
  end
  return .nil

::method text
  use strict arg shell, obj
  return .nil
