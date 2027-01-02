/* split_c.rex FROM TO - the same C program with one statement to a line, so that a count of lines says something.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 January 2027. */
  parse arg from to
  s=.stream~new(from); s~open("READ"); t=s~charIn(1,s~chars); s~close
  out=.mutableBuffer~new; round=0; quote=""; i=1; start=.true
  do while i<=t~length
    c=t~substr(i,1)
    select
      when quote\=="" then do
        if c=="\" then do; out~append(t~substr(i,2)); i=i+2; iterate; end
        if c==quote then quote=""
      end
      when c=="#" & start then do
        do while i<=t~length
          c=t~substr(i,1); out~append(c); i=i+1
          if c=="0a"x then if t~substr(i-2,1)\=="\" then leave
        end
        iterate
      end
      when t~substr(i,2)=="/*" then do; e=t~pos("*/",i+2); out~append(t~substr(i,e+2-i)); i=e+2; iterate; end
      when t~substr(i,2)=="//" then do; e=t~pos("0a"x,i); if e=0 then e=t~length+1; i=e; iterate; end
      when c=='"' | c=="'" then quote=c
      when c=="(" | c=="[" then round=round+1
      when c==")" | c=="]" then round=round-1
      otherwise nop
    end
    out~append(c)
    if c=="0a"x then start=.true; else if c\==" " then start=.false
    if quote=="" & round=0 then if pos(c,";{}")>0 then do; out~append("0a"x); start=.true; end
    i=i+1
  end
  s=.stream~new(to); s~open("WRITE REPLACE"); s~charOut(out~string); s~close
