/* A machine without the block engine says so once, and says how to get it; one that was told to step, or that has the engine, says nothing.
   rexx test_notice.rex 0|1     1: the library is there.   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg there; bad=0; to=.Lines~new; .S370Notice~stream=to; e="ENVIRONMENT"
call value "S370_BLOCKS","0",e; call build ""; call check to~items=0,"S370_BLOCKS=0 is a choice"
call value "S370_BLOCKS","",e; call build "step"; call check to~items=0,"engine=step is a choice"
call build ""; call check to~items=1-there,"said when the library is missing, and only then"; call build ""; call check to~items=1-there,"said once"
if \there then do; l=to[1]; call check l~pos("native/build.sh FOLDER")>0,"how to build it:" l; parse var l "sh " f " FOLDER"; call check SysFileExists(f),"the script it names is there:" f; end
call check .S370Notice~warn("x") & \.S370Notice~warn("x"),"each text once"; call check to~items=2-there,"another text comes"
signal on any name NOLOG; p=.package~new("LoggingCore.cls"); signal off any; how="by the logging framework"; call check to~lastItem~word(1)\=="WARN","the framework writes the line, not the way round it:" to~lastItem; signal ON1
NOLOG: how="without the logging framework"; call check to~lastItem=="WARN  ibm_4361: x","the line without the framework:" to~lastItem
ON1: signal off any
say word("PASS FAIL",1+(bad>0)) "the notice about the block engine, library" word("missing there",1+there)"," how
exit bad>0
build: use arg engine; c=.S370Configuration~new("NOTE"); if engine\=="" then c~processor["engine"]=engine; m=c~build; return
check: use arg ok,what; if \ok then do; bad=bad+1; say "FAIL" what; end; return
::class Lines subclass Array
::method lineout; use arg l; self~append(l); return 0
::requires "S370Configuration.cls"
