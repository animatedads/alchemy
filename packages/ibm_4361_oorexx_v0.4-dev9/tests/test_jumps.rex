/* The machine that jumps against the one that steps: the same state, byte for byte.  rexx test_jumps.rex CONF FOLDER START LEARN OPERATE [ROUNDS]
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir start learn operate rounds .; if rounds="" then rounds=1
a=build(conf,dir,start); b=build(conf,dir,start); f="/tmp/jumps."random(1,99999); bad=0
do round=1 to rounds
  l=.S370Learner~new(b~cpu); b~cpu~trace=l; t=time("F"); b~run(learn); t1=time("F")-t; b~cpu~trace=.nil; l~publish
  j=b~cpu~jumps; k=b~cpu~jumped; t=time("F"); b~run(operate); t2=time("F")-t
  say "round" round": learned" l~learned "behaviours," l~published "starts," l~changing "changing inputs," format(learn/(t1/1000000),,0) "a second; operating:" format(100*(b~cpu~jumped-k)/operate,,1)"% jumped," format((b~cpu~jumped-k)/max(1,b~cpu~jumps-j),,1) "a jump," format(operate/(t2/1000000),,0) "a second"
end
a~cpu~jumping=.false; t=time("F"); a~run((learn+operate)*rounds); t=time("F")-t; say "stepping:" format((learn+operate)*rounds/(t/1000000),,0) "a second"
if a~cpu~ic\=b~cpu~ic then do; say "FAIL: not at the same instruction" a~cpu~ic b~cpu~ic; exit 1; end
n=.S370State~save(a,f"a"); k=.S370State~save(b,f"b"); x=charin(f"a",1,n+99); y=charin(f"b",1,k+99); address command "rm -f" f"a" f"b"
if x\==y then do; say "FAIL: the states differ, at byte" x~compare(y) "PSW" a~cpu~pswString~c2x b~cpu~pswString~c2x; p=x~compare(y); say x~substr(max(1,p-60),120)~translate(xrange("20"x,"7E"x)||copies(".",161),xrange("20"x,"7E"x)||xrange("00"x,"1F"x)||xrange("7F"x,"FF"x)); exit 1; end
say "PASS the same state," n "bytes, at instruction" a~cpu~ic; exit 0
build: procedure; parse arg conf,dir,start; m=.S370Configuration~read(conf)~in(dir)~offline("tn3270 vnet")~build; if start~length>4 then .S370State~load(m,start,"changed"); else m~load(start~right(4,0)); return m
::requires "S370State.cls"
::requires "S370Configuration.cls"
::requires "S370Jumps.cls"
