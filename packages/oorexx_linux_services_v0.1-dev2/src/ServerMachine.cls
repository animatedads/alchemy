/* ServerMachine.cls -- a virtual Linux server on a card of the virtual switch.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 1 January 2027.
 * It is a CageMachine of oorexx_steel_cage_machines whose world is a LinuxServer of this package. That package is not changed:
 * the room gets one more kind of machine, room~server(card, words).
 *   words: "openSUSE Leap 15.6. Nice pam ssh apache. Naughty docker comma."    (words without Nice: pam ssh sudo cron)
 * The ports of the card follow the services: a web server that does not start refuses the connection. Who comes in by ssh must get
 * past sshd_config and PAM.
 */
ignore = .ServerMachine~joinRoom
::requires "CageMachine.cls"
::requires "LinuxLab.cls"

::class ServerMachine subclass CageMachine public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute server
::method joinRoom class          /* the method is made with this package's names, so that it finds ServerMachine */
  .MachineRoom~define("SERVER", .Method~new("SERVER", .array~of("use arg host, words = 'Debian 12.'", "return .ServerMachine~into(self, host, words)"), .context~package))
  return .true
::method into class
  use strict arg room, host, words
  m = self~new(room, host, words); room~machines~append(m)
  return m

::method init
  expose server
  use strict arg room, host, words
  server = .nil
  low = words~lower; distro = "debian12"; context = "Debian 12 with bash."
  if low~pos("suse") > 0 | low~pos("leap") > 0 then distro = "leap156"; if low~pos("ubuntu") > 0 then distro = "ubuntu2404"; if low~pos("rocky") > 0 | low~pos("red hat") > 0 then distro = "rocky9"
  context = .LinuxServer~contextOf(distro)
  self~init:super(room, host, "linux", context)
  w = self~world; who = host~defaultUser
  server = .LinuxServer~new(distro, w)
  if server~userLine(who) == "", who \== "root" then do
    server~addUser(who, 1001, "correct horse")
    g = server~adminGroup; if g \== "" then server~addToGroup(g, who)
  end
  nice = .array~new; naughty = .array~new
  do s over words~makeArray(".")
    s = s~strip~space(1); k = s~word(1)~lower
    if k == "nice" then do n over s~subWord(2)~lower~makeArray(" "); nice~append(n); end
    if k == "naughty" then naughty~append(s~subWord(2)~lower)
  end
  if nice~items = 0 then nice = .array~of("pam", "ssh", "sudo", "cron")
  do f over naughty; if \nice~hasItem(f~word(1)) then nice~append(f~word(1)); end
  do c over .Subsystem~all; if nice~hasItem(c~name) then do; nice~removeItem(c~name); ignore = server~add(c~name); end; end
  if nice~items > 0 then raise syntax 93.900 array("ServerMachine:" host~name || ": no subsystem" nice[1])
  server~watcher = self; server~begin
  do f over naughty
    if f~words < 2 then do; list = .LinuxFault~for(f, distro); if list~items = 0 then raise syntax 93.900 array("ServerMachine: no fault for" f "on" distro); x = list[1]; end
    else x = .LinuxFault~named(f~translate(".", " "))
    if x == .nil then raise syntax 93.900 array("ServerMachine: no fault" f)
    ignore = server~runScript("/root/maintenance.sh", "#!/bin/bash" || "0a"x || x~body)
  end
  self~unitsChanged
  w~user = "root"; self~becomeUser(who)

/* the card shows which services listen */
::method unitsChanged
  expose server
  if server == .nil then return
  h = self~host
  want = .directory~new
  if server~unitRunning("ssh.service") | server~unitRunning("sshd.service") then want["ssh"] = 22
  a = server~subsystems~at("apache")
  if a \== .nil then if server~unitRunning(a~units) then do; a~load; do f over a~found; if f[1] == "listen" then do; p = f[2]~word(1); p = p~substr(p~lastPos(":") + 1); want["apache2-" || p] = p; end; end; end
  if server~subsystems~hasIndex("bind"), server~unitRunning("named.service") then want["named"] = 53
  m = server~subsystems~at("mysql")
  if m \== .nil then if server~unitRunning(m~units) then do
    m~load; port = 3306; open = .true
    do x over m~settings; if x[1] == "bind_address" then open = (wordPos(x[2], "127.0.0.1 localhost ::1") = 0); if x[1] == "port" then port = x[2]; end
    if open then want["mysqld"] = port
  end
  d = server~subsystems~at("docker")
  if d \== .nil then if server~unitRunning("docker.service") then do f over d~check
    if f~id == "docker.open-socket" then do; parse value f~text with "tcp://" . ":" p .; want["dockerd"] = p; end
  end
  do n over .array~of("ssh", "systemd-resolved", "nginx", "named", "mysqld", "dockerd"); if \want~hasIndex(n), h~service(n) \== .nil then ignore = h~setServiceStatus(n, "inactive"); end
  do n over h~services~allIndexes; if n~left(8) == "apache2-", \want~hasIndex(n) then ignore = h~setServiceStatus(n, "inactive"); end
  do n over want~allIndexes
    if h~service(n) == .nil then ignore = h~addService(n, n, "active", want[n]); else ignore = h~setServiceStatus(n, "active")
  end

/* somebody comes in by ssh: sshd_config and PAM have the word */
::method hasUser
  expose server
  use strict arg user
  if server~userLine(user) == "" then return .false
  s = server~subsystems~at("ssh")
  if s \== .nil then do; s~load; if s~may(user) \== "" then return .false; end
  if server~subsystems~hasIndex("pam") then return .PamLogin~try(server, "sshd", user, server~passwords~at(user))["ok"]
  return .true

::method run
  expose server
  use strict arg line, user = ""
  if user \== "" then self~becomeUser(user)
  /* for the bench, not for the machine: the faults with their routes, and the history of a file */
  if line == "!report" | line~left(9) == "!history " then do
    r = .ShellResult~new; r~err = ""; r~status = 0; r~effects = self~world~effects; r~world = self~world
    if line == "!report" then r~out = server~report("", .false); else r~out = server~history(line~substr(10)~strip)
    return r
  end
  r = server~run(line, self~world~user)
  return r
