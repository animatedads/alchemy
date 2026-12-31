/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.     */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2); 0.1-dev2: Claude (Sonnet 5.6).                       */
/*----------------------------------------------------------------------------*/
/* run_tests.rex: the tests of notNotes' ooDialog front end.                  */
/* usage: rexx tests/run_tests.rex [NOTNOTES_SRC [OODIALOG_WASM_DIR]]         */
/*   NOTNOTES_SRC       src of alchemy_notnotes; - or nothing: ../alchemy_notnotes/src; */
/*                      rxa: every class is taken from the shipped notNotes.rxa instead      */
/*   OODIALOG_WASM_DIR  oodialog-wasm of animatedads/oorexx, with its site    */
/*                      built; given, the screen test runs too (it needs      */
/*                      python3 with Playwright and a Chromium).              */
/* The exit code is the number of tests that failed.                          */
parse arg notnotesSrc wasmDir .
parse source . . me
here = filespec("location", me)
if notnotesSrc == "" | notnotesSrc == "-" then notnotesSrc = here || "../../alchemy_notnotes/src"
failed = 0
work = "notnotes-test-work"
call SysMkDir work
sources = here || "../src"
if notnotesSrc == "rxa" then do
  /* the shipped archive itself: every class comes out of notNotes.rxa */
  say "run_tests: taking every class from" here || "../notNotes.rxa"
  address system 'unzip -o -q "' || here || '../notNotes.rxa" -d "' || work || '/rxa"'
  if rc \= 0 then do
    say "run_tests: notNotes.rxa could not be unpacked, rc" rc
    return 1
  end
  sources = directory() || "/" || work || "/rxa"
  notnotesSrc = sources
end

say "run_tests: 1 of 2, the workspace without a screen (t01_model.rex), on this ooRexx" .rexxinfo~version
libraries = here || "../.."
estate = ""
if sources \== directory() || "/" || work || "/rxa" then do library over .array~of("oorexx_rasenfalcon_auth_roles_v0.1-dev2", "oorexx_ldap_identity_v0.1-dev9", "alchemy_objects_v0.8", "oorexx_crypto_v0.8.6")
  estate = estate || ":" || here || "../../" || library || "/src"
end
if sources == directory() || "/" || work || "/rxa" then libraries = sources
old = value("REXX_PATH", sources || ":" || notnotesSrc || ":" || libraries || estate, "ENVIRONMENT")
home = directory()
call directory work
address system 'rexx "' || here || 't01_model.rex"'
modelRc = rc
address system 'rexx "' || here || 't04_signin.rex"'
signRc = rc
call directory home
call value "REXX_PATH", old, "ENVIRONMENT"
if modelRc \= 0 then do
  failed += 1
  say "run_tests: t01_model FAILED, rc" modelRc
end
else say "run_tests: t01_model passed"
if signRc \= 0 then do
  failed += 1
  say "run_tests: t04_signin FAILED, rc" signRc
end
else say "run_tests: t04_signin passed"

if wasmDir == "" then do
  say "run_tests: 2 of 2, the screen test, NOT RUN: no OODIALOG_WASM_DIR given"
  return failed
end
say "run_tests: 2 of 2, notNotes.rex on ooDialog/WASM in a phone-wide page (t02_ui.steps)"
tree = work || "/tree"
call SysMkDir tree
do file over .array~of(sources || "/NotNotesDialogs.cls", sources || "/NotNotesFrontEnd.cls", sources || "/ServiceSalesTracker.cls", sources || "/NotNotesLog.cls", sources || "/SiteVisits.cls", sources || "/NotNotesSignIn.cls", notnotesSrc || "/AlchemyNotNotes.cls")
  call SysFileCopy file, tree || "/" || filespec("name", file)
end
do library over .array~of("oorexx_rasenfalcon_auth_roles_v0.1-dev2/src/RasenFalconAuth.cls", "oorexx_ldap_identity_v0.1-dev9/src/IdentityDirectory.cls", "alchemy_objects_v0.8/src/AlchemySecurity.cls", "alchemy_objects_v0.8/src/AlchemyEvidence.cls", "oorexx_crypto_v0.8.6/src/crypto.cls")
  file = here || "../../" || library
  if libraries == sources then file = sources || "/" || filespec("name", library)
  call SysFileCopy file, tree || "/" || filespec("name", library)
end
do library over .array~of("oorexx_logging_v0.7/src/LoggingCore.cls", "oorexx_logging_v0.7/src/MethodInterposition.cls", "oorexx_logging_stream_target_v0.1/src/LogStreamTarget.cls")
  folder = tree || "/" || library~left(library~pos("/") - 1)
  call SysMkDir folder
  call SysMkDir folder || "/src"
  call SysFileCopy libraries || "/" || library, tree || "/" || library
end
call SysFileCopy sources || "/notNotes.rex", work || "/t02_ui.rex"
call SysFileCopy here || "t02_ui.steps", work || "/t02_ui.steps"
call SysFileCopy sources || "/notNotes.rex", work || "/t03_sites.rex"
call SysFileCopy here || "t03_sites.steps", work || "/t03_sites.steps"
call SysFileCopy sources || "/notNotes.rex", work || "/t05_signin.rex"
call SysFileCopy here || "t05_signin.steps", work || "/t05_signin.steps"
call SysFileCopy here || "t04_signin.rex", work || "/t04_signin.rex"
call SysFileCopy here || "t04_signin.expect", work || "/t04_signin.expect"
call SysFileCopy here || "t01_model.rex", work || "/t01_model.rex"
call SysFileCopy here || "t01_model.expect", work || "/t01_model.expect"
address system 'python3 "' || wasmDir || '/tools/oodtest.py" --tree "' || tree || '" "' || work || '/t01_model.rex" "' || work || '/t02_ui.rex" "' || work || '/t03_sites.rex" "' || work || '/t04_signin.rex" "' || work || '/t05_signin.rex"'
if rc \= 0 then do
  failed += 1
  say "run_tests: the screen test FAILED, rc" rc
end
else say "run_tests: the screen test passed (and the model tests on the WASM interpreter)"
return failed
