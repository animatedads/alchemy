/* RexxOSPlatform.cls -- the RexxOS MI platform: its versioned descriptor and the local slots every MI program needs
 * (G7, slot contract 1).
 *
 * Architecture: Tom Dyer (13 Dec 2026: "use what has been learnt for the genuine grid ... ensuring it provides all the
 * necessary local slots"; "Grid rexxos platforms need to be versioned").  Coding: Claude (Opus 5.5).
 *
 * The grid emulator gives every emulated MI one runtime object: who it is, where it is, its root, its clock, its
 * services.  The genuine MI had those things scattered over init's environment, /etc/grid files and call sites that
 * patched paths, and some were missing (zone, site, the label table, the NewShell MI profile, any version).  A slot
 * is one of those things.  The contract below names every slot an MI program may rely on; init runs
 * platform-check.rex before any agent, and an MI with a missing slot does not start.
 *
 *   p = .RexxOSPlatform~load            -- /etc/grid (or REXXOS_PLATFORM_DIR)
 *   bad = p~check                       -- an Array of "SLOT why" for every slot not provided (empty: ready)
 *   p~fill                              -- puts the slots in .local (below) and sets NewShell's MI profile
 *
 * .local slots (filled by ~fill):
 *   REXXOS.PLATFORM      Directory: the descriptor (platform, platform_version, arch, slots, component versions)
 *   REXXOS.MI            Directory: grid node mu incarnation route zone site
 *   REXXOS.LABELS        Directory: label -> zones (ANY is every zone)
 *   NEWSHELL.MI.RUNTIME  this object: context, services (NewShell's Mi object asks it)
 *
 * Versioning.  platform_version moves with anything an MI is built from.  slots is the contract number: this class
 * implements SLOTS; an MI or MU built for another number is refused (~compatible).  Every MI declares its platform,
 * version and slots in its registration, so an MU knows what it is running. */
::class RexxOSPlatform public
::constant SLOTS 1
::constant IDENTITY_FILES "grid node mu incarnation route-id zone site labels platform"

::method load class
  use strict arg dir=""
  if dir=="" then dir=value("REXXOS_PLATFORM_DIR",,"ENVIRONMENT")
  if dir=="" then dir="/etc/grid"
  return self~new(dir)

::method init
  expose dir desc ident labels problems root
  use strict arg dir
  root=value("REXXOS_PLATFORM_ROOT",,"ENVIRONMENT")   /* tests only: a prefix for the machine's own files */
  problems=.array~new
  desc=.directory~new
  do l over readLines(dir"/platform")
    if l~strip=="" | l~strip~left(1)=="#" then iterate
    parse var l k v
    desc[k~strip]=v~strip
  end
  ident=.directory~new
  do f over .array~of("grid", "node", "mu", "incarnation", "route-id", "zone", "site")
    ident[f~changeStr("-", "")]=readOne(dir"/"f)
  end
  labels=.directory~new
  do l over readLines(dir"/labels")
    if l~strip=="" | l~strip~left(1)=="#" then iterate
    parse var l n z
    labels[n~strip~upper]=z~space~upper
  end

::attribute dir get
::method descriptor
  expose desc
  return desc~copy
::method identity
  expose ident
  return ident~copy
::method labels
  expose labels
  return labels~copy
::method zone
  expose ident
  return ident["zone"]

/* a label is lawful here when its zones include this MI's zone; ANY everywhere; an unknown label nowhere */
::method lawful
  expose labels ident
  use strict arg label
  label=label~upper
  if label=="ANY" then return .true
  if \labels~hasIndex(label) then return .false
  return wordpos(ident["zone"], labels[label])>0

/* another party's slot contract number: this platform speaks only its own */
::method compatible class
  use strict arg slots
  return slots==self~SLOTS

/* GRID_LABELS form of the label table (the emulator's GridLabels~envText) */
::method labelsEnv
  expose labels
  out=""; do n over labels~allIndexes~sort; out=out";"n"="labels[n]; end
  return out~substr(2)

/* Slot contract 1 has two parts (G7.1, 13 Dec 2026, so a second platform can meet it: ChatGPT's rexxos-mi-native):
 *   the core       every platform: the descriptor's core keys, the contract number, identity, site and zone, the
 *                  label table, NewShell's MI classes, and the four .local slots (~fill)
 *   a profile      the platform's own: how it is built and started.  rexxos-mi-qemu-linux's is RexxOSLinuxProfile
 *                  (the machine, ooRexx, the clock bridge, the environment, the paths, the folders it writes).
 *                  Another platform registers its own with .RexxOSPlatform~addProfile(platform, checker), where
 *                  checker~check(platformObject) answers an Array of "SLOT why".  A platform with no profile passes
 *                  on the core alone, and ~notes says so. */
::constant CORE_KEYS "platform platform_version arch slots node built_at"
::method profiles class private      /* made on first use: the profile classes are defined later in this file */
  expose profiles
  if \var("profiles") then do
    profiles=.directory~new
    profiles["rexxos-mi-qemu-linux"]=.RexxOSLinuxProfile~new
  end
  return profiles
::method addProfile class
  use strict arg platformName, checker
  self~profiles[platformName]=checker
  return self
::method profileFor class
  use strict arg platformName
  return self~profiles[platformName]

/* every slot not provided, as "SLOT why": the core, then the platform's profile */
::method check
  expose notes
  notes=.array~new
  bad=self~checkCore
  if self~descriptor["platform"]<>.nil then do
    p=.RexxOSPlatform~profileFor(self~descriptor["platform"])
    if p==.nil then notes~append("platform" self~descriptor["platform"] "has no profile here: core slots only")
    else do b over p~check(self); bad~append(b); end
  end
  return bad
::method notes
  expose notes
  if \var("notes") then return .array~new
  return notes

::method checkCore
  expose dir desc ident labels
  bad=.array~new
  do k over self~CORE_KEYS~makeArray(" ")
    if \desc~hasIndex(k) | desc[k]=="" then bad~append("platform."k "missing from" dir"/platform")
  end
  if desc~hasIndex("slots") & desc["slots"]<>"" & \.RexxOSPlatform~compatible(desc["slots"]) then
    bad~append("platform.slots" desc["slots"] "is not contract" .RexxOSPlatform~SLOTS "(this RexxOSPlatform.cls)")
  do f over .array~of("grid", "node", "mu", "incarnation", "routeid", "site", "zone")
    if ident[f]=="" then bad~append("identity."f "missing from" dir)
  end
  if ident["zone"]<>"" & ident["site"]<>"" & ident["zone"]<>ident["site"]~left(2)~upper then
    bad~append("identity.zone" ident["zone"] "is not the site's" ident["site"]~left(2)~upper)
  if desc["node"]<>.nil & desc["node"]<>"" & desc["node"]<>ident["node"] then bad~append("platform.node" desc["node"] "is not this MI" ident["node"])
  if labels~items=0 then bad~append("labels: no label table in" dir"/labels")
  /* NewShell's MI classes, found as this platform finds classes */
  do c over .array~of("ShellPlatform.cls", "ShellMi.cls")
    why=canLoad(c)
    if why<>"" then bad~append("class" c "cannot be loaded:" why)
  end
  return bad

/* the profile helpers, for RexxOSLinuxProfile and any other profile */
::method root
  expose root
  return root
::method labelsTable
  expose labels
  return labels

/* the slots into .local, and NewShell's MI profile (its programs start nothing on an MI) */
::method fill
  expose desc ident labels
  .local["REXXOS.PLATFORM"]=desc~copy
  .local["REXXOS.MI"]=ident~copy
  .local["REXXOS.LABELS"]=labels~copy
  .local["NEWSHELL.MI.RUNTIME"]=self
  p=.context~package~loadPackage("ShellPlatform.cls")
  p~findClass("ShellPlatform")~useProfile("MI")
  return self

/* NewShell's MI runtime protocol (ShellMi.cls): what a job may know about this MI, and the services it holds */
::method context
  expose ident
  c=.directory~new
  c["mi"]=ident["node"]; c["mu"]=ident["mu"]; c["incarnation"]=ident["incarnation"]; c["location"]=ident["site"]
  c["zone"]=ident["zone"]; c["service"]="MI."ident["node"]; c["root"]="/"
  return c
/* the grid services every genuine MI serves (GridServices.cls, the same handler on the MU and the MIs); none is
   held LIVE or SPARE by an MI yet: resident services with a live and a backup are the emulator's, not G7's */
::method services
  a=.array~new
  do s over .array~of("JOB", "STORE", "MEM", "NSH")
    d=.directory~new; d["name"]=s; d["role"]="UNIT"; d["state"]="serving"; d["epoch"]=""
    a~append(d)
  end
  return a

/* the registration's declared fields for this platform */
::method declare
  expose desc ident
  use strict arg profile
  profile~setDeclared("platform", desc["platform"]); profile~setDeclared("platform_version", desc["platform_version"])
  do k over .array~of("arch", "slots", "kit", "oorexx", "newshell")
    profile~setDeclared("platform_"k, desc[k])
  end
  profile~setDeclared("zone", ident["zone"]); profile~setDeclared("site", ident["site"])
  return profile

::method summary
  expose desc ident
  return "platform="desc["platform"] "version="desc["platform_version"] "slots="desc["slots"] "arch="desc["arch"] "zone="ident["zone"] "site="ident["site"]

/* rexxos-mi-qemu-linux's own slots (G7): what this kit builds and init-grid.c starts */
::class RexxOSLinuxProfile public
::constant KEYS "kit oorexx xtp socket_provider queue_fabric memory_fabric clock newshell"
::method check
  use strict arg plat
  desc=plat~descriptor; root=plat~root; dir=plat~dir
  bad=.array~new
  do k over self~KEYS~makeArray(" ")
    if \desc~hasIndex(k) | desc[k]=="" then bad~append("platform."k "missing from" dir"/platform")
  end
  if desc~hasIndex("arch") then do
    a=elfArch(root"/usr/local/bin/rexx")
    if a<>desc["arch"] then bad~append("arch: rexx is" a", the platform says" desc["arch"])
    do lib over .array~of("/usr/local/lib/liboorexx_xtp_native.so", "/usr/local/lib/libforeign_runtime.so")
      if .file~new(root||lib)~exists then do
        b=elfArch(root||lib); if b<>desc["arch"] then bad~append("arch:" lib "is" b", the platform says" desc["arch"])
      end
    end
  end
  if desc~hasIndex("oorexx") then do
    parse version v
    parse var v "REXX-ooRexx_" rv "(" .
    if rv<>desc["oorexx"]~word(1) then bad~append("oorexx: running" rv", the platform says" desc["oorexx"])
  end
  if desc~hasIndex("clock") then
    if SysSearchPath("REXX_PATH", desc["clock"])=="" then bad~append("clock:" desc["clock"] "not on REXX_PATH")
  env=.directory~new
  do e over .array~of("PATH", "HOME", "TMPDIR", "LD_LIBRARY_PATH", "REXX_PATH", "NEWSHELL_PROFILE", "NEWSHELL_LOG", "GRID_LABELS", "XTP_ROUTE_FILE", "QF_XTP_SERVICE")
    env[e]=value(e,,"ENVIRONMENT")
    if env[e]=="" then bad~append("env."e "not set")
  end
  if env["NEWSHELL_PROFILE"]<>"" & env["NEWSHELL_PROFILE"]<>"MI" then bad~append("env.NEWSHELL_PROFILE is" env["NEWSHELL_PROFILE"]", not MI")
  if env["GRID_LABELS"]<>"" & env["GRID_LABELS"]<>plat~labelsEnv then bad~append("env.GRID_LABELS is not the label table in" dir"/labels")
  do d over .array~of("/opt/rexxos/lib", "/boot", "/opt/newshell/src")
    if pathHas(env["REXX_PATH"], d)=0 then bad~append("env.REXX_PATH lacks" d)
  end
  do d over .array~of("/usr/local/lib", "/opt/newshell/lib")
    if pathHas(env["LD_LIBRARY_PATH"], d)=0 then bad~append("env.LD_LIBRARY_PATH lacks" d)
  end
  if env["XTP_ROUTE_FILE"]<>"" & \.file~new(env["XTP_ROUTE_FILE"])~exists then bad~append("env.XTP_ROUTE_FILE" env["XTP_ROUTE_FILE"] "does not exist")
  do c over .array~of("crypto.cls", "json.cls", "ShellPlatform.cls", "ShellMi.cls", "LoggingCore.cls")
    if SysSearchPath("REXX_PATH", c)=="" then bad~append("class" c "not on REXX_PATH")
  end
  do d over .array~of(env["TMPDIR"], root"/var/grid", root"/var/grid/newshell", filespec("location", env["NEWSHELL_LOG"]))
    if d=="" then iterate
    if \writable(d) then bad~append("dir" d "is not a writable directory")
  end
  return bad

::routine canLoad              /* '' when this platform can load the class package, else why not */
  use strict arg name
  signal on syntax name failed
  p=.context~package~loadPackage(name)
  return ""
failed:
  return condition("O")~message

::routine readLines
  use strict arg path
  a=.array~new
  s=.stream~new(path)
  if s~open("read")<>"READY:" then return a
  do while s~lines>0; a~append(s~linein); end
  s~close
  return a
::routine readOne
  use strict arg path
  a=readLines(path)
  if a~items=0 then return ""
  return a[1]~strip
::routine pathHas
  use strict arg path, dir
  return wordpos(dir, path~translate(" ", ":"))
::routine writable
  use strict arg d
  if d~right(1)=="/" & d~length>1 then d=d~left(d~length-1)
  if \.file~new(d)~isDirectory then return .false
  t=d"/.slot-check."random(1, 99999)
  s=.stream~new(t)
  if s~open("write replace")<>"READY:" then return .false
  s~close
  call SysFileDelete t
  return .true
/* the machine an ELF file is for, from e_machine (offset 18, little-endian) */
::routine elfArch
  use strict arg path
  s=.stream~new(path)
  if s~open("read")<>"READY:" then return "missing"
  h=s~charin(1, 20); s~close
  if h~left(4)<>"7f"x"ELF" then return "not-elf"
  m=c2d(h~substr(20, 1)h~substr(19, 1))
  select
    when m=62 then return "x86_64"
    when m=183 then return "aarch64"
    when m=243 then return "riscv64"
    when m=22 then return "s390x"
    when m=21 then return "ppc64"
    otherwise return "elf-machine-"m
  end
