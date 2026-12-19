/* GridMiPlatform.cls -- an emulated MI's platform: the same slot contract as a genuine MI (RexxOSPlatform.cls, grid kit
 * G7.1, slot contract 1), with its own profile.  rexxos_grid_emulator v0.1-dev21.
 *
 * Architecture: Tom Dyer (13 Dec 2026: "the necessary cross platform code to start the grid needs checking, ensuring it
 * provides all the necessary local slots"; "Grid rexxos platforms need to be versioned").  Coding: Claude (Opus 5.5).
 *
 * RexxOSPlatform.cls is the grid kit's file, unchanged (see ALCHEMY_SOURCE_PROVENANCE.md).  Each emulated MI writes
 * its platform folder in its own root (etc-grid: platform, identity, label table), loads it with RexxOSPlatform, and
 * starts only when every core slot and this profile's slots are there.  It then declares its platform to its MU, and
 * the MU registers only an MI that speaks slot contract 1, as the genuine MU does.  In process mode (one MI per OS
 * process) ~fill puts the .local slots in place, as on a genuine MI; in thread mode the MIs share one .local, so the
 * platform stays the MI's own object (mi~platform).
 *
 *   p=.GridMiPlatform~make(root, name, mu, incarnation, site, zone)   -- writes root/etc-grid and loads it
 *   bad=p~check                                                    -- core, then rexxos-mi-emulated's profile */
::requires "RexxOSPlatform.cls"
::requires "GridLabels.cls"

::class GridMiPlatform public
::constant PLATFORM "rexxos-mi-emulated"
::constant VERSION "1.0"
::method module_version class
  return "0.1-dev21"
::method module_lastChanged class
  return "2026-12-13"
::method make class
  use strict arg root, name, mu, incarnation, site, zone
  .RexxOSPlatform~addProfile(self~PLATFORM, .GridEmulatedProfile~new)
  d=root"/etc-grid"; if \SysIsFileDirectory(d) then call SysMkDir d
  slots=.RexxOSPlatform~SLOTS
  parse version v; parse var v "REXX-ooRexx_" rv "(" .
  arch=readFirst("/proc/sys/kernel/arch"); if arch=="" then arch="unknown"
  call put d"/platform", "platform" self~PLATFORM, "platform_version" self~VERSION, "arch" arch, "slots" slots, ,
    "node" name, "built_at" date("I")"T"time("N")"Z", "emulator" .GridMiPlatform~module_version, "oorexx" rv
  call put d"/grid", "REXXOS-GRID-EMU"
  call put d"/node", name
  call put d"/mu", mu
  call put d"/incarnation", incarnation
  call put d"/route-id", name
  call put d"/site", site
  call put d"/zone", zone
  lines=.array~new; do kv over .GridLabels~envText~makeArray(";"); parse var kv n "=" z; lines~append(n z); end
  call put d"/labels", lines
  return .RexxOSPlatform~load(d)

/* the negative control: GRID_EMU_PLATFORM_SLOTS="MI2=2" makes MI2 declare another contract to its MU, as an MI built
   for another RexxOSPlatform would (its own check speaks its own contract); the MU must refuse it */
::method declaredSlots class
  use strict arg name, slots
  nc=value("GRID_EMU_PLATFORM_SLOTS",,"ENVIRONMENT")
  do w over nc~makeArray(" "); parse var w who "=" n; if who==name & n\=="" then return n; end
  return slots

/* rexxos-mi-emulated's own slots: what the emulator gives every MI */
::class GridEmulatedProfile public
::method check
  use strict arg plat
  bad=.array~new
  desc=plat~descriptor
  if desc["emulator"]==.nil | desc["emulator"]=="" then bad~append("platform.emulator missing from" plat~dir"/platform")
  root=filespec("location", plat~dir)
  do f over .array~of("mi.policy")
    if \SysFileExists(root||f) then bad~append("root:" root||f "missing (the MI policy NewShell enforces)")
  end
  if \SysIsFileDirectory(root"shared") then bad~append("root:" root"shared is not a directory")
  return bad

::routine put
  use arg file
  call SysFileDelete file
  do i=2 to arg()
    a=arg(i)
    if a~isA(.array) then do l over a; call lineout file, l; end
    else call lineout file, a
  end
  call lineout file
::routine readFirst
  use strict arg f
  if \SysFileExists(f) then return ""
  l=linein(f); call stream f, "c", "close"
  return l~strip
