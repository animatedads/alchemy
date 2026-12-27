/* Compare our trace with the witness's log.  rexx compare.rex OURS WITNESS.LOG [MAX]
   Both are read as instruction addresses with their first two bytes and all registers before the instruction. A loop that waits
   with TIO is taken once. Shows where the paths part, and which registers differed while the path was the same.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse arg ours wit max .
if max="" then max=1000000000
a=.ourTrace~new(ours); b=.witTrace~new(wit); n=0; diffs=0; seen=.directory~new; last=.queue~new; same=0
do while n<max
  x=a~next; y=b~next; if x==.nil | y==.nil then do; say "END OF" word("ours witness",1+(y==.nil)) "after" n "steps with the same path"; leave; end
  if x~left(6)\==y~left(6) then do
    say "PATHS PART after" n "steps; ours" show(x) "witness" show(y); do l over last; say "   before:" show(l); end
    say "  ours   " x~substr(7)~c2x; say "  witness" y~substr(7)~c2x
    do 6; y=b~next; x=a~next; if x==.nil|y==.nil then leave; say "   after:  ours" show(x) " witness" show(y); end
    leave
  end
  n=n+1; last~queue(x); if last~items>8 then last~pull
  if y~length<70 then iterate                              /* registers not logged */
  if x\==y then do
    r=""; do i=0 to 15; p=7+i*4; if x~substr(p,4)\==y~substr(p,4) then r=r "R"i"="||x~substr(p,4)~c2x"/"y~substr(p,4)~c2x; end
    names=""; do i=1 to r~words; names=names r~word(i)~makearray("=")[1]; end
    if names\=seen["now"] then do; seen["now"]=names; diffs=diffs+1; if diffs<=25 then say "REGISTERS at step" n show(x)":" r; end
  end
  else do; same=same+1; seen["now"]=""; end
end
say "steps" n "with all registers the same" same "places where registers began to differ" diffs
exit
show: return arg(1)~left(4)~c2x~right(6) arg(1)~substr(5,2)~c2x
::options digits 20
::class folded
::method init; expose hold eof; hold=.array~new; eof=0
::method next
  expose hold eof
  do forever
    do while hold~items<48, \eof; z=self~raw; if z==.nil then eof=1; else hold~append(z); end
    if hold~items=0 then return .nil
    /* a TIO loop: the next 2 to 4 instructions are the same as the ones after them */
    folded=0
    do p=2 to 4 while hold~items>=2*p
      if hold[1]~left(6)\==hold[p+1]~left(6) then iterate
      tio=0; eq=1; do i=1 to p; if hold[i]\==hold[p+i] then do; eq=0; leave; end; if hold[i]~subchar(5)=="9D"x then tio=1; end
      if eq & tio then do; do p; hold~delete(1); end; folded=1; leave; end
    end
    if \folded then do; x=hold[1]; hold~delete(1); return x; end
  end
::class ourTrace subclass folded
::method init; expose f b p; use arg path; self~init:super; f=.stream~new(path); f~open("read binary"); b=""; p=1
::method raw
  expose f b p
  if p>b~length then do; if f~chars=0 then return .nil; b=f~charin(,70000); p=1; end
  x=b~substr(p,70); p=p+70; if x~strip=="" then return .nil; return x
::class witTrace subclass folded
::method init; expose f held; use arg path; self~init:super; f=.stream~new(path); f~open("read"); held=""
::method raw
  expose f held
  do forever
    if held\=="" then do; l=held; held=""; end; else do; if f~lines=0 then return .nil; l=f~linein; end
    q=l~pos("INST="); if q=0 then iterate
    x=d2c(x2d(l~substr(q-7,6)),4)||x2c(l~substr(q+5,4)); r=""
    do while r~length<64
      if f~lines=0 then return .nil
      l=f~linein; if l~pos("INST=")>0 then do; held=l; r="?"; leave; end       /* a floating point instruction: no general registers logged */
      g=l~pos("GR00="); if g=0 then g=l~pos("GR04="); if g=0 then g=l~pos("GR08="); if g=0 then g=l~pos("GR12="); if g=0 then iterate
      t=l~substr(g); do i=1 to 4; r=r||x2c(t~word(i)~substr(6,8)); end
    end
    return x||r
  end
