/* CageMachines.cls -- the machines of this package as kinds of a Steel Cage.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), lane steel-cage (REQ-00016401), who wrote and
 * tested it against oorexx_steel_cage v0.1-dev1; taken into this package, with "holds" for the
 * environment and "where", by Claude (Fable 5.2), 2026-12-28.
 * In a model:   uses CageMachines.cls
 * After that line every "linux NAME ...", "windows NAME ...", "mac NAME ..." and "aix NAME ..." of the model is a CageMachine.
 * A cage asks six things of a machine: new(cage, name, mac, ip, vlan, words), nic, gatewayIs(ip),
 * do(line), holds, about. The words of the model line are the context of the machine
 * ("openSUSE Leap 15.6 with bash."); without words it is the standard below.
 */
.SteelCage~kind("linux", .CageLinuxPC); .SteelCage~kind("windows", .CageWindowsPC); .SteelCage~kind("mac", .CageMacPC); .SteelCage~kind("aix", .CageAixPC)
::requires "SteelCage.cls"
::requires "CageMachine.cls"

::class CageLinuxPC public
::constant module_version "0.1-dev22"
::constant module_lastChanged "2026-12-28"
::attribute nic get
/* the card. From oorexx_steel_cage v0.1-dev5 the cage has cards of its own, whose resolveName asks the cage first, so that
   "ssh WEB" finds the machine that the drawing calls WEB (lane steel-cage, REQ-00016879). With an older cage it is Muse's card. */
::method hostClass
  c = .CageLinuxNic
  if c~isA(.Class) then return c
  return .VirtualLinux
::method kind; return "linux"
::method standard; return "Debian 12 with bash."
::method about; return "Linux with bash"

/* a room for each build of a cage: a rematch builds the cage again, and the
   machines of the build before must not be found by address */
::method rooms class
  expose r
  if \var("r") then r = .directory~new
  return r

::method init
  expose nic machine session
  use strict arg cage, name, mac, ip, vlan, words
  nic = self~hostClass~new(name, mac, "", vlan)
  if nic~hasMethod("cage=") then nic~cage = cage
  ignore = nic~setStatic(ip, "255.255.255.0", "", "")
  if words == "" then words = self~standard
  k = cage~identityHash cage~root("")
  rooms = .CageLinuxPC~rooms
  if rooms[k] == .nil then rooms[k] = .MachineRoom~new
  machine = rooms[k]~send(self~kind, nic, words)
  session = machine~session

::method machine
  expose machine
  return machine

::method gatewayIs
  expose nic
  use strict arg g
  if g \== "" then nic~setGateway(g)

/* what is typed there -> what it shows */
::method do
  expose session
  use strict arg line
  return session~execute(line)

/* the machine the next line goes to: another one after an ssh */
::method where
  expose session
  return session~machine~host~name

/* all that the machine holds, as text: the same state gives the same text */
::method holds
  expose machine
  w = machine~world
  env = .array~new
  do k over w~env~allIndexes~sort; env~append("env" k || "=" || w~env[k]); end
  return w~snapshot || "0a"x || env~makeString("L", "0a"x)

::class CageWindowsPC public subclass CageLinuxPC
::constant module_version "0.1-dev22"
::constant module_lastChanged "2026-12-28"
::method hostClass
  c = .CageWindowsNic
  if c~isA(.Class) then return c
  return .VirtualWindowsServer
::method kind; return "windows"
::method standard; return "Windows 11 with PowerShell 7.4."
::method about; return "Windows with PowerShell"

/* an Apple machine. In a model:  mac NAME address vlan N port N [words], e.g. "macOS 15 with zsh." */
::class CageMacPC public subclass CageLinuxPC
::constant module_version "0.1-dev22"
::constant module_lastChanged "2026-12-29"
::method kind; return "mac"
::method standard; return "macOS 15 with zsh."
::method about; return "macOS with zsh"

/* an AIX machine. In a model:  aix NAME address vlan N port N [words], e.g. "AIX 7.3 with ksh." */
::class CageAixPC public subclass CageLinuxPC
::constant module_version "0.1-dev22"
::constant module_lastChanged "2026-12-29"
::method kind; return "aix"
::method standard; return "AIX 7.3 with ksh."
::method about; return "AIX with the Korn shell"
