/* S370Bare.cls - small programs for a machine without an operating system. One line, one instruction:  LABEL: MNEMONIC operands
   An address is a label, X'...' below 4096 without a base, or displacement(base). The program lies at X'1000' and register 12 points there.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 December 2026. */
::options digits 20
::class S370Bare public
::method isa class private
  expose ops
  if \var("ops") then do; ops=.directory~new; do l over .stream~new(.context~package~findProgram("s370.isa"))~arrayin; if l=="" | "#!"~pos(l~left(1))>0 then iterate; parse var l c "|" m "|" f "|" .; ops[m~strip]=.array~of(c~strip,f~strip); end; ops["STCK"]=.array~of("B205","S"); end
  return ops
::method assemble class
  use arg lines
  ops=self~isa; at=4096; labels=.directory~new; todo=.array~new
  do l over lines
    if l~pos(":")>0 then do; parse var l name ":" l; labels[name~strip]=at; end
    parse var l m o .; if m=="" then iterate; if ops[m]==.nil then raise syntax 40.900 array("no such instruction:" l); todo~append(.array~of(m,o)); if ops[m][2]="RR" then at=at+2; else at=at+4
  end
  out=""
  do t over todo
    parse value ops[t[1]][1] ops[t[1]][2] with c f; o=t[2]
    select case f
      when "RR" then do; parse var o a "," b; if b=="" then do; b=a; a=0; end; out=out||x2c(c||d2x(a)d2x(b)); end
      when "RX" then do; parse var o a "," b; x=0; if b~pos("(")>0 then do; parse var b h "(" i ")"; if labels[h]\==.nil then do; b=h; x=i; end; end; out=out||x2c(c||d2x(a)||d2x(x)self~address(b,labels)); end
      when "RS" then do; parse var o a "," r "," b; out=out||x2c(c||d2x(a)d2x(r)self~address(b,labels)); end
      when "SI" then do; parse var o b "," i; if i=="" then i="00"; else i=i~substr(3)~strip("T","'"); out=out||x2c(c||i||self~address(b,labels)); end
      otherwise do; if c="9C" | c="9D" | c="9E" | c="9F" | c="80" | c="82" then c=c"00"; out=out||x2c(c||self~address(o,labels)); end
    end
  end
  return out,labels
::method address class private
  use arg a,labels
  if a~left(2)="X'" then return "0"a~substr(3)~strip("T","'")~right(3,"0")
  if a~pos("(")>0 then do; parse var a d "(" b ")"; return d2x(b)d2x(d,3); end
  if labels[a]==.nil then raise syntax 40.900 array("no such label:" a)
  return "C"d2x(labels[a]-4096,3)
