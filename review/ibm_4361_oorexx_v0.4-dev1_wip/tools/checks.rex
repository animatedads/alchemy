/* Boot and list program interruptions, with the instructions before the last ones.  rexx checks.rex CONF FOLDER UNIT INSTRUCTIONS
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse arg conf dir unit n .
m=.S370Machine~new; m~configure(conf,dir); m~load(unit~right(4,0)); w=.watcher~new; m~cpu~trace=w
do forever
  why=m~run(n); if why\="IDLE" then leave
  d=m~channels~device("0009"); if d~lines~items=0 | w~asked=d~lines~items then leave; w~asked=d~lines~items; d~reply(""); m~channels~resume("0009",m~cpu)
end
say why m~cpu~reason m~cpu~ic m~cpu~pswString~c2x; do l over m~channels~device("0009")~lines; say "0009|" l; end
w~show
::options digits 20
::class watcher
::attribute asked
::method init; expose ring list; ring=.queue~new; list=.queue~new; self~asked=0
::method note; expose ring; use arg ia,d,r,cpu; ring~queue(ia d[11]~c2x r[1] r[2] r[3] r[15] r[16]); if ring~items>25 then ring~pull
::method interrupt
  expose ring list; use arg kind,code,ia,cpu
  if kind\="PGM" then do; if kind="EXT" then return; return; end
  if code=16|code=17 then return
  t="PGM" code "at" d2x(ia,6) "ic" cpu~ic "psw" cpu~pswString~c2x; do i=1 to 0; end; x=""; do i=0 to 15; x=x d2x(cpu~gpr(i),8); end
  list~queue(t || "0a"x || "  " || x || "0a"x || self~recent); if list~items>8 then list~pull
::method recent; expose ring; s=""; do l over ring; s=s"  "d2x(l~word(1),6) l~word(2); end; return s
::method show; expose list; do l over list; say l; end
::requires "S370Machine.cls"
