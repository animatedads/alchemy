/* ShellDistros.cls -- distributions for SLAM's virtual computer, and the
 * package managers that check real package data.
 * Architecture: Tom Dyer (a system is a file-system layout plus its
 *   command classes; feed the virtual package managers the actual package
 *   names and dependency lists so they can check them).
 * Facts per distribution: Gemini's comparison tables (systems, layouts,
 *   /etc, /var, logging, firewall, Python, GCC), given by Tom on 2026-12-21.
 *   Versions come from each distribution's own package index.
 * Coding: Claude (Opus 5.5), 2026-12-21.
 *
 * Each package manager works on the world's VirtualPackageDb: install
 * resolves the real dependency tree (or fails as the tool fails), remove
 * checks what depends on the package, queries answer from the catalogue.
 * Without a catalogue (SLAM_PKGDB not set) the managers still classify
 * and record what they were asked to do.
 */
::requires "ShellSystems.cls"
::requires "ShellPackages.cls"

/* ------------------------------------------------------------------ layouts */
::class VirtualFsLayoutUbuntu subclass VirtualFsLayoutDebian public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant osName "Ubuntu 24.04 LTS (Noble Numbat)"
::method dirs
  d = self~dirs:super
  do x over .array~of("/etc/netplan", "/snap", "/var/lib/snapd", "/etc/ufw", "/etc/cloud", "/var/log/apt")
    d~append(x)
  end
  return d
::method files
  f = self~files:super
  f~remove("/etc/debian_version")
  f["/etc/os-release"] = 'PRETTY_NAME="Ubuntu 24.04 LTS"' || "0a"x || "ID=ubuntu" || "0a"x || "ID_LIKE=debian" || "0a"x
  f["/etc/lsb-release"] = "DISTRIB_ID=Ubuntu" || "0a"x || "DISTRIB_RELEASE=24.04" || "0a"x
  f["/etc/netplan/50-cloud-init.yaml"] = "network:" || "0a"x || "  version: 2" || "0a"x
  return f

::class VirtualFsLayoutTumbleweed subclass VirtualFsLayoutSUSE public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant osName "openSUSE Tumbleweed"
::method files
  f = self~files:super
  f["/etc/os-release"] = 'PRETTY_NAME="openSUSE Tumbleweed"' || "0a"x || 'ID="opensuse-tumbleweed"' || "0a"x
  return f

::class VirtualFsLayoutFedora subclass VirtualFsLayout public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant osName "Fedora Linux 43"
::method dirs
  d = self~dirs:super
  do x over .array~of("/etc/dnf", "/etc/selinux", "/etc/sysconfig", "/var/lib/rpm", "/var/lib/dnf", "/var/cache/libdnf5", "/etc/firewalld", "/etc/firewalld/zones", "/etc/NetworkManager/system-connections")
    d~append(x)
  end
  return d
::method files
  f = self~files:super
  f["/etc/os-release"] = 'PRETTY_NAME="Fedora Linux 43"' || "0a"x || "ID=fedora" || "0a"x
  f["/etc/fedora-release"] = "Fedora release 43" || "0a"x
  f["/etc/selinux/config"] = "SELINUX=enforcing" || "0a"x || "SELINUXTYPE=targeted" || "0a"x
  return f

::class VirtualFsLayoutArch subclass VirtualFsLayout public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant osName "Arch Linux"
::method dirs
  d = self~dirs:super
  do x over .array~of("/etc/pacman.d", "/var/lib/pacman", "/var/cache/pacman/pkg")
    d~append(x)
  end
  return d
::method files
  f = self~files:super
  f["/etc/os-release"] = 'NAME="Arch Linux"' || "0a"x || "ID=arch" || "0a"x
  f["/etc/arch-release"] = ""
  f["/etc/pacman.conf"] = "[core]" || "0a"x || "Include = /etc/pacman.d/mirrorlist" || "0a"x || "[extra]" || "0a"x || "Include = /etc/pacman.d/mirrorlist" || "0a"x
  return f

/* ------------------------------------------------------------------ systems */
::class Ubuntu subclass Debian public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant name "Ubuntu"
::constant firewallTool "ufw"
::constant catalogueFile "ubuntu_noble.pkgdb"
::method layoutClass
  return .VirtualFsLayoutUbuntu
::method platform
  t = self~platform:super
  t~append(.array~of("snap", .CmdSnap)); t~append(.array~of("ufw", .CmdUfw))
  t~append(.array~of("netplan", .CmdNetplan)); t~append(.array~of("aa-status", .CmdAaStatus))
  return t
::method basePackages
  return "bash coreutils dpkg apt systemd grep sed mawk findutils python3 snapd"

::class Tumbleweed subclass SUSE public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant name "Tumbleweed"
::constant catalogueFile "tumbleweed.pkgdb"

::class Fedora subclass ShellSystem public
::method builtinFiles
  return self~builtinFiles:super "alias bg cd command fc fg getopts hash jobs read type ulimit umask unalias wait"
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant name "Fedora"
::constant firewallTool "firewall-cmd"
::constant catalogueFile "fedora43.pkgdb"
::constant pythonBare 1
::method layoutClass
  return .VirtualFsLayoutFedora
::method platform
  t = .array~new
  t~append(.array~of("dnf", .CmdDnf)); t~append(.array~of("dnf5", .CmdDnf))
  t~append(.array~of("rpm", .CmdRpm)); t~append(.array~of("firewall-cmd", .CmdFirewallCmd))
  t~append(.array~of("getenforce", .CmdGetenforce)); t~append(.array~of("sestatus", .CmdGetenforce))
  t~append(.array~of("setenforce", .CmdSetenforce)); t~append(.array~of("restorecon", .CmdRestorecon))
  return t
::method basePackages
  return "bash coreutils rpm dnf5 systemd grep sed gawk findutils python3"

::class Arch subclass ShellSystem public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant name "Arch"
::constant firewallTool "nft"
::constant catalogueFile "arch.pkgdb"
::constant pythonBare 1
::method layoutClass
  return .VirtualFsLayoutArch
::method platform
  t = .array~new
  t~append(.array~of("pacman", .CmdPacman)); t~append(.array~of("nft", .CmdNft))
  return t
::method basePackages
  return "bash coreutils pacman systemd grep sed gawk findutils python"

/* ------------------------------------------------------------------ choosing a system */
::class Distros public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"

::method for class
  use strict arg distro
  select
    when distro == "debian" then s = .Debian~new
    when distro == "ubuntu" then s = .Ubuntu~new
    when distro == "suse" then s = .SUSE~new
    when distro == "tumbleweed" then s = .Tumbleweed~new
    when distro == "fedora" then s = .Fedora~new
    when distro == "arch" then s = .Arch~new
    otherwise s = .ShellSystem~new
  end
  /* toolchains every system has; the bare python only where the system has it */
  s~commands["python3"] = .CmdPython; s~commands["pip3"] = .CmdPip; s~commands["pip"] = .CmdPip
  s~commands["gcc"] = .CmdGcc; s~commands["cc"] = .CmdGcc
  if s~pythonBare then s~commands["python"] = .CmdPython
  return s

::method all class
  return .array~of(self~for("debian"), self~for("ubuntu"), self~for("suse"), self~for("fedora"), self~for("arch"))

/* does a system's name, as a request says it ("SUSE", "openSUSE Leap",
   "bookworm", "Bash"), name this system? */
::method isThisSystem class
  use strict arg system, sysname
  low = " " || sysname~lower~translate("  ", ",.") || " "
  aliases = .directory~new
  aliases["linux"] = ""
  aliases["Debian"] = "debian bookworm"
  aliases["Ubuntu"] = "ubuntu noble jammy"
  aliases["SUSE"] = "suse opensuse leap sles"
  aliases["Tumbleweed"] = "suse opensuse tumbleweed"
  aliases["Fedora"] = "fedora rhel"
  aliases["Arch"] = "arch"
  mine = "bash linux gnu" aliases~at(system~name)~string
  do w over low~space(1)~makeArray(" ")
    if wordpos(w, mine) > 0 then return .true
  end
  return .false

/* a command this system lacks, but another system has: that system's name */
::method foreignOwner class
  use strict arg system, command
  if system~commands~hasIndex(command) then return ""
  do sys over self~all
    if sys~name == system~name then iterate
    if sys~commands~hasIndex(command) then do
      if sys~name == "Ubuntu" then return "Debian"
      return sys~name
    end
  end
  return ""

::class Debian subclass ShellSystem public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant name "Debian"
::constant firewallTool "nft"
::constant catalogueFile "debian_bookworm.pkgdb"
::method layoutClass
  return .VirtualFsLayoutDebian
::method platform
  t = .array~new
  t~append(.array~of("apt-get", .CmdAptGet)); t~append(.array~of("apt", .CmdApt))
  t~append(.array~of("apt-cache", .CmdAptCache)); t~append(.array~of("dpkg", .CmdDpkg))
  t~append(.array~of("update-alternatives", .CmdUpdateAlternatives))
  t~append(.array~of("nft", .CmdNft))
  return t
::method basePackages
  return "bash coreutils dpkg apt systemd grep sed mawk findutils python3"

::class SUSE subclass ShellSystem public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant name "SUSE"
::constant firewallTool "firewall-cmd"
::constant catalogueFile "leap156.pkgdb"
::method layoutClass
  return .VirtualFsLayoutSUSE
::method platform
  t = .array~new
  t~append(.array~of("zypper", .CmdZypper)); t~append(.array~of("rpm", .CmdRpm))
  t~append(.array~of("snapper", .CmdSnapper))
  t~append(.array~of("firewall-cmd", .CmdFirewallCmd)); t~append(.array~of("aa-status", .CmdAaStatus))
  return t
::method basePackages
  return "bash coreutils rpm zypper systemd grep sed gawk findutils python3"

/* ------------------------------------------------------------------ package managers */
/* shared: the world's package db, and the messages every manager needs */
::class DbPackageCommand subclass PackageCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::method db
  use strict arg exec
  return exec~world~packages

::method hasCatalogue
  use strict arg exec
  db = exec~world~packages
  if db == .nil then return .false
  return db~catalogue \== .nil

/* without a catalogue nothing can be answered or changed */
::method noData
  use strict arg exec, argv, io, r
  if self~stubbed(exec, argv, "data") then do
    self~out(io, argv[1] r["verb"] r["ops"]~makeString("L", " ") || "0a"x); return 0
  end
  return self~notModelled(exec, argv, io, "data")

/* install: returns Array (plan) or String (why not) */
::method planFor
  use strict arg exec, names
  db = self~db(exec)
  plan = .array~new; seen = .set~new
  do n over names
    p = db~installPlan(n)
    if p~isA(.String) then return p
    do x over p
      if seen~hasIndex(x) then iterate
      seen~put(x); plan~append(x)
    end
  end
  return plan

::method install
  use strict arg exec, plan
  db = self~db(exec)
  do x over plan; db~installed[x] = db~catalogue~version(x); end
  self~told(exec)

/* a machine with a network card: a package may bring a server (nginx) */
::method told
  use strict arg exec
  net = exec~world~net
  if net \== .nil then if net~hasMethod("PACKAGESCHANGED") then net~packagesChanged(exec)

/* what removing n takes with it (n and everything installed that needs it) */
::method removal
  use strict arg exec, n
  db = self~db(exec)
  out = .array~of(n); seen = .set~new; seen~put(n)
  k = 1
  do while k <= out~items
    do d over db~dependents(out[k])
      if seen~hasIndex(d) then iterate
      seen~put(d); out~append(d)
    end
    k = k + 1
  end
  return out

::method uninstall
  use strict arg exec, names
  db = self~db(exec)
  do x over names; db~installed~remove(x); end
  self~told(exec)

/* the operands that are package names */
::method names
  use strict arg r, verb
  out = .array~new
  do x over r["ops"]
    if x == verb | x~left(1) == "-" then iterate
    out~append(x)
  end
  return out

::class CmdAptGet subclass DbPackageCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant verbs "update=modify upgrade=modify dist-upgrade=modify install=modify remove=modify purge=modify autoremove=modify clean=modify"
::constant can "refresh_repos=apt-get+update install_pkg=apt-get+install+PKG remove_pkg=apt-get+remove+PKG purge_pkg=apt-get+purge+PKG"
::method act
  use strict arg exec, argv, io, r
  verb = r["verb"]
  if \self~hasCatalogue(exec) then return self~noData(exec, argv, io, r)
  db = self~db(exec)
  names = self~names(r, verb)
  select
    when verb == "update" then do; self~out(io, "Reading package lists... Done" || "0a"x); return 0; end
    when verb == "install" then do
      if names~items = 0 then return 0
      do n over names
        if \db~catalogue~has(n), db~catalogue~providers(n)~items = 0 then do
          self~err(io, "E: Unable to locate package" n); return 100
        end
      end
      plan = self~planFor(exec, names)
      if plan~isA(.String) then do
        self~err(io, "E: Unable to correct problems, you have held broken packages. (" || plan || ")"); return 100
      end
      if plan~items = 0 then do
        do n over names; self~out(io, n "is already the newest version (" || db~catalogue~version(n) || ")." || "0a"x); end
        return 0
      end
      self~out(io, "The following NEW packages will be installed:" || "0a"x || "  " || plan~makeString("L", " ") || "0a"x || "0 upgraded," plan~items "newly installed, 0 to remove and 0 not upgraded." || "0a"x)
      self~install(exec, plan)
      return 0
    end
    when verb == "remove" | verb == "purge" then do
      st = 0
      do n over names
        if \db~isInstalled(n) then do
          if \db~catalogue~has(n) then do; self~err(io, "E: Unable to locate package" n); return 100; end
          self~out(io, "Package '" || n || "' is not installed, so not removed" || "0a"x); iterate
        end
        gone = self~removal(exec, n)
        self~out(io, "The following packages will be REMOVED:" || "0a"x || "  " || gone~makeString("L", " ") || "0a"x)
        self~uninstall(exec, gone)
      end
      return st
    end
    otherwise return 0
  end

::class CmdApt subclass CmdAptGet public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant verbs "show=read list=read search=read policy=read update=modify upgrade=modify install=modify remove=modify purge=modify autoremove=modify"
::constant can ""
::method act
  use strict arg exec, argv, io, r
  verb = r["verb"]
  if wordpos(verb, "show search policy") > 0 then return .CmdAptCache~new~act(exec, argv, io, r)
  if verb == "list" then do
    db = self~db(exec)
    if \self~hasCatalogue(exec) then do
      if self~stubbed(exec, argv, "data") then return 0
      return self~notModelled(exec, argv, io, "data")
    end
    do n over db~installed~allIndexes~sort; self~out(io, n || "/now" db~installed[n] "amd64 [installed]" || "0a"x); end
    return 0
  end
  return self~act:super(exec, argv, io, r)

::class CmdAptCache subclass DbPackageCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant verbs "show=read policy=read search=read depends=read rdepends=read showpkg=read"
::constant can "query_pkg=apt-cache+show+PKG search_pkg=apt-cache+search+PKG pkg_policy=apt-cache+policy+PKG"
::method act
  use strict arg exec, argv, io, r
  verb = r["verb"]
  if \self~hasCatalogue(exec) then return self~noData(exec, argv, io, r)
  db = self~db(exec); c = db~catalogue
  names = self~names(r, verb)
  select
    when verb == "show" then do
      st = 0
      do n over names
        if \c~has(n) then do; self~err(io, "E: No packages found"); st = 100; iterate; end
        self~out(io, "Package:" n || "0a"x || "Version:" c~version(n) || "0a"x || "Depends:" c~depends(n)~makeString("L", ", ") || "0a"x || "Description:" c~summary(n) || "0a"x || "0a"x)
      end
      return st
    end
    when verb == "policy" then do
      do n over names
        inst = "(none)"; if db~isInstalled(n) then inst = db~installed[n]
        cand = "(none)"; if c~has(n) then cand = c~version(n)
        self~out(io, n || ":" || "0a"x || "  Installed:" inst || "0a"x || "  Candidate:" cand || "0a"x)
      end
      return 0
    end
    when verb == "search" then do
      do n over names
        do hit over c~search(n)~sort; self~out(io, hit "-" c~summary(hit) || "0a"x); end
      end
      return 0
    end
    when verb == "depends" then do
      do n over names
        if \c~has(n) then do; self~err(io, "E: No packages found"); return 100; end
        self~out(io, n || "0a"x)
        do d over c~depends(n); self~out(io, "  Depends:" d || "0a"x); end
      end
      return 0
    end
    otherwise return 0
  end

::class CmdDpkg subclass DbPackageCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant verbs "-s=read --status=read -L=read --listfiles=read -l=read --list=read -S=read --search=read -r=modify --remove=modify -P=modify --purge=modify -i=modify --install=modify --configure=modify"
::constant can "pkg_installed=dpkg+-s+PKG pkg_files=dpkg+-L+PKG list_installed=dpkg+-l"
::method act
  use strict arg exec, argv, io, r
  verb = r["verb"]
  if \self~hasCatalogue(exec) then return self~noData(exec, argv, io, r)
  db = self~db(exec); c = db~catalogue
  names = self~names(r, verb)
  select
    when verb == "-s" | verb == "--status" then do
      st = 0
      do n over names
        if \db~isInstalled(n) then do
          self~err(io, "dpkg-query: package '" || n || "' is not installed and no information is available"); st = 1; iterate
        end
        self~out(io, "Package:" n || "0a"x || "Status: install ok installed" || "0a"x || "Version:" db~installed[n] || "0a"x)
      end
      return st
    end
    when verb == "-L" | verb == "--listfiles" then do
      st = 0
      do n over names
        if \db~isInstalled(n) then do; self~err(io, "dpkg-query: package '" || n || "' is not installed"); st = 1; iterate; end
        self~out(io, "/." || "0a"x || "/usr/share/doc/" || n || "0a"x)
        do f over c~files(n); self~out(io, f || "0a"x); end
      end
      return st
    end
    when verb == "-l" | verb == "--list" then do
      do n over db~installed~allIndexes~sort; self~out(io, "ii " n db~installed[n] "amd64" || "0a"x); end
      return 0
    end
    when verb == "-S" | verb == "--search" then do
      do n over names
        hit = ""
        do p over c~providers(n)
          if db~isInstalled(p) then do; hit = p; leave; end
        end
        if hit == "" then do; self~err(io, "dpkg-query: no path found matching pattern" n); return 1; end
        self~out(io, hit || ":" n || "0a"x)
      end
      return 0
    end
    when verb == "-r" | verb == "--remove" | verb == "-P" | verb == "--purge" then do
      do n over names
        if \db~isInstalled(n) then do; self~out(io, "dpkg: warning: ignoring request to remove" n "which isn't installed" || "0a"x); iterate; end
        deps = db~dependents(n)
        if deps~items > 0 then do
          self~err(io, "dpkg: dependency problems prevent removal of" n || ":" || "0a"x || " " || deps[1] "depends on" n || ".")
          return 1
        end
        self~uninstall(exec, .array~of(n))
      end
      return 0
    end
    otherwise return 0
  end

::class CmdZypper subclass DbPackageCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant verbs "lr=read repos=read info=read if=read search=read se=read packages=read pa=read patches=read list-updates=read lu=read refresh=modify ref=modify install=modify in=modify remove=modify rm=modify update=modify up=modify dist-upgrade=modify dup=modify addrepo=modify ar=modify"
::constant can "list_repos=zypper+lr query_pkg=zypper+info+PKG search_pkg=zypper+search+PKG refresh_repos=zypper+refresh install_pkg=zypper+install+PKG remove_pkg=zypper+remove+PKG"
::method act
  use strict arg exec, argv, io, r
  verb = r["verb"]
  if \self~hasCatalogue(exec) then return self~noData(exec, argv, io, r)
  db = self~db(exec); c = db~catalogue
  names = self~names(r, verb)
  select
    when verb == "lr" | verb == "repos" then do
      self~out(io, "# | Alias    | Name           | Enabled | GPG Check | Refresh" || "0a"x || "1 | repo-oss | Main Repository | Yes     | (r ) Yes  | Yes" || "0a"x)
      return 0
    end
    when verb == "refresh" | verb == "ref" then do; self~out(io, "All repositories have been refreshed." || "0a"x); return 0; end
    when verb == "info" | verb == "if" then do
      do n over names
        if \c~has(n) then do; self~out(io, "package '" || n || "' not found." || "0a"x); iterate; end
        inst = "No"; if db~isInstalled(n) then inst = "Yes"
        self~out(io, "Name           :" n || "0a"x || "Version        :" c~version(n) || "0a"x || "Installed      :" inst || "0a"x || "Summary        :" c~summary(n) || "0a"x)
      end
      return 0
    end
    when verb == "search" | verb == "se" then do
      any = .false
      do n over names
        do hit over c~search(n)~sort
          any = .true
          mark = " "; if db~isInstalled(hit) then mark = "i"
          self~out(io, mark "|" hit "|" c~summary(hit) "| package" || "0a"x)
        end
      end
      if \any then do; self~out(io, "No matching items found." || "0a"x); return 104; end
      return 0
    end
    when verb == "install" | verb == "in" then do
      do n over names
        if \c~has(n), c~providers(n)~items = 0 then do
          self~err(io, "'" || n || "' not found in package names. Trying capabilities." || "0a"x || "No provider of '" || n || "' found."); return 104
        end
      end
      plan = self~planFor(exec, names)
      if plan~isA(.String) then do; self~err(io, "Problem: " || plan); return 4; end
      if plan~items = 0 then do; self~out(io, "Nothing to do." || "0a"x); return 0; end
      self~out(io, "The following" plan~items "NEW packages are going to be installed:" || "0a"x || "  " || plan~makeString("L", " ") || "0a"x)
      self~install(exec, plan)
      return 0
    end
    when verb == "remove" | verb == "rm" then do
      do n over names
        if \db~isInstalled(n) then do
          self~err(io, "'" || n || "' not found in package names. Trying capabilities." || "0a"x || "No provider of '" || n || "' found."); return 104
        end
        gone = self~removal(exec, n)
        self~out(io, "The following" gone~items "packages are going to be REMOVED:" || "0a"x || "  " || gone~makeString("L", " ") || "0a"x)
        self~uninstall(exec, gone)
      end
      return 0
    end
    otherwise return 0
  end

::class CmdRpm subclass DbPackageCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant verbs "-q=read -qa=read -ql=read -qi=read -qf=read -V=read -e=modify -i=modify -U=modify -F=modify"
::constant can "pkg_installed=rpm+-q+PKG pkg_files=rpm+-ql+PKG pkg_verify=rpm+-V+PKG list_installed=rpm+-qa"
::method act
  use strict arg exec, argv, io, r
  verb = r["verb"]
  if \self~hasCatalogue(exec) then return self~noData(exec, argv, io, r)
  db = self~db(exec); c = db~catalogue
  flags = ""
  do a over argv
    if a~left(1) == "-", a~left(2) \== "--" then flags = flags || a~substr(2)
  end
  names = self~names(r, verb)
  if flags~pos("e") > 0 then do
    do n over names
      if \db~isInstalled(n) then do; self~err(io, "error: package" n "is not installed"); return 1; end
      deps = db~dependents(n)
      if deps~items > 0 then do
        self~err(io, "error: Failed dependencies:" || "0a"x || "09"x || n "is needed by (installed)" deps[1])
        return 1
      end
      self~uninstall(exec, .array~of(n))
    end
    return 0
  end
  if flags~pos("i") > 0 & flags~pos("q") = 0 | flags~pos("U") > 0 then do
    do n over names; self~err(io, "error: open of" n "failed: No such file or directory"); end
    return 1
  end
  if flags~pos("q") > 0 then do
    if flags~pos("a") > 0 then do
      do n over db~installed~allIndexes~sort; self~out(io, n || "-" || db~installed[n] || "0a"x); end
      return 0
    end
    st = 0
    do n over names
      if flags~pos("f") > 0 then do
        owner = ""
        do p over c~providers(n)
          if db~isInstalled(p) then do; owner = p; leave; end
        end
        if owner == "" then do; self~out(io, "file" n "is not owned by any package" || "0a"x); st = 1; end
        else self~out(io, owner || "-" || db~installed[owner] || "0a"x)
        iterate
      end
      if \db~isInstalled(n) then do; self~out(io, "package" n "is not installed" || "0a"x); st = 1; iterate; end
      select
        when flags~pos("l") > 0 then do
          fs = c~files(n)
          if fs~items = 0 then self~out(io, "(contains no files)" || "0a"x)
          do f over fs; self~out(io, f || "0a"x); end
        end
        when flags~pos("i") > 0 then self~out(io, "Name        :" n || "0a"x || "Version     :" db~installed[n] || "0a"x || "Summary     :" c~summary(n) || "0a"x)
        otherwise self~out(io, n || "-" || db~installed[n] || ".x86_64" || "0a"x)
      end
    end
    return st
  end
  return 0

::class CmdDnf subclass DbPackageCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant verbs "install=modify remove=modify erase=modify upgrade=modify update=modify info=read search=read list=read repolist=read provides=read whatprovides=read makecache=modify check-update=read"
::constant can "install_pkg=dnf+install+PKG remove_pkg=dnf+remove+PKG query_pkg=dnf+info+PKG search_pkg=dnf+search+PKG list_repos=dnf+repolist refresh_repos=dnf+makecache"
::method act
  use strict arg exec, argv, io, r
  verb = r["verb"]
  if \self~hasCatalogue(exec) then return self~noData(exec, argv, io, r)
  db = self~db(exec); c = db~catalogue
  names = self~names(r, verb)
  select
    when verb == "repolist" then do; self~out(io, "repo id    repo name" || "0a"x || "fedora     Fedora 43 - x86_64" || "0a"x); return 0; end
    when verb == "makecache" then do; self~out(io, "Metadata cache created." || "0a"x); return 0; end
    when verb == "info" then do
      st = 0
      do n over names
        if \c~has(n) then do; self~err(io, "No matching packages to list"); st = 1; iterate; end
        self~out(io, "Name           :" n || "0a"x || "Version        :" c~version(n) || "0a"x || "Summary        :" c~summary(n) || "0a"x)
      end
      return st
    end
    when verb == "search" then do
      any = .false
      do n over names
        do hit over c~search(n)~sort; any = .true; self~out(io, hit || ".x86_64" "  " c~summary(hit) || "0a"x); end
      end
      if \any then do; self~err(io, "No matches found."); return 1; end
      return 0
    end
    when verb == "provides" | verb == "whatprovides" then do
      do n over names
        ps = c~providers(n)
        if ps~items = 0 then do; self~err(io, "No matches found."); return 1; end
        self~out(io, ps[1] || "-" || c~version(ps[1]) || " : " || c~summary(ps[1]) || "0a"x)
      end
      return 0
    end
    when verb == "install" then do
      do n over names
        if \c~has(n), c~providers(n)~items = 0 then do
          self~err(io, "No match for argument:" n || "0a"x || "Error: Unable to find a match:" n); return 1
        end
      end
      plan = self~planFor(exec, names)
      if plan~isA(.String) then do; self~err(io, "Error: " || plan); return 1; end
      if plan~items = 0 then do; self~out(io, "Package" names[1] "is already installed." || "0a"x || "Nothing to do." || "0a"x); return 0; end
      self~out(io, "Installing:" plan~makeString("L", " ") || "0a"x || "Complete!" || "0a"x)
      self~install(exec, plan)
      return 0
    end
    when verb == "remove" | verb == "erase" then do
      do n over names
        if \db~isInstalled(n) then do; self~err(io, "No packages to remove for argument:" n); return 1; end
        gone = self~removal(exec, n)
        self~out(io, "Removing:" gone~makeString("L", " ") || "0a"x || "Complete!" || "0a"x)
        self~uninstall(exec, gone)
      end
      return 0
    end
    otherwise return 0
  end

/* pacman: the operation is in the first option (-S, -R, -Q, with modifiers) */
::class CmdPacman subclass DbPackageCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant verbs "-S=modify -Sy=modify -Syu=modify -Su=modify -R=modify -Rs=modify -Rns=modify -U=modify -Q=read -Qi=read -Ql=read -Qs=read -Qo=read -Ss=read -Si=read -Sl=read"
::constant can "install_pkg=pacman+-S+PKG remove_pkg=pacman+-R+PKG query_pkg=pacman+-Si+PKG search_pkg=pacman+-Ss+PKG pkg_installed=pacman+-Q+PKG pkg_files=pacman+-Ql+PKG refresh_repos=pacman+-Sy list_installed=pacman+-Q"
::method classify
  use strict arg argv
  r = self~classify:super(argv)
  op = ""
  do a over argv
    if a~left(1) == "-", a~left(2) \== "--" then do; op = a; leave; end
  end
  r["verb"] = op
  if op~left(2) == "-Q" | op == "-Ss" | op == "-Si" | op == "-Sl" then r["class"] = "read"
  else if op \== "" then r["class"] = "modify"
  return r

::method act
  use strict arg exec, argv, io, r
  op = r["verb"]
  if \self~hasCatalogue(exec) then return self~noData(exec, argv, io, r)
  db = self~db(exec); c = db~catalogue
  names = self~names(r, op)
  mods = op~substr(3)
  select
    when op~left(2) == "-Q" then do
      if names~items = 0 then do
        do n over db~installed~allIndexes~sort; self~out(io, n db~installed[n] || "0a"x); end
        return 0
      end
      st = 0
      do n over names
        if mods~pos("o") > 0 then do
          owner = ""
          do p over c~providers(n)
            if db~isInstalled(p) then do; owner = p; leave; end
          end
          if owner == "" then do; self~err(io, "error: No package owns" n); st = 1; end
          else self~out(io, n "is owned by" owner db~installed[owner] || "0a"x)
          iterate
        end
        if \db~isInstalled(n) then do; self~err(io, "error: package '" || n || "' was not found"); st = 1; iterate; end
        select
          when mods~pos("i") > 0 then self~out(io, "Name            :" n || "0a"x || "Version         :" db~installed[n] || "0a"x || "Description     :" c~summary(n) || "0a"x)
          when mods~pos("l") > 0 then do f over c~files(n); self~out(io, n f || "0a"x); end
          otherwise self~out(io, n db~installed[n] || "0a"x)
        end
      end
      return st
    end
    when op == "-Ss" then do
      any = .false
      do n over names
        do hit over c~search(n)~sort; any = .true; self~out(io, "extra/" || hit c~version(hit) || "0a"x || "    " || c~summary(hit) || "0a"x); end
      end
      if \any then return 1
      return 0
    end
    when op == "-Si" then do
      do n over names
        if \c~has(n) then do; self~err(io, "error: package '" || n || "' was not found"); return 1; end
        self~out(io, "Name            :" n || "0a"x || "Version         :" c~version(n) || "0a"x || "Depends On      :" c~depends(n)~makeString("L", "  ") || "0a"x)
      end
      return 0
    end
    when op~left(2) == "-S" then do
      if names~items = 0 then do; self~out(io, ":: Synchronizing package databases..." || "0a"x); return 0; end
      do n over names
        if \c~has(n), c~providers(n)~items = 0 then do; self~err(io, "error: target not found:" n); return 1; end
      end
      plan = self~planFor(exec, names)
      if plan~isA(.String) then do; self~err(io, "error: failed to prepare transaction (" || plan || ")"); return 1; end
      self~out(io, "Packages (" || plan~items || ")" plan~makeString("L", "  ") || "0a"x)
      self~install(exec, plan)
      return 0
    end
    when op~left(2) == "-R" then do
      do n over names
        if \db~isInstalled(n) then do; self~err(io, "error: target not found:" n); return 1; end
        deps = db~dependents(n)
        if deps~items > 0 then do
          self~err(io, "error: failed to prepare transaction (could not satisfy dependencies)" || "0a"x || ":: removing" n "breaks dependency '" || n || "' required by" deps[1])
          return 1
        end
        self~uninstall(exec, .array~of(n))
      end
      return 0
    end
    otherwise return 0
  end

::class CmdSnapper subclass PackageCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "snapshot_manager"
::constant verbs "list=read ls=read create=modify delete=modify rollback=modify undochange=modify"
::constant can "list_snapshots=snapper+list"

::class CmdUpdateAlternatives subclass PackageCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "alternatives_manager"
::constant verbs "--display=read --query=read --list=read --get-selections=read --remove-all=modify --remove=modify --set=modify --config=modify --install=modify --auto=modify"
::constant can "show_alternative=update-alternatives+--display+ARG"
::class CmdSnap subclass VerbCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "package_manager"
::constant effectKind "package"
::constant verbs "list=read info=read find=read install=modify remove=modify refresh=modify"

/* ------------------------------------------------------------------ firewalls, security */
::class CmdFirewallCmd subclass VerbCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "firewall"
::constant effectKind "firewall"
::constant verbs "--state=read --get-active-zones=read --list-all=read --list-services=read --list-ports=read --get-default-zone=read --add-service=modify --remove-service=modify --add-port=modify --remove-port=modify --reload=modify --set-default-zone=modify --permanent=modify"
::constant can "firewall_status=firewall-cmd+--state firewall_list=firewall-cmd+--list-all"

/* --state answers as firewalld does: "running" (0) or "not running" (252),
   from the firewalld unit when the context names it; running otherwise */
::method run
  use strict arg exec, argv, io
  if argv~items = 2, argv[2] == "--state" then do
    sv = exec~world~services~at("firewalld")
    if sv == .nil then sv = exec~world~services~at("firewalld.service")
    up = .true
    if sv \== .nil then up = (sv["active"] == "active")
    if up then do
      self~out(io, "running" || "0a"x)
      return 0
    end
    self~out(io, "not running" || "0a"x)
    return 252
  end
  return self~run:super(exec, argv, io)

::class CmdUfw subclass VerbCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "firewall"
::constant effectKind "firewall"
::constant verbs "status=read allow=modify deny=modify limit=modify enable=modify disable=modify delete=modify reset=modify"
::constant can "firewall_status=ufw+status firewall_list=ufw+status"

::class CmdNft subclass VerbCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "firewall"
::constant effectKind "firewall"
::constant verbs "list=read add=modify delete=modify flush=modify -f=modify"
::constant can "firewall_list=nft+list+ruleset"

::class CmdNetplan subclass VerbCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "network_config"
::constant verbs "get=read status=read apply=modify try=modify generate=modify"

::class CmdGetenforce subclass ShellCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "security_status"
::constant can "selinux_mode=getenforce"
::method run
  use strict arg exec, argv, io
  self~out(io, "Enforcing" || "0a"x)
  return 0

::class CmdSetenforce subclass VerbCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "security_config"
::constant effectKind "security"
::constant verbs "*=modify"

::class CmdRestorecon subclass VerbCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "security_config"
::constant effectKind "security"
::constant verbs "*=modify"

::class CmdAaStatus subclass ShellCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "security_status"
::method run
  use strict arg exec, argv, io
  self~out(io, "apparmor module is loaded." || "0a"x)
  return 0

/* ------------------------------------------------------------------ toolchains */
/* python3 and python: the bare name exists only where the system says so;
   versions come from the package catalogue */
::class CmdPython subclass ShellCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "interpreter"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if argv~items >= 2, (argv[2] == "--version" | argv[2] == "-V") then do
    if \.ShellSystem~hasData(w), \w~stubsSucceed then return self~notModelled(exec, argv, io, "data")
    self~out(io, "Python" .CmdPython~version(w) || "0a"x); return 0
  end
  /* python3 -m http.server: on a machine with a network card it is a web server (CageHttp.cls) */
  if argv~items >= 3, argv[2] == "-m", argv[3] == "http.server", w~net \== .nil then if w~net~hasMethod("HTTPSERVER") then return w~net~httpServer(exec, argv, io)
  if argv~items >= 3, argv[2] == "-m", argv[3] == "pip" then do
    rest = .array~of("pip")
    do i = 4 to argv~items; rest~append(argv[i]); end
    return .CmdPip~new~run(exec, rest, io)
  end
  w~effect("interpreter", argv~makeString("L", " "))
  if \w~stubsSucceed then return self~notModelled(exec, argv, io, "tool")
  w~notes~append(.array~of("tool", argv~makeString("L", " ")))
  return 0

::method version class
  use strict arg w
  db = w~packages
  v = "3"
  if db \== .nil then if db~catalogue \== .nil then do
    /* the package that is python3, or the installed (else the best) one
       that provides it */
    cat = db~catalogue
    if cat~has("python3") then v = cat~version("python3")
    else do
      prov = cat~providers("python3")
      if prov~items > 0 then v = cat~version(cat~best("python3", prov, db~installed))
    end
  end
  /* "3.11.2-1+b1" -> 3.11.2 */
  parse var v ver "-" .
  if ver~pos(":") > 0 then parse var ver . ":" ver
  return ver

/* pip: PEP 668 systems refuse installs into the system Python */
::class CmdPip subclass ShellCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "package_manager"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if argv~items < 2 then do; self~err(io, "Usage: pip <command> [options]"); return 1; end
  verb = argv[2]
  breakOk = .false
  do a over argv
    if a == "--break-system-packages" then breakOk = .true
  end
  if verb == "install" | verb == "uninstall" then do
    venv = w~env~at("VIRTUAL_ENV") \== .nil
    if w~system~pep668, \venv, \breakOk then do
      self~err(io, "error: externally-managed-environment" || "0a"x || "0a"x || "× This environment is externally managed")
      return 1
    end
    d = .directory~new; d["tool"] = "pip"; d["verb"] = verb; d["class"] = "modify"
    ops = ""
    do i = 3 to argv~items
      if argv[i]~left(1) \== "-" then ops = ops argv[i]
    end
    d["operands"] = ops~strip
    w~effect("package", d)
    return 0
  end
  return 0

::class CmdGcc subclass ShellCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-21"
::constant does "compiler"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if argv~items >= 2, argv[2] == "--version" then do
    if \.ShellSystem~hasData(w), \w~stubsSucceed then return self~notModelled(exec, argv, io, "data")
    v = "0"
    db = w~packages
    if db \== .nil then if db~catalogue \== .nil then if db~catalogue~has("gcc") then do
      cat = db~catalogue
      v = cat~version("gcc")
      /* a meta package (gcc -> gcc16): the compiler's own version */
      do d over cat~depends("gcc")
        if d~left(3) == "gcc" & datatype(d~substr(4), "W") & cat~has(d) then v = cat~version(d)
      end
    end
    if v~pos(":") > 0 then parse var v . ":" v
    parse var v v "-" .
    self~out(io, "gcc (" || w~system~name || ")" v || "0a"x)
    return 0
  end
  w~effect("compile", argv~makeString("L", " "))
  if \w~stubsSucceed then return self~notModelled(exec, argv, io, "tool")
  w~notes~append(.array~of("tool", argv~makeString("L", " ")))
  return 0
