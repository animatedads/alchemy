/* unit_platform.rex -- an emulated MI's platform (GridMiPlatform.cls over the grid kit's RexxOSPlatform.cls, slot
   contract 1).  rexxos_grid_emulator v0.1-dev21.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 13 Dec 2026. */
pass=0; fail=0
base=value("TMPDIR",,"ENVIRONMENT"); if base=="" then base="/tmp"
root=base"/grid-emu-unitplat."time("S")random(1,99999); call SysMkDir root; call SysMkDir root"/shared"
call lineout root"/mi.policy", "deny * * * *"; call lineout root"/mi.policy"
p=.GridMiPlatform~make(root, "MI7", "MU-LON", 3, "uk-london", "UK")
bad=p~check
call check bad~items=0, "a made platform meets every core slot and the emulator's profile ("bad~makeString("L", "; ")")"
call check p~notes~items=0, "rexxos-mi-emulated has its profile registered: no core-only note"
d=p~descriptor
call check d["platform"]=="rexxos-mi-emulated" & d["platform_version"]=="1.0" & d["slots"]==1 & d["node"]=="MI7", "descriptor: rexxos-mi-emulated 1.0, slots 1, node MI7"
i=p~identity
call check i["zone"]=="UK" & i["site"]=="uk-london" & i["mu"]=="MU-LON" & i["incarnation"]==3, "identity: zone UK, site uk-london, MU, incarnation"
call check p~lawful("FVEY") & p~lawful("UK-RESIDENT") & \p~lawful("EU-RESIDENT") & p~lawful("ANY"), "the label table: FVEY and UK-RESIDENT lawful in UK, EU-RESIDENT not"
call SysFileDelete root"/mi.policy"
bad=.RexxOSPlatform~load(root"/etc-grid")~check
call check bad~makeString("L", "; ")~pos("mi.policy missing")>0, "without the MI policy the emulator's profile refuses ("bad~makeString("L", "; ")")"
call lineout root"/mi.policy", "deny * * * *"; call lineout root"/mi.policy"
f=root"/etc-grid/site"; call SysFileDelete f; call lineout f, "de-frankfurt"; call lineout f
bad=.RexxOSPlatform~load(root"/etc-grid")~check
call check bad~makeString("L", "; ")~pos("is not the site's DE")>0, "a site in another zone than the MI's is a core failure"
call check .GridMiPlatform~declaredSlots("MI7", 1)==1, "no negative control: the MI declares its own contract"
call value "GRID_EMU_PLATFORM_SLOTS", "MI2=2 MI7=3", "ENVIRONMENT"
call check .GridMiPlatform~declaredSlots("MI7", 1)==3 & .GridMiPlatform~declaredSlots("MI1", 1)==1, "GRID_EMU_PLATFORM_SLOTS changes only the named MI's declaration"
call check \.RexxOSPlatform~compatible(2) & .RexxOSPlatform~compatible(1), "the MU speaks slot contract 1 only"
address system "rm -rf '"root"'"
say "RESULT pass="pass "fail="fail
exit (fail>0)
check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
::requires "GridMiPlatform.cls"
