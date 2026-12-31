/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), Claude (Sonnet 5.6).  */
/*----------------------------------------------------------------------------*/
/* t03_rxa.rex: the shipped WhatsAppArchiver.rxa holds the files of src as    */
/* they are, and a manifest that names the program; then the engine test is   */
/* run with the classes taken out of the archive.                             */
/* usage: rexx tests/t03_rxa.rex            (from the package's folder)       */
/* It needs the system's unzip.  The exit code is the number of failures.     */
parse source . . me
here = filespec("location", me)
package = here || "../"
work = value("TMPDIR", , "ENVIRONMENT")
if work == "" then work = "/tmp"
work = work || "/waa_t03_" || .DateTime~new~ticks
call SysMkDir work
failed = 0
address system 'unzip -q -o "' || package || 'WhatsAppArchiver.rxa" -d "' || work || '/app"'
if rc \== 0 then do
  say "FAIL  the archive could not be unpacked, rc" rc
  return 1
end
say "PASS  the archive unpacks"
do file over .array~of("WhatsAppArchiver.rex", "WhatsAppArchiverDialogs.cls", "WhatsAppArchive.cls")
  if same(package || "src/" || file, work || "/app/" || file) then say "PASS " file "is the one in src"
  else do
    failed = failed + 1
    say "FAIL " file "differs from src, or is missing"
  end
end
manifest = .stream~new(work || "/app/RXA-INF/MANIFEST")~arrayIn~makeString("L", "0a"x)
if manifest~pos("Main: WhatsAppArchiver.rex") > 0 & manifest~pos("Name: WhatsAppArchiver") > 0 & manifest~pos("Needs: ooDialog") > 0 then say "PASS  the manifest names the program"
else do
  failed = failed + 1
  say "FAIL  the manifest"
end
/* the engine test against the archive's own class: a copy of the test beside a src that is the archive */
call SysMkDir work || "/pkg"
call SysMkDir work || "/pkg/tests"
call SysMkDir work || "/pkg/src"
call SysFileCopy package || "tests/t01_engine.rex", work || "/pkg/tests/t01_engine.rex"
call SysFileCopy work || "/app/WhatsAppArchive.cls", work || "/pkg/src/WhatsAppArchive.cls"
address system 'rexx "' || work || '/pkg/tests/t01_engine.rex" "' || work || '"' with output stem o.
engineRc = rc
last = o.0
say o.last
if engineRc == 0 then say "PASS  the engine test with the archive's class"
else do
  failed = failed + 1
  say "FAIL  the engine test with the archive's class, rc" engineRc
end
say "T03_RXA failed" failed
return failed

same: procedure
  use arg sOne, sTwo
  if \SysFileExists(sOne) then return .false
  if \SysFileExists(sTwo) then return .false
  sA = .stream~new(sOne)
  sTextA = sA~charIn(1, sA~chars)
  sA~close
  sB = .stream~new(sTwo)
  sTextB = sB~charIn(1, sB~chars)
  sB~close
  return sTextA == sTextB
