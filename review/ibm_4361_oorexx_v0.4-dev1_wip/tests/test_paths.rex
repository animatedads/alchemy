/* Learn the paths of a stretch, then run it by stored operations and by stepping: the same state, byte for byte.
   rexx test_paths.rex CONF FOLDER START LEARN RUN [FILE]    PATHS_HOT and PATHS_TOP in the environment choose other numbers
      Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir start learn n keep .
hot=value("PATHS_HOT",,"ENVIRONMENT"); a=build(conf,dir,start); p=.S370Paths~new; if hot\=="" then p~hot=hot; p~learn(a~cpu); t=time("F"); a~run(learn); say "learned" p~items "paths," p~lines~items "lines," format(learn/((time("F")-t)/1000000),,0) "a second"
top=value("PATHS_TOP",,"ENVIRONMENT"); if top\=="" then do; p~keep(top); say "kept" p~items "paths," p~lines~items "lines"; end
f="/tmp/paths."random(1,99999); if keep="" then keep=f"p"; p~save(keep); q=.S370Paths~load(keep); a=build(conf,dir,start); q~install
b=build(conf,dir,start); b~cpu~paths=q
t=time("F"); b~run(n); t2=time("F")-t; t=time("F"); a~run(n); t1=time("F")-t; say "stepping" format(n/(t1/1000000),,0)", by stored operations" format(n/(t2/1000000),,0) "a second:" format(t1/t2,,2) "times"
if a~cpu~ic\=b~cpu~ic then do; say "FAIL: not at the same instruction" a~cpu~ic b~cpu~ic b~cpu~reason; exit 1; end
l=.S370State~save(a,f"a"); k=.S370State~save(b,f"b"); x=charin(f"a",1,l+99); y=charin(f"b",1,k+99); address command "rm -f" f"a" f"b" f"p"
if x\==y then do; say "FAIL: the states differ, at byte" x~compare(y) "PSW" a~cpu~pswString~c2x b~cpu~pswString~c2x; exit 1; end
say "PASS the same state," l "bytes, at instruction" a~cpu~ic; exit 0
build: procedure; parse arg conf,dir,start; m=.S370Configuration~read(conf)~in(dir)~offline("tn3270 vnet")~build; if start~length>4 then .S370State~load(m,start,"changed"); else m~load(start~right(4,0)); return m
::requires "S370State.cls"
::requires "S370Configuration.cls"
::requires "S370Paths.cls"
