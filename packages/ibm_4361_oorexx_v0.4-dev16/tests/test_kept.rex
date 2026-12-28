/* A machine that uses a kept collection of stored operations against one that steps: the same state, byte for byte.
   rexx test_kept.rex CONF FOLDER START PATHS RUN      Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir start file n .
q=.S370Paths~load(file); q~install; a=build(conf,dir,start); b=build(conf,dir,start); b~cpu~paths=q
b~run(n); a~run(n); f="/tmp/kept."random(1,99999); .S370State~save(a,f"a"); .S370State~save(b,f"b"); x=charin(f"a",1,chars(f"a")); y=charin(f"b",1,chars(f"b")); call lineout f"a"; call lineout f"b"; call SysFileDelete f"a"; call SysFileDelete f"b"
if x\==y | b~cpu~reason~pos("SYNTAX")>0 then do; say "FAIL: the states differ, at byte" x~compare(y) "PSW" a~cpu~pswString~c2x b~cpu~pswString~c2x b~cpu~reason; exit 1; end
say "PASS the same state," x~length "bytes, at instruction" a~cpu~ic; exit 0
build: procedure; parse arg conf,dir,start; m=.S370Configuration~read(conf)~in(dir)~offline("tn3270 vnet")~build; .S370State~load(m,start,"changed"); return m
::requires "S370State.cls"
::requires "S370Configuration.cls"
::requires "S370Paths.cls"
