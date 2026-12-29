/* The block engine against stepping, on MVS: two machines go on from one state, one of them with the engine, and are compared again and again.
   rexx test_block.rex CONFIG FOLDER STATE [INSTRUCTIONS [PIECE]]      Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf folder state many piece .; if many="" then many=3000000; if piece="" then piece=100000
a=build(); b=build(); if \b~cpu~useBlocks then do; say "SKIPPED: native/libs370block.so was not built (native/build.sh)"; exit 0; end
b~cpu~aside=.directory~new; ta=0; tb=0; done=0; from=a~cpu~ic
do while done<many
  k=random(piece%2,piece); t=time("F"); wa=a~run(k); u=time("F"); wb=b~run(k); v=time("F"); ta=ta+u-t; tb=tb+v-u; done=done+k; x=show(a); y=show(b)
  if wa\==wb | x\==y | a~cpu~memory~string\==b~cpu~memory~string then do
    say "FAIL after" a~cpu~ic-from "instructions" wa wb; say " stepping" x~left(900); say " blocks  " y~left(900); p=a~cpu~memory~string; q=b~cpu~memory~string; k=p~compare(q); if k>0 then say " storage" d2x(k-1,6) p~substr(k,16)~c2x q~substr(k,16)~c2x; exit 1
  end
end
n=a~cpu~ic-from; k=b~cpu~calls; b~cpu~trace=.Nobody~new; b~run(1000); if b~cpu~calls\=k | b~cpu~trace~n\=1000 then do; say "FAIL while somebody traces, every instruction has to be stepped:" b~cpu~trace~n; exit 1; end
say "PASS with a trace every instruction is stepped again"; say "PASS registers, PSW, keys, clock and storage are the same after" n "instructions;" "stepping" n*1000000%ta "a second, with blocks" n*1000000%tb "("format(ta/tb,,1)" times)," n%b~cpu~calls "instructions in a call"
list=.array~new; do o over b~cpu~aside~allIndexes; list~append(right(b~cpu~aside[o],9) o); end; list~sortWith(.DescendingComparator~new); if list~items>0 then say "done in ooRexx:" list~section(1,min(14,list~items))~makestring("L",", ")~space
exit 0
build: m=.S370Configuration~read(conf)~in(folder)~offline("tn3270 vnet")~build; .S370State~load(m,state,"changed"); return m
show: procedure; use arg m; s=m~cpu~state; o=""; do k over s~allIndexes~sort; v=s[k]; if v~isA(.array) then v=v~makestring("L",","); if k="f" | k="keys" | k="cpuid" then v=v~c2x; o=o k"="v; end; return o
::class Nobody                                             /* somebody who only counts */
::attribute n
::method init; expose n; n=0
::method note; expose n; n=n+1
::method interrupt
::requires "S370State.cls"
::requires "S370Configuration.cls"
