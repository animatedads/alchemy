/* Adding nothing (or taking nothing away) is a banned convention: it does not make a number of a string, and hides errors.
   rexx check_plus_zero.rex FILE ...    exit 1 when one is found. Strings are looked into as well, because S370Paths writes ooRexx; comments are not.
   Rule: Tom Dyer. Code: Claude (Opus 5.6). */
parse arg files; bad=0; n=0
do f over files~makearray(" ")
  s=.stream~new(f); depth=0; k=0; n=n+1
  do l over s~arrayin
    k=k+1; t=""; do i=1 to l~length                          /* leave the comments out */
      two=l~substr(i,2); if two=="/*" then do; depth=depth+1; i=i+1; iterate; end; if two=="*/" then do; depth=depth-1; i=i+1; iterate; end
      if depth=0 then t=t||l~subchar(i)
    end
    do sign over .array~of("+","-")
      p=t~pos(sign); do while p>0
        rest=t~substr(p+1)~strip("L"); before=t~left(p-1)~strip("T")~right(1)
        after=rest~substr(2,1)
        if rest~left(1)=="0" & \after~matchchar(1,"0123456789.xX") & before~matchchar(1,xrange("ALNUM")||"_.!?)]'"||'"') & after\=='"' & after\=="'" then do; say f":"k":" l~strip~left(140); bad=bad+1; leave; end
        p=t~pos(sign,p+1)
      end
    end
  end
  s~close
end
say n "files," bad "places that add nothing"; exit bad>0
