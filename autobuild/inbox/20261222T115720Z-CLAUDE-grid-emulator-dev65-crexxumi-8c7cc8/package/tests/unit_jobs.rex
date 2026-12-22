/* unit_jobs.rex -- rexxos_grid_emulator v0.1-dev20 checks not reachable from a scenario (E6, E8, L20).
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), Cornerman chat, 9 Dec 2026. */
fails=0
provider=gridInstallCrypto()
say "crypto provider" provider
/* E8: every class answers module_version and module_lastChanged */
want=.directory~new
want["GridEvent"]="0.1-dev1"; want["GridLineTarget"]="0.1-dev1"; want["GridLog"]="0.1-dev13"; want["Grid"]="0.1-dev34"
want["GridMiHandle"]="0.1-dev2"; want["MiEmulator"]="0.1-dev34"; want["MiSecurityManager"]="0.1-dev3"; want["ClusterPart"]="0.1-dev27"
want["GridQf"]="0.1-dev58"; want["GridQfLane"]="0.1-dev58"; want["GridProxy"]="0.1-dev53"; want["GridSpawn"]="0.1-dev58"; want["GridResolveLock"]="0.1-dev8"; want["ServicePart"]="0.1-dev10"; want["GridWorld"]="0.1-dev10"
want["GridStorageNode"]="0.1-dev15"; want["GridStorageCatalogue"]="0.1-dev13"; want["DurablePart"]="0.1-dev6"; want["GridPlatform"]="0.1-dev30"; want["GridRecorder"]="0.1-dev30"
want["GridClock"]="0.1-dev14"; want["GridScheduler"]="0.1-dev14"   /* dev13, dev14 */
want["GridLparHost"]="0.1-dev57"   /* dev14 */
want["GridLabels"]="0.1-dev20"   /* dev20 */
want["GridMiPlatform"]="0.1-dev21"   /* dev21 */
want["QueueXtpListener"]="0.1-dev26"   /* dev22; dev26 the kit receiver */
want["UmiHost"]="0.1-dev34"   /* dev25; dev27 */
want["UmiJob"]="0.1-dev34"   /* dev25; dev27 waves */
want["UmiPool"]="0.1-dev55"; want["UmiJobs"]="0.1-dev55"; want["UmiNativeHost"]="0.1-dev65"; want["UmiProvision"]="0.1-dev34"   /* dev27 */
do c over want~allIndexes~sort
  cls=.context~package~findClass(c)
  v=cls~module_version; d=cls~module_lastChanged
  if v==want[c] & wordpos(d, "2026-12-09 2026-12-10 2026-12-11 2026-12-12 2026-12-13 2026-12-14 2026-12-15 2026-12-16 2026-12-17 2026-12-18 2026-12-19 2026-12-20 2026-12-21 2026-12-22")>0 then say "PASS E8" c v d
  else do; say "FAIL E8" c v d "want" want[c]; fails+=1; end
end
/* E6: an error on an MI's own thread is logged as MI ERROR before the thread ends */
g=.FakeGrid~new
mi=.MiEmulator~new("MIX", "MU-X", "uk-test", 1, g)
mi~start
do 30 while g~lines~items<2; call SysSleep 0.1; end
hit=""; do l over g~lines; if pos("MI ERROR 98.900: fake grid lost its heartbeat table, this MI's thread has stopped", l)>0 then hit=l; end
if hit\=="" then say "PASS E6" hit; else do; say "FAIL E6"; do l over g~lines; say "  " l; end; fails+=1; end
/* L20 (dev20): the label table.  FVEY is lawful in the UK and the US, not in the EU; data from two labels is lawful
   only where both are, and has no label when nothing is left */
call lab .GridLabels~lawful("FVEY", "US") & .GridLabels~lawful("FVEY", "UK") & \.GridLabels~lawful("FVEY", "DE") & \.GridLabels~lawful("FVEY", "IE"), "FVEY: UK and US yes, DE and IE no"
call lab .GridLabels~lawful("EU-RESIDENT", "IE") & \.GridLabels~lawful("EU-RESIDENT", "UK") & \.GridLabels~lawful("EU-RESIDENT", "US"), "EU-RESIDENT: IE yes, UK and US no"
call lab \.GridLabels~known("SECRET-XYZ") & \.GridLabels~lawful("SECRET-XYZ", "UK") & .GridLabels~lawful("ANY", "XX"), "an unknown label is lawful nowhere; ANY everywhere"
call lab .GridLabels~combine("UK-RESIDENT", "FVEY")=="UK-RESIDENT" & .GridLabels~combine("ANY", "FVEY")=="FVEY", "UK-RESIDENT with FVEY is UK-RESIDENT; ANY with FVEY is FVEY"
call lab .GridLabels~combine("FVEY", "EU-RESIDENT")==.nil, "FVEY with EU-RESIDENT: no zone left, no label"
call lab .GridLabels~define("UKUS", "uk us")=="UKUS" & .GridLabels~combine("FVEY", "UKUS")=="UKUS" & .GridLabels~envText~pos("UKUS=UK US")>0, "LABEL UKUS UK US; FVEY with UKUS is UKUS; it goes to GRID_LABELS"
if fails=0 then do; say "PASS unit_jobs"; exit 0; end
say "FAIL unit_jobs" fails; exit 1

lab: procedure expose fails
  use arg ok, what
  if ok then say "PASS L20" what; else do; say "FAIL L20" what; fails+=1; end
  return

::requires "GridEmulator.cls"
::requires "GridLparHost.cls"
::class FakeGrid      /* just enough of Grid for MiEmulator~start to reach its loop and fail inside it */
::method declare            /* dev21: an MI declares its platform to its MU; the fake MU takes it */
  return
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-09"
::attribute lines get
::method init
  expose lines
  lines=.array~new
::method sealKey
  return "00"~copies(32)
::method provider
  return "test"
::method zone
  return "UK"
::method say
  expose lines
  use arg who, zone, text
  lines~append(who zone text)
::method isAlive
  return .true
::method isFrozen
  return .false
::method beat
  raise syntax 98.900 array("fake grid lost its heartbeat table")
