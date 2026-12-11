/* unit_jobs.rex -- rexxos_grid_emulator v0.1-dev14 checks not reachable from a scenario (E6, E8).
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), Cornerman chat, 9 Dec 2026. */
fails=0
provider=gridInstallCrypto()
say "crypto provider" provider
/* E8: every class answers module_version and module_lastChanged */
want=.directory~new
want["GridEvent"]="0.1-dev1"; want["GridLineTarget"]="0.1-dev1"; want["GridLog"]="0.1-dev13"; want["Grid"]="0.1-dev14"
want["GridMiHandle"]="0.1-dev2"; want["MiEmulator"]="0.1-dev13"; want["MiSecurityManager"]="0.1-dev3"; want["ClusterPart"]="0.1-dev1"
want["GridQf"]="0.1-dev7"; want["GridQfLane"]="0.1-dev7"; want["GridProxy"]="0.1-dev9"; want["GridSpawn"]="0.1-dev8"; want["GridResolveLock"]="0.1-dev8"; want["ServicePart"]="0.1-dev10"; want["GridWorld"]="0.1-dev10"
want["GridStorageNode"]="0.1-dev13"; want["GridStorageCatalogue"]="0.1-dev13"; want["DurablePart"]="0.1-dev6"; want["GridPlatform"]="0.1-dev13"; want["GridRecorder"]="0.1-dev6"
want["GridClock"]="0.1-dev13"; want["GridScheduler"]="0.1-dev14"; want["GridClockInterval"]="0.1-dev13"   /* dev13 */
want["GridLparHost"]="0.1-dev14"   /* dev14 */
do c over want~allIndexes~sort
  cls=.context~package~findClass(c)
  v=cls~module_version; d=cls~module_lastChanged
  if v==want[c] & wordpos(d, "2026-12-09 2026-12-10 2026-12-11")>0 then say "PASS E8" c v d
  else do; say "FAIL E8" c v d "want" want[c]; fails+=1; end
end
/* E6: an error on an MI's own thread is logged as MI ERROR before the thread ends */
g=.FakeGrid~new
mi=.MiEmulator~new("MIX", "MU-X", "uk-test", 1, g)
mi~start
do 30 while g~lines~items<2; call SysSleep 0.1; end
hit=""; do l over g~lines; if pos("MI ERROR 98.900: fake grid lost its heartbeat table, this MI's thread has stopped", l)>0 then hit=l; end
if hit\=="" then say "PASS E6" hit; else do; say "FAIL E6"; do l over g~lines; say "  " l; end; fails+=1; end
if fails=0 then do; say "PASS unit_jobs"; exit 0; end
say "FAIL unit_jobs" fails; exit 1

::requires "GridEmulator.cls"
::requires "GridLparHost.cls"
::class FakeGrid      /* just enough of Grid for MiEmulator~start to reach its loop and fail inside it */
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
