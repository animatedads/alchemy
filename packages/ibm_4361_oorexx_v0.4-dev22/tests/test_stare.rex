/* test_stare.rex - TIO and a branch back to it until the channel is ready: counted at once with the block engine, one by one without it. Both must be the same machine
   at every moment. A bare machine reads a card image from a disk that takes its time and stares, with other events in between.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 December 2026 */
numeric digits 20
parse arg seed .; if seed="" then seed=1; call random 1,9,seed; bad=0; ways=0; m=.S370Machine~new; if \m~cpu~useBlocks then do; say "SKIPPED: native/libs370block.so was not built"; exit 0; end
do n=1 to 60
  mask=random(1,7); wait=random(200,40000); step=random(1,2997); gap=random(-1,2); a=bare(.true,mask,wait,gap); b=bare(.false,mask,wait,gap); most=0
  do k=1 to 40; t=a~cpu~ic; wa=a~run(step); wb=b~run(step); x=see(a) wa; y=see(b) wb; if x\==y then do; bad=bad+1; say "NOT THE SAME: case" n "seed" seed "mask" mask "wait" wait "step" step "x" k":" x "|" y; leave; end; end
  if b~cpu~peek(1536,4)~c2d>0 then ways=ways+1; a~close; b~close
end
if ways<30 then do; bad=bad+1; say "only" ways "programs came round: this test proves nothing"; end
/* the staring must be gone: the operations that still come back to ooRexx are counted */
a=bare(.true,2,40000,0); a~cpu~aside=.directory~new; a~run(400000); n=a~cpu~aside["OP_9D"]; if n>200 then do; bad=bad+1; say "TIO was done" n "times in 400000 instructions: it still stares"; end
say word("PASS FAIL",1+(bad>0)) "60 programs that stare at a channel, seen at 40 moments each;" ways "came round;" n "TIO instead of about 200000"; exit bad>0
see: use arg m; c=m~cpu; o=""; do i=0 to 15; o=o c~gpr(i); end; return c~ic c~now m~channels~nextDue c~cpuTimer c~pswString~c2x c~peek(64,16)~c2x c~peek(80,4)~c2x c~peek(1536,4)~c2x o
/* start the channel, stare until it is ready, count, begin again */
bare: use arg blocks,mask,wait,gap
  m=.S370Machine~new; if blocks then m~cpu~useBlocks; m~attach("0190",.slow~new(wait)); c=m~cpu; p=.array~of("LA 2,X'500'","ST 2,X'048'","LOOP: SIO X'190'")
  if gap<0 then p~appendAll(.array~of("WAIT: LA 5,1(5)","TIO X'190'")); else p~append("WAIT: TIO X'190'"); do max(gap,0); p~append("LA 5,1(5)"); end; p~append("BC" mask",WAIT"); p~appendAll(.array~of("L 3,X'600'","LA 3,1(3)","ST 3,X'600'","BC 15,LOOP"))
  code=.S370Bare~assemble(p); c~load(4096,code[1]); c~setGpr(12,4096); do i=88 to 120 by 8; c~load(i,"0002000000000BAD"x); end; c~load(1280,"0300000020000001"x); c~load(0,"0000000000001000"x); c~loadPsw(c~peek(0,8)); return m
::class slow subclass S370Device
::method init; expose wait; use arg wait; self~init:super
::method delay; expose wait; return wait
::method execute; return self~ok
::options digits 20
::requires "S370Machine.cls"
::requires "S370Bare.cls"
