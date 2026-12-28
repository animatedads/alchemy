/* CursedTrial.cls - before, cursed, taken back, repaired: how many pings of PC1 the mainframe answers in each of them.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 December 2026. */
::options digits 20
::class CursedTrial public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-28"
::constant TARGET "10.43.61.2"
/* the host: an object with  wait(until)  that lets time go by until until~arrived or it gives up */
::method init; expose lab host pings sequence; use arg lab,host,pings=10; sequence=0
::method probe                                             /* answers: good ones of small and of large pings, wrong machine, storms, reasons */
  expose lab host pings sequence
  use arg curse=.nil
  pc=lab~stations["PC1"]; mvs=lab~stations["MVS"]; lab~clear; r=.directory~new; do k over .array~of("small","large","wrong"); r[k]=0; end
  do i=1 to pings; if curse\==.nil then curse~during(lab)
    if pc~knows(self~TARGET)==.nil then do; pc~who(self~TARGET); host~wait(.CursedUntil~new(pc,self~TARGET)); end
    size="small"; bytes=56; if i//2=0 then do; size="large"; bytes=1200; end; sequence=sequence+1; pc~replies~empty; pc~ping(self~TARGET,sequence,bytes); host~wait(.CursedUntil~new(pc,sequence))
    from=pc~replies[sequence]; if from==.nil then iterate; if from\==mvs~mac | pc~knows(self~TARGET)\==mvs~mac then r["wrong"]=r["wrong"]+1; else r[size]=r[size]+1
  end
  r["of"]=pings; r["storm"]=lab~storm; r["why"]=lab~reasons; return r
::method text class
  use arg r
  if r["small"]+r["large"]=r["of"] then t="works"; else if r["small"]+r["large"]+r["wrong"]=0 then t="DEAD"; else if r["wrong"]=r["of"] then t="LIES"; else t="SICK"
  o=left(t,6) (r["small"]+r["large"])"/"r["of"]; if r["small"]\=r["large"] then o=o "("r["small"] "small," r["large"] "large)"; if r["wrong"]>0 then o=o"," r["wrong"] "answered by another machine"; if r["storm"]>0 then o=o", STORM"; return o
::method verdict class; use arg r; return self~text(r)~word(1)
::method run                                               /* all the phases of one curse; answers an array of four probes, or three when nothing had to be repaired */
  expose lab
  use arg class,listener
  c=class~new; o=.array~new; listener~line(""); listener~line("===" class~id "===" class~story)
  o~append(self~said(listener,"before",self~probe)); c~bring(lab); o~append(self~said(listener,"cursed",self~probe(c))); c~sorry(lab); lab~pump; o~append(self~said(listener,"taken back",self~probe))
  if self~class~verdict(o[3])\=="works" then do; how=c~repair(lab); if how\=="" then o~append(self~said(listener,"repaired",self~probe,how)); end; return o
::method said private; use arg listener,phase,r,how=""; listener~line("  "left(phase,11) self~class~text(r)); if how\=="" then listener~line("              by:" how); if r["why"]\=="" then listener~line("              lost:" r["why"]); return r
::class CursedUntil public
::method init; expose pc what; use arg pc,what
::method arrived; expose pc what; if what~datatype("W") then return pc~replies[what]\==.nil; return pc~knows(what)\==.nil
/* without a mainframe only the cables need time */
::class CursedNobody public
::method init; expose lab; use arg lab
::method wait; expose lab; use arg until; do 3; lab~pump; if until~arrived then return; end
::requires "Curses.cls"
