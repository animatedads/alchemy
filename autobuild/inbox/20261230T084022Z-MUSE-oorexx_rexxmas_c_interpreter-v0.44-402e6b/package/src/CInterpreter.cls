/* Rexxmas C interpreter -- independent object execution, fixed int32 profile. */
::class CLexer public
::method scan class
  use strict arg s,headers=.nil,macros=.nil,depth=0,dialect=.nil,rawMode=0,macroStacks=.nil
  numeric digits 40
  if dialect==.nil then dialect=.CDialect~new
  if headers==.nil then headers=.table~new
  if macros==.nil then macros=.table~new
  if macroStacks==.nil then macroStacks=.table~new
  phase=self~phaseSource(s,dialect); s=phase[1]; locations=phase[2]
  if depth>16 then raise syntax 93.900 additional("PP: header nesting limit")
  a=.array~new; pending=.array~new; cond=.array~new; enabled=1
  i = 1; ln = 1; delta=0; lineStart=1
  letters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_"
  digits = "0123456789"
  do while i <= length(s)
    if locations\==.nil then ln=locations[i]
    ch = substr(s,i,1)
    if ch = "0a"x then do
      ln += 1; i += 1; lineStart=1; iterate
    end
    if pos(ch,"20090b0c0d"x)>0 then do; i+=1; iterate; end
    if \enabled & (ch\=="#" | \lineStart) then do
      lineStart=0; i+=1; iterate
    end
    if ch=="#" & \rawMode & lineStart then do
      start=i+1
      do while i<=length(s) & substr(s,i,1)\="0a"x
        i+=1
      end
      directive=substr(s,start,i-start)
      if locations\==.nil then if i<=locations~items then ln=locations[i]
      ws="20090b0c0d"x; k=1
      do while k<=length(directive) & pos(substr(directive,k,1),ws)>0; k+=1; end
      begin=k
      do while k<=length(directive) & pos(substr(directive,k,1),ws)=0; k+=1; end
      action=substr(directive,begin,k-begin)
      do while k<=length(directive) & pos(substr(directive,k,1),ws)>0; k+=1; end
      last=length(directive)
      do while last>=k
        if pos(substr(directive,last,1),ws)=0 then leave
        last-=1
      end
      rest=substr(directive,k,max(0,last-k+1))
      self~expandSequence(a,pending,macros,.table~new,dialect)
      pending=.array~new
      if wordpos(action,"ifdef ifndef if")>0 then do
        chosen=0
        if enabled then do
          select
            when action=="ifdef" then chosen=self~isDefined(macros,rest)
            when action=="ifndef" then chosen=\self~isDefined(macros,rest)
            otherwise do
              chosen=self~conditionValue(rest,headers,macros,depth,dialect,ln+delta)
            end
          end
        end
        cond~append(.array~of(enabled,chosen,0)); enabled=enabled & chosen
        iterate
      end
      if action=="elif" then do
        if cond~items=0 then raise syntax 93.900 additional("PP: unmatched elif")
        c=cond[cond~items]
        if c[3] then raise syntax 93.900 additional("PP: elif after else")
        enabled=0
        if c[1] & \c[2] then do
          enabled=self~conditionValue(rest,headers,macros,depth,dialect,ln+delta)
          c[2]=enabled
        end
        iterate
      end
      if action=="else" then do
        if cond~items=0 then raise syntax 93.900 additional("PP: unmatched else")
        c=cond[cond~items]
        if c[3] then raise syntax 93.900 additional("PP: duplicate else")
        c[3]=1; enabled=c[1] & \c[2]; iterate
      end
      if action=="endif" then do
        if cond~items=0 then raise syntax 93.900 additional("PP: unmatched endif")
        c=cond[cond~items]; cond~delete(cond~items)
        enabled=c[1]; iterate
      end
      if \enabled then iterate
      select
        when action=="" then nop
        when action=="define" then do
          j=1
          do while j<=length(rest) & pos(substr(rest,j,1),letters||digits)>0
            j+=1
          end
          name=left(rest,j-1)
          if name="" | pos(left(name,1),letters)=0 then raise syntax 93.900 additional("PP: macro name required")
          if dialect~predefined~hasIndex(name) | name=="__LINE__" then raise syntax 93.900 additional("PP: predefined macro cannot be redefined" name)
          params=.nil; variadic=0
          if substr(rest,j,1)=="(" then do
            close=pos(")",rest,j+1)
            if close=0 then raise syntax 93.900 additional("PP: unterminated macro parameters")
            plist=strip(translate(substr(rest,j+1,close-j-1),"   ","090b0c"x)); params=.array~new
            seen=.table~new
            if plist\="" then do
              do forever
                parse var plist param "," plist
                param=strip(param)
                if param=="..." then do
                  if dialect~early then raise syntax 93.900 additional("DIALECT: variadic macros require C99")
                  if plist\="" then raise syntax 93.900 additional("PP: variadic parameter must be last")
                  variadic=1; params~append("__VA_ARGS__"); leave
                end
                if param=="__VA_ARGS__" then raise syntax 93.900 additional("PP: reserved macro parameter")
                if param="" | verify(param,letters||digits)>0 | pos(left(param,1),letters)=0 then raise syntax 93.900 additional("PP: invalid macro parameter")
                if seen~hasIndex(param) then raise syntax 93.900 additional("PP: duplicate macro parameter")
                seen[param]=1; params~append(param)
                if plist="" then leave
              end
            end
            j=close+1
          end
          replacement=strip(substr(rest,j))
          raw=self~scan(replacement,.table~new,.table~new,depth+1,dialect,1)
          raw~delete(raw~items)
          macros[name]=.array~of(params,raw,variadic)
        end
        when action=="undef" then do
          if dialect~predefined~hasIndex(rest) | rest=="__LINE__" then raise syntax 93.900 additional("PP: predefined macro cannot be undefined" rest)
          macros~remove(rest)
        end
        when action=="include" then do
          if (left(rest,1)=="<" & right(rest,1)==">") | (left(rest,1)=='"' & right(rest,1)=='"') then do
            header=substr(rest,2,length(rest)-2)
            if \headers~hasIndex(header) then raise syntax 93.900 additional("PP: unregistered virtual header" header)
            if dialect~early & wordpos(header,"stdint.h stdbool.h")>0 then raise syntax 93.900 additional("DIALECT: header requires C99" header)
            if header=="stdalign.h" & wordpos(dialect~standard,"c11 c17 c23")==0 then raise syntax 93.900 additional("DIALECT: stdalign.h requires C11")
            body=headers[header]
            if header=="stdbool.h" & dialect~standard=="c23" then body="#define __bool_true_false_are_defined 1"
            if header=="stdalign.h" & dialect~standard=="c23" then body=""
            h=self~scan(body,headers,macros,depth+1,dialect,0,macroStacks)
            do j=1 to h~items-1
              a~append(h[j])
            end
          end
          else raise syntax 93.900 additional("PP: malformed include")
        end
        when action=="line" then do
          ts=self~scan(rest,.table~new,.table~new,depth+1,dialect,1); ts~delete(ts~items)
          do q over ts; q[6]=ln+delta; end
          expanded=.array~new
          self~expandSequence(expanded,ts,macros,.table~new,dialect)
          if expanded~items\=1 then raise syntax 93.900 additional("PP: #line requires one decimal line number (filename override not modeled)")
          n=expanded[1][2]
          if expanded[1][1]\=="num" | verify(n,"0123456789")\=0 | n<1 | n>2147483647 then raise syntax 93.900 additional("PP: invalid #line")
          delta=n-ln-1
        end
        when action=="error" then raise syntax 93.900 additional("PP: #error" rest)
        when action=="pragma" then self~macroPragma(rest,macros,macroStacks,dialect)
        otherwise raise syntax 93.900 additional("PP: unsupported directive" action)
      end
      iterate
    end
    lineStart=0; tokenStart=i; gap=0
    if i>1 then gap=pos(substr(s,i-1,1),"20090a0b0c0d"x)>0
    if ch=="L" & (substr(s,i+1,1)=="'" | substr(s,i+1,1)=='"') then do
      if wordpos(dialect~name,"iso gnu")==0 | dialect~abi\=="linux-lp64" then raise syntax 93.900 additional("ABI_UNSUPPORTED: wide literal execution character set")
      quote=substr(s,i+1,1); i+=2; vals=""
      do while i<=length(s)
        if substr(s,i,1)==quote then leave
        if substr(s,i,1)=="0a"x then raise syntax 93.900 additional("LEX: newline in wide literal")
        row=self~wideScalar(s,i,ln); vals=space(vals row[1]); i=row[2]
      end
      if i>length(s) then raise syntax 93.900 additional("LEX: unterminated wide literal")
      i+=1
      if quote=="'" then do
        if words(vals)\=1 then raise syntax 93.900 additional("LEX: one wide character required")
        pending~append(.array~of("num",vals,ln,substr(s,tokenStart,i-tokenStart),gap,ln+delta))
      end
      else pending~append(.array~of("wide",vals,ln,substr(s,tokenStart,i-tokenStart),gap,ln+delta))
      iterate
    end
    if pos(ch,letters) > 0 then do
      start = i; i += 1
      do while i <= length(s) & pos(substr(s,i,1),letters||digits)>0
        i += 1
      end
      name=substr(s,start,i-start)
      pending~append(.array~of("id",name,ln,name,gap,ln+delta))
      iterate
    end
    if pos(ch,digits)>0 | (ch=="." & pos(substr(s,i+1,1),digits)>0) then do
      start=i; i+=1
      do while i<=length(s)
        c=substr(s,i,1); prev=translate(substr(s,i-1,1))
        if pos(c,letters||digits||".")>0 then do; i+=1; iterate; end
        hex=translate(substr(s,start,2))=="0X"
        if wordpos(c,"+ -")>0 & ((\hex & prev=="E") | (hex & prev=="P")) then do; i+=1; iterate; end
        leave
      end
      t=substr(s,start,i-start)
      if dialect~early & pos("LL",translate(t))>0 then raise syntax 93.900 additional("DIALECT: long long literal requires C99 at line" ln)
      if translate(left(t,2))=="0B" & dialect~standard\=="c23" then raise syntax 93.900 additional("DIALECT: binary literal requires C23 at line" ln)
      pending~append(.array~of("num",t,ln,t,gap,ln+delta)); iterate
    end
    if ch=='"' then do
      i+=1; out=""
      do until i>length(s)
        c=substr(s,i,1); i+=1
        if c=='"' then leave
        if c=="0a"x then raise syntax 93.900 additional("LEX line" ln "newline in string literal")
        if c=="\" then do
          escaped=self~escapeByte(s,i,ln); c=escaped[1]; i=escaped[2]
        end
        out=out||c
      end
      if c\=='"' then raise syntax 93.900 additional("LEX line" ln "unterminated string literal")
      pending~append(.array~of("string",out,ln,substr(s,tokenStart,i-tokenStart),gap,ln+delta)); iterate
    end
    if ch=="'" then do
      i+=1; c=substr(s,i,1); i+=1
      if c=="0a"x then raise syntax 93.900 additional("LEX line" ln "newline in character literal")
      if c=="\" then do
        escaped=self~escapeByte(s,i,ln); c=escaped[1]; i=escaped[2]
      end
      if substr(s,i,1)\="'" then raise syntax 93.900 additional("LEX line" ln "single-byte character literal required")
      i+=1
      pending~append(.array~of("num",c2d(c),ln,substr(s,tokenStart,i-tokenStart),gap,ln+delta)); iterate
    end
    three=substr(s,i,3)
    if wordpos(three,"<<= >>= ...")>0 then do
      pending~append(.array~of("sym",three,ln,three,gap,ln+delta)); i+=3; iterate
    end
    two=substr(s,i,2)
    if wordpos(two,"== != <= >= && || ++ -- += -= *= /= %= -> << >> &= |= ^=")>0 | (rawMode & two=="##") then do
      pending~append(.array~of("sym",two,ln,two,gap,ln+delta)); i+=2; iterate
    end
    if pos(ch,"{}();,[]=+-*/%<>!&.?:|^~")>0 | (rawMode & ch=="#") then do
      pending~append(.array~of("sym",ch,ln,ch,gap,ln+delta)); i+=1; iterate
    end
    raise syntax 93.900 additional("LEX line" ln "unsupported character:" ch)
  end
  if cond~items>0 then raise syntax 93.900 additional("PP: unterminated conditional")
  if rawMode then a=pending
  else self~expandSequence(a,pending,macros,.table~new,dialect)
  a~append(.array~of("eof","<eof>",ln))
  return a
::method wideScalar class private
  use strict arg s,i,ln
  numeric digits 40
  c=substr(s,i,1)
  if c=="\" then do
    e=substr(s,i+1,1)
    if wordpos(e,"u U x")>0 then do
      i+=2; n=0; count=0; target=0
      if e=="u" then target=4
      if e=="U" then target=8
      do while i<=length(s)
        if target>0 & count=target then leave
        d=pos(translate(substr(s,i,1)),"0123456789ABCDEF")-1
        if d<0 then leave
        n=n*16+d; count+=1; i+=1
        if n>1114111 then raise syntax 93.900 additional("LEX: wide scalar out of range")
      end
      if count=0 | (target>0 & count\=target) then raise syntax 93.900 additional("LEX: invalid wide escape")
      if n>=55296 & n<=57343 then raise syntax 93.900 additional("LEX: surrogate is not a Unicode scalar")
      return .array~of(n,i)
    end
    row=self~escapeByte(s,i+1,ln)
    return .array~of(c2d(row[1]),row[2])
  end
  n=c2d(c); i+=1
  if n<128 then return .array~of(n,i)
  select
    when n>=194 & n<=223 then do; k=1; n-=192; minval=128; end
    when n>=224 & n<=239 then do; k=2; n-=224; minval=2048; end
    when n>=240 & n<=244 then do; k=3; n-=240; minval=65536; end
    otherwise raise syntax 93.900 additional("LEX: invalid UTF-8 lead byte")
  end
  do j=1 to k
    if i>length(s) then raise syntax 93.900 additional("LEX: truncated UTF-8")
    d=c2d(substr(s,i,1)); i+=1
    if d<128 | d>191 then raise syntax 93.900 additional("LEX: invalid UTF-8 continuation")
    n=n*64+d-128
  end
  if n<minval | n>1114111 | (n>=55296 & n<=57343) then raise syntax 93.900 additional("LEX: invalid Unicode scalar")
  return .array~of(n,i)
::method escapeByte class private
  use strict arg s,i,ln
  numeric digits 40
  if i>length(s) then raise syntax 93.900 additional("LEX line" ln "unfinished escape")
  e=substr(s,i,1); i+=1
  select
    when e=="n" then c="0a"x
    when e=="r" then c="0d"x
    when e=="t" then c="09"x
    when e=="a" then c="07"x
    when e=="b" then c="08"x
    when e=="f" then c="0c"x
    when e=="v" then c="0b"x
    when e=="\" | e=="'" | e=='"' | e=="?" then c=e
    when pos(e,"01234567")>0 then do
      v=e+0
      do j=1 to 2
        if i>length(s) then leave
        d=substr(s,i,1)
        if pos(d,"01234567")=0 then leave
        v=v*8+d; i+=1
      end
      if v>255 then raise syntax 93.900 additional("LEX line" ln "octal escape exceeds byte")
      c=d2c(v)
    end
    when e=="x" then do
      v=0; digits=0
      do while i<=length(s)
        d=pos(translate(substr(s,i,1)),"0123456789ABCDEF")-1
        if d<0 then leave
        v=v*16+d; i+=1; digits+=1
        if v>255 then raise syntax 93.900 additional("LEX line" ln "hex escape exceeds byte")
      end
      if digits=0 then raise syntax 93.900 additional("LEX line" ln "hex escape needs digits")
      c=d2c(v)
    end
    otherwise raise syntax 93.900 additional("LEX line" ln "unsupported escape")
  end
  return .array~of(c,i)
::method phaseSource class private
  use strict arg source,dialect
  source=changestr("0d0a"x,source,"0a"x)
  nl="0a"x; map=.nil
  if pos("\"||nl,source)>0 then do
    map=.array~new; buf=""; i=1; line=1
    do while i<=length(source)
      if substr(source,i,2)=="\"||nl then do; i+=2; line+=1; iterate; end
      c=substr(source,i,1); buf=buf||c; map~append(line); i+=1
      if c==nl then line+=1
    end
    source=buf
  end
  /* Replace comments with whitespace before scanning directives, even
     in inactive groups. Quotes protect literal contents. */
  if pos("//",source)=0 & pos("/*",source)=0 then return .array~of(source,map)
  buf=""; i=1; quote=""
  do while i<=length(source)
    c=substr(source,i,1); pair=substr(source,i,2)
    if quote\="" then do
      buf=buf||c; i+=1
      if c=="\" & i<=length(source) then do; buf=buf||substr(source,i,1); i+=1; end
      else if c==quote then quote=""
      iterate
    end
    if c=='"' | c=="'" then do; quote=c; buf=buf||c; i+=1; iterate; end
    if pair=="//" then do
      if dialect~early then raise syntax 93.900 additional("DIALECT: // comment requires C99")
      do while i<=length(source) & substr(source,i,1)\==nl
        buf=buf||" "; i+=1
      end
      iterate
    end
    if pair=="/*" then do
      buf=buf||"  "; i+=2
      do while i<=length(source) & substr(source,i,2)\=="*/"
        if substr(source,i,1)==nl then buf=buf||nl
        else buf=buf||" "
        i+=1
      end
      if i>length(source) then raise syntax 93.900 additional("LEX: unterminated comment")
      buf=buf||"  "; i+=2; iterate
    end
    buf=buf||c; i+=1
  end
  return .array~of(buf,map)
::method isDefined class private
  use strict arg macros,name
  return name=="__LINE__" | macros~hasIndex(name)
::method macroPragma class private
  use strict arg rest,macros,stacks,dialect
  ts=self~scan(rest,.table~new,.table~new,0,dialect,1); ts~delete(ts~items)
  if ts~items\=4 then raise syntax 93.900 additional("PP: unsupported pragma" rest)
  op=ts[1][2]; name=ts[3][2]
  if wordpos(op,"push_macro pop_macro")=0 | ts[2][2]\=="(" | ts[3][1]\=="string" | ts[4][2]\==")" then raise syntax 93.900 additional("PP: unsupported pragma" rest)
  if dialect~predefined~hasIndex(name) | name=="__LINE__" then raise syntax 93.900 additional("PP: protected predefined macro")
  if op=="push_macro" then do
    if \stacks~hasIndex(name) then stacks[name]=.array~new
    if macros~hasIndex(name) then stacks[name]~append(macros[name])
    else stacks[name]~append(.nil)
  end
  else do
    if \stacks~hasIndex(name) then raise syntax 93.900 additional("PP: pop_macro without push")
    stack=stacks[name]
    if stack~items=0 then raise syntax 93.900 additional("PP: pop_macro without push")
    saved=stack[stack~items]; stack~delete(stack~items)
    if saved==.nil then macros~remove(name)
    else macros[name]=saved
  end
::method conditionValue class private
  use strict arg text,headers,macros,depth,dialect,logical
  raw=self~scan(text,.table~new,.table~new,depth+1,dialect,1)
  raw~delete(raw~items); fixed=.array~new; i=1
  do while i<=raw~items
    t=raw[i]; i+=1; t[6]=logical
    if t[1]=="id" & t[2]=="defined" then do
      paren=0
      if i<=raw~items then if raw[i][2]=="(" then do; paren=1; i+=1; end
      if i>raw~items then raise syntax 93.900 additional("PP: defined operand required")
      if raw[i][1]\=="id" then raise syntax 93.900 additional("PP: defined identifier required")
      val=self~isDefined(macros,raw[i][2]); i+=1
      if paren then do
        if i>raw~items then raise syntax 93.900 additional("PP: expected ) after defined")
        if raw[i][2]\==")" then raise syntax 93.900 additional("PP: expected ) after defined")
        i+=1
      end
      fixed~append(.array~of("num",val,t[3]))
    end
    else fixed~append(t)
  end
  expanded=.array~new
  self~expandSequence(expanded,fixed,macros,.table~new,dialect)
  do i=1 to expanded~items
    t=expanded[i]
    if t[1]=="id" then do
      val=0
      if dialect~standard=="c23" & t[2]=="true" then val=1
      expanded[i]=.array~of("num",val,t[3])
    end
  end
  expanded~append(.array~of("eof","<eof>",1))
  p=.CParser~new(expanded,dialect); n=p~expr(1)
  if p~kind\=="eof" then raise syntax 93.900 additional("PP: trailing conditional tokens")
  return .CNumbers~raw(self~ppEval(n))\=0
::method ppLiteral class private
  use strict arg txt
  numeric digits 40
  v=.CNumbers~literal(txt); val=.CNumbers~raw(v); t="long"
  if pos("U",translate(txt))>0 | val>9223372036854775807 then t="ulong"
  return .CNumbers~convert(t,val)
::method ppType class private
  use strict arg n
  select
    when n[1]=="num" then return .CNumbers~type(self~ppLiteral(n[2]))
    when n[1]=="unary" then do
      if n[2]=="!" then return "long"
      return self~ppType(n[3])
    end
    when n[1]=="binary" then do
      if wordpos(n[2],"== != < > <= >= && ||")>0 then return "long"
      if wordpos(n[2],"<< >>")>0 then return self~ppType(n[3])
      return .CNumbers~commonTypes(self~ppType(n[3]),self~ppType(n[4]))
    end
    when n[1]=="ternary" then return .CNumbers~commonTypes(self~ppType(n[3]),self~ppType(n[4]))
    otherwise raise syntax 93.900 additional("PP: unsupported conditional type")
  end
::method ppEval class private
  use strict arg n
  numeric digits 40
  select
    when n[1]=="num" then return self~ppLiteral(n[2])
    when n[1]=="unary" then do
      if wordpos(n[2],"+ - ~ !")==0 then raise syntax 93.900 additional("PP: unsupported unary conditional")
      v=self~ppEval(n[3])
      if n[2]=="!" then return .CNumbers~convert("long",.CNumbers~raw(v)=0)
      return .CNumbers~unary(n[2],v)
    end
    when n[1]=="binary" then do
      op=n[2]
      if wordpos(op,"+ - * / % << >> & | ^ == != < > <= >= && ||")==0 then raise syntax 93.900 additional("PP: unsupported binary conditional")
      a=self~ppEval(n[3])
      if op=="&&" then do
        if .CNumbers~raw(a)=0 then return .CNumbers~convert("long",0)
        return .CNumbers~convert("long",.CNumbers~raw(self~ppEval(n[4]))\=0)
      end
      if op=="||" then do
        if .CNumbers~raw(a)\=0 then return .CNumbers~convert("long",1)
        return .CNumbers~convert("long",.CNumbers~raw(self~ppEval(n[4]))\=0)
      end
      return .CNumbers~convert(self~ppType(n),.CNumbers~binary(op,a,self~ppEval(n[4])))
    end
    when n[1]=="ternary" then do
      if .CNumbers~raw(self~ppEval(n[2]))\=0 then return .CNumbers~convert(self~ppType(n),self~ppEval(n[3]))
      return .CNumbers~convert(self~ppType(n),self~ppEval(n[4]))
    end
    otherwise raise syntax 93.900 additional("PP: unsupported conditional expression")
  end
::method expandSequence class
  use strict arg out,tokens,macros,active,dialect
  if active~items>64 then raise syntax 93.900 additional("LIMIT_PP: macro nesting budget")
  i=1
  do while i<=tokens~items
    t=tokens[i]; i+=1; name=t[2]
    if out~items>50000 then raise syntax 93.900 additional("LIMIT_PP: expanded token budget")
    if t[1]=="id" & name=="__LINE__" then do
      out~append(.array~of("num",t[6],t[3],t[6],t[5],t[6])); iterate
    end
    if t[1]\=="id" | \macros~hasIndex(name) then do; out~append(t); iterate; end
    def=macros[name]; params=def[1]; raw=def[2]
    variadic=0; if def~items>=3 then variadic=def[3]
    bindings=.table~new; originals=.table~new
    if params\==.nil then do
      if i>tokens~items then do; out~append(t); iterate; end
      if tokens[i][2]\=="(" | tokens[i][1]\=="sym" then do; out~append(t); iterate; end
      i+=1; nesting=0; actuals=.array~new; cur=.array~new; closed=0
      do while i<=tokens~items
        q=tokens[i]; i+=1
        if q[1]=="sym" then do
          if q[2]==")" & nesting=0 then do
            if cur~items>0 | actuals~items>0 | params~items>0 then actuals~append(cur)
            closed=1; leave
          end
          if q[2]=="," & nesting=0 then do; actuals~append(cur); cur=.array~new; iterate; end
          if q[2]=="(" then nesting+=1
          else if q[2]==")" then nesting-=1
        end
        cur~append(q)
      end
      if \closed then raise syntax 93.900 additional("PP: unterminated macro invocation" name)
      fixed=params~items-variadic
      if variadic then do
        if actuals~items<fixed then raise syntax 93.900 additional("PP: macro arity" name)
        if actuals~items==fixed & dialect~standard\=="c23" then raise syntax 93.900 additional("PP: missing variadic argument")
        va=.array~new
        do j=fixed+1 to actuals~items
          if j>fixed+1 then va~append(.array~of("sym",",",t[3],",",0,t[6]))
          do q over actuals[j]; va~append(q); end
        end
        originals["__VA_ARGS__"]=va
      end
      else if actuals~items\=fixed then raise syntax 93.900 additional("PP: macro arity" name)
      do j=1 to fixed; originals[params[j]]=actuals[j]; end
    end
    if active~hasIndex(name) then raise syntax 93.900 additional("PP: recursive macro" name)
    /* Arguments are expanded lazily only for ordinary substitutions:
       # and ## use the original preprocessor tokens. */
    replacement=.array~new; j=1
    do while j<=raw~items
      q=raw[j]
      if q[1]=="sym" & q[2]=="#" then do
        j+=1
        if j>raw~items then raise syntax 93.900 additional("PP: stringification operand required")
        key=raw[j][2]
        if \originals~hasIndex(key) then raise syntax 93.900 additional("PP: # requires macro parameter")
        value=self~stringify(originals[key])
        replacement~append(.array~of("string",value,t[3],self~quoteToken(value),q[5],t[6]))
      end
      else if q[1]=="sym" & q[2]=="##" then replacement~append(.array~of("paste","##",t[3],"##",q[5],t[6]))
      else if q[1]=="id" & originals~hasIndex(q[2]) then do
        key=q[2]; paste=0
        if j>1 then paste=raw[j-1][1]=="sym" & raw[j-1][2]=="##"
        if j<raw~items then if raw[j+1][1]=="sym" & raw[j+1][2]=="##" then paste=1
        if paste then do
          vals=originals[key]
          if vals~items=0 then replacement~append(.array~of("placemark","",t[3],"",0,t[6]))
        end
        else do
          if \bindings~hasIndex(key) then do
            expanded=.array~new
            self~expandSequence(expanded,originals[key],macros,active,dialect)
            bindings[key]=expanded
          end
          vals=bindings[key]
        end
        first=1
        do value over vals
          if first then do
            value=value~copy; value[5]=q[5]; first=0
          end
          replacement~append(value)
        end
      end
      else replacement~append(self~relocate(q,t))
      j+=1
    end
    replacement=self~pasteTokens(replacement,dialect)
    active[name]=1
    expanded=.array~new
    self~expandSequence(expanded,replacement,macros,active,dialect)
    active~remove(name)
    /* A function-like macro name produced at the end of a replacement
       may consume the caller's following parenthesized arguments. */
    do while expanded~items>0 & i<=tokens~items
      tail=expanded[expanded~items]
      if tail[1]\=="id" | \macros~hasIndex(tail[2]) then leave
      if macros[tail[2]][1]==.nil | tokens[i][1]\=="sym" | tokens[i][2]\=="(" then leave
      if tail[2]==name then raise syntax 93.900 additional("PP: recursive rescan" name)
      invocation=.array~of(tail); expanded~delete(expanded~items); nesting=0
      do while i<=tokens~items
        q=tokens[i]; i+=1; invocation~append(q)
        if q[1]=="sym" & q[2]=="(" then nesting+=1
        else if q[1]=="sym" & q[2]==")" then nesting-=1
        if nesting=0 then leave
      end
      if nesting\=0 then raise syntax 93.900 additional("PP: unterminated rescanned invocation")
      self~expandSequence(expanded,invocation,macros,active,dialect)
    end
    if expanded~items>0 then do
      first=expanded[1]~copy; first[5]=t[5]; expanded[1]=first
    end
    do q over expanded; out~append(q); end
    if out~items>50000 then raise syntax 93.900 additional("LIMIT_PP: expanded token budget")
  end
::method relocate class private
  use strict arg q,t
  return .array~of(q[1],q[2],t[3],q[4],q[5],t[6])
::method stringify class private
  use strict arg val
  result=""
  do q over val
    if result\="" & q[5] then result=result||" "
    result=result||q[4]
  end
  return result
::method quoteToken class private
  use strict arg val
  return '"'||changestr('"',changestr("\",val,"\\"),'\"')||'"'
::method pasteTokens class private
  use strict arg tokens,dialect
  built=.array~new; i=1
  do while i<=tokens~items
    q=tokens[i]; i+=1
    if q[1]\=="paste" then do; built~append(q); iterate; end
    if built~items=0 | i>tokens~items then raise syntax 93.900 additional("PP: ## requires two operands")
    leftToken=built[built~items]; built~delete(built~items)
    rightToken=tokens[i]; i+=1
    if rightToken[1]=="paste" then raise syntax 93.900 additional("PP: adjacent ## operators")
    if leftToken[1]=="placemark" then joined=rightToken
    else if rightToken[1]=="placemark" then joined=leftToken
    else do
      spelling=leftToken[4]||rightToken[4]
      ts=self~scan(spelling,.table~new,.table~new,0,dialect,1); ts~delete(ts~items)
      if ts~items\=1 then raise syntax 93.900 additional("PP: ## does not form one supported token")
      joined=self~relocate(ts[1],leftToken)
      joined[5]=leftToken[5]
    end
    built~append(joined)
  end
  clean=.array~new
  do q over built; if q[1]\=="placemark" then clean~append(q); end
  return clean

::class CParser public
::attribute structs get
::attribute globals get
::attribute constants get
::method init
  expose tok ix structs globals constants aliases enums serial dialect tagScopes tagSerial paramDepth switchStack switchSerial ordinaryScopes enumScopes localPrototypes stmtExprDepth inFunction
  use strict arg tok,dialect=.nil
  if dialect==.nil then dialect=.CDialect~new
  ix=1; structs=.table~new; globals=.array~new
  constants=.table~new; aliases=.table~new; enums=.table~new; serial=0
  tagScopes=.array~of(.table~new); tagSerial=0; paramDepth=0; switchStack=.array~new; switchSerial=0; ordinaryScopes=.array~of(.table~new); enumScopes=.array~of(.table~new); localPrototypes=.array~new; stmtExprDepth=0; inFunction=0
  if dialect~extension("attribute") then tok=self~withoutAttributes(tok,dialect~extension("packed-struct"))
/* v0.36, GNU flavour: __attribute__((..)) and __extension__ are taken out of the token list. An attribute
   that changes layout, linkage or the order of execution is refused by name: leaving it out would be a
   wrong answer. */
::method withoutAttributes private
  use strict arg list,allowPacked=0
  heavy="aligned __aligned__ mode __mode__ vector_size __vector_size__ cleanup __cleanup__ constructor __constructor__ destructor __destructor__ alias __alias__ weak __weak__ section __section__ transparent_union __transparent_union__ ms_struct gcc_struct scalar_storage_order"
  out=.array~new; i=1
  do while i<=list~items
    t=list[i]
    if t[1]=="id" & t[2]=="__extension__" then do; i+=1; iterate; end
    if t[1]=="id" & (t[2]=="__attribute__" | t[2]=="__attribute") then do
      if i+2>list~items then raise syntax 93.900 additional("PARSE line" t[3] "GNU attribute requires ((")
      if list[i+1][2]\=="(" | list[i+2][2]\=="(" | list[i+1][1]=="string" | list[i+2][1]=="string" then raise syntax 93.900 additional("PARSE line" t[3] "GNU attribute requires ((")
      depth=0; j=i+1; packed=0
      do while j<=list~items
        u=list[j]
        if u[1]\=="string" & u[1]\=="wide" then do
          if u[2]=="(" then depth+=1
          else if u[2]==")" then do; depth-=1; if depth=0 then leave; end
          else if u[1]=="id" then do
            if u[2]=="packed" | u[2]=="__packed__" then packed=1
            else if wordpos(u[2],heavy)>0 then raise syntax 93.900 additional("PARSE line" u[3] "GNU attribute" u[2] "not modeled")
          end
        end
        j+=1
      end
      if depth\=0 then raise syntax 93.900 additional("PARSE line" t[3] "GNU attribute not closed")
      if packed then do
        /* v0.40: packed changes layout, so it is not stripped; a marker
           token carries it to the struct definition that owns it. */
        if \allowPacked then raise syntax 93.900 additional("PARSE line" t[3] "GNU attribute packed not modeled")
        out~append(.array~of("id","__rexx_packed",t[3],"__rexx_packed",t[5],t[6]))
      end
      i=j+1; iterate
    end
    out~append(t); i+=1
  end
  return out
::method peek
  expose tok ix
  /* Syntax lookahead must never interpret the contents of a string as grammar. */
  if tok[ix][1]=="string" | tok[ix][1]=="wide" then return "<string literal>"
  return tok[ix][2]
::method kind
  expose tok ix
  return tok[ix][1]
::method take
  expose tok ix
  t=tok[ix][2]
  if tok[ix][1]="eof" then self~fail("unexpected end")
  ix+=1
  return t
::method accept
  use strict arg t
  if self~peek \== t then return 0
  self~take
  return 1
::method expect
  use strict arg t
  if \self~accept(t) then self~fail("expected" t "got" self~peek)
::method fail
  expose tok ix
  use strict arg msg
  raise syntax 93.900 additional("PARSE line" tok[ix][3] msg)
::method ident
  expose dialect
  if self~kind \= "id" then self~fail("identifier required")
  t=self~take
  if t=="__rexx_packed" then self~fail("GNU packed attribute not modeled here")
  if wordpos(t,"int void struct union enum typedef static switch case default if else while for do return break continue goto unsigned signed char short long float double sizeof const extern _Bool")>0 then self~fail("reserved word" t)
  if wordpos(dialect~standard,"c11 c17 c23")>0 & wordpos(t,"_Alignof _Static_assert _Generic")>0 then self~fail("reserved C11 keyword" t)
  if dialect~standard=="c23" & wordpos(t,"bool true false alignof static_assert")>0 then self~fail("reserved C23 keyword" t)
  return t
::method isType
  expose aliases dialect
  use strict arg t
  if dialect~standard=="c23" & t=="bool" then return 1
  return wordpos(t,"int void struct union enum unsigned signed char short long float double _Bool __rexx_va_list")>0 | aliases~hasIndex(t)
::method dtype
  expose aliases enums dialect
  use strict arg pointers=1
  if self~kind\=="id" then self~fail("expected type")
  if self~peek=="__rexx_packed" then self~fail("GNU packed attribute not modeled here")
  t=self~take
  if t=="struct" | t=="union" then do
    t=self~structType(t)
  end
  else if t=="enum" then t=self~enumType
  else if t=="_Bool" | (t=="bool" & dialect~standard=="c23") then do
    if dialect~early then raise syntax 93.900 additional("DIALECT: _Bool requires C99")
    t="bool"
  end
  else if wordpos(t,"float double")>0 then nop
  else if t=="__rexx_va_list" then nop
  else if aliases~hasIndex(t) then t=aliases[t]
  else if wordpos(t,"unsigned signed char short long int")>0 then do
    sign=""; width=""
    do forever
      select
        when t=="unsigned" | t=="signed" then do
          if sign\="" then self~fail("duplicate signedness")
          sign=t
        end
        when t=="int" then do
          if width=="char" then self~fail("invalid int char")
        end
        when t=="long" & width=="long" then do
          if dialect~early then raise syntax 93.900 additional("DIALECT: long long requires C99")
          width="llong"
        end
        when t=="long" | t=="short" | t=="char" then do
          if width\="" then self~fail("conflicting integer widths")
          width=t
        end
        otherwise self~fail("invalid type")
      end
      if wordpos(self~peek,"unsigned signed char short long int")=0 then leave
      t=self~take
    end
    if self~peek=="double" then do
      /* v0.40: long double, the x86-64 80-bit format in a 16-byte object. */
      if width\=="long" | sign\="" then self~fail("invalid long double")
      self~take; t="ldouble"
      if pointers then return self~pointerTail(t)
      return t
    end
    if width="" then width="int"
    t=width
    if sign=="unsigned" then t="u"||width
    else if width=="char" & sign=="signed" then t="schar"
    else if width=="char" then t=dialect~plainCharType
    if width=="long" then do
      t=dialect~longType
      if sign=="unsigned" then t="u"||t
    end
  end
  else if t \== "void" then self~fail("expected type")
  if pointers then return self~pointerTail(t)
  return t
::method enumType private
  expose enumScopes ordinaryScopes constants aliases paramDepth dialect
  numeric digits 40
  name=""
  if self~peek\=="{" then name=self~ident
  if self~accept("{") then do
    if paramDepth>0 then self~fail("enum definition in parameter scope not modeled")
    current=enumScopes[enumScopes~items]; wasForward=0
    if name\=="" then do
      wasForward=current~hasIndex("$forward" name)
      if current~hasIndex(name) & \wasForward then self~fail("duplicate enum" name)
      current~remove("$forward" name)
      current[name]="int"
    end
    values=ordinaryScopes[ordinaryScopes~items]; val=0; anyNegative=0
    do forever
      en=self~ident
      if values~hasIndex(en) | (ordinaryScopes~items=1 & aliases~hasIndex(en)) then self~fail("duplicate enumerator" en)
      if self~accept("=") then val=self~constant(self~expr(1))
      if val< -2147483648 | val>2147483647 then self~fail("enumerator outside modeled int range")
      if val<0 then anyNegative=1
      values[en]=.array~of("enum",val)
      if aliases~hasIndex(en) then aliases~remove(en)
      if ordinaryScopes~items=1 then constants[en]=val
      val+=1
      if \self~accept(",") then leave
      if self~peek=="}" then leave
    end
    self~expect("}")
    /* v0.36: on the Linux LP64 ABI (GCC manual, "Structures, Unions, Enumerations, and Bit-Fields")
       an enumeration without a negative enumerator is compatible with unsigned int, otherwise with int.
       The enumerators themselves stay int. Other ABIs keep int: not qualified there. */
    kind="int"; if \anyNegative & dialect~abi=="linux-lp64" then kind="uint"
    if name\=="" then do
      if wasForward & kind\=="uint" then self~fail("GNU forward enum" name "with a negative enumerator not modeled")
      current[name]=kind
    end
    return kind
  end
  if name=="" then self~fail("enum tag required")
  do j=enumScopes~items to 1 by -1
    if enumScopes[j]~hasIndex(name) then return enumScopes[j][name]
  end
  if dialect~extension("forward-enum") then do
    /* GNU: enum E; and enum E *p; before the definition. The type is not complete; it is taken as
       unsigned int, and a later definition with a negative enumerator is refused by name. */
    enumScopes[enumScopes~items]["$forward" name]=1
    enumScopes[enumScopes~items][name]="uint"
    return "uint"
  end
  self~fail("unknown enum" name)
::method ordinary private
  expose ordinaryScopes
  use strict arg n
  do i=ordinaryScopes~items to 1 by -1
    if ordinaryScopes[i]~hasIndex(n) then return ordinaryScopes[i][n]
  end
  return .nil
::method declareOrdinary private
  expose ordinaryScopes aliases
  use strict arg n,kind
  scope=ordinaryScopes[ordinaryScopes~items]
  if scope~hasIndex(n) then do
    prior=scope[n]
    if prior[1]\==kind | kind=="typedef" | kind=="enum" then self~fail("conflicting ordinary identifier" n)
  end
  scope[n]=.array~of(kind)
  if wordpos(kind,"object function")>0 & aliases~hasIndex(n) then aliases~remove(n)
::method structType
  expose structs tagScopes tagSerial paramDepth tok ix dialect
  use strict arg kind
  union=kind=="union"
  name=""; packed=self~accept("__rexx_packed")
  if self~peek\=="{" & self~peek\=="__rexx_packed" then name=self~ident
  if self~accept("__rexx_packed") then packed=1
  current=tagScopes[tagScopes~items]
  if self~accept("{") then do
    if paramDepth>0 then self~fail("new struct definition in parameter list not modeled")
    if name\=="" & current~hasIndex(name) then do
      key=current[name]
      if (left(key,6)=="$union")\=union then self~fail("aggregate tag kind mismatch" name)
      if structs[key]\==.nil then self~fail("duplicate struct" name)
    end
    else do
      tagSerial+=1
      if union then key="$union"||tagSerial
      else if name\=="" & tagScopes~items=1 then key=name
      else key="$tag"||tagSerial
      if name\=="" then current[name]=key
    end
    structs[key]=.nil
    fields=.array~new; seen=.table~new
    do while self~peek\="}"
      if self~staticAssertion then iterate
      memberAlignas=self~alignasSpec
      anon=wordpos(self~peek,"struct union")>0 & tok[ix+1][2]=="{"
      base=self~dtype(0)
      memberAlignas=max(memberAlignas,self~alignasSpec)
      if anon & self~peek==";" then do
        if dialect~early then self~fail("anonymous aggregate requires modern C")
        self~completeObject(base)
        if memberAlignas>.CTypeLayout~layout(base,structs,dialect~pointerBytes)[2] then self~fail("ALIGNAS: member alignment above natural not modeled")
        fn="$anon"||fields~items
        do n over .CTypeLayout~memberNames(base,structs)
          if seen~hasIndex(n) then self~fail("duplicate promoted member" n)
          seen[n]=1
        end
        fields~append(.array~of(base,fn))
        self~take
        iterate
      end
      do forever
        if self~peek=="__rexx_packed" then self~fail("GNU packed member attribute not modeled")
        if self~peek==":" then do; ft=base; fn="$bitpad"||fields~items; end
        else do; d=self~namedDecl(base); ft=d[1]; fn=d[2]; end
        if seen~hasIndex(fn) then self~fail("duplicate member" fn)
        seen[fn]=1
        if self~accept(":") then do
          if memberAlignas>0 then self~fail("ALIGNAS: bit-field alignment not modeled")
          if wordpos(ft,"int uint")=0 then self~fail("BITFIELD: only signed/unsigned int allocation units modeled")
          width=self~constant(self~expr(2))
          if width<0 | width>32 then self~fail("BITFIELD: width outside int allocation unit")
          if width=0 & left(fn,7)\=="$bitpad" then self~fail("BITFIELD: named zero-width field")
          fields~append(.array~of(ft,fn,width))
          if self~peek=="__rexx_packed" then self~fail("GNU packed member attribute not modeled")
          if \self~accept(",") then leave
          iterate
        end
        dims=.array~new
        do while self~accept("[")
          if self~accept("]") then do
            if \dialect~extension("flexible-array") then self~fail("flexible array member not modeled")
            dims~append(0)
          end
          else do
            extent=self~constant(self~expr(1)); self~expect("]")
            if extent=0 & \dialect~extension("zero-length-array") then self~fail("zero-length array member not modeled")
            dims~append(extent)
          end
        end
        if dims~items>0 & dims[1]=0 then do
          ft=self~arrayType(ft,dims~section(2))
          ft="array:0:"||ft
        end
        else ft=self~arrayType(ft,dims)
        self~completeObject(ft)
        if memberAlignas>.CTypeLayout~layout(ft,structs,dialect~pointerBytes)[2] then self~fail("ALIGNAS: member alignment above natural not modeled")
        if dialect~name=="aix-openxl" & (pos(":float",ft)>0 | pos(":double",ft)>0 | pos(":ldouble",ft)>0 | wordpos(ft,"float double ldouble")>0) then self~fail("ABI_UNSUPPORTED: AIX floating aggregate layout not qualified")
        if pos("__rexx_va_list",ft)>0 then self~fail("VA_LIST: aggregate storage not modeled")
        fields~append(.array~of(ft,fn))
        if self~peek=="__rexx_packed" then self~fail("GNU packed member attribute not modeled")
        if \self~accept(",") then leave
      end
      self~expect(";")
    end
    self~expect("}")
    if self~accept("__rexx_packed") then packed=1
    if fields~items=0 | .CTypeLayout~visibleFields(fields)~items=0 then do
      /* GNU empty struct/union: size 0, alignment 1. ISO refuses. */
      if \dialect~extension("empty-struct") then self~fail("empty struct not modeled")
    end
    visible=.CTypeLayout~visibleFields(fields)
    do j=1 to visible~items
      if left(visible[j][1],8)=="array:0:" then do
        if union then self~fail("flexible or zero-length array member in union not modeled")
        if j\=visible~items then self~fail("flexible or zero-length array member must be last")
      end
    end
    structs[key]=fields
    if packed then structs[key||"$packed"]=1
    return "struct:"||key
  end
  if name=="" then self~fail("struct tag required")
  /* A standalone forward declaration introduces a current-scope tag,
     even when an outer tag of the same spelling is visible. */
  if self~peek\==";" then do j=tagScopes~items to 1 by -1
    if tagScopes[j]~hasIndex(name) then do
      key=tagScopes[j][name]
      if (left(key,6)=="$union")\=union then self~fail("aggregate tag kind mismatch" name)
      return "struct:"||key
    end
  end
  if current~hasIndex(name) then do
    key=current[name]
    if (left(key,6)=="$union")\=union then self~fail("aggregate tag kind mismatch" name)
    return "struct:"||key
  end
  if paramDepth>0 then self~fail("new tag in parameter scope not modeled")
  tagSerial+=1
  if union then key="$union"||tagSerial
  else if tagScopes~items=1 then key=name
  else key="$tag"||tagSerial
  current[name]=key; structs[key]=.nil
  return "struct:"||key
::method completeObject
  expose structs
  use strict arg t
  if left(t,6)=="const:" then self~fail("qualified aggregate/derived object not modeled")
  if t=="void" then self~fail("void object")
  if left(t,3)=="fn:" then self~fail("function object not modeled")
  if left(t,6)=="array:" then do
    parse var t "array:" extent ":" et
    self~completeObject(et)
  end
  if left(t,7)=="struct:" then do
    k=substr(t,8)
    if \structs~hasIndex(k) then self~fail("unknown struct" k)
    if structs[k]==.nil then self~fail("incomplete struct object" k)
  end
::method typeName private
  qual=self~accept("const"); base=self~dtype(0)
  if self~accept("const") then qual=1
  if qual & left(base,6)\=="const:" then base="const:"||base
  qual=0
  d=self~namedDecl(base,1)
  if d[2]\=="" then self~fail("type name must not declare an identifier")
  t=d[1]; top=left(t,6)=="const:"
  if top then t=substr(t,7)
  if qual & \top & (t=="ptr" | left(t,4)=="ptr:") then do
    t=.CTypeLayout~qualifiedPointer(t); qual=0
  end
  if qual | top then t="const:"||t
  return t
::method pointerTail
  use strict arg t
  do while self~accept("*")
    if t=="int" then t="ptr"
    else t="ptr:"||t
  end
  return t
::method namedDecl
  expose tok ix paramDepth
  use strict arg base,optional=0
  t=base; flags=""
  do while self~accept("*")
    if t=="int" then t="ptr"
    else t="ptr:"||t
    do while wordpos(self~peek,"const volatile restrict")>0
      q=self~take
      if q=="const" then t="const:"||t
      else do
        if paramDepth=0 then self~fail("pointer qualifier outside parameter not modeled" q)
        flags=space(flags q)
      end
    end
  end
  if t=="ptr" | left(t,4)=="ptr:" then do
    do while wordpos(self~peek,"const volatile restrict")>0
      q=self~take
      if q=="const" then t="const:"||t
      else do
        if paramDepth=0 then self~fail("pointer qualifier outside parameter not modeled" q)
        flags=space(flags q)
      end
    end
  end
  if self~peek=="(" & tok[ix+1][1]=="sym" & tok[ix+1][2]=="*" then do
    self~expect("("); self~expect("*")
    top=0
    do while wordpos(self~peek,"const volatile restrict")>0
      q=self~take
      if q=="const" then top=1
      else do
        if paramDepth=0 then self~fail("pointer qualifier outside parameter not modeled" q)
        flags=space(flags q)
      end
    end
    /* Nested declarator: the inner function-pointer object returns
       the outer function-pointer type. The placeholder is replaced only
       in the type descriptor, never in source or identifier text. */
    if self~peek=="(" then do
      if top | flags\=="" then self~fail("qualified nested declarator not modeled")
      d=self~namedDecl("$return_type",optional)
      self~expect(")"); self~expect("("); p=self~parameters
      ret="ptr:"||self~signature(t,p)
      if pos("$return_type",d[1])=0 then self~fail("unsupported nested declarator")
      d[1]=changestr("$return_type",d[1],ret)
      return d
    end
    n=""
    if self~kind=="id" then n=self~ident
    if n=="" & \optional then self~fail("function pointer name required")
    dims=.array~new; fp=.nil
    do while self~accept("[")
      dims~append(self~constant(self~expr(1))); self~expect("]")
    end
    if self~accept("(") then fp=self~parameters
    self~expect(")")
    if self~accept("[") then do
      if fp\==.nil | top | flags\=="" then self~fail("qualified or function array pointer not modeled")
      inner=.array~new
      inner~append(self~constant(self~expr(1))); self~expect("]")
      do while self~accept("[")
        inner~append(self~constant(self~expr(1))); self~expect("]")
      end
      return .array~of(self~arrayType("ptr:"||self~arrayType(t,inner),dims),n)
    end
    if self~accept("(") then do
      params=self~parameters
      typ=self~arrayType("ptr:"||self~signature(t,params),dims)
      if top then typ="const:"||typ
      return .array~of(typ,n,fp,flags)
    end
    if fp\==.nil | dims~items>0 then self~fail("unsupported grouped declarator")
    if t=="int" then typ="ptr"
    else typ="ptr:"||t
    if top then typ="const:"||typ
    return .array~of(typ,n,.nil,flags)
  end
  if self~peek=="(" then do
    /* v0.40 abstract and parenthesised declarators (c-testsuite 00209):
       int (int), int ([4]), int (x), int (f)(int), int *(int).
       A '(' followed by a type, void, ... or ')' is a parameter list and
       the declarator is a function type; otherwise it groups an inner
       declarator, whose placeholder base is replaced by the type the
       suffixes after the group build from the outer base. */
    inner=tok[ix+1][2]
    if tok[ix+1][1]=="sym" & (inner==")" | inner=="...") | self~isType(inner) | inner=="const" then do
      if left(t,3)=="fn:" | left(t,6)=="array:" then self~fail("function returning function or array not modeled")
      self~expect("("); p=self~parameters
      return .array~of(self~signature(t,p),"",.nil,flags)
    end
    self~expect("(")
    d=self~namedDecl("$return_type",optional)
    innerDims=.array~new; innerParams=.nil
    do while self~accept("[")
      if self~accept("]") then innerDims~append(0)
      else do; innerDims~append(self~constant(self~expr(1))); self~expect("]"); end
    end
    if innerDims~items=0 & self~accept("(") then innerParams=self~parameters
    self~expect(")")
    suffixes=.array~new
    do forever
      if self~accept("[") then do
        if self~accept("]") then suffixes~append(.array~of("array",0))
        else do; suffixes~append(.array~of("array",self~constant(self~expr(1)))); self~expect("]"); end
      end
      else if self~accept("(") then suffixes~append(.array~of("function",self~parameters))
      else leave
    end
    if innerParams\==.nil then do
      if suffixes~items>0 then self~fail("unsupported grouped declarator")
      if d[1]\=="$return_type" then self~fail("unsupported grouped declarator")
      return .array~of(t,d[2],innerParams,flags)
    end
    singleFn=0
    if suffixes~items=1 then singleFn=suffixes[1][1]=="function"
    if singleFn & d[1]=="$return_type" & innerDims~items=0 then do
      if d[2]=="" then return .array~of(self~signature(t,suffixes[1][2]),"",.nil,flags)
      return .array~of(t,d[2],suffixes[1][2],flags)
    end
    built=t
    do i=suffixes~items to 1 by -1
      if suffixes[i][1]=="function" then self~fail("array of functions or function returning array not modeled")
      if suffixes[i][2]=0 then built="array:0:"||built
      else built=self~arrayType(built,.array~of(suffixes[i][2]))
    end
    do i=innerDims~items to 1 by -1
      if innerDims[i]=0 then built="array:0:"||built
      else built=self~arrayType(built,.array~of(innerDims[i]))
    end
    if pos("$return_type",d[1])=0 then self~fail("unsupported grouped declarator")
    d[1]=changestr("$return_type",d[1],built)
    if d~items<3 then d~append(.nil)
    if d~items<4 then d~append(flags)
    return d
  end
  n=""
  if self~kind=="id" then n=self~ident
  if n=="" & \optional then self~fail("identifier required")
  return .array~of(t,n,.nil,flags)
/* v0.40: the suffix a typedef declarator leaves behind: typedef int F(int);
   typedef int A[3]; typedef int (*G(void))(int); */
::method aliasType private
  use strict arg d
  typ=d[1]
  if d~items>=3 then if d[3]\==.nil then typ=self~signature(typ,d[3])
  if self~accept("(") then do
    if left(typ,3)=="fn:" | left(typ,6)=="array:" then self~fail("function returning function or array not modeled")
    return self~signature(typ,self~parameters)
  end
  dims=.array~new
  do while self~accept("[")
    dims~append(self~constant(self~expr(1))); self~expect("]")
  end
  return self~arrayType(typ,dims)
::method constElement private
  use strict arg et
  if left(et,6)=="const:" then return et
  if left(et,6)=="array:" then do
    parse var et "array:" extent ":" inner
    return "array:"||extent||":"||self~constElement(inner)
  end
  return "const:"||et
::method parameters
  expose tok ix paramDepth
  p=.array~new; paramDepth+=1
  if self~peek=="void" & tok[ix+1][1]=="sym" & tok[ix+1][2]==")" then do
    self~take; self~expect(")"); paramDepth-=1; return p
  end
  if self~accept(")") then do; paramDepth-=1; return p; end
  do forever
    qualified=self~accept("const")
    base=self~dtype(0); if self~accept("const") then qualified=1
    if qualified & left(base,6)\=="const:" then base="const:"||base
    qualified=0
    d=self~namedDecl(base,1)
    flags=""; if d~items>=4 then flags=d[4]
    /* A parameter of function type adjusts to pointer to function:
       int f(int), int (int), int (*f(void))(int) alike. */
    if d~items>=3 then if d[3]\==.nil then d[1]="ptr:"||self~signature(d[1],d[3])
    if self~accept("(") then d[1]="ptr:"||self~signature(d[1],self~parameters)
    else if left(d[1],3)=="fn:" then d[1]="ptr:"||d[1]
    d=.array~of(d[1],d[2]); minimum=0
    topConst=left(d[1],6)=="const:"; elementConst=topConst
    if topConst then d[1]=substr(d[1],7)
    if d[1]=="void" then self~fail("void parameter")
    if pos("__rexx_va_list",d[1])>0 then self~fail("VA_LIST: passing cursor as a parameter not modeled")
    /* In a parameter declaration only the outer array dimension decays.
       An omitted first bound is permitted; inner bounds must be constants. */
    bracketConst=0
    if self~accept("[") then do
      staticBound=0; extent=0
      do while wordpos(self~peek,"static const volatile restrict")>0
        q=self~take
        if q=="static" then staticBound=1
        else if q=="const" then bracketConst=1
        else flags=space(flags q)
      end
      if self~accept("*") then flags=space(flags "vla")
      else if self~peek\=="]" then do
        extent=self~constant(self~expr(1))
        if extent<1 | extent>10000 then self~fail("invalid parameter array extent")
      end
      if staticBound then do
        if extent=0 then self~fail("static parameter array requires constant bound")
        minimum=extent
      end
      self~expect("]")
      dims=.array~new
      do while self~accept("[")
        dims~append(self~constant(self~expr(1))); self~expect("]")
      end
      et=self~arrayType(d[1],dims)
      /* const int a[static 3] adjusts to const int *, not int * const:
         the qualifier belongs to the element, not the parameter. */
      if elementConst then et=self~constElement(et)
      if et=="int" then d[1]="ptr"
      else d[1]="ptr:"||et
      topConst=bracketConst
    end
    else if left(d[1],6)=="array:" then do
      descriptor=d[1]; parse var descriptor "array:" extent ":" et
      if elementConst then et=self~constElement(et)
      if et=="int" then d[1]="ptr"
      else d[1]="ptr:"||et
      topConst=0
    end
    if qualified then do
      if d[1]=="ptr" | left(d[1],4)=="ptr:" then d~append(1)
      else do
        if wordpos(d[1],"bool char schar uchar uplainchar short ushort int uint long ulong long32 ulong32 llong ullong float double ldouble")==0 & left(d[1],7)\=="struct:" then self~fail("const parameter must be modeled arithmetic scalar")
        d~append(2)
      end
    end
    if topConst then do
      if qualified then self~fail("combined parameter qualifiers not modeled")
      d~append(2)
    end
    if minimum>0 | flags\=="" then do
      if d~items=2 then d~append(0)
      d~append(minimum); d~append(flags)
    end
    p~append(d)
    if \self~accept(",") then leave
    if self~accept("...") then do
      p~append(.array~of("...","")); leave
    end
  end
  self~expect(")")
  paramDepth-=1; return p
::method signature
  use strict arg ret,params
  out="fn:"||ret||"("
  sep=""
  do param over params
    t=param[1]
    if param~items>2 & param[3]==1 then do
      t=.CTypeLayout~qualifiedPointer(t)
    end
    out=out||sep||t; sep=","
  end
  return out||")"
::method staticAssertion private
  expose dialect
  keyword=self~peek
  if keyword\=="_Static_assert" & (keyword\=="static_assert" | dialect~standard\=="c23") then return 0
  if wordpos(dialect~standard,"c11 c17 c23")==0 then raise syntax 93.900 additional("DIALECT: _Static_assert requires C11")
  self~take; self~expect("(")
  v=self~constant(self~expr(1))
  message="static assertion"
  if self~accept(",") then do
    if self~kind\=="string" then self~fail("static assertion message must be string literal")
    message=""
    do while self~kind=="string"; message=message||self~take; end
  end
  else if dialect~standard\=="c23" then self~fail("static assertion message required")
  self~expect(")"); self~expect(";")
  if v=0 then self~fail("STATIC_ASSERT: "||message)
  return 1
/* v0.40: _Alignas(n) or _Alignas(type). An object's address is symbolic
   and cannot be cast to an integer here, so object alignment above the
   natural one changes no modelled answer; a struct member's does, and
   that case is refused by name at the member. */
::method alignasSpec private
  expose dialect structs
  if self~peek\=="_Alignas" then return 0
  if wordpos(dialect~standard,"c11 c17 c23")=0 then raise syntax 93.900 additional("DIALECT: _Alignas requires C11")
  self~take; self~expect("(")
  if self~isType(self~peek) | self~peek=="const" then do
    typ=self~typeName
    dims=.array~new
    do while self~accept("[")
      dims~append(self~constant(self~expr(1))); self~expect("]")
    end
    typ=self~arrayType(typ,dims); self~completeObject(.CTypeLayout~unqual(typ))
    value=.CTypeLayout~layout(typ,structs,dialect~pointerBytes)[2]
  end
  else value=self~constant(self~expr(1))
  self~expect(")")
  if value<1 | value>4096 | value//2\=0 & value\=1 then self~fail("ALIGNAS: alignment is not a modeled power of two")
  p=1; do while p<value; p*=2; end
  if p\=value then self~fail("ALIGNAS: alignment is not a modeled power of two")
  return value
::method program
  expose structs tok ix globals constants aliases enums localPrototypes inFunction
  numeric digits 40
  f=.table~new; objects=.table~new; globalNames=.array~new
  do while self~kind \= "eof"
    if self~staticAssertion then iterate
    if self~accept("typedef") then do
      d=self~namedDecl(self~dtype(0)); typ=self~aliasType(d); alias=d[2]
      if aliases~hasIndex(alias) then self~fail("duplicate typedef" alias)
      self~declareOrdinary(alias,"typedef"); aliases[alias]=typ; self~expect(";"); iterate
    end
    alignas=self~alignasSpec
    static=self~accept("static"); external=self~accept("extern")
    if static & external then self~fail("conflicting storage specifiers")
    alignas=max(alignas,self~alignasSpec)
    qual=self~accept("const")
    enumDecl=self~peek=="enum"
    base=self~dtype(0)
    alignas=max(alignas,self~alignasSpec)
    if self~accept("const") then qual=1
    if (left(base,7)=="struct:" | enumDecl) & self~accept(";") then iterate
    if qual & left(base,6)\=="const:" then base="const:"||base
    group=0
    do forever
      group+=1
      d=self~namedDecl(base); t=d[1]; n=d[2]
      predefined=.nil; if d~items>=3 then predefined=d[3]
      functionDecl=predefined\==.nil
      if \functionDecl then functionDecl=self~accept("(")
      if \functionDecl then do
        self~declareOrdinary(n,"object")
        decl=self~declTail(t,n,"global",qual); decl~append(tok[ix][3])
        if f~hasIndex(n) then self~fail("object conflicts with function" n)
        if objects~hasIndex(n) then do
          old=objects[n]; prior=old[1]
          if prior[2]\==decl[2] | prior[8]\==decl[8] then self~fail("conflicting object declaration" n)
          if old[2]\==static then self~fail("mixed object linkage not modeled" n)
          if prior[5]\==.nil | decl[5]\==.nil then self~fail("repeated array declaration not modeled" n)
          if prior[4]\==.nil & decl[4]\==.nil then self~fail("duplicate initialized definition" n)
          if decl[4]\==.nil then old[1]=decl
          if \external | decl[4]\==.nil then old[3]=1
        end
        else do
          objects[n]=.array~of(decl,static,\external | decl[4]\==.nil)
          globalNames~append(n)
        end
      end
      else do
        self~declareOrdinary(n,"function")
        if objects~hasIndex(n) then self~fail("function conflicts with object" n)
        if qual then self~fail("qualified function result not modeled")
        if predefined==.nil then p=self~parameters
        else p=predefined
        body=.nil
        if self~peek=="{" then do
          if group>1 then self~fail("function definition in declaration list")
          if t\=="void" then self~completeObject(t)
          do param over p
            if param[1]=="..." then iterate
            self~completeObject(param[1])
            if param[2]=="" then self~fail("parameter name required")
          end
          inFunction+=1; body=self~block(p); inFunction-=1
          labels=.table~new; jumps=.array~new
          self~collectLabels(body,labels,jumps,.array~new,.array~of(0))
          do jump over jumps
            if \labels~hasIndex(jump[1]) then self~fail("undefined label" jump[1])
            /* v0.41: a goto may leave a statement expression, and may move
               within one, but may not enter one (GCC: jump into statement
               expression). The label's enclosing statement expressions must
               all enclose the goto. */
            labStack=labels[jump[1]]; into=labStack~items>jump[2]~items
            if \into then do k=1 to labStack~items
              if labStack[k]\=jump[2][k] then into=1
            end
            if into then raise syntax 93.900 additional("GNU_STATEMENT_EXPRESSION: jump into ({ .. }) is not modeled")
          end
        end
        self~registerFunction(f,n,t,p,body)
        if body\==.nil then leave
      end
      if \self~accept(",") then do
        self~expect(";"); leave
      end
    end
  end
  do proto over localPrototypes
    n=proto[1]
    if \f~hasIndex(n) then self~fail("block prototype without file-scope declaration not modeled" n)
    self~registerFunction(f,n,proto[2],proto[3],.nil)
  end
  do n over globalNames
    row=objects[n]
    if row[3] then globals~append(row[1])
  end
  return f
::method registerFunction private
  use strict arg f,n,t,p,body
  if body\==.nil then do param over p
    if param~items>2 then if param[3]==1 then .CTypeLayout~qualifiedPointer(param[1])
    if param~items>4 then if wordpos("restrict",param[5])>0 | wordpos("vla",param[5])>0 then self~fail("restrict or VLA parameter definition not modeled")
  end
  if f~hasIndex(n) then do
    old=f[n]
    if old[1]\==t | old[2]~items\=p~items then self~fail("conflicting declaration" n)
    do i=1 to p~items
      a=old[2][i]; b=p[i]
      if a[1]\==b[1] then self~fail("conflicting declaration" n)
      aq=0; bq=0
      if a~items>2 then aq=a[3]==1
      if b~items>2 then bq=b[3]==1
      if aq\=bq then self~fail("conflicting declaration" n)
      am=0; bm=0
      if a~items>=4 then am=a[4]
      if b~items>=4 then bm=b[4]
      if am>bm then do
        if b~items=2 then b~append(0)
        if b~items=3 then do; b~append(am); b~append(""); end
        else b[4]=am
      end
      if body==.nil & bm>am then do
        if a~items=2 then a~append(0)
        if a~items=3 then do; a~append(bm); a~append(""); end
        else a[4]=bm
      end
    end
    if body==.nil then return
    if old[3]\==.nil then self~fail("duplicate function" n)
  end
  f[n]=.array~of(t,p,body)
::method collectLabels private
  /* v0.41: walk the whole tree, expressions included, so labels and gotos
     inside a statement expression are validated like any others. stack is
     the list of statement expressions enclosing this point; each label and
     goto remembers its stack. Case labels are label nodes too and are
     collected, but no goto names them. */
  use strict arg node,labels,jumps,stack,serial
  if \node~isA(.array) then return
  if node~items>0 then if node[1]~isA(.string) then do
    if node[1]=="label" then do
      if labels~hasIndex(node[2]) then self~fail("duplicate label" node[2])
      labels[node[2]]=stack~copy
      self~collectLabels(node[3],labels,jumps,stack,serial)
      return
    end
    if node[1]=="goto" then do
      jumps~append(.array~of(node[2],stack~copy))
      return
    end
    if node[1]=="stmtexpr" then do
      serial[1]+=1
      inner=stack~copy; inner~append(serial[1])
      self~collectLabels(node[2],labels,jumps,inner,serial)
      return
    end
  end
  do part over node
    if part~isA(.array) then self~collectLabels(part,labels,jumps,stack,serial)
  end
::method block
  expose dialect tagScopes ordinaryScopes enumScopes aliases
  use arg params=.nil
  self~expect("{")
  savedAliases=aliases~copy
  tagScopes~append(.table~new); ordinaryScopes~append(.table~new); enumScopes~append(.table~new)
  if params\==.nil then do param over params
    self~declareOrdinary(param[2],"object")
  end
  b=.array~new; seenStatement=0
  do while self~peek \= "}"
    st=self~stmt
    if wordpos(st[1],"decl decls typeDecl")>0 then do
      if dialect~early & seenStatement then raise syntax 93.900 additional("DIALECT: declaration after statement requires C99")
    end
    else seenStatement=1
    b~append(st)
  end
  self~expect("}")
  tagScopes~delete(tagScopes~items); ordinaryScopes~delete(ordinaryScopes~items); enumScopes~delete(enumScopes~items); aliases=savedAliases
  return .array~of("block",b)
::method stmt
  expose tok ix
  ln=tok[ix][3]
  st=self~statement
  st~append(ln)
  /* C99 selection/iteration statements and their controlled substatements
     are blocks even without braces. Only add journal scopes where a
     compound literal can actually allocate in them. */
  select
    when st[1]=="if" then do
      st[3]=self~compoundBlock(st[3],ln)
      st[4]=self~compoundBlock(st[4],ln)
      if self~hasCompound(st[2]) then st=.array~of("block",.array~of(st),ln)
    end
    when wordpos(st[1],"while do switch")>0 then do
      st[3]=self~compoundBlock(st[3],ln)
      if self~hasCompound(st[2]) then st=.array~of("block",.array~of(st),ln)
    end
    when st[1]=="for" then st[5]=self~compoundBlock(st[5],ln)
    otherwise nop
  end
  return st
::method hasCompound private
  use strict arg node
  if \node~isA(.array) then return 0
  if node~items>0 then do
    if node[1]=="compound" then return 1
  end
  do part over node
    if part~isA(.array) then if self~hasCompound(part) then return 1
  end
  return 0
::method compoundBlock private
  use strict arg node,ln
  if node[1]=="block" then return node
  if self~hasCompound(node) then return .array~of("block",.array~of(node),ln)
  return node
::method statement
  expose dialect tagScopes tok ix switchStack switchSerial ordinaryScopes enumScopes aliases localPrototypes stmtExprDepth
  if self~kind=="id" & tok[ix+1][1]=="sym" & tok[ix+1][2]==":" & self~peek\=="default" then do
    label=self~ident; self~expect(":")
    body=self~stmt
    if wordpos(body[1],"decl decls typeDecl")>0 then self~fail("label before declaration not modeled")
    return .array~of("label",label,body)
  end
  select
    when self~staticAssertion then return .array~of("typeDecl")
    when self~accept("goto") then do
      label=self~ident; self~expect(";")
      return .array~of("goto",label)
    end
    when self~peek="{" then return self~block
    when self~accept(";") then return .array~of("empty")
    when self~accept("return") then do
      e=.nil
      if self~peek \= ";" then e=self~commaExpr
      self~expect(";")
      return .array~of("return",e)
    end
    when self~accept("if") then do
      self~expect("("); e=self~commaExpr; self~expect(")")
      yes=self~stmt; no=.array~of("empty")
      if self~accept("else") then no=self~stmt
      return .array~of("if",e,yes,no)
    end
    when self~accept("while") then do
      self~expect("("); e=self~commaExpr; self~expect(")")
      return .array~of("while",e,self~stmt)
    end
    when self~accept("switch") then do
      self~expect("("); e=self~commaExpr; self~expect(")")
      switchSerial+=1
      context=.array~of(switchSerial,.array~new,.table~new,0,stmtExprDepth)
      switchStack~append(context)
      body=self~stmt
      switchStack~delete(switchStack~items)
      return .array~of("switch",e,body,context[2])
    end
    when self~peek=="case" | self~peek=="default" then do
      kind=self~take
      if switchStack~items=0 then self~fail("case/default outside switch")
      context=switchStack[switchStack~items]
      if stmtExprDepth\=context[5] then raise syntax 93.900 additional("GNU_STATEMENT_EXPRESSION: case label inside ({ .. }) is not modeled")
      if kind=="case" then do
        val=self~constant(self~expr(1))
        if context[3]~hasIndex(val) then self~fail("duplicate case")
        context[3][val]=1
      end
      else do
        if context[4] then self~fail("duplicate default")
        context[4]=1; val=.nil
      end
      self~expect(":")
      label="$case"||context[1]||":"||(context[2]~items+1)
      context[2]~append(.array~of(val,label))
      body=self~stmt
      if wordpos(body[1],"decl decls typeDecl")>0 then self~fail("case before declaration not modeled")
      return .array~of("label",label,body)
    end
    when self~accept("break") then do
      self~expect(";"); return .array~of("break")
    end
    when self~accept("continue") then do
      self~expect(";"); return .array~of("continue")
    end
    when self~accept("do") then do
      body=self~stmt
      self~expect("while"); self~expect("(")
      e=self~commaExpr; self~expect(")"); self~expect(";")
      return .array~of("do",e,body)
    end
    when self~accept("for") then do
      self~expect("(")
      savedAliases=aliases~copy
      tagScopes~append(.table~new); ordinaryScopes~append(.table~new); enumScopes~append(.table~new)
      init=self~stmt
      if dialect~early & wordpos(init[1],"decl decls")>0 then raise syntax 93.900 additional("DIALECT: for declaration requires C99")
      e=.array~of("num",1)
      if self~peek\=";" then e=self~commaExpr
      self~expect(";")
      inc=.nil
      if self~peek\=")" then inc=self~commaExpr
      self~expect(")")
      body=self~stmt; tagScopes~delete(tagScopes~items); ordinaryScopes~delete(ordinaryScopes~items); enumScopes~delete(enumScopes~items); aliases=savedAliases
      return .array~of("for",init,e,inc,body)
    end
    when self~accept("typedef") then do
      d=self~namedDecl(self~dtype(0)); typ=self~aliasType(d); self~declareOrdinary(d[2],"typedef"); aliases[d[2]]=typ
      self~expect(";"); return .array~of("typeDecl")
    end
    when self~peek=="static" | self~peek=="const" | self~peek=="_Alignas" | self~isType(self~peek) then do
      storage="auto"; alignas=self~alignasSpec
      if self~accept("static") then storage="static"
      alignas=max(alignas,self~alignasSpec)
      qual=self~accept("const"); enumDecl=self~peek=="enum"; base=self~dtype(0)
      alignas=max(alignas,self~alignasSpec)
      if self~accept("const") then qual=1
      if (left(base,7)=="struct:" | enumDecl) & self~accept(";") then return .array~of("typeDecl")
      if qual & left(base,6)\=="const:" then base="const:"||base
      d=self~namedDecl(base); t=d[1]; n=d[2]
      predefined=.nil; if d~items>=3 then predefined=d[3]
      functionDecl=predefined\==.nil
      if \functionDecl then functionDecl=self~accept("(")
      if functionDecl then do
        if storage=="static" | qual then self~fail("qualified/static block function declaration")
        if predefined==.nil then p=self~parameters
        else p=predefined
        self~expect(";")
        self~declareOrdinary(n,"function")
        localPrototypes~append(.array~of(n,t,p)); return .array~of("typeDecl")
      end
      group=self~declGroup(base,t,n,storage,qual)
      if group~items=1 then return group[1]
      return .array~of("decls",group)
    end
    otherwise do
      e=self~commaExpr; self~expect(";")
      return .array~of("expr",e)
    end
  end
::method arrayType
  use strict arg t,dims
  do i=dims~items to 1 by -1
    count=dims[i]
    if count<1 | count>10000 then self~fail("invalid constant array extent")
    t="array:"||count||":"||t
  end
  return t
::method declGroup
  expose tok ix
  use strict arg base,t,n,storage,qual=0
  group=.array~new
  do forever
    ln=tok[ix][3]
    decl=self~declTail(t,n,storage,qual)
    decl~append(ln); group~append(decl)
    if \self~accept(",") then leave
    d=self~namedDecl(base); t=d[1]; n=d[2]
  end
  self~expect(";")
  return group
::method declTail
  expose serial
  use strict arg t,n,storage,qual=0
  if pos("__rexx_va_list",t)>0 then do
    if t\=="__rexx_va_list" | storage\=="auto" | qual then self~fail("VA_LIST: opaque automatic cursor required")
    if self~peek=="[" | self~peek=="=" then self~fail("VA_LIST: array or initializer not modeled")
  end
  topConst=left(t,6)=="const:"
  if topConst then t=substr(t,7)
  /* const on a typedef'd pointer qualifies the pointer object, not
     the pointee: const fptr table[3] is an array of const pointers. */
  if qual & \topConst & (t=="ptr" | left(t,4)=="ptr:") then do
    if pos("const:",t)=0 then t=.CTypeLayout~qualifiedPointer(t)
    qual=0
  end
  if topConst then qual=1
  if qual & wordpos(t,"bool char schar uchar uplainchar short ushort int uint long ulong long32 ulong32 llong ullong float double ldouble ptr")==0 & left(t,4)\=="ptr:" & left(t,7)\=="struct:" & left(t,6)\=="array:" then self~fail("const qualifier currently limited to scalar objects")
  self~completeObject(t)
      e=.nil; size=.nil
      if left(t,6)=="array:" then do
        descriptor=t; parse var descriptor "array:" extent ":" t
        size=.array~of("num",extent,0)
      end
      if self~accept("[") then do
        if qual & left(t,7)\=="struct:" & left(t,4)\=="ptr:" & t\=="ptr" & wordpos(t,"bool char schar uchar uplainchar short ushort int uint long ulong long32 ulong32 llong ullong float double ldouble")==0 then self~fail("const array qualifier not modeled")
        if size\==.nil then self~fail("additional array extent after derived array declarator unsupported")
        if self~accept("]") then size="infer"
        else do
          size=self~expr(1); self~expect("]")
        end
        dims=.array~new
        do while self~accept("[")
          dims~append(self~constant(self~expr(1))); self~expect("]")
        end
        t=self~arrayType(t,dims)
      end
      if storage\=="global" then self~declareOrdinary(n,"object")
      if self~accept("=") then do
        if self~accept("{") then do
          e=self~initList
          if size==.nil then do
            if left(t,7)=="struct:" then e=.array~of("initlist",self~flatStruct(t,e))
            else e=self~scalarInitializer(e)
          end
          else if t=="int" & e~items=1 & e[1][1]=="wide" then do
            text=e[1][2]; e=self~wideInitializers(text)
            if size=="infer" then size=.array~of("num",words(text)+1,0)
          end
          else if wordpos(t,"char schar uchar uplainchar")>0 & e~items=1 then do
            if e[1][1]=="string" then do
              text=e[1][2]; e=self~stringInitializers(text)
              if size=="infer" then size=.array~of("num",length(text)+1,0)
            end
          end
        end
        else do
          e=self~expr(1)
          if size\==.nil then do
            if t=="int" & e[1]=="wide" then do
              text=e[2]; e=self~wideInitializers(text)
              if size=="infer" then size=.array~of("num",words(text)+1,0)
            end
            else do
            if wordpos(t,"char schar uchar uplainchar")==0 then self~fail("array needs initializer list")
            if e[1]\=="string" then self~fail("character array initializer must be string")
            text=e[2]
            e=.array~new
            do j=1 to length(text)
              e~append(.array~of("num",c2d(substr(text,j,1)),0))
            end
            if size=="infer" then size=.array~of("num",length(text)+1,0)
            /* trailing zero comes from normal zero-fill, and exact-sized arrays omit it */
            end
          end
        end
      end
      if size\==.nil & e\==.nil then e=self~flatArray(t,e)
      if size=="infer" then do
        if e==.nil then self~fail("array size or initializer required")
        if (left(t,7)=="struct:" | left(t,6)=="array:") & \self~flatConstants(e) then size=.array~of("inferArray",t,e)
        else size=.array~of("num",self~initializerExtent(e),0)
      end
      if storage=="static" & self~hasCompound(e) then self~fail("compound literal in local static initializer not modeled")
      serial+=1
      return .array~of("decl",t,n,e,size,storage,serial,qual)
/* Pack brace-elided constant scalar initializers by declared aggregate
   shape. Explicit braces and character strings consume exactly one
   subobject. Runtime expression types are handled by the engine. */
::method flatConstants private
  use strict arg items
  signal on syntax name notflat
  if items~items=0 then return 0
  do init over items
    if init[1]=="initlist" | init[1]=="string" | init[1]=="wide" then iterate
    self~constant(init)
  end
  return 1
notflat:
  return 0
::method flatArray private
  use strict arg t,items
  if left(t,7)\=="struct:" & left(t,6)\=="array:" then return items
  if \self~flatConstants(items) then return items
  cursor=.array~of(1); out=.array~new
  do while cursor[1]<=items~items
    before=cursor[1]; out~append(self~packFlat(t,items,cursor))
    if before=cursor[1] then self~fail("empty aggregate initializer")
  end
  return out
::method flatStruct private
  use strict arg t,items
  if \self~flatConstants(items) then return items
  cursor=.array~of(1); node=self~packFlat(t,items,cursor,1)
  if cursor[1]<=items~items then raise syntax 93.900 additional("DECL: too many struct initializers (excess flat aggregate)")
  return node[2]
::method packFlat private
  expose structs
  use strict arg t,items,cursor,whole=0
  if \whole then do
    node=items[cursor[1]]
    if node[1]=="initlist" then do
      cursor[1]+=1
      if left(t,7)=="struct:" then return .array~of("initlist",self~flatStruct(t,node[2]))
      if left(t,6)=="array:" then do
        parse var t "array:" extent ":" et
        if wordpos(et,"char schar uchar uplainchar")>0 & node[2]~items=1 then if node[2][1][1]=="string" then return node
        return .array~of("initlist",self~flatArray(et,node[2]))
      end
      return self~scalarInitializer(node[2])
    end
    if node[1]=="wide" & left(t,6)=="array:" then do
      parse var t "array:" extent ":" et
      if et=="int" then do; cursor[1]+=1; return node; end
    end
    if node[1]=="string" & left(t,6)=="array:" then do
      parse var t "array:" extent ":" et
      if wordpos(et,"char schar uchar uplainchar")>0 then do; cursor[1]+=1; return node; end
    end
  end
  if left(t,7)=="struct:" then do
    self~completeObject(t)
    out=.array~new
    do field over structs[substr(t,8)]
      if left(field[2],7)=="$bitpad" then iterate
      if cursor[1]>items~items then leave
      out~append(self~packFlat(field[1],items,cursor))
      if .CTypeLayout~isUnion(t) then leave
    end
    return .array~of("initlist",out)
  end
  if left(t,6)=="array:" then do
    parse var t "array:" extent ":" et
    out=.array~new
    do i=1 to extent
      if cursor[1]>items~items then leave
      out~append(self~packFlat(et,items,cursor))
    end
    return .array~of("initlist",out)
  end
  node=items[cursor[1]]; cursor[1]+=1
  return node
::method scalarInitializer private
  use strict arg items
  if items~items\=1 then self~fail("scalar requires exactly one initializer")
  e=items[1]
  if e[1]=="initlist" then return self~scalarInitializer(e[2])
  if wordpos(e[1],"designIndex designMember")>0 then self~fail("scalar initializer cannot have designator")
  return e
::method wideInitializers private
  use strict arg text
  e=.array~new
  do j=1 to words(text)
    e~append(.array~of("num",word(text,j),0))
  end
  return e
::method stringInitializers private
  use strict arg text
  e=.array~new
  do j=1 to length(text)
    e~append(.array~of("num",c2d(substr(text,j,1)),0))
  end
  return e
::method initializerExtent
  use strict arg initializers
  cursor=0; extent=0
  do init over initializers
    if init[1]=="designIndex" then cursor=init[2]
    else if init[1]=="designMember" then self~fail("array initializer requires index designator")
    extent=max(extent,cursor+1); cursor+=1
  end
  return extent
::method initList
  expose dialect
  e=.array~new
  if \self~accept("}") then do
    do forever
      design=""; key=""; steps=.array~new
      rangeHi=""
      do forever
        if self~accept("[") then do
          key=self~constant(self~expr(1))
          if steps~items=0 & self~accept("...") then do
            if \dialect~extension("range-designator") then self~fail("GNU range designator not modeled")
            rangeHi=self~constant(self~expr(1))
            if rangeHi<key then self~fail("GNU range designator empty range")
          end
          self~expect("]")
          if key<0 | key>=10000 then self~fail("initializer index outside modeled range")
          if rangeHi\="" & rangeHi>=10000 then self~fail("initializer index outside modeled range")
          steps~append(.array~of("designIndex",key)); design="designIndex"
        end
        else if self~accept(".") then do
          key=self~ident; steps~append(.array~of("designMember",key)); design="designMember"
        end
        else leave
        if rangeHi\="" then leave
      end
      if design\="" then do
        if dialect~early then raise syntax 93.900 additional("DIALECT: designated initializer requires C99")
        self~expect("=")
      end
      if self~accept("{") then init=.array~of("initlist",self~initList)
      else init=self~expr(1)
      if rangeHi\="" then do
        /* GNU [lo ... hi] = v expands to one designator per element;
           a later designator for the same element wins. */
        do idx=key to rangeHi
          e~append(.array~of("designIndex",idx,init))
        end
      end
      else do
        /* A designator chain .a.j = v nests as .a = { .j = v }. */
        do step=steps~items to 1 by -1
          init=.array~of(steps[step][1],steps[step][2],init)
          if step>1 then init=.array~of("initlist",.array~of(init))
        end
        e~append(init)
      end
      if \self~accept(",") then leave
      if self~peek="}" then leave
    end
    self~expect("}")
  end
  return e
::method commaExpr
  e=self~expr(1)
  do while self~accept(",")
    e=.array~of("comma",e,self~expr(1),0)
  end
  return e
::method constant
  use strict arg node
  return .CNumbers~raw(self~constantValue(node))
::method constantValue private
  expose constants dialect structs
  use strict arg node
  numeric digits 40
  select
    when node[1]=="num" then return .CNumbers~literal(node[2],dialect~longType,dialect~early)
    when node[1]=="enumValue" then return node[2]
    when wordpos(node[1],"sizeofType alignofType")>0 then do
      self~completeObject(node[2])
      info=.CTypeLayout~layout(node[2],structs,dialect~pointerBytes)
      ix=1; if node[1]=="alignofType" then ix=2
      return .CNumbers~convert(dialect~sizeType,info[ix])
    end
    when node[1]=="var" then do
      binding=self~ordinary(node[2])
      if binding\==.nil then self~fail("integer constant expression required")
      if constants~hasIndex(node[2]) then return constants[node[2]]
      self~fail("integer constant expression required")
    end
    when node[1]=="cast" then do
      if wordpos(node[2],"bool char schar uchar uplainchar short ushort int uint long ulong long32 ulong32 llong ullong")==0 then self~fail("integer cast required in constant")
      return .CNumbers~convert(node[2],self~constantValue(node[3]))
    end
    when node[1]=="unary" then do
      v=self~constantValue(node[3])
      if node[2]=="!" then return .CNumbers~raw(v)=0
      if wordpos(node[2],"+ - ~")>0 then return .CNumbers~unary(node[2],v)
      self~fail("unsupported constant expression")
    end
    when node[1]=="binary" then do
      op=node[2]; a=self~constantValue(node[3])
      if op=="&&" then do
        if .CNumbers~raw(a)=0 then return 0
        return .CNumbers~raw(self~constantValue(node[4]))\=0
      end
      if op=="||" then do
        if .CNumbers~raw(a)\=0 then return 1
        return .CNumbers~raw(self~constantValue(node[4]))\=0
      end
      if wordpos(op,"+ - * / % & | ^ << >> == != < <= > >=")==0 then self~fail("unsupported constant expression")
      return .CNumbers~binary(op,a,self~constantValue(node[4]))
    end
    otherwise self~fail("integer constant expression required")
  end
::method precedence
  use strict arg op
  select
    when wordpos(op,"= += -= *= /= %= <<= >>= &= |= ^=")>0 then return 1
    when op="?" then return 2
    when op="||" then return 3
    when op="&&" then return 4
    when op="|" then return 5
    when op="^" then return 6
    when op="&" then return 7
    when wordpos(op,"== !=")>0 then return 8
    when wordpos(op,"< > <= >=")>0 then return 9
    when wordpos(op,"<< >>")>0 then return 10
    when wordpos(op,"+ -")>0 then return 11
    when wordpos(op,"* / %")>0 then return 12
    otherwise return 0
  end
::method expr
  expose tok ix
  use strict arg min
  lhs=self~prefix
  do forever
    op=self~peek; p=self~precedence(op)
    if p<min then leave
    ln=tok[ix][3]; self~take
    if op="?" then do
      yes=self~expr(1); self~expect(":")
      lhs=.array~of("ternary",lhs,yes,self~expr(p),ln)
      iterate
    end
    next=p+1
    if p=1 then next=p
    rhs=self~expr(next)
    lhs=.array~of("binary",op,lhs,rhs,ln)
  end
  return lhs
::method prefix
  expose tok ix
  ln=tok[ix][3]; node=self~prefixBody
  node~append(ln)
  return node
::method prefixBody
  expose tok ix dialect
  op=self~peek
  alignment=op=="_Alignof" | (op=="alignof" & dialect~standard=="c23")
  if alignment then do
    if wordpos(dialect~standard,"c11 c17 c23")==0 then raise syntax 93.900 additional("DIALECT: _Alignof requires C11")
    self~take; self~expect("(")
    typ=self~typeName
    dims=.array~new
    do while self~accept("[")
      dims~append(self~constant(self~expr(1))); self~expect("]")
    end
    typ=self~arrayType(typ,dims); self~completeObject(.CTypeLayout~unqual(typ))
    self~expect(")")
    return .array~of("alignofType",typ)
  end
  if self~accept("sizeof") then do
    if self~accept("(") then do
      if self~isType(self~peek) | self~peek=="const" then do
        typ=self~typeName
        dims=.array~new
        do while self~accept("[")
          dims~append(self~constant(self~expr(1))); self~expect("]")
        end
        typ=self~arrayType(typ,dims)
        self~expect(")")
        return .array~of("sizeofType",typ)
      end
      e=self~commaExpr; self~expect(")")
      return .array~of("sizeofExpr",e)
    end
    return .array~of("sizeofExpr",self~prefix)
  end
  node=.nil
  if op=="(" then do
    if tok[ix+1][1]=="id" & (self~isType(tok[ix+1][2]) | tok[ix+1][2]=="const") then do
      site=ix
      self~take; typ=self~typeName
      dims=.array~new; inferred=0
      do while self~accept("[")
        if self~accept("]") then do
          if dims~items>0 | inferred then self~fail("only first compound array extent may be inferred")
          inferred=1; dims~append(1)
        end
        else do
          dims~append(self~constant(self~expr(1))); self~expect("]")
        end
      end
      self~expect(")")
      if self~accept("{") then do
        node=self~compoundNode(typ,dims,inferred,site)
      end
      else do
        if dims~items>0 then self~fail("array cast is not supported")
        return .array~of("cast",.CTypeLayout~unqual(typ),self~prefix)
      end
    end
  end
  if wordpos(op,"+ - ! & * ++ -- ~")>0 then do
    self~take
    return .array~of("unary",op,self~prefix)
  end
  if node==.nil then node=self~primary
  do forever
    site=ix
    select
      when self~accept("(") then do
        args=.array~new
        if \self~accept(")") then do
          do forever
            args~append(self~expr(1))
            if \self~accept(",") then leave
          end
          self~expect(")")
        end
        node=.array~of("indirect",node,args,site,tok[site][3])
      end
      when self~accept("[") then do
        index=self~commaExpr; self~expect("]")
        node=.array~of("index",node,index)
      end
      when self~accept(".") then node=.array~of("member",node,self~ident)
      when self~accept("->") then node=.array~of("member",.array~of("unary","*",node),self~ident)
      when self~accept("++") then node=.array~of("post","++",node)
      when self~accept("--") then node=.array~of("post","--",node)
      otherwise leave
    end
  end
  return node
::method compoundNode private
  expose dialect
  use strict arg typ,dims,inferred,site
  if dialect~early then self~fail("compound literals require C99")
  init=self~initList
  if inferred then do
    if dims~items=1 & wordpos(typ,"char schar uchar uplainchar")>0 & init~items=1 then do
      if init[1][1]=="string" then dims[1]=length(init[1][2])+1
      else dims[1]=self~initializerExtent(init)
    end
    else dims[1]=self~initializerExtent(init)
  end
  typ=self~arrayType(typ,dims); self~completeObject(typ)
  return .array~of("compound",typ,init,site)
::method primary
  expose ix tok dialect stmtExprDepth inFunction
  if self~accept("_Generic") then do
    if wordpos(dialect~standard,"c11 c17 c23")=0 then self~fail("DIALECT: _Generic requires C11")
    self~expect("("); control=self~expr(1); self~expect(",")
    choices=.array~new; seen=.table~new
    do forever
      if self~accept("default") then t="$default"
      else do
        t=self~typeName
        dims=.array~new
        do while self~accept("[")
          dims~append(self~constant(self~expr(1))); self~expect("]")
        end
        t=self~arrayType(t,dims)
        self~completeObject(.CTypeLayout~unqual(t))
      end
      if seen~hasIndex(t) then self~fail("GENERIC: duplicate compatible association")
      seen[t]=1
      self~expect(":"); choices~append(.array~of(t,self~expr(1)))
      if \self~accept(",") then leave
    end
    self~expect(")")
    return .array~of("generic",control,choices)
  end
  if dialect~standard=="c23" & wordpos(self~peek,"true false")>0 then do
    v=self~take=="true"
    return .array~of("cast","bool",.array~of("num",v))
  end
  if self~peek=="(" & dialect~extension("statement-expression") then if tok[ix+1][1]\=="string" & tok[ix+1][2]=="{" then do
    line=tok[ix][3]
    if inFunction=0 then raise syntax 93.900 additional("GNU_STATEMENT_EXPRESSION: ({ .. }) only inside a function")
    self~take; stmtExprDepth+=1
    body=self~block; stmtExprDepth-=1; self~expect(")")
    return .array~of("stmtexpr",body,line)
  end
  if self~peek=="__builtin_expect" & dialect~extension("builtin-expect") then do
    self~take; self~expect("("); e=self~expr(1); self~expect(","); hint=self~expr(1); self~expect(")")
    return .array~of("cast","long",e)
  end
  if self~accept("(") then do
    e=self~commaExpr; self~expect(")")
    return e
  end
  if self~kind="num" then return .array~of("num",self~take)
  if self~kind=="wide" then do
    txt=self~take
    do while self~kind=="wide"; txt=space(txt self~take); end
    return .array~of("wide",txt)
  end
  if self~kind=="string" then do
    txt=self~take
    do while self~kind=="string"
      txt=txt||self~take
    end
    return .array~of("string",txt)
  end
  n=self~ident
  binding=self~ordinary(n)
  if binding\==.nil then do
    if binding[1]=="enum" then return .array~of("enumValue",binding[2])
    if binding[1]=="typedef" then self~fail("typedef is not a value" n)
  end
  site=ix
  if wordpos(n,"__rexx_va_start __rexx_va_arg __rexx_va_end __rexx_va_copy")>0 then do
    self~expect("("); cursor=self~expr(1)
    if n=="__rexx_va_arg" then do
      self~expect(","); t=self~typeName
      self~expect(")")
      return .array~of("va_arg",cursor,.CTypeLayout~unqual(t))
    end
    extra=.nil
    if n\=="__rexx_va_end" then do; self~expect(","); extra=self~expr(1); end
    self~expect(")")
    return .array~of("va_op",n,cursor,extra)
  end
  if self~accept("(") then do
    args=.array~new
    if \self~accept(")") then do
      do forever
        args~append(self~expr(1))
        if \self~accept(",") then leave
      end
      self~expect(")")
    end
    return .array~of("call",n,args,site,tok[site][3])
  end
  return .array~of("var",n)

::class CCell
::attribute type
::attribute alive
::attribute byteRegion
::attribute bitState
::method value
  expose value shadow
  if shadow\==.nil then return self~decodeBytes(0)
  return value
::attribute region
::attribute offset
::attribute label
::attribute readonly
::attribute isPadding
::attribute isConst
::attribute auditor
::attribute lastWriter get
::method init
  expose type value alive region offset label labelField readonly auditor lastWriter shadow byteParts byteWriters byteRegion isPadding isConst summaryCache summaryValue
  use strict arg type,auditor=.nil
  lastWriter=0; shadow=.nil; byteRegion=.nil; self~bitState=.nil; labelField=""; summaryCache=""; summaryValue=.nil
  if auditor\==.nil then auditor~reserveCell
  value=.nil
  alive=1; region=.nil; offset=0; label=""; readonly=0; isPadding=0; isConst=0
::method zero
  expose value
  if value~isA(.CArray) then do
    do c over value~cells
      c~zero
    end
  end
  else if value~isA(.CUnion) then value~zero
  else if value~isA(.CStruct) then do
    do c over value~members~allItems
      c~zero
    end
  end
  else self~assign(0)
::method expire
  expose value alive shadow auditor label labelField lastWriter summaryCache summaryValue
  /* v0.43: a plain scalar expiry records the identical EXPIRE row
     directly; aggregates still expire their members after the row. */
  if alive & shadow==.nil & \value~isA(.CArray) & \value~isA(.CStruct) then do
    if auditor\==.nil then do
      if value==.nil then before="<uninitialized>"
      else if datatype(value,"W") then before=value
      else if summaryValue==value then before=summaryCache
      else do; before=self~summary(value); summaryCache=before; summaryValue=value; end
      auditor~recordExpire(label,before,lastWriter)
    end
    alive=0
    return
  end
  if alive then self~event("EXPIRE",self~summary(value),"<expired>")
  alive=0
  if value~isA(.CArray) | value~isA(.CStruct) then value~expire
::method summary
  use strict arg v
  if datatype(v,"W") then return v
  if v==.nil then return "<uninitialized>"
  if v~isA(.CArray) then return "array:"||v~label
  if v~isA(.CStruct) then return v~type
  if v~isA(.CPointer) | v~isA(.CInteger) | v~isA(.CFloat) | v~isA(.CVaCursor) then return v~describe
  return v
::method event
  expose auditor lastWriter label
  use strict arg action,before,after
  if auditor==.nil then return 0
  id=auditor~record(action,label,before,after,lastWriter)
  if action=="WRITE" | action=="ALLOC" then lastWriter=id
  return id
::method reject
  use strict arg reason
  self~event("FAULT",self~describe,reason)
  raise syntax 93.900 additional(reason)
::method materialize
  expose value shadow summaryValue
  use strict arg v
  old=self~summary(value); value=v; shadow=.nil; summaryValue=.nil
  if v~isA(.CUnion) then v~root=self
  else if v~isA(.CStruct) then if v~hasOwnRepresentation then v~root=self
  self~event("ALLOC",old,self~summary(value))
::method describe
  expose alive
  if \alive then return "<expired>"
  v=self~value
  if v==.nil then return "<uninitialized>"
  if v~isA(.CPointer) | v~isA(.CArray) | v~isA(.CStruct) | v~isA(.CInteger) | v~isA(.CFloat) | v~isA(.CVaCursor) then return v~describe
  return v
::method read
  expose alive shadow value auditor label labelField lastWriter summaryCache summaryValue
  if \alive then self~reject("UB_DANGLING: expired object")
  /* v0.42: plain int read records the identical READ event directly.
     v0.43: the same for a pointer, typed integer, float, cursor,
     array or struct value, whose summary text is cached against the
     exact value object; a byte shadow still takes the general path,
     with its per-byte rows. */
  if shadow==.nil & value\==.nil then do
    if datatype(value,"W") then do
      if auditor\==.nil then auditor~recordRead(label,value,lastWriter)
      return value
    end
    if \value~isA(.string) then do
      if summaryValue==value then text=summaryCache
      else do; text=self~summary(value); summaryCache=text; summaryValue=value; end
      if auditor\==.nil then auditor~recordRead(label,text,lastWriter)
      return value
    end
  end
  if shadow\==.nil then do
    v=self~decodeBytes(1)
    /* Each constituent byte has its own writer link. */
    do i=0 to shadow~items-1
      self~readByte(i)
    end
  end
  else v=self~value
  if v==.nil then self~reject("UB_UNINITIALIZED: read before initialization")
  self~event("READ",self~summary(v),self~summary(v))
  return v
/* v0.43: heap byte cells in their plain state. plainUcharRaw is a
   side-effect-free probe (-1 irregular, -2 uninitialized) so a heap
   scalar fast path can fall back to the general path, reproducing
   its partial rows and fault, before recording anything. The two
   recording methods emit exactly the READ/WRITE rows the general
   cell read/assign emit for an untainted uchar byte. */
::method labelField
  expose label labelField
  if labelField=="" then labelField=length(label)||":"||label
  return labelField
::method plainUcharRaw
  expose alive shadow value
  if \alive | shadow\==.nil then return -1
  if value==.nil then return -2
  if value~isA(.CInteger) then if value~type=="uchar" & value~taint=="" then return value~value
  return -1
::method recordPlainRead
  expose auditor labelField label lastWriter
  use strict arg raw
  if auditor\==.nil then do
    auditor~recordRead(label,raw||"<uchar>",lastWriter)
  end
  return raw
::method assignPlainUchar
  expose value shadow auditor labelField label lastWriter summaryValue
  use strict arg b
  if value==.nil then before="<uninitialized>"
  else before=value~value||"<uchar>"
  value=.CInteger~new("uchar",b); shadow=.nil; summaryValue=.nil
  if auditor\==.nil then do
    lastWriter=auditor~recordWrite(label,before,b||"<uchar>",lastWriter)
  end
  return b
::method ensureBytes
  expose type value shadow auditor byteParts byteWriters lastWriter
  numeric digits 40
  if shadow\==.nil then return
  if auditor==.nil then raise syntax 93.900 additional("TYPE: byte view requires addressed object")
  size=auditor~layout(type)[1]
  shadow=.array~new; byteParts=.array~new; byteWriters=.array~new
  isPtr=type=="ptr" | left(type,4)=="ptr:"
  n=0; origin=""; token=0
  if value\==.nil then do
    if isPtr then do
      if value~nonnull then token=auditor~pointerToken(value)
      n=token
    end
    else do
      if value~isA(.CFloat) then n=value~representationBits
      else n=.CNumbers~raw(value)
      origin=.CNumbers~taintOf(value)
      if n<0 then n+=2**(size*8)
    end
  end
  do i=0 to size-1
    b=.nil; part=.nil
    if value\==.nil then do
      if auditor~byteOrder=="big" then b=trunc(n/(256**(size-1-i)))//256
      else do; b=n//256; n=trunc(n/256); end
      b=.CNumbers~mark(.CNumbers~convert("uchar",b),origin)
      if isPtr & token\=0 then part=.array~of(token,i,value)
    end
    shadow~append(b); byteParts~append(part); byteWriters~append(lastWriter)
  end
::method decodeBytes
  expose type shadow byteParts auditor
  use strict arg strict
  numeric digits 40
  n=0; factor=1; origin=""; part=.nil
  isPtr=type=="ptr" | left(type,4)=="ptr:"
  do i=1 to shadow~items
    b=shadow[i]
    if b==.nil then do
      if strict then self~reject("UB_UNINITIALIZED: partly initialized object representation")
      return .nil
    end
    if auditor~byteOrder=="big" then n=n*256+.CNumbers~raw(b)
    else do; n+=.CNumbers~raw(b)*factor; factor*=256; end
    origin=.CNumbers~joinTaint(origin,.CNumbers~taintOf(b))
    if isPtr then do
      q=byteParts[i]
      if i=1 then part=q
      if q==.nil | part==.nil then part=.nil
      else if q[1]\==part[1] | q[2]\=i-1 then part=.nil
    end
  end
  if isPtr then do
    expected="int"
    if type\="ptr" then expected=substr(type,5)
    if n=0 then return .CPointer~new(.nil,.nil,0,expected)
    if part==.nil then do
      if strict then self~reject("UB_POINTER_REPR: pointer bytes have lost provenance")
      return .nil
    end
    return part[3]~asType(expected)
  end
  if type=="bool" & n>1 then do
    if strict then self~reject("UB_BOOL_REPR: invalid Boolean representation")
    return .nil
  end
  if .CFloat~isType(type) then return .CFloat~fromRepresentation(type,n,origin)
  return .CNumbers~mark(.CNumbers~convert(type,n),origin)
::method readByte
  expose alive shadow byteWriters auditor label isPadding
  use strict arg idx,representation=0
  if \alive then self~reject("UB_DANGLING: expired representation")
  self~ensureBytes
  b=shadow[idx+1]
  if b==.nil & \representation then do
    if isPadding then self~reject("SEC_INDETERMINATE_PADDING: unspecified padding byte observed")
    self~reject("UB_UNINITIALIZED: read uninitialized representation byte")
  end
  auditor~record("READ",label||".byte["||idx||"]",self~summary(b),self~summary(b),byteWriters[idx+1])
  return b
::method readRepresentation
  return self~readByte(0,1)
::method transferRepresentation
  use strict arg v
  self~writeByte(0,v,.nil,1)
::method addressIdentity
  expose region offset auditor type
  use strict arg off
  if region\==.nil then return .array~of(region,offset*auditor~layout(type)[1]+off)
  return .array~of(self,off)
::method representationKey
  expose label
  return label||".byte[0]"
::method bytePart
  expose byteParts
  use strict arg idx
  self~ensureBytes
  return byteParts[idx+1]
::method writeByte
  expose alive readonly shadow byteParts byteWriters auditor label lastWriter
  use strict arg idx,v,part=.nil,transfer=0
  if \alive then self~reject("UB_DANGLING: expired representation")
  if readonly then self~reject("UB_READONLY: write to string literal")
  self~ensureBytes
  b=.nil
  if v\==.nil then b=.CNumbers~convert("uchar",v)
  old=shadow[idx+1]
  if \transfer & old\==.nil then do
    if .CNumbers~raw(old)=.CNumbers~raw(b) then part=byteParts[idx+1]
  end
  shadow[idx+1]=b; byteParts[idx+1]=part
  id=auditor~record("WRITE",label||".byte["||idx||"]",self~summary(old),self~summary(b),byteWriters[idx+1])
  byteWriters[idx+1]=id; lastWriter=id
  return b
::method assign
  expose type value alive readonly shadow isConst auditor label labelField lastWriter summaryValue
  use strict arg v,explicit=0
  if isConst then self~reject("TYPE_CONST: modification of const-qualified scalar")
  numeric digits 30
  if readonly then self~reject("UB_READONLY: write to string literal")
  if \alive then self~reject("UB_DANGLING: expired object")
  /* v0.42: plain int assignment records the identical WRITE event. */
  if type=="int" & v~isA(.string) then if datatype(v,"W") & v>=-2147483648 & v<=2147483647 & (value==.nil | datatype(value,"W")) then do
    before=value; if before==.nil then before="<uninitialized>"
    value=v+0; shadow=.nil; summaryValue=.nil
    if auditor\==.nil then lastWriter=auditor~recordWrite(label,before,value,lastWriter)
    return value
  end
  before=self~summary(self~value)
  if type=="__rexx_va_list" then do
    if explicit\=2 | \v~isA(.CVaCursor) then self~reject("VA_LIST: use va_start/va_copy/va_end, not assignment")
    value=v; shadow=.nil; self~event("WRITE",before,self~summary(value)); return v
  end
  if left(type,7)=="struct:" then do
    if \v~isA(.CStruct) then raise syntax 93.900 additional("TYPE: struct required")
    if v~type\==type then raise syntax 93.900 additional("TYPE: incompatible struct")
    if value==.nil then do
      value=v~cloneValue
      if value~isA(.CUnion) then value~root=self
      else if value~hasOwnRepresentation then value~root=self
    end
    else value~copyFrom(v)
    self~event("WRITE",before,self~summary(value))
    return value
  end
  if type="array" | left(type,6)=="array:" then raise syntax 93.900 additional("TYPE: array is not assignable")
  if v==.nil then raise syntax 93.900 additional("TYPE: void value")
  if type="ptr" | left(type,4)=="ptr:" then do
    if \v~isA(.CPointer) then do
      if .CNumbers~raw(v) \= 0 then do
        if \explicit then raise syntax 93.900 additional("TYPE: pointer requires pointer or zero")
        pointee="int"; if type\="ptr" then pointee=substr(type,5)
        v=.CIntPointer~new(.CNumbers~raw(v),pointee)
      end
      else v=.CPointer~new(.nil)
    end
    if v~nonnull then do
      expected="int"
      if type\="ptr" then expected=substr(type,5)
      if \explicit then do
        gnuVoid=v~isA(.CFunctionPointer) & (expected=="void" | expected=="const:void" | left(expected,3)=="fn:")
        if gnuVoid then gnuVoid=v~voidOk
        if \gnuVoid then if \.CTypeLayout~pointerCompatible(v~elementType,expected) then raise syntax 93.900 additional("TYPE: incompatible implicit pointer conversion")
      end
      v=v~asType(expected)
    end
    else do
      expected="int"
      if type\=="ptr" then expected=substr(type,5)
      if \explicit & left(v~elementType,6)=="const:" & left(expected,6)\=="const:" then raise syntax 93.900 additional("TYPE_CONST: discarded const pointer qualifier")
      v=v~asType(expected)
    end
  end
  else do
    v=.CNumbers~convert(type,v)
  end
  value=v; shadow=.nil; summaryValue=.nil
  self~event("WRITE",before,self~summary(value))
  return v

::class CArray
::attribute cells get
::method alive
  expose alive backing
  if \alive then return 0
  if backing\==.nil then return backing~alive
  return 1
::attribute label get
::attribute elementType get
::attribute heap get
::attribute auditor get
::attribute lifetimeWriter
::attribute byteRegion
::method init
  expose cells alive label elementType auditor heap lifetimeWriter byteRegion backing base
  use strict arg count,label,elementType,structs,auditor=.nil,heap=0,backing=.nil,base=0
  alive=1; cells=.array~new; lifetimeWriter=0; byteRegion=.nil
  if auditor\==.nil then lifetimeWriter=auditor~record("ALLOC",label,"",count,0)
  do i=1 to count
    lab=label||"["||(i-1)||"]"
    if backing\==.nil then do
      size=auditor~layout(elementType)[1]
      c=.CUnionMember~new(elementType,auditor,lab,backing,structs,base+(i-1)*size,base+i*size)
    end
    else do
      c=.CCell~new(elementType,auditor); c~label=lab
      if left(elementType,7)=="struct:" then c~materialize(.CStruct~make(elementType,structs[substr(elementType,8)],structs,c~label,auditor))
      if left(elementType,6)=="array:" then do
        parse var elementType "array:" extent ":" et
        c~materialize(.CArray~new(extent,c~label,et,structs,auditor))
      end
    end
    c~region=self; c~offset=i-1
    cells~append(c)
  end
::method unionBacked
  expose backing
  return backing\==.nil
::method addressIdentity
  expose backing base
  use strict arg off
  if backing\==.nil then return backing~addressIdentity(base+off)
  return .array~of(self,off)
::method at
  expose cells alive
  use strict arg idx
  if \self~alive then self~fault(idx,"UB_DANGLING: expired array")
  if idx<0 | idx>=cells~items then self~fault(idx,"UB_BOUNDS: array index" idx "size" cells~items)
  return cells[idx+1]
::method fault
  expose auditor label lifetimeWriter
  use strict arg idx,msg
  if auditor\==.nil then auditor~record("FAULT",label||"["||idx||"]","",msg,lifetimeWriter)
  raise syntax 93.900 additional(msg)
::method expire
  expose cells alive
  alive=0
  do c over cells
    c~expire
  end
::method copyFrom
  expose cells elementType
  use strict arg src
  if \src~isA(.CArray) then raise syntax 93.900 additional("TYPE: array source expected")
  if src~cells~items\=cells~items | src~elementType\==elementType then raise syntax 93.900 additional("TYPE: incompatible array copy")
  do i=1 to cells~items
    a=cells[i]; b=src~cells[i]
    if b~value==.nil then a~materialize(.nil)
    else if b~value~isA(.CArray) then a~value~copyFrom(b~value)
    else a~assign(b~read)
  end
::method describe
  expose cells
  out="["
  do c over cells
    if out\="[" then out=out||","
    out=out||c~describe
  end
  return out||"]"

::class CStruct
::method make class
  use strict arg type,fields,structs,label,auditor=.nil,backing=.nil,base=0
  if .CTypeLayout~isUnion(type) then return .CUnion~new(type,fields,structs,label,auditor,backing,base)
  return .CStruct~new(type,fields,structs,label,auditor,backing,base)
::attribute type get
::attribute fields get
::attribute members get
::method init
  expose type fields members structs label auditor padding backing base ownedBacking
  use strict arg type,fields,structs,label,auditor=.nil,backing=.nil,base=0
  members=.table~new; padding=.table~new; off=0; ownedBacking=0
  if .CTypeLayout~hasBitfields(fields) then do
    if auditor==.nil then raise syntax 93.900 additional("BITFIELD: addressed storage required")
    plan=.CTypeLayout~fieldPlan(type,fields,structs,auditor~pointerBytes)
    if backing==.nil then do
      backing=.CStructByteStore~new(plan[1],label,auditor); ownedBacking=1
    end
    fields=.CTypeLayout~visibleFields(fields)
    do row over plan[3]
      f=row[1]; if left(f[2],7)=="$bitpad" then iterate
      lab=label||"."||f[2]
      if f~items>=3 then c=.CBitField~new(f[1],f[3],base*8+row[3],backing,auditor,lab)
      else do
        size=auditor~layout(f[1])[1]
        c=.CUnionMember~new(f[1],auditor,lab,backing,structs,base+row[2],base+row[2]+size)
      end
      members[f[2]]=c
    end
    return
  end
  do f over fields
    lab=label||"."||f[2]
    if backing\==.nil then do
      info=auditor~layout(f[1]); al=info[2]
      if .CTypeLayout~isPacked(type,structs) then al=1
      off=trunc((off+al-1)/al)*al
      c=.CUnionMember~new(f[1],auditor,lab,backing,structs,base+off,base+off+info[1])
      off+=info[1]
    end
    else do
      c=.CCell~new(f[1],auditor); c~label=lab
      if left(f[1],7)=="struct:" then c~materialize(.CStruct~make(f[1],structs[substr(f[1],8)],structs,c~label,auditor))
      if left(f[1],6)=="array:" then do
        descriptor=f[1]
        parse var descriptor "array:" extent ":" et
        c~materialize(.CArray~new(extent,c~label,et,structs,auditor))
      end
    end
    members[f[2]]=c
  end
::method hasOwnRepresentation
  expose ownedBacking
  return ownedBacking==1
::method "root="
  expose backing ownedBacking
  use strict arg cell
  if ownedBacking==1 then backing~root=cell
::method hasBitRepresentation
  expose fields
  return .CTypeLayout~hasBitfields(fields)
::method physicalBytes
  expose backing base auditor type
  if backing==.nil then return .nil
  out=.array~new
  do i=1 to auditor~layout(type)[1]; out~append(backing~bytes[base+i]); end
  return out
::method paddingCell
  expose padding label auditor backing base
  use strict arg off
  if backing\==.nil then return backing~bytes[base+off+1]
  if \padding~hasIndex(off) then do
    c=.CCell~new("uchar",auditor); c~label=label||".padding["||off||"]"; c~isPadding=1
    padding[off]=c
  end
  return padding[off]
::method member
  expose members type structs
  use strict arg n
  if members~hasIndex(n) then return members[n]
  path=.CTypeLayout~memberPath(type,n,structs)
  if path==.nil then raise syntax 93.900 additional("NAME: absent member" n)
  return members[path[1][2]]~value~member(n)
::method expire
  expose members padding backing ownedBacking
  do c over members~allItems
    c~expire
  end
  do c over padding~allItems
    c~expire
  end
  if ownedBacking==1 then backing~expire
::method copyFrom
  expose fields
  use strict arg v
  do f over fields
    dst=self~member(f[2]); src=v~member(f[2])
    if \src~alive then raise syntax 93.900 additional("UB_DANGLING: expired member")
    if src~value==.nil then dst~materialize(.nil)
    else if src~value~isA(.CArray) then dst~value~copyFrom(src~value)
    else dst~assign(src~read)
  end
::method cloneValue
  expose type fields structs label auditor
  copyLabel=label||":copy"
  if auditor\==.nil then copyLabel=auditor~objectLabel("copy")
  obj=.CStruct~make(type,fields,structs,copyLabel,auditor)
  obj~copyFrom(self)
  return obj
::method describe
  expose fields
  out="{"
  do f over fields
    if out\="{" then out=out||","
    out=out||f[2]||"="||self~member(f[2])~describe
  end
  return out||"}"

/* Declared integer union view. Exactly one physical byte vector, never
   independent member values. Other members reinterpret that vector using
   guest byte order; bytes beyond a narrow store become indeterminate. */
::class CUnion subclass CStruct
::attribute bytes get
::attribute root
::method init
  expose typ fs defs name audit bytes views alive backing
  use strict arg typ,fs,defs,name,audit,backing=.nil,base=0
  if audit==.nil then raise syntax 93.900 additional("UNSUPPORTED_UNION: unaddressed union value")
  bytes=.array~new; views=.table~new; alive=1; self~root=.nil
  do i=0 to audit~layout(typ)[1]-1
    if backing\==.nil then c=backing~bytes[base+i+1]
    else do
      c=.CCell~new("uchar",audit); c~label=name||".unionByte["||i||"]"
    end
    bytes~append(c)
  end
  if .CTypeLayout~hasBitfields(fs) then fs=.CTypeLayout~visibleFields(fs)
  do f over fs
    if f~items>=3 then views[f[2]]=.CBitField~new(f[1],f[3],0,self,audit,name||"."||f[2])
    else views[f[2]]=.CUnionMember~new(f[1],audit,name||"."||f[2],self,defs)
  end
::method alive
  expose alive backing
  if \alive then return 0
  if backing\==.nil then return backing~alive
  return 1
::method addressIdentity
  use strict arg off
  root=self~root
  if root==.nil then return .array~of(self,off)
  return root~addressIdentity(off)
::method type
  expose typ
  return typ
::method fields
  expose fs
  return fs
::method members
  expose views
  return views
::method member
  expose views typ defs
  use strict arg n
  if views~hasIndex(n) then return views[n]
  path=.CTypeLayout~memberPath(typ,n,defs)
  if path==.nil then raise syntax 93.900 additional("NAME: absent union member" n)
  return views[path[1][2]]~value~member(n)
::method zero
  expose fs
  self~member(fs[1][2])~zero
::method expire
  expose bytes views alive backing
  if \alive then return
  alive=0
  do c over views~allItems; c~expire; end
  if backing==.nil then do c over bytes; c~expire; end
::method copyFrom
  expose typ bytes
  use strict arg src
  if \src~isA(.CUnion) then raise syntax 93.900 additional("TYPE: union required")
  if src~type\==typ then raise syntax 93.900 additional("TYPE: incompatible union")
  data=.array~new
  do c over src~bytes
    data~append(.array~of(c~readRepresentation,c~bytePart(0),.CBitField~state(c)))
  end
  do i=1 to bytes~items
    bytes[i]~writeByte(0,data[i][1],data[i][2],1)
    .CBitField~restore(bytes[i],data[i][3])
  end
::method cloneValue
  expose typ fs defs name audit
  obj=.CUnion~new(typ,fs,defs,audit~objectLabel("copy"),audit)
  obj~copyFrom(self)
  return obj
::method describe
  expose fs
  out="{"
  do f over fs
    if out\="{" then out=out||","
    out=out||f[2]||"="||self~member(f[2])~describe
  end
  return out||"}"

::class CUnionMember subclass CCell
::attribute owner get
::attribute extent get
::method alive
  expose owner
  return self~alive:super & owner~alive
::method addressIdentity
  expose owner base
  use strict arg off
  return owner~addressIdentity(base+off)
::method physicalByte
  expose owner extent base
  use strict arg idx
  if \self~alive then self~reject("UB_DANGLING: expired union member")
  if idx<0 | idx>=extent then self~reject("UB_BOUNDS: union member representation")
  return owner~bytes[base+idx+1]
::method readByte
  use strict arg idx,representation=0
  return self~physicalByte(idx)~readByte(0,representation)
::method writeByte
  use strict arg idx,v,part=.nil,transfer=0
  return self~physicalByte(idx)~writeByte(0,v,part,transfer)
::method bytePart
  use strict arg idx
  return self~physicalByte(idx)~bytePart(0)
::method representationKey
  return self~physicalByte(0)~representationKey
::method readRepresentation
  return self~readByte(0,1)
::method transferRepresentation
  use strict arg v
  self~writeByte(0,v,.nil,1)
::method init
  expose owner extent base clearTo aggregate
  use strict arg typ,audit,lab,owner,defs,base=0,clearTo=.nil
  self~init:super(typ,audit); self~label=lab
  extent=audit~layout(typ)[1]; aggregate=.nil
  if clearTo==.nil then clearTo=owner~bytes~items
  if left(typ,6)=="array:" then do
    parse var typ "array:" count ":" et
    aggregate=.CArray~new(count,lab,et,defs,audit,0,owner,base)
  end
  else if left(typ,7)=="struct:" then do
    aggregate=.CStruct~make(typ,defs[substr(typ,8)],defs,lab,audit,owner,base)
    if aggregate~isA(.CUnion) then aggregate~root=self
  end
::method value
  expose aggregate
  if aggregate\==.nil then return aggregate
  return self~decodeUnion(0)
::method read
  expose aggregate
  if \self~alive then self~reject("UB_DANGLING: expired union member")
  if aggregate\==.nil then return aggregate
  return self~decodeUnion(1)
::method expire
  expose aggregate
  if \self~alive then return
  if aggregate\==.nil then aggregate~expire
  self~expire:super
::method zero
  expose aggregate
  if aggregate==.nil then self~assign(0)
  else do
    if aggregate~isA(.CArray) then do c over aggregate~cells; c~zero; end
    else if aggregate~isA(.CUnion) then aggregate~zero
    else do f over aggregate~fields; aggregate~member(f[2])~zero; end
    self~invalidateTail
  end
::method invalidateTail
  expose owner base extent clearTo
  do i=base+extent+1 to clearTo
    owner~bytes[i]~transferRepresentation(.nil)
  end
::method zeroTail
  expose owner base extent clearTo
  do i=base+extent+1 to clearTo
    owner~bytes[i]~transferRepresentation(0)
  end
::method materialize
  expose extent
  use strict arg v
  if v\==.nil then raise syntax 93.900 additional("INTERNAL: union view cannot replace its backing")
  do i=0 to extent-1
    self~writeByte(i,.nil,.nil,1)
  end
  self~invalidateTail
::method decodeUnion private
  expose owner extent base
  use strict arg checked
  numeric digits 40
  n=0; factor=1; origin=""; part=.nil
  typ=self~type; isPtr=typ=="ptr" | left(typ,4)=="ptr:"
  do i=1 to extent
    c=owner~bytes[base+i]
    if checked then b=c~readByte(0)
    else b=c~value
    if b==.nil then return .nil
    if isPtr then do
      q=c~bytePart(0)
      if i=1 then part=q
      if q==.nil | part==.nil then part=.nil
      else if q[1]\==part[1] | q[2]\=i-1 then part=.nil
    end
    b=.CNumbers~convert("uchar",b)
    origin=.CNumbers~joinTaint(origin,.CNumbers~taintOf(b))
    if self~auditor~byteOrder=="big" then n=n*256+.CNumbers~raw(b)
    else do; n+=.CNumbers~raw(b)*factor; factor*=256; end
  end
  if isPtr then do
    expected="int"
    if typ\=="ptr" then expected=substr(typ,5)
    if n=0 then return .CPointer~new(.nil,.nil,0,expected)
    if part==.nil then do
      if checked then self~reject("UB_POINTER_REPR: union pointer bytes have lost provenance")
      return .nil
    end
    return part[3]~asType(expected)
  end
  if self~type=="bool" & n>1 then do
    if checked then self~reject("UB_BOOL_REPR: invalid Boolean union representation")
    return .nil
  end
  if .CFloat~isType(self~type) then return .CFloat~fromRepresentation(self~type,n,origin)
  return .CNumbers~mark(.CNumbers~convert(self~type,n),origin)
::method lastWriter
  expose owner extent base
  id=0
  do i=1 to extent; id=max(id,owner~bytes[base+i]~lastWriter); end
  return id
::method assign
  expose owner extent base aggregate
  use strict arg v,explicit=0
  numeric digits 40
  if \self~alive then self~reject("UB_DANGLING: expired union member")
  if self~isConst then self~reject("TYPE_CONST: modification of const-qualified union member")
  typ=self~type
  if aggregate\==.nil then do
    if aggregate~isA(.CArray) then self~reject("TYPE: array is not assignable")
    if \v~isA(.CStruct) then self~reject("TYPE: struct required")
    if v~type\==typ then self~reject("TYPE: incompatible struct")
    /* Snapshot before writing, even if the source overlaps. Use the same
       physical representation and symbolic pointer fragments as memcpy. */
    data=.array~new
    if v~isA(.CUnion) then do c over v~bytes
      data~append(.array~of(c~readRepresentation,c~bytePart(0),.CBitField~state(c)))
    end
    else do
      if v~hasBitRepresentation then do c over v~physicalBytes
        data~append(.array~of(c~readRepresentation,c~bytePart(0),.CBitField~state(c)))
      end
      else do
        tmp=.CCell~new(typ,self~auditor); tmp~label=self~auditor~objectLabel("unionCopy")
        tmp~materialize(v)
        repr=.CStackBytes~new(.nil,tmp)
        do j=0 to extent-1
          cell=repr~at(j)
          data~append(.array~of(cell~readRepresentation,repr~partAt(j),.CBitField~partialState(cell)))
        end
      end
    end
    do j=0 to extent-1
      self~writeByte(j,data[j+1][1],data[j+1][2],1)
      .CBitField~restore(self~physicalByte(j),data[j+1][3])
    end
    self~invalidateTail
    return aggregate
  end
  isPtr=typ=="ptr" | left(typ,4)=="ptr:"
  v=.CCell~new(typ)~assign(v,explicit)
  origin=""; token=0
  if isPtr then do
    if v~nonnull then token=self~auditor~pointerToken(v)
    n=token
  end
  else do
    if v~isA(.CFloat) then n=v~representationBits
    else n=.CNumbers~raw(v)
    origin=.CNumbers~taintOf(v)
    if n<0 then n+=2**(extent*8)
  end
  do i=1 to extent
    if self~auditor~byteOrder=="big" then b=trunc(n/(256**(extent-i)))//256
    else do; b=n//256; n=trunc(n/256); end
    part=.nil
    if isPtr & token\=0 then part=.array~of(token,i-1,v)
    owner~bytes[base+i]~writeByte(0,.CNumbers~mark(.CNumbers~convert("uchar",b),origin),part,1)
  end
  self~invalidateTail
  return v

/* A physical storage bank for a declared struct containing bitfields. */
::class CStructByteStore
::attribute bytes get
::attribute root
::attribute alive get
::method init
  expose bytes alive
  use strict arg size,label,audit
  bytes=.array~new; alive=1; self~root=.nil
  do i=0 to size-1
    c=.CCell~new("uchar",audit); c~label=label||".bitByte["||i||"]"
    bytes~append(c)
  end
::method addressIdentity
  use strict arg off
  root=self~root
  if root==.nil then return .array~of(self,off)
  return root~addressIdentity(off)
::method expire
  expose alive bytes
  alive=0
  do c over bytes; c~expire; end

/* Bitfields share bytes with ordinary typed and character views.
   An incomplete byte retains a mask of known bits, not invented data.
   Ordinary byte observation refuses while any bit remains unknown. */
::class CBitField subclass CCell
::method state class
  use strict arg c
  if c~value\==.nil then return .array~of(255,.CNumbers~raw(.CNumbers~convert("uchar",c~value)),.CNumbers~taintOf(c~value))
  q=c~bitState
  if q\==.nil then if q[4]==c~lastWriter then return .array~of(q[1],q[2],q[3])
  return .array~of(0,0,"")
::method restore class
  use strict arg c,q
  if q==.nil then return
  if q[1]<255 then c~bitState=.array~of(q[1],q[2],q[3],c~lastWriter)
  else c~bitState=.nil
::method storageCell class
  use strict arg c
  if c~isA(.CHeapCell) then return c~region~at(c~offset)
  if c~isA(.CUnionMember) then return c~physicalByte(0)
  if c~isA(.CStackByte) then do
    if c~index=0 & wordpos(c~backing~type,"char schar uchar uplainchar")>0 then return c~backing
    return .nil
  end
  if c~isA(.CByteAlias) then return self~storageCell(c~backing)
  if c~isA(.CCell) then if wordpos(c~type,"char schar uchar uplainchar")>0 then return c
  return .nil
::method partialState class
  use strict arg c
  c=self~storageCell(c)
  if c==.nil then return .nil
  if c~value\==.nil then return .nil
  q=self~state(c)
  if q[1]==0 then return .nil
  return q
::method restorePartial class
  use strict arg c,q
  if q==.nil then return
  c=self~storageCell(c)
  if c\==.nil then self~restore(c,q)
::method init
  expose owner width start
  use strict arg typ,width,start,owner,audit,lab
  self~init:super(typ,audit); self~label=lab
::method alive
  expose owner
  return self~alive:super & owner~alive
::method invalidateTail
  /* Unspecified other bits are not guessed. A bitfield store changes only
     its declared bits; full-byte observation requires initialized bits. */
  nop
::method value
  return self~decode(0)
::method read
  if \self~alive then self~reject("UB_DANGLING: expired bitfield")
  return self~decode(1)
::method decode private
  expose owner width start
  use strict arg checked
  numeric digits 40
  v=0; origin=""; big=self~auditor~byteOrder=="big"
  do i=0 to width-1
    at=start+i; c=owner~bytes[trunc(at/8)+1]
    q=.CBitField~state(c); bit=at//8
    if big then bit=7-bit
    mask=2**bit
    if trunc(q[1]/mask)//2=0 then do
      if checked then self~reject("UB_UNINITIALIZED: bitfield contains unspecified bits")
      return .nil
    end
    if checked then c~readRepresentation
    b=trunc(q[2]/mask)//2
    if big then v=v*2+b
    else v+=b*2**i
    origin=.CNumbers~joinTaint(origin,q[3])
  end
  if self~type=="int" & v>=2**(width-1) then v-=2**width
  typ=self~type
  if typ=="uint" & width<32 then typ="int"
  return .CNumbers~mark(.CNumbers~convert(typ,v),origin)
::method assign
  expose owner width start
  use strict arg value,explicit=0
  numeric digits 40
  if \self~alive then self~reject("UB_DANGLING: expired bitfield")
  n=.CNumbers~raw(.CNumbers~convert(self~type,value)); n=n//(2**width)
  if n<0 then n+=2**width
  big=self~auditor~byteOrder=="big"
  origin=.CNumbers~taintOf(value)
  /* Stage each byte exactly once; retain unknown bits and byte provenance. */
  pending=.table~new
  do i=0 to width-1
    at=start+i; k=trunc(at/8)+1; c=owner~bytes[k]
    if pending~hasIndex(k) then q=pending[k]
    else q=.CBitField~state(c)
    bit=at//8; shift=i
    if big then do; bit=7-bit; shift=width-1-i; end
    mask=2**bit
    if trunc(q[1]/mask)//2=0 then q[1]+=mask
    old=trunc(q[2]/mask)//2; b=trunc(n/(2**shift))//2
    q[2]+=(b-old)*mask
    q[3]=.CNumbers~joinTaint(q[3],origin)
    pending[k]=q
  end
  do k=trunc(start/8)+1 to trunc((start+width-1)/8)+1
    c=owner~bytes[k]; q=pending[k]
    if q[1]==255 then c~writeByte(0,.CNumbers~mark(.CNumbers~convert("uchar",q[2]),q[3]),.nil,1)
    else c~writeByte(0,.nil,.nil,1)
    .CBitField~restore(c,q)
  end
  return self~decode(0)
::method zero
  self~assign(0)
::method materialize
  expose owner width start
  use strict arg value
  if value\==.nil then do; self~assign(value); return; end
  pending=.table~new; big=self~auditor~byteOrder=="big"
  do i=0 to width-1
    at=start+i; k=trunc(at/8)+1; c=owner~bytes[k]
    if pending~hasIndex(k) then q=pending[k]
    else q=.CBitField~state(c)
    bit=at//8; if big then bit=7-bit
    mask=2**bit
    if trunc(q[1]/mask)//2=1 then q[1]-=mask
    if trunc(q[2]/mask)//2=1 then q[2]-=mask
    pending[k]=q
  end
  do k=trunc(start/8)+1 to trunc((start+width-1)/8)+1
    c=owner~bytes[k]; q=pending[k]
    c~writeByte(0,.nil,.nil,1)
    .CBitField~restore(c,q)
  end
::method lastWriter
  expose owner width start
  id=0
  do k=trunc(start/8)+1 to trunc((start+width-1)/8)+1
    id=max(id,owner~bytes[k]~lastWriter)
  end
  return id

::class CPointer
::attribute target get
::attribute region get
::attribute offset get
::attribute view get
::attribute lower get
::attribute upper get
::method init
  expose target region offset view lower upper
  use strict arg target,region=.nil,offset=0,view="",lower=.nil,upper=.nil
  if target\==.nil then do
    if target~region\==.nil then do
      region=target~region; offset=target~offset
      if target~isA(.CHeapCell) & lower==.nil then do
        lower=target~lower; upper=target~upper
      end
    end
    if view="" then view=target~type
  end
  if view="" & region\==.nil then view=region~elementType
::method asType
  expose target region offset view lower upper
  use strict arg typ
  if \self~nonnull then return .CPointer~new(.nil,.nil,0,typ)
  if typ==view then return self
  if left(typ,6)=="const:" then do
    bare=substr(typ,7)
    p=self~asType(bare)
    return .CPointer~new(p~target,p~region,p~offset,typ,p~lower,p~upper)
  end
  if left(view,6)=="const:" & typ==substr(view,7) then return .CPointer~new(target,region,offset,typ,lower,upper)
  if left(typ,3)=="fn:" then raise syntax 93.900 additional("TYPE: object pointer to function pointer unsupported")
  if typ=="void" | typ=="const:void" then return .CPointer~new(target,region,offset,typ,lower,upper)
  if region\==.nil then do
    if region~heap then do
      if .CTypeLayout~isUnion(view) & wordpos(typ,"char schar uchar uplainchar")=0 then do
        obj=self~deref~read
        do f over obj~fields
          if f[1]==typ then return .CPointer~new(obj~member(f[2]))
        end
      end
      info=region~auditor~layout(typ)
      if offset//info[2]\=0 then region~fault(offset,"UB_ALIGNMENT: pointer conversion to" typ "at nonaligned byte offset")
      return .CPointer~new(.nil,region,offset,typ,lower,upper)
    end
    if region~isA(.CStackBytes) then return region~retype(offset,typ)
    if .CTypeLayout~isUnion(region~elementType) & offset>=0 & offset<region~cells~items & wordpos(typ,"char schar uchar uplainchar")=0 then do
      obj=region~at(offset)~value
      do f over obj~fields
        if f[1]==typ then return .CPointer~new(obj~member(f[2]))
      end
    end
    if typ==region~elementType then return .CPointer~new(.nil,region,offset,typ)
    /* Character aliases of one-byte array cells need no layout conversion. */
    if wordpos(typ,"char schar uchar uplainchar")>0 & wordpos(region~elementType,"char schar uchar uplainchar")>0 & \region~unionBacked then return .CPointer~new(.nil,region,offset,typ)
    if region~byteRegion==.nil then region~byteRegion=.CStackBytes~new(region,.nil)
    return region~byteRegion~retype(offset*region~byteRegion~unit,typ)
  end
  if target\==.nil then do
    if typ==target~type then return .CPointer~new(target,.nil,offset,typ)
    if left(typ,6)=="array:" & target~type=="array" then do
      ar=target~value
      if typ=="array:"||ar~cells~items||":"||ar~elementType then return .CPointer~new(target,.nil,offset,typ)
    end
    if target~type=="array" & offset=0 then do
      /* &array cast to a byte or element pointer addresses element 0. */
      ar=target~value
      if ar~cells~items>0 then return .CPointer~new(ar~at(0))~asType(typ)
      raise syntax 93.900 additional("TYPE: address of empty array cast not modeled")
    end
    if offset=0 & target~isA(.CUnionMember) then do
      root=target~owner~root
      if root\==.nil then if typ==root~type & target~addressIdentity(0)[2]==root~addressIdentity(0)[2] then return .CPointer~new(root)
    end
    if offset=0 & .CTypeLayout~isUnion(target~type) & wordpos(typ,"char schar uchar uplainchar")=0 then do
      obj=target~value
      do f over obj~fields
        if f[1]==typ then return .CPointer~new(obj~member(f[2]))
      end
    end
    if target~byteRegion==.nil then target~byteRegion=.CStackBytes~new(.nil,target)
    return target~byteRegion~retype(offset*target~byteRegion~unit,typ)
  end
  raise syntax 93.900 additional("TYPE: unsupported pointer conversion to" typ)
::method deref
  expose target region offset view lower upper
  if \self~nonnull then raise syntax 93.900 additional("UB_NULL: null pointer dereference")
  if view=="void" | view=="const:void" then raise syntax 93.900 additional("TYPE: dereferencing void pointer")
  if left(view,6)=="const:" then return .CConstView~new(self~asType(substr(view,7))~deref)
  if region\==.nil then do
    if region~heap then do
      if \region~alive then region~fault(offset,"UB_DANGLING: expired heap object")
      if lower\==.nil then do
        if offset<lower | offset+region~bytesize(view)>upper then region~fault(offset,"UB_BOUNDS: access crosses heap subobject extent")
      end
      return region~viewAt(offset,view,lower,upper)
    end
    if region~isA(.CStackBytes) then return region~typedAt(offset,view)
    c=region~at(offset)
    if view\==c~type then return .CByteAlias~new(c,view)
    return c
  end
  if \target~alive then target~reject("UB_DANGLING: expired object")
  if offset\=0 then target~reject("UB_BOUNDS: dereference of scalar one-past pointer")
  return target
::method elementType
  expose view
  return view
::method nonnull
  expose region target
  return region\==.nil | target\==.nil
::method shift
  expose region target offset view lower upper
  use strict arg delta
  numeric digits 40
  if view=="void" | view=="const:void" then raise syntax 93.900 additional("TYPE: arithmetic on void pointer")
  if region==.nil then do
    if target==.nil then raise syntax 93.900 additional("UB_NULL: arithmetic on null pointer")
    if \target~alive then target~reject("UB_DANGLING: expired object")
    n=offset+delta
    if n<0 | n>1 then target~reject("UB_BOUNDS: scalar pointer arithmetic outside single-element extent")
    return .CPointer~new(target,.nil,n,view)
  end
  if \region~alive then region~fault(offset,"UB_DANGLING: expired array")
  unit=1
  if region~heap | region~isA(.CStackBytes) then unit=region~auditor~layout(view)[1]
  n=offset+delta*unit
  if n<0 | n>region~cells~items then region~fault(n,"UB_BOUNDS: pointer outside allocation including one-past")
  if lower\==.nil then do
    if n<lower | n>upper then region~fault(n,"UB_BOUNDS: pointer outside heap subobject including one-past")
  end
  return .CPointer~new(.nil,region,n,view,lower,upper)
::method difference
  expose region target offset view lower upper
  use strict arg other
  numeric digits 40
  if view=="void" | view=="const:void" | .CTypeLayout~unqual(view)\==.CTypeLayout~unqual(other~view) then raise syntax 93.900 additional("TYPE: incompatible pointer subtraction")
  if region\==.nil then do
    if region\==other~region then raise syntax 93.900 additional("UB_POINTER: unrelated pointer subtraction")
    if lower\==other~lower | upper\==other~upper then raise syntax 93.900 additional("UB_POINTER: unrelated heap subobject subtraction")
    if \region~alive then region~fault(offset,"UB_DANGLING: expired allocation")
    unit=1
    if region~heap | region~isA(.CStackBytes) then unit=region~auditor~layout(view)[1]
    if (offset-other~offset)//unit\=0 then region~fault(offset,"UB_POINTER: nonintegral pointer difference")
    return .CNumbers~convert(region~auditor~ptrdiffType,(offset-other~offset)/unit)
  end
  if target==.nil | target\==other~target | other~region\==.nil then raise syntax 93.900 additional("UB_POINTER: unrelated pointer subtraction")
  if \target~alive then target~reject("UB_DANGLING: expired object")
  return .CNumbers~convert(target~auditor~ptrdiffType,offset-other~offset)
::method addressKey
  expose region target offset
  if region\==.nil then do
    if region~isA(.CStackBytes) then return region~addressKey(offset)
    if region~heap then return .array~of(region,offset)
    return region~addressIdentity(offset*region~auditor~layout(region~elementType)[1])
  end
  if target==.nil then return .array~of(.nil,0)
  if target~type=="array" then do
    ar=target~value
    return target~addressIdentity(offset*ar~cells~items*target~auditor~layout(ar~elementType)[1])
  end
  return target~addressIdentity(offset*target~auditor~layout(target~type)[1])
::method same
  use strict arg other
  a=self~addressKey; b=other~addressKey
  return a[1]==b[1] & a[2]=b[2]
::method describe
  expose region target offset
  if region\==.nil then return "&"||region~label||"["||offset||"]"
  if target==.nil then return "NULL"
  if offset=1 then return "&"||target~label||"+1"
  return "&"||target~label


/* v0.39: a pointer made by an explicit integer cast, (void *)1024.
   The address is the integer; it points at no modelled object, so a
   dereference is refused by name rather than invented. Arithmetic and
   comparison use the address, and casting back gives the integer. */
::class CIntPointer subclass CPointer
::attribute address get
::attribute unit get
::method init
  expose address unit
  use strict arg address,view,unit=1
  self~init:super(.nil,.nil,0,view)
::method nonnull
  expose address
  return address\=0
::method asType
  expose address unit
  use strict arg typ
  if left(typ,3)=="fn:" then raise syntax 93.900 additional("TYPE: integer pointer to function pointer unsupported")
  return .CIntPointer~new(address,typ,unit)
::method deref
  expose address
  raise syntax 93.900 additional("UB_INTPTR: dereference of integer-made pointer" address)
::method shift
  expose address unit
  use strict arg delta
  numeric digits 20
  view=self~elementType
  if view=="void" | view=="const:void" then raise syntax 93.900 additional("TYPE: arithmetic on void pointer")
  return .CIntPointer~new(address+delta*unit,view,unit)
::method difference
  expose address unit
  use strict arg other
  numeric digits 20
  if \other~isA(.CIntPointer) then raise syntax 93.900 additional("UB_POINTER: unrelated pointer subtraction")
  return .CNumbers~convert("long",(address-other~address)%unit)
::method same
  expose address
  use strict arg other
  if other~isA(.CIntPointer) then return address=other~address
  return address=0 & \other~nonnull
::method addressKey
  expose address
  return .array~of(.nil,address)
::method describe
  expose address
  return "intptr:"address

/* A symbolic C function address; no native code address is exposed. */
::class CFunctionPointer subclass CPointer
::attribute name get
::attribute actual get
::attribute voidOk get
::method init
  expose name actual signature voidOk
  use strict arg name,actual,signature="",voidOk=0
  if signature=="" then signature=actual
  self~init:super(.nil,.nil,0,signature)
::method nonnull
  return 1
::method asType
  expose name actual signature voidOk
  use strict arg typ
  if typ=="void" | typ=="const:void" then do
    /* GNU: a function pointer may travel through void * and back.
       The actual signature travels with it, so a wrong cast back is
       still caught at the call. ISO never stamps voidOk. */
    if \voidOk then raise syntax 93.900 additional("TYPE: conversion of function pointer to object pointer unsupported")
    if typ==signature then return self
    return .CFunctionPointer~new(name,actual,typ,voidOk)
  end
  if left(typ,3)\=="fn:" then raise syntax 93.900 additional("TYPE: conversion of function pointer to object pointer unsupported")
  if typ==signature then return self
  return .CFunctionPointer~new(name,actual,typ,voidOk)
::method addressKey
  expose name
  return .array~of("function:"||name,0)
::method describe
  expose name
  return "&function:"||name
::method deref
  raise syntax 93.900 additional("TYPE: function is not a data object")
::method shift
  raise syntax 93.900 additional("TYPE: arithmetic on function pointer")
::method difference
  raise syntax 93.900 additional("TYPE: subtraction of function pointers")

/* Non-owning qualified lvalue: keep physical address and provenance. */
::class CConstView
::attribute backing get
::method init
  expose backing
  use strict arg backing
::method type
  expose backing
  return backing~type
::method readonly
  return 1
::method isConst
  return 1
::method assign
  expose backing
  backing~reject("TYPE_CONST: modification through const-qualified pointer")
::method transferRepresentation
  expose backing
  backing~reject("TYPE_CONST: modification through const-qualified pointer")
::method member
  expose backing
  use strict arg n
  v=backing~read
  if \v~isA(.CStruct) then backing~reject("TYPE: struct required")
  return .CConstView~new(v~member(n))
::method zero
  expose backing
  backing~reject("TYPE_CONST: modification through const-qualified pointer")
::method unknown
  expose backing
  use strict arg message,args
  forward to (backing) message (message) arguments (args)

/* One-byte character aliases of an existing declared character array. */
::class CByteAlias
::attribute backing get
::attribute type get
::method init
  expose backing type
  use strict arg backing,type
::method region
  expose backing
  return backing~region
::method offset
  expose backing
  return backing~offset
::method label
  expose backing
  return backing~label
::method alive
  expose backing
  return backing~alive
::method readonly
  expose backing
  return backing~readonly
::method read
  expose backing type
  return .CNumbers~convert(type,backing~read)
::method assign
  expose backing type
  return .CNumbers~convert(type,backing~assign(.CNumbers~convert(type,arg(1))))
::method readRepresentation
  expose backing type
  v=backing~readRepresentation
  if v==.nil then return .nil
  return .CNumbers~convert(type,v)
::method transferRepresentation
  expose backing
  use strict arg v
  backing~transferRepresentation(v)
::method representationKey
  expose backing
  return backing~representationKey
::method reject
  expose backing
  use strict arg msg
  backing~reject(msg)

/* Byte views of addressed declared scalar objects and flat scalar arrays. */
::class CStackBytes
::attribute cells get
::attribute unit get
::attribute label get
::attribute auditor get
::attribute elementType get
::attribute heap get
::method init
  expose ar scalar cells unit label auditor elementType heap original
  use strict arg ar,scalar
  heap=0; elementType="uchar"
  if ar\==.nil then do
    auditor=ar~auditor; original=ar~elementType; label=ar~label||":repr"
    objs=ar~cells
  end
  else do
    auditor=scalar~auditor; original=scalar~type; label=scalar~label||":repr"
    objs=.array~of(scalar)
  end
  unit=auditor~layout(original)[1]
  if objs~items*unit>100000 then raise syntax 93.900 additional("LIMIT_MEMORY: declared representation extent")
  cells=.array~new
  do c over objs
    self~flatten(c)
  end
::method flatten
  expose cells auditor
  use strict arg c
  typ=c~type
  if c~isA(.CUnionMember) then do
    do j=0 to c~extent-1
      cells~append(.CStackByte~new(self,c~physicalByte(j),0,cells~items,"uchar"))
    end
    return
  end
  if left(typ,7)=="struct:" then do
    obj=c~value; local=0
    if obj~isA(.CUnion) then do
      do b over obj~bytes
        cells~append(.CStackByte~new(self,b,0,cells~items,"uchar"))
      end
      return
    end
    if obj~hasBitRepresentation then do
      do b over obj~physicalBytes
        cells~append(.CStackByte~new(self,b,0,cells~items,"uchar"))
      end
      return
    end
    do field over obj~fields
      info=auditor~layout(field[1]); al=info[2]
      if .CTypeLayout~isPacked(typ,auditor~structDefinitions) then al=1
      aligned=trunc((local+al-1)/al)*al
      do while local<aligned
        cells~append(.CStackByte~new(self,obj~paddingCell(local),0,cells~items,"uchar"))
        local+=1
      end
      self~flatten(obj~member(field[2])); local+=info[1]
    end
    size=auditor~layout(typ)[1]
    do while local<size
      cells~append(.CStackByte~new(self,obj~paddingCell(local),0,cells~items,"uchar"))
      local+=1
    end
    return
  end
  if left(typ,6)=="array:" | typ=="array" then do
    do element over c~value~cells
      self~flatten(element)
    end
    return
  end
  do i=0 to auditor~layout(typ)[1]-1
    cells~append(.CStackByte~new(self,c,i,cells~items,"uchar"))
  end
::method alive
  expose ar scalar
  if ar\==.nil then return ar~alive
  return scalar~alive
::method fault
  expose ar scalar label auditor
  use strict arg off,msg
  auditor~record("FAULT",label||"["||off||"]","",msg,0)
  raise syntax 93.900 additional(msg)
::method at
  expose cells
  use strict arg off
  if \self~alive then self~fault(off,"UB_DANGLING: expired declared representation")
  if off<0 | off>=cells~items then self~fault(off,"UB_BOUNDS: declared representation byte outside object")
  return cells[off+1]
::method addressKey
  expose ar scalar
  use strict arg off
  if ar\==.nil then return ar~addressIdentity(off)
  return scalar~addressIdentity(off)
::method compatible
  expose original
  use strict arg typ
  a=original; b=typ
  if a==b then return 1
  if wordpos(a,"int uint short ushort long ulong long32 ulong32 llong ullong")>0 & wordpos(b,"int uint short ushort long ulong long32 ulong32 llong ullong")>0 then do
    if left(a,1)=="u" then a=substr(a,2)
    if left(b,1)=="u" then b=substr(b,2)
    return a==b
  end
  return 0
::method retype
  expose ar scalar original unit auditor
  use strict arg off,typ
  info=auditor~layout(typ)
  if off//info[2]\=0 then self~fault(off,"UB_ALIGNMENT: unaligned declared pointer conversion")
  if typ==original & off//unit=0 then do
    if ar\==.nil then return .CPointer~new(.nil,ar,off/unit,typ)
    return .CPointer~new(scalar,.nil,off/unit,typ)
  end
  return .CPointer~new(.nil,self,off,typ)
::method typedAt
  expose cells ar scalar original unit
  use strict arg off,typ
  if wordpos(typ,"char schar uchar uplainchar")>0 then do
    b=self~at(off)
    return .CStackByte~new(self,b~backing,b~index,off,typ)
  end
  self~at(off)
  if \self~compatible(typ) then self~fault(off,"UB_EFFECTIVE_TYPE: access" typ "through declared" original)
  if off//unit\=0 | off+unit>cells~items then self~fault(off,"UB_ALIGNMENT: partial scalar access")
  if ar\==.nil then c=ar~at(off/unit)
  else c=scalar
  if c~type==typ then return c
  return .CByteAlias~new(c,typ)
::method tagAt
  use strict arg off
  return self~at(off)~backing~type
::method partAt
  use strict arg off
  b=self~at(off)
  return b~backing~bytePart(b~index)

::class CStackByte
::attribute region get
::attribute backing get
::attribute index get
::attribute offset get
::attribute type get
::method init
  expose region backing index offset type
  use strict arg region,backing,index,offset,type
::method alive
  expose backing
  return backing~alive
::method readonly
  expose backing
  return backing~readonly
::method label
  expose backing index
  return backing~label||".byte["||index||"]"
::method read
  expose backing index type
  return .CNumbers~convert(type,backing~readByte(index))
::method assign
  expose backing index type
  use strict arg v
  return .CNumbers~convert(type,backing~writeByte(index,v))
::method readRepresentation
  expose backing index
  return backing~readByte(index,1)
::method representationKey
  return self~label
::method transfer
  expose backing index
  use strict arg v,part
  return backing~writeByte(index,v,part,1)
::method reject
  expose backing
  use strict arg msg
  backing~reject(msg)

::class CHeap subclass CArray
::method init
  expose tags parts structures unionViews viewCache
  use strict arg count,name,structures,auditor
  self~init:super(count,name,"uchar",structures,auditor,1)
  tags=.table~new; parts=.table~new; unionViews=.table~new; viewCache=.table~new
::method viewAt
  /* v0.43: a whole-allocation view cell for one offset and type is
     reused; validation (lifetime, alignment, bounds) still runs on
     every access, and subobject views are never cached. */
  expose viewCache
  use strict arg off,typ,lower=.nil,upper=.nil
  self~validate(off,typ)
  if lower==.nil & upper==.nil then do
    key=off||":"||typ
    cell=viewCache~at(key)
    if cell==.nil then do; cell=.CHeapCell~new(self,off,typ); viewCache[key]=cell; end
    return cell
  end
  return .CHeapCell~new(self,off,typ,lower,upper)
::method validate
  use strict arg off,typ,unaligned=0
  if \self~alive then self~fault(off,"UB_DANGLING: expired array")
  if typ=="void" then self~fault(off,"TYPE: dereferencing void pointer")
  info=self~auditor~layout(typ)
  if \unaligned & off//info[2]\=0 then self~fault(off,"UB_ALIGNMENT: unaligned access for" typ)
  if off<0 | off+info[1]>self~cells~items then self~fault(off,"UB_BOUNDS: typed access of" info[1] "bytes exceeds allocation")
::method unionView
  expose unionViews structures
  use strict arg off,typ
  self~validate(off,typ)
  key=off||":"||typ
  if \unionViews~hasIndex(key) then do
    backing=.CHeapUnionBacking~new(self,off,typ)
    if .CTypeLayout~isUnion(typ) then do
      obj=.CUnion~new(typ,self~fieldsOf(typ),structures,self~label||":union["||off||"]",self~auditor,backing,0)
      obj~root=.CHeapCell~new(self,off,typ,off,off+self~bytesize(typ))
    end
    else obj=.CStruct~new(typ,self~fieldsOf(typ),structures,self~label||":bits["||off||"]",self~auditor,backing,0)
    unionViews[key]=obj
  end
  return unionViews[key]
::method bytesize
  use strict arg typ
  return self~auditor~layout(typ)[1]
::method fieldsOf
  expose structures
  use strict arg typ
  return structures[substr(typ,8)]
::method tagAt
  expose tags
  use strict arg off
  if tags~hasIndex(off) then return tags[off]
  return ""
::method partAt
  expose parts
  use strict arg off
  if parts~hasIndex(off) then return parts[off]
  return .nil
::method markByte
  expose tags parts
  use strict arg off,tag,part
  if tag="" then tags~remove(off)
  else tags[off]=tag
  if part==.nil then parts~remove(off)
  else parts[off]=part
::method compatible
  use strict arg a,b
  if a==b | a=="" then return 1
  if wordpos(a,"int uint short ushort long ulong long32 ulong32 llong ullong")>0 & wordpos(b,"int uint short ushort long ulong long32 ulong32 llong ullong")>0 then do
    if left(a,1)=="u" then a=substr(a,2)
    if left(b,1)=="u" then b=substr(b,2)
    return a==b
  end
  return 0
::method readValue
  expose tags parts
  use strict arg off,typ,unaligned=0
  numeric digits 40
  /* v0.43: a plain little-endian heap int whose four bytes are
     untainted uchar cells with a compatible effective type records
     exactly the four byte READ rows the general path records, in
     order, with the same previous-writer links. Anything irregular
     (expired, unaligned, out of bounds, tagged otherwise, tainted,
     shadowed or uninitialized bytes) falls through to the general
     path before any row is recorded, so its partial rows and fault
     are reproduced exactly. This was the 8-queens hot cause: every
     t[...] paid validate/layout/tag/at/read/convert/mark per byte. */
  if typ=="int" & \unaligned & off//4=0 & self~alive & self~auditor~byteOrder=="little" then do
    cells=self~cells
    if off>=0 & off+4<=cells~items then do
      ok=1
      do i=0 to 3
        tag=tags~at(off+i)
        if tag\==.nil & tag\=="int" & tag\=="uint" then ok=0
      end
      if ok then do
        b0=cells[off+1]~plainUcharRaw; b1=cells[off+2]~plainUcharRaw
        b2=cells[off+3]~plainUcharRaw; b3=cells[off+4]~plainUcharRaw
        if b0>=0 & b1>=0 & b2>=0 & b3>=0 then do
          cells[off+1]~recordPlainRead(b0); cells[off+2]~recordPlainRead(b1)
          cells[off+3]~recordPlainRead(b2); cells[off+4]~recordPlainRead(b3)
          n=b0+256*b1+65536*b2+16777216*b3
          if n>=2147483648 then n-=4294967296
          return n
        end
      end
    end
  end
  self~validate(off,typ,unaligned)
  if left(typ,7)=="struct:" then do
    if .CTypeLayout~isUnion(typ) | .CTypeLayout~hasBitfields(self~fieldsOf(typ)) then return self~unionView(off,typ)
    return .CHeapStruct~new(self,off,typ)
  end
  if left(typ,6)=="array:" then return .CHeapArray~new(self,off,typ)
  size=self~bytesize(typ); origin=""; n=0; factor=1; ptrPart=.nil
  isByte=wordpos(typ,"char schar uchar uplainchar")>0
  isPtr=typ=="ptr" | left(typ,4)=="ptr:"
  do i=0 to size-1
    at=off+i
    if \isByte & \self~compatible(self~tagAt(at),typ) then self~fault(at,"UB_EFFECTIVE_TYPE: read" typ "through stored" self~tagAt(at))
    byte=self~at(at)~read
    origin=.CNumbers~joinTaint(origin,.CNumbers~taintOf(byte))
    b=.CNumbers~raw(.CNumbers~convert("uchar",byte))
    if self~auditor~byteOrder=="big" then n=n*256+b
    else do; n+=b*factor; factor*=256; end
    if isPtr then do
      part=self~partAt(at)
      if i=0 then ptrPart=part
      if part==.nil | ptrPart==.nil then ptrPart=.nil
      else if part[1]\==ptrPart[1] | part[2]\=i then ptrPart=.nil
    end
  end
  if isPtr then do
    expected="int"
    if typ\="ptr" then expected=substr(typ,5)
    if n=0 then return .CPointer~new(.nil,.nil,0,expected)
    if ptrPart==.nil then self~fault(off,"UB_POINTER_REPR: pointer bytes have lost provenance")
    return ptrPart[3]~asType(expected)
  end
  if typ=="bool" & n>1 then self~fault(off,"UB_BOOL_REPR: invalid Boolean representation")
  if .CFloat~isType(typ) then return .CFloat~fromRepresentation(typ,n,origin)
  return .CNumbers~mark(.CNumbers~convert(typ,n),origin)
::method writeValue
  expose tags parts
  use strict arg off,typ,v,unaligned=0
  numeric digits 40
  /* v0.43: the matching plain heap int write. Same four byte WRITE
     rows, same before/after summaries, same tag and fragment state,
     same wrapped return value as the general path; anything
     irregular falls through before recording. A byte cell is updated
     before its row is recorded, as in the general assign, so a
     LIMIT_AUDIT refusal leaves the same state. */
  if typ=="int" & \unaligned & off//4=0 & datatype(v,"W") & self~alive & self~auditor~byteOrder=="little" then do
    cells=self~cells
    if off>=0 & off+4<=cells~items then do
      if cells[off+1]~plainUcharRaw>=-2 & cells[off+2]~plainUcharRaw>=-2 & cells[off+3]~plainUcharRaw>=-2 & cells[off+4]~plainUcharRaw>=-2 then do
        n=v//4294967296
        if n<0 then n+=4294967296
        b0=n//256; n=trunc(n/256); b1=n//256; n=trunc(n/256); b2=n//256; b3=trunc(n/256)
        cells[off+1]~assignPlainUchar(b0); tags[off]="int"; parts~remove(off)
        cells[off+2]~assignPlainUchar(b1); tags[off+1]="int"; parts~remove(off+1)
        cells[off+3]~assignPlainUchar(b2); tags[off+2]="int"; parts~remove(off+2)
        cells[off+4]~assignPlainUchar(b3); tags[off+3]="int"; parts~remove(off+3)
        r=b0+256*b1+65536*b2+16777216*b3
        if r>=2147483648 then r-=4294967296
        return r
      end
    end
  end
  self~validate(off,typ,unaligned)
  if left(typ,7)=="struct:" then if .CTypeLayout~isUnion(typ) | .CTypeLayout~hasBitfields(self~fieldsOf(typ)) then do
    obj=self~unionView(off,typ)
    obj~copyFrom(v)
    return obj
  end
  if left(typ,7)=="struct:" then do
    obj=.CHeapStruct~new(self,off,typ)
    obj~copyFrom(v)
    return obj
  end
  size=self~bytesize(typ); isByte=wordpos(typ,"char schar uchar uplainchar")>0
  isPtr=typ=="ptr" | left(typ,4)=="ptr:"
  v=.CCell~new(typ)~assign(v)
  origin=""; token=0
  if isPtr then do
    if v~nonnull then token=self~auditor~pointerToken(v)
    n=token
  end
  else do
    if v~isA(.CFloat) then n=v~representationBits
    else n=.CNumbers~raw(v)
    origin=.CNumbers~taintOf(v)
    if n<0 then n+=2**(size*8)
  end
  do i=0 to size-1
    at=off+i
    if self~auditor~byteOrder=="big" then b=trunc(n/(256**(size-1-i)))//256
    else do; b=n//256; n=trunc(n/256); end
    cell=self~at(at)
    part=.nil
    if isByte then do
      if cell~value\==.nil then do
        if .CNumbers~raw(.CNumbers~convert("uchar",cell~value))=b then part=self~partAt(at)
      end
    end
    cell~assign(.CNumbers~mark(.CNumbers~convert("uchar",b),origin))
    tag=self~tagAt(at)
    if \isByte then tag=typ
    if isPtr & token\=0 then part=.array~of(token,i,v)
    self~markByte(at,tag,part)
  end
  return v
::method transferByte
  use strict arg off,v,tag,part
  c=self~at(off)
  if v==.nil then c~transferRepresentation(.nil)
  else c~assign(v)
  self~markByte(off,tag,part)

/* Byte adapter used by the same recursive declared union machinery.
   All values, tags, lifetime and pointer fragments stay in the heap. */
::class CHeapUnionBacking
::attribute bytes get
::method init
  expose region bytes start
  use strict arg region,off,typ
  start=off; bytes=.array~new
  do i=0 to region~bytesize(typ)-1
    bytes~append(.CHeapUnionByte~new(region,off+i,typ))
  end
::method alive
  expose region
  return region~alive
::method addressIdentity
  expose region start
  use strict arg off
  return .array~of(region,start+off)

::class CHeapUnionByte
::method init
  expose region off typ
  use strict arg region,off,typ
::method type
  return "uchar"
::method label
  expose region off
  return region~at(off)~label
::method alive
  expose region
  return region~alive
::method readonly
  return 0
::method compatible
  expose region off typ
  tag=region~tagAt(off)
  return tag=="" | tag==typ | wordpos(tag,"char schar uchar uplainchar")>0
::method value
  expose region off
  if \region~alive then return .nil
  if \self~compatible then return .nil
  return region~at(off)~value
::method bitState
  expose region off
  return region~at(off)~bitState
::method "bitState="
  expose region off
  use strict arg v
  region~at(off)~bitState=v
::method lastWriter
  expose region off
  return region~at(off)~lastWriter
::method readByte
  expose region off
  use strict arg idx,representation=0
  if idx\=0 then region~fault(off,"UB_BOUNDS: heap union byte index")
  if \self~compatible then region~fault(off,"UB_EFFECTIVE_TYPE: incompatible heap union representation")
  if representation then return region~at(off)~readRepresentation
  return region~at(off)~read
::method readRepresentation
  return self~readByte(0,1)
::method bytePart
  expose region off
  use strict arg idx
  return region~partAt(off)
::method representationKey
  expose region off
  return region~at(off)~representationKey
::method writeByte
  expose region off typ
  use strict arg idx,v,part=.nil,transfer=0
  if idx\=0 then region~fault(off,"UB_BOUNDS: heap union byte index")
  c=region~at(off)
  if \transfer & v\==.nil & c~value\==.nil then do
    if .CNumbers~raw(v)==.CNumbers~raw(c~value) then part=region~partAt(off)
  end
  region~transferByte(off,v,typ,part)
  return v
::method transferRepresentation
  use strict arg v
  self~writeByte(0,v,.nil,1)
::method reject
  expose region off
  use strict arg msg
  region~fault(off,msg)

::class CHeapCell
::attribute region get
::attribute offset get
::attribute type get
::attribute lower get
::attribute upper get
::method init
  expose region offset type lower upper unaligned
  use strict arg region,offset,type,lower=.nil,upper=.nil,unaligned=0
::method addressIdentity
  expose region offset
  use strict arg off
  return .array~of(region,offset+off)
::method label
  expose region offset
  return region~label||"["||offset||"]"
::method alive
  expose region
  return region~alive
::method readonly
  return 0
::method read
  expose region offset type unaligned
  return region~readValue(offset,type,unaligned)
::method readRepresentation
  expose region offset
  return region~at(offset)~readRepresentation
::method representationKey
  expose region offset
  return region~at(offset)~representationKey
::method assign
  expose region offset type unaligned
  use strict arg v,explicit=0
  return region~writeValue(offset,type,v,unaligned)
::method reject
  expose region offset
  use strict arg msg
  region~fault(offset,msg)
::method value
  expose region offset type
  if left(type,7)=="struct:" | left(type,6)=="array:" then return self~read
  do i=0 to region~bytesize(type)-1
    if region~at(offset+i)~value==.nil then return .nil
  end
  return self~read
::method materialize
  expose region offset type
  use strict arg v
  if v==.nil then do
    do i=0 to region~bytesize(type)-1
      region~at(offset+i)~materialize(.nil)
      region~markByte(offset+i,"",.nil)
    end
    return
  end
  self~assign(v)
::method describe
  v=self~value
  if v==.nil then return "<uninitialized>"
  if v~isA(.CInteger) | v~isA(.CFloat) | v~isA(.CPointer) | v~isA(.CStruct) then return v~describe
  return v

::class CHeapArray subclass CArray
::method init
  expose region offset typ et extent viewCells
  use strict arg region,offset,typ
  parse var typ "array:" extent ":" et
  size=region~bytesize(et)
  viewCells=.array~new
  do i=0 to extent-1
    viewCells~append(.CHeapCell~new(region,offset+i*size,et,offset,offset+extent*size))
  end
::method cells
  expose viewCells
  return viewCells
::method elementType
  expose et
  return et
::method alive
  expose region
  return region~alive
::method label
  expose region offset
  return region~label||":array["||offset||"]"
::method auditor
  expose region
  return region~auditor
::method at
  expose viewCells region offset extent
  use strict arg idx
  if \region~alive then region~fault(offset,"UB_DANGLING: expired heap array")
  if idx<0 | idx>=extent then region~fault(offset,"UB_BOUNDS: heap array index outside extent")
  return viewCells[idx+1]
::method decay
  expose region offset et extent
  return .CPointer~new(.nil,region,offset,et,offset,offset+extent*region~bytesize(et))
::method copyFrom
  expose viewCells et extent
  use strict arg src
  if \src~isA(.CArray) then raise syntax 93.900 additional("TYPE: array source expected")
  if src~cells~items\=extent | src~elementType\==et then raise syntax 93.900 additional("TYPE: incompatible heap array copy")
  do i=1 to extent
    dst=viewCells[i]; val=src~cells[i]~value
    if val==.nil then dst~materialize(.nil)
    else if val~isA(.CArray) then dst~value~copyFrom(val)
    else dst~assign(val)
  end
::method describe
  expose viewCells
  out="["
  do c over viewCells
    if out\="[" then out=out||","
    out=out||c~describe
  end
  return out||"]"

::class CHeapStruct subclass CStruct
::method hasBitRepresentation
  return 0
::method init
  expose region offset typ fields members
  use strict arg region,offset,typ
  fields=region~fieldsOf(typ); members=.table~new; pos=offset
  packed=.CTypeLayout~isPacked(typ,region~auditor~structDefinitions)
  do f over fields
    info=region~auditor~layout(f[1]); al=info[2]
    if packed then al=1
    pos=trunc((pos+al-1)/al)*al
    members[f[2]]=.CHeapCell~new(region,pos,f[1],pos,pos+info[1],packed)
    pos+=info[1]
  end
::method type
  expose typ
  return typ
::method fields
  expose fields
  return fields
::method members
  expose members
  return members
::method member
  expose members region typ
  use strict arg n
  if members~hasIndex(n) then return members[n]
  path=.CTypeLayout~memberPath(typ,n,region~auditor~structDefinitions)
  if path==.nil then raise syntax 93.900 additional("NAME: absent heap member" n)
  return members[path[1][2]]~read~member(n)
::method copyFrom
  expose fields typ
  use strict arg v
  if \v~isA(.CStruct) then raise syntax 93.900 additional("TYPE: struct required")
  if v~type\==typ then raise syntax 93.900 additional("TYPE: incompatible struct")
  do f over fields
    dst=self~member(f[2]); src=v~member(f[2])
    val=src~value
    if val==.nil then dst~materialize(.nil)
    else if val~isA(.CArray) then dst~value~copyFrom(val)
    else dst~assign(val)
  end
::method cloneValue
  expose region typ fields
  obj=.CStruct~make(typ,fields,region~auditor~structDefinitions,region~auditor~objectLabel("copy"),region~auditor)
  obj~copyFrom(self)
  return obj
::method describe
  expose fields
  out="{"
  do f over fields
    if out\="{" then out=out||","
    out=out||f[2]||"="||self~member(f[2])~describe
  end
  return out||"}"

::class CScope
::attribute label get
::method init
  expose parent cells label keys borrowed auditor cache
  use strict arg parent,label="",auditor=.nil
  cells=.table~new; keys=.array~new; borrowed=.nil; cache=.nil
::method define
  expose cells keys label auditor cache
  if cache\==.nil then if cache~items>0 then cache=.table~new
  use strict arg n,t
  if cells~hasIndex(n) then raise syntax 93.900 additional("DECL: duplicate" n)
  cell=.CCell~new(t,auditor); cell~label=label||":"||n
  cells[n]=cell; keys~append(n)
  return cell
::method localHas
  expose cells
  use strict arg n
  return cells~hasIndex(n)
::method has
  expose cells parent
  use strict arg n
  if cells~hasIndex(n) then return 1
  if parent\==.nil then return parent~has(n)
  return 0
::method lookup
  expose cells parent cache
  use strict arg n
  if cache==.nil then cache=.table~new
  c=cache~at(n); if c\==.nil then return c
  c=cells~at(n); if c\==.nil then do; cache[n]=c; return c; end
  if parent \== .nil then do; c=parent~lookup(n); cache[n]=c; return c; end
  raise syntax 93.900 additional("NAME: undeclared" n)
/* v0.42: one walk instead of has+lookup for a variable read. The cache
   holds only positive answers and define/bind clear it, so a declaration
   that shadows an outer name in this scope is never served stale; a
   descendant scope cannot outlive the execution that could declare in an
   ancestor, so no ancestor declaration can stale a descendant entry. */
::method lookupOrNil
  expose cells parent cache
  use strict arg n
  if cache==.nil then cache=.table~new
  c=cache~at(n); if c\==.nil then return c
  c=cells~at(n); if c\==.nil then do; cache[n]=c; return c; end
  if parent \== .nil then do
    c=parent~lookupOrNil(n)
    if c\==.nil then cache[n]=c
    return c
  end
  return .nil
::method bind
  expose cells keys borrowed cache
  if cache\==.nil then if cache~items>0 then cache=.table~new
  use strict arg n,cell
  if cells~hasIndex(n) then raise syntax 93.900 additional("DECL: duplicate" n)
  cells[n]=cell; keys~append(n)
  if borrowed==.nil then borrowed=.table~new
  borrowed[n]=1
::method close
  expose cells keys borrowed
  do n over keys
    if borrowed==.nil then cells[n]~expire
    else if \borrowed~hasIndex(n) then cells[n]~expire
  end
::method collectLocals
  expose cells parent keys
  use strict arg out,seen,frame,depth
  if parent\==.nil then parent~collectLocals(out,seen,frame,depth)
  do n over keys
    c=cells[n]
    if c~alive & \seen~hasIndex(c~label) then do
      seen[c~label]=1
      out~append(.array~of(c,n,frame,depth))
    end
  end

::method describe
  expose cells parent keys label
  out=""
  if parent\==.nil then out=parent~describe
  do n over keys
    out=out||cells[n]~label||"="||cells[n]~describe||"; "
  end
  return out

::class CDialect public
::attribute standard get
::method init
  expose standard
  use strict arg standard="c17"
  if wordpos(standard,"c90 c95 c99 c11 c17 c23")==0 then raise syntax 93.900 additional("DIALECT: unknown ISO standard" standard)
::method name
  return "iso"
/* v0.36: a flavour takes an extension by name. The ISO flavour takes none. */
::method extension
  use strict arg name
  return 0
::method early
  expose standard
  return wordpos(standard,"c90 c95")>0
::method options
  return .directory~new
::method abi
  return "linux-lp64"
::method byteOrder
  return "little"
::method plainCharType
  return "char"
::method longType
  return "long"
::method sizeType
  return "ulong"
::method ptrdiffType
  return "long"
::method pointerBytes
  return 8
::method header
  use strict arg name,body
  return body
::method predefined
  expose standard
  t=.table~new; t["__STDC__"]="1"
  if self~name=="iso" then do
    t["__LP64__"]="1"; t["_LP64"]="1"
  end
  select
    when standard=="c90" then nop
    when standard=="c95" then t["__STDC_VERSION__"]="199409L"
    when standard=="c99" then t["__STDC_VERSION__"]="199901L"
    when standard=="c11" then t["__STDC_VERSION__"]="201112L"
    when standard=="c17" then t["__STDC_VERSION__"]="201710L"
    when standard=="c23" then t["__STDC_VERSION__"]="202311L"
  end
  return t
::method macroTable
  t=.table~new; defs=self~predefined
  do name over defs~allIndexes
    raw=.CLexer~scan(defs[name],.table~new,.table~new,0,self)
    raw~delete(raw~items)
    t[name]=.array~of(.nil,raw)
  end
  return t

::class CEngine public
::attribute dialect get
::method "dialect="
  expose dialect layoutCache
  use strict arg obj
  if \obj~isA(.CDialect) then raise syntax 93.900 additional("DIALECT: flavour object required")
  if wordpos(obj~abi,"linux-lp64 aix-power64-integer aix-power32-integer")=0 then raise syntax 93.900 additional("ABI_UNSUPPORTED: "||obj~abi)
  expected="little"; if obj~abi\=="linux-lp64" then expected="big"
  if obj~abi=="aix-power32-integer" then do
    if obj~pointerBytes\=4 | obj~longType\=="long32" | obj~sizeType\=="uint" | obj~ptrdiffType\=="int" then raise syntax 93.900 additional("ABI_UNSUPPORTED: inconsistent ILP32 model")
  end
  else if obj~pointerBytes\=8 | obj~longType\=="long" | obj~sizeType\=="ulong" | obj~ptrdiffType\=="long" then raise syntax 93.900 additional("ABI_UNSUPPORTED: inconsistent LP64 model")
  if obj~byteOrder\==expected then raise syntax 93.900 additional("ABI_UNSUPPORTED: inconsistent byte order")
  if wordpos(obj~plainCharType,"char uplainchar")==0 then raise syntax 93.900 additional("ABI_UNSUPPORTED: invalid plain char type")
  dialect=obj; layoutCache=.table~new
::method byteOrder
  expose dialect
  return dialect~byteOrder
::method plainCharType
  expose dialect
  return dialect~plainCharType
::method longType
  expose dialect
  return dialect~longType
::method sizeType
  expose dialect
  return dialect~sizeType
::method ptrdiffType
  expose dialect
  return dialect~ptrdiffType
::method pointerBytes
  expose dialect
  return dialect~pointerBytes
/* Host-owned provider, never writable from guest source or worker recipes. */
::attribute foreignProvider
/* Opt-in host-only registry. No worker recipe or MCP symbol selection. */
::method addLibrary
  expose connectorLibraries headers
  use strict arg library
  names=library~functions
  if names~items=0 then raise syntax 93.900 additional("CONNECTOR_CONTRACT: empty library")
  do n over names
    if connectorLibraries~hasIndex(n) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: duplicate symbol" n)
  end
  h=library~contract~headers; ch=.directory~new
  if h~hasIndex("C") then ch=h["C"]
  else if h~hasIndex("c") then ch=h["c"]
  if \ch~isA(.Directory) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: header map")
  do n over ch~allIndexes
    if headers~hasIndex(n) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: header already registered" n)
    if \ch[n]~isA(.String) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: header text")
  end
  do n over ch~allIndexes; headers[n]=ch[n]; end
  do n over names; connectorLibraries[n]=library; end
::method foreignJournal
  expose connectorLibraries
  out=.array~new; seen=.table~new
  do library over connectorLibraries~allItems
    if seen~hasIndex(library) then iterate
    seen[library]=1
    do e over library~journal; out~append(e); end
  end
  /* Sort by actual source step (one connector invocation per tick). */
  do i=2 to out~items
    e=out[i]; j=i-1
    do while j>=1
      if out[j]["site"]["step"]<=e["site"]["step"] then leave
      out[j+1]=out[j]; j-=1
    end
    out[j+1]=e
  end
  return out
::attribute stepLimit
::attribute pauseAt
::attribute faultAt
::attribute tracing
::attribute trace get
::attribute steps get
::attribute snapshot get
::attribute calls get
::attribute lastLine get
::attribute output get
::attribute input
/* The caller supplies all argv bytes, including argv[0]; never read host argv. */
::method setArguments
  expose argumentBytes
  use strict arg values
  if \values~isA(.array) then raise syntax 93.900 additional("ARGV: array required")
  if values~dimension>1 | values~items\=values~size | values~items>128 then raise syntax 93.900 additional("ARGV: sparse or oversized argument vector")
  out=.array~new; total=0
  do v over values
    if \v~isA(.string) then raise syntax 93.900 additional("ARGV: byte string required")
    if pos("00"x,v)>0 then raise syntax 93.900 additional("ARGV: embedded NUL")
    total+=length(v)+1
    if total>8192 then raise syntax 93.900 additional("ARGV: byte budget")
    out~append(v)
  end
  argumentBytes=out
::method arguments
  expose argumentBytes
  return argumentBytes~copy
::method mainArguments private
  expose funcs structs argumentBytes startupRoots writerContext
  if \funcs~hasIndex("main") then return .array~new
  p=funcs["main"][2]
  if p~items=0 then return .array~new
  if p~items\=2 then raise syntax 93.900 additional("TYPE: unsupported main signature")
  if p[1][1]\=="int" | p[2][1]\==("ptr:ptr:"||self~plainCharType) then raise syntax 93.900 additional("TYPE: expected main(int, char **)")
  /* The vector and each string have distinct writable, non-heap regions.
     They persist for the entire guest run, including after a function exits. */
  prior=writerContext; writerContext="startup:argv"
  argc=argumentBytes~items
  vec=.CArray~new(argc+1,"startup:argv","ptr:"||self~plainCharType,structs,self)
  root=.CCell~new("array",self); root~label="startup:argv"; root~materialize(vec)
  startupRoots~append(root)
  do i=1 to argc
    bytes=argumentBytes[i]; label="startup:arg"||(i-1)
    ar=.CArray~new(length(bytes)+1,label,self~plainCharType,structs,self)
    root=.CCell~new("array",self); root~label=label; root~materialize(ar)
    startupRoots~append(root)
    do j=1 to length(bytes)
      ar~at(j-1)~assign(.CNumbers~mark(c2d(substr(bytes,j,1)),"argv:"||(i-1)))
    end
    ar~at(length(bytes))~assign(0)
    vec~at(i-1)~assign(.CPointer~new(.nil,ar,0))
  end
  vec~at(argc)~assign(0)
  writerContext=prior
  return .array~of(.CNumbers~mark(argc,"argv:count"),.CPointer~new(.nil,vec,0))
::attribute auditEnabled
::attribute auditCount get
/* v0.44: the audit journal is stored compactly, not as length-prefixed
   text fields (v0.42/v0.43, about 50-62 packed bytes per event). Each
   row is: a one-byte action code (lowercase when before and after are
   the same string, stored once; "?" or "!" plus a string field for an
   action with no code), the steps delta and line delta from the
   previous row as zigzag varints, address/owner/before/after as
   string fields, and the previous-writer link as a zigzag delta from
   this row's id. The id itself is implicit in the row's position. A
   string field is a varint: 0 is .nil, 1 is an inline length-prefixed
   literal, and n>=2 is dictionary entry n-1. Address, owner and value
   strings repeat heavily (heap byte labels, frame owners, small
   values), so the dictionary does most of the work; it is bounded by
   auditDictLimit entries (default 4096) and strings beyond the bound
   are stored inline, so a run with millions of per-invocation labels
   cannot grow the dictionary without limit. auditRow/auditEvents
   return the same nine-field rows as v0.43, field for field, with
   id/steps/line/previous as decimal strings and .nil preserved.
   auditBytes reports the retained size: journal bytes, the chunk
   index (one 28-byte entry per 256 events: journal offset and the
   steps/line base the chunk's first delta applies to), the dictionary
   characters, and a 384-byte allowance per dictionary entry for the
   intern table, the entry array and the string object beyond its
   characters (measured at about 390 bytes of RSS per entry on this
   machine for short keys). It does not count the materialised
   auditEvents cache, which exists only when a caller asks for it, or
   mutable-buffer spare capacity. */
::attribute auditDictLimit get
::method "auditDictLimit="
  expose auditDictLimit
  use strict arg v
  if \datatype(v,"W") | v<0 then raise syntax 93.900 additional("API_ARGUMENT: auditDictLimit must be a whole number >= 0")
  auditDictLimit=v+0
::method auditBytes
  expose auditTextLength auditOffsets auditDictStrings auditDictChars
  return auditTextLength+auditOffsets~length+auditDictChars+auditDictStrings~items*384
::method auditVarint private
  use strict arg n
  numeric digits 20
  out=""
  do while n>=128
    out=out||d2c(128+(n//128)); n=n%128
  end
  return out||d2c(n)
::method auditField private
  /* One string field, encoded as above. .nil and non-strings keep the
     v0.43 row contents: .nil stays .nil, anything else is its string
     form. The dictionary maps a string to its encoded field bytes, so
     a hit is ready to append; auditDictStrings keeps the reverse
     mapping for decoding. */
  expose auditDict auditDictStrings auditDictChars auditDictLimit
  use strict arg s
  if s==.nil then return "00"x
  if \s~isA(.string) then s=s||""
  code=auditDict~at(s)
  if code\==.nil then return code
  if auditDictStrings~items>=auditDictLimit then return "01"x||self~auditVarint(length(s))||s
  auditDictStrings~append(s); v=auditDictStrings~items+1; auditDictChars+=length(s)
  if v<128 then code=d2c(v)
  else if v<16384 then code=d2c(128+(v//128))||d2c(v%128)
  else code=self~auditVarint(v)
  auditDict[s]=code
  return code
::method auditReadVarint private
  use strict arg text,posn
  numeric digits 20
  v=0; shift=1
  do forever
    if posn>length(text) then return .nil
    b=c2d(substr(text,posn,1)); posn+=1
    v+=(b//128)*shift
    if b<128 then return .array~of(v,posn)
    shift*=128
  end
::method auditReadField private
  expose auditDictStrings
  use strict arg text,posn
  r=self~auditReadVarint(text,posn); if r==.nil then return .nil
  v=r[1]; posn=r[2]
  if v=0 then return .array~of(.nil,posn)
  if v=1 then do
    r=self~auditReadVarint(text,posn); if r==.nil then return .nil
    len=r[1]; posn=r[2]
    if posn+len-1>length(text) then return .nil
    return .array~of(substr(text,posn,len),posn+len)
  end
  return .array~of(auditDictStrings[v-1],posn)
::method auditDecode private
  /* Decode one compact row from text at posn (1-based); baseSteps and
     baseLine are the previous row's steps and line. Returns
     .array~of(row,endPos,steps,line), or .nil when text ends inside
     the row (the caller then decodes from a longer window). */
  use strict arg text,posn,baseSteps,baseLine,id
  numeric digits 20
  if posn>length(text) then return .nil
  code=substr(text,posn,1); posn+=1
  same=0; action=""
  select
    when code=="R" then action="READ"
    when code=="r" then do; action="READ"; same=1; end
    when code=="W" then action="WRITE"
    when code=="w" then do; action="WRITE"; same=1; end
    when code=="E" then action="EXPIRE"
    when code=="e" then do; action="EXPIRE"; same=1; end
    when code=="A" then action="ALLOC"
    when code=="a" then do; action="ALLOC"; same=1; end
    when code=="F" then action="FAULT"
    when code=="f" then do; action="FAULT"; same=1; end
    when code=="L" then action="LEAK"
    when code=="l" then do; action="LEAK"; same=1; end
    when code=="C" then action="CALL"
    when code=="c" then do; action="CALL"; same=1; end
    when code=="D" then action="FREE"
    when code=="d" then do; action="FREE"; same=1; end
    when code=="I" then action="INPUT"
    when code=="i" then do; action="INPUT"; same=1; end
    when code=="J" then action="INJECT"
    when code=="j" then do; action="INJECT"; same=1; end
    when code=="G" then action="RANGE"
    when code=="g" then do; action="RANGE"; same=1; end
    when code=="S" then action="SECURITY"
    when code=="s" then do; action="SECURITY"; same=1; end
    when code=="O" then action="ALLOC_FAIL"
    when code=="o" then do; action="ALLOC_FAIL"; same=1; end
    when code=="K" then action="CONNECTOR_CALL"
    when code=="k" then do; action="CONNECTOR_CALL"; same=1; end
    when code=="N" then action="CONNECTOR_RETURN"
    when code=="n" then do; action="CONNECTOR_RETURN"; same=1; end
    when code=="M" then action="CONNECTOR_FAULT"
    when code=="m" then do; action="CONNECTOR_FAULT"; same=1; end
    when code=="Z" then action="CONNECTOR_EMPTY_WRITE"
    when code=="z" then do; action="CONNECTOR_EMPTY_WRITE"; same=1; end
    when code=="Y" then action="FOREIGN_CALL"
    when code=="y" then do; action="FOREIGN_CALL"; same=1; end
    when code=="X" then action="FOREIGN_RETURN"
    when code=="x" then do; action="FOREIGN_RETURN"; same=1; end
    when code=="P" then action="FILE_READ"
    when code=="p" then do; action="FILE_READ"; same=1; end
    when code=="Q" then action="FILE_WRITE"
    when code=="q" then do; action="FILE_WRITE"; same=1; end
    when code=="B" then action="FILE_OPEN"
    when code=="b" then do; action="FILE_OPEN"; same=1; end
    when code=="T" then action="FILE_IO"
    when code=="t" then do; action="FILE_IO"; same=1; end
    when code=="?" | code=="!" then do
      if code=="!" then same=1
      r=self~auditReadField(text,posn); if r==.nil then return .nil
      action=r[1]; posn=r[2]
    end
    otherwise return .nil
  end
  r=self~auditReadVarint(text,posn); if r==.nil then return .nil
  v=r[1]; posn=r[2]
  if v//2=0 then steps=baseSteps+v%2; else steps=baseSteps-(v%2)-1
  r=self~auditReadField(text,posn); if r==.nil then return .nil
  address=r[1]; posn=r[2]
  r=self~auditReadField(text,posn); if r==.nil then return .nil
  owner=r[1]; posn=r[2]
  r=self~auditReadVarint(text,posn); if r==.nil then return .nil
  v=r[1]; posn=r[2]
  if v//2=0 then line=baseLine+v%2; else line=baseLine-(v%2)-1
  r=self~auditReadField(text,posn); if r==.nil then return .nil
  before=r[1]; posn=r[2]
  if same then after=before
  else do
    r=self~auditReadField(text,posn); if r==.nil then return .nil
    after=r[1]; posn=r[2]
  end
  r=self~auditReadVarint(text,posn); if r==.nil then return .nil
  v=r[1]; posn=r[2]
  if v//2=0 then do
    w=v%2
    if w//2=0 then previous=(id-w%2)||""; else previous=(id+(w%2)+1)||""
  end
  else do
    r=self~auditReadField(text,posn); if r==.nil then return .nil
    previous=r[1]; posn=r[2]
  end
  row=.array~of(id||"",steps||"",action,address,owner,line||"",before,after,previous)
  return .array~of(row,posn,steps,line)
::method auditEvents
  expose auditCache auditCount
  if auditCache==.nil then auditCache=.array~new
  do i=auditCache~items+1 to auditCount
    auditCache~append(self~auditRow(i))
  end
  return auditCache
::method auditRow
  /* A sequential cursor serves the ascending scans (materialisation,
     effect and sort checks) directly; a random row decodes at most
     255 rows from its chunk entry, whose header carries the offset
     and the steps/line base for the chunk's first delta. */
  expose auditText auditOffsets auditTextLength auditCount auditRowId auditRowOffset auditRowEnd auditRowSteps auditRowLine auditRowBaseSteps auditRowBaseLine
  use strict arg i
  if i<1 | i>auditCount then return .nil
  if i==auditRowId | (i==auditRowId+1 & auditRowId>0) then do
    if i==auditRowId then do; offset=auditRowOffset; baseSteps=auditRowBaseSteps; baseLine=auditRowBaseLine; end
    else do; offset=auditRowEnd; baseSteps=auditRowSteps; baseLine=auditRowLine; end
    window=min(8192,auditTextLength-offset)
    dec=self~auditDecode(auditText~substr(offset+1,window),1,baseSteps,baseLine,i)
    if dec==.nil then dec=self~auditDecode(auditText~substr(offset+1,auditTextLength-offset),1,baseSteps,baseLine,i)
    auditRowId=i; auditRowOffset=offset; auditRowEnd=offset+dec[2]-1
    auditRowBaseSteps=baseSteps; auditRowBaseLine=baseLine; auditRowSteps=dec[3]; auditRowLine=dec[4]
    return dec[1]
  end
  chunk=(i-1)%256
  head=auditOffsets~substr(chunk*28+1,28)
  offset=x2d(substr(head,1,10)); baseSteps=x2d(substr(head,11,10)); baseLine=x2d(substr(head,21,8))
  if (chunk+1)*28<auditOffsets~length then chunkEnd=x2d(auditOffsets~substr((chunk+1)*28+1,10))
  else chunkEnd=auditTextLength
  text=auditText~substr(offset+1,chunkEnd-offset)
  posn=1; rowOffset=offset; rowBaseSteps=baseSteps; rowBaseLine=baseLine
  do r=chunk*256+1 to i
    rowOffset=offset+posn-1; rowBaseSteps=baseSteps; rowBaseLine=baseLine
    dec=self~auditDecode(text,posn,baseSteps,baseLine,r)
    baseSteps=dec[3]; baseLine=dec[4]; posn=dec[2]
  end
  auditRowId=i; auditRowOffset=rowOffset; auditRowEnd=offset+posn-1
  auditRowBaseSteps=rowBaseSteps; auditRowBaseLine=rowBaseLine; auditRowSteps=dec[3]; auditRowLine=dec[4]
  return dec[1]
::method registerSink
  expose sinks
  use strict arg name,arg,kind
  if \sinks~hasIndex(name) then sinks[name]=.array~new
  sinks[name]~append(.array~of(arg,kind))
::method taint
  use strict arg value,origin="external"
  return .CNumbers~mark(value,origin)
::method taintOf
  use strict arg value
  if value~isA(.CPointer) then do
    if wordpos(.CTypeLayout~unqual(value~elementType),"char schar uchar uplainchar")>0 then return self~stringTaint(value)
    return ""
  end
  return .CNumbers~taintOf(value)
::method stringTaint
  use strict arg ptr
  origin=""
  do j=0 to 10000
    v=ptr~shift(j)~deref~read
    origin=.CNumbers~joinTaint(origin,.CNumbers~taintOf(v))
    if .CNumbers~raw(v)=0 then return origin
  end
  raise syntax 93.900 additional("LIMIT_STRING: string taint scan budget")
::method checkSinks
  expose sinks
  use strict arg name,args
  if \sinks~hasIndex(name) then return
  do spec over sinks[name]
    i=spec[1]
    if i<1 | i>args~items then raise syntax 93.900 additional("TYPE: sink argument index")
    origin=self~taintOf(args[i])
    if origin\="" then do
      self~record("SECURITY",name||":arg"||i,origin,"SEC_TAINT:"||spec[2],0)
      raise syntax 93.900 additional("SEC_TAINT:" spec[2] "sink" name "argument" i "origin" origin)
    end
  end
::attribute auditLimit
::attribute cellLimit
::attribute failOnLeak
::attribute heapLeaks get
::attribute allocationCalls get
::method reserveCell
  expose cellLimit cellCount
  cellCount+=1
  if cellCount>cellLimit then raise syntax 93.900 additional("LIMIT_MEMORY: object-cell allocation budget")
::method markLine
  expose lastLine
  use strict arg ln
  if ln>0 then lastLine=ln
::method structDefinitions
  expose structs
  return structs
::method pointerToken
  expose pointerTokens
  use strict arg ptr
  key=ptr~describe
  if \pointerTokens~hasIndex(key) then pointerTokens[key]=pointerTokens~items+1
  return pointerTokens[key]
::method objectLabel
  expose objectSerial
  use strict arg prefix
  objectSerial+=1
  return prefix||objectSerial
::method record
  expose auditEnabled auditText auditOffsets auditTextLength auditLimit auditCount steps lastLine depth frameNames writerContext ownerCache ownerCacheCode ownerCacheLit ownerCacheDepth ownerCacheWriter ownerCacheSerial frameSerial auditLastWrite frameLastWrite auditLastSteps auditLastLine auditDict auditDictStrings auditDictLimit
  use strict arg action,address,before,after,previous=0
  if \auditEnabled then return 0
  if auditCount>=auditLimit then raise syntax 93.900 additional("LIMIT_AUDIT: memory journal exhausted")
  /* v0.42: frameSerial is unique per invocation, so depth+serial+writer
     identifies the owner string without a frameNames lookup per event.
     v0.44: the cached owner is its encoded string field. */
  if ownerCacheDepth==depth & ownerCacheSerial==frameSerial & ownerCacheWriter==writerContext then do; ownerCode=ownerCacheCode; ownerLit=ownerCacheLit; end
  else do
    frame="<initialization>"
    if frameNames~hasIndex(depth) then frame=frameNames[depth]
    owner=frame
    if writerContext\="" then owner=owner||"/"||writerContext
    ownerCode=auditDict~at(owner); ownerLit=""
    if ownerCode==.nil then do
      if auditDictStrings~items<auditDictLimit then ownerCode=self~auditField(owner)
      else do
        if length(owner)<128 then ownerCode="01"x||d2c(length(owner)); else ownerCode="01"x||self~auditVarint(length(owner))
        ownerLit=owner
      end
    end
    ownerCache=owner; ownerCacheCode=ownerCode; ownerCacheLit=ownerLit; ownerCacheDepth=depth; ownerCacheWriter=writerContext; ownerCacheSerial=frameSerial
  end
  auditCount+=1; id=auditCount
  if action=="WRITE" then do
    auditLastWrite=id
    if writerContext=="" then frameLastWrite[depth+1]=id
  end
  if before\==.nil & \before~isA(.string) then before=before||""
  if after\==.nil & \after~isA(.string) then after=after||""
  same=(before==after)
  select
    when action=="READ" then code="R"
    when action=="WRITE" then code="W"
    when action=="EXPIRE" then code="E"
    when action=="ALLOC" then code="A"
    when action=="FAULT" then code="F"
    when action=="LEAK" then code="L"
    when action=="CALL" then code="C"
    when action=="FREE" then code="D"
    when action=="INPUT" then code="I"
    when action=="INJECT" then code="J"
    when action=="RANGE" then code="G"
    when action=="SECURITY" then code="S"
    when action=="ALLOC_FAIL" then code="O"
    when action=="CONNECTOR_CALL" then code="K"
    when action=="CONNECTOR_RETURN" then code="N"
    when action=="CONNECTOR_FAULT" then code="M"
    when action=="CONNECTOR_EMPTY_WRITE" then code="Z"
    when action=="FOREIGN_CALL" then code="Y"
    when action=="FOREIGN_RETURN" then code="X"
    when action=="FILE_READ" then code="P"
    when action=="FILE_WRITE" then code="Q"
    when action=="FILE_OPEN" then code="B"
    when action=="FILE_IO" then code="T"
    otherwise code=""
  end
  if code=="" then do
    if same then actionField="!"||self~auditField(action)
    else actionField="?"||self~auditField(action)
  end
  else if same then actionField=lower(code)
  else actionField=code
  sd=steps-auditLastSteps; if sd>=0 then sd*=2; else sd=-2*sd-1
  if sd<128 then sdField=d2c(sd); else sdField=self~auditVarint(sd)
  ld=lastLine-auditLastLine; if ld>=0 then ld*=2; else ld=-2*ld-1
  if ld<128 then ldField=d2c(ld); else ldField=self~auditVarint(ld)
  if same then afterField=""; else afterField=self~auditField(after)
  prevField=self~auditPrevField(id,previous)
  if auditCount//256==1 then auditOffsets~append(d2x(auditTextLength,10),d2x(auditLastSteps,10),d2x(auditLastLine,8))
  auditText~append(actionField,sdField,self~auditField(address),ownerCode,ownerLit,ldField,self~auditField(before),afterField,prevField)
  auditTextLength=auditText~length; auditLastSteps=steps; auditLastLine=lastLine
  return id
::method auditPrevField private
  /* The previous-writer link: an even varint is twice the zigzag delta
     from this row's id; an odd varint is followed by a string field
     holding the link exactly as given, for a link that is not a
     canonical non-negative integer (no writer in the engine produces
     one; the row then keeps the v0.43 contents). */
  use strict arg id,previous
  if previous==.nil then return "01"x||"00"x
  if datatype(previous,"W") & verify(previous,"0123456789")==0 & \(length(previous)>1 & left(previous,1)=="0") then do
    pd=id-previous; if pd>=0 then pd*=2; else pd=-2*pd-1
    pd*=2
    if pd<128 then return d2c(pd)
    return self~auditVarint(pd)
  end
  return "01"x||self~auditField(previous||"")
/* v0.42: the two hot journal events, identical rows to record().
   v0.44: compact rows, identical again. The hot rows inline the
   dictionary hit (the dictionary maps a string to its encoded field
   bytes), keep a one-entry value cache, and compute the
   previous-writer delta directly: in these rows the link is always
   an event id (a cell's lastWriter or a byte writer), so it needs
   none of record()'s canonical-form check. A string field is appended
   as a head piece plus a literal piece (empty unless the dictionary
   is full and the string is stored inline), so the inline form needs
   no concatenated copy of the string. */
::method recordRead
  expose auditEnabled auditText auditOffsets auditTextLength auditLimit auditCount steps lastLine depth frameNames writerContext ownerCache ownerCacheCode ownerCacheLit ownerCacheDepth ownerCacheWriter ownerCacheSerial frameSerial auditLastSteps auditLastLine auditDict auditDictStrings auditDictLimit auditLastVal auditLastValCode auditLastValLit
  use strict arg address,value,previous
  if \auditEnabled then return 0
  if auditCount>=auditLimit then raise syntax 93.900 additional("LIMIT_AUDIT: memory journal exhausted")
  if ownerCacheDepth==depth & ownerCacheSerial==frameSerial & ownerCacheWriter==writerContext then do; ownerCode=ownerCacheCode; ownerLit=ownerCacheLit; end
  else do
    frame="<initialization>"
    if frameNames~hasIndex(depth) then frame=frameNames[depth]
    owner=frame
    if writerContext\="" then owner=owner||"/"||writerContext
    ownerCode=auditDict~at(owner); ownerLit=""
    if ownerCode==.nil then do
      if auditDictStrings~items<auditDictLimit then ownerCode=self~auditField(owner)
      else do
        if length(owner)<128 then ownerCode="01"x||d2c(length(owner)); else ownerCode="01"x||self~auditVarint(length(owner))
        ownerLit=owner
      end
    end
    ownerCache=owner; ownerCacheCode=ownerCode; ownerCacheLit=ownerLit; ownerCacheDepth=depth; ownerCacheWriter=writerContext; ownerCacheSerial=frameSerial
  end
  auditCount+=1
  sd=steps-auditLastSteps; if sd>=0 then sd*=2; else sd=-2*sd-1
  if sd<128 then sdField=d2c(sd); else sdField=self~auditVarint(sd)
  ld=lastLine-auditLastLine; if ld>=0 then ld*=2; else ld=-2*ld-1
  if ld<128 then ldField=d2c(ld); else ldField=self~auditVarint(ld)
  pd=auditCount-previous; if pd>=0 then pd*=2; else pd=-2*pd-1; pd*=2
  if pd<128 then prevField=d2c(pd)
  else if pd<16384 then prevField=d2c(128+(pd//128))||d2c(pd%128)
  else prevField=self~auditVarint(pd)
  addrField=auditDict~at(address); addrLit=""
  if addrField==.nil then do
    if auditDictStrings~items<auditDictLimit then addrField=self~auditField(address)
    else do
      if length(address)<128 then addrField="01"x||d2c(length(address)); else addrField="01"x||self~auditVarint(length(address))
      addrLit=address
    end
  end
  if value==auditLastVal then do; valField=auditLastValCode; valLit=auditLastValLit; end
  else do
    valLit=""
    if value==.nil then valField="00"x
    else do
      valField=auditDict~at(value)
      if valField==.nil then do
        if auditDictStrings~items<auditDictLimit then valField=self~auditField(value)
        else do
          if length(value)<128 then valField="01"x||d2c(length(value)); else valField="01"x||self~auditVarint(length(value))
          valLit=value
        end
      end
    end
    auditLastVal=value; auditLastValCode=valField; auditLastValLit=valLit
  end
  if auditCount//256==1 then auditOffsets~append(d2x(auditTextLength,10),d2x(auditLastSteps,10),d2x(auditLastLine,8))
  auditText~append("r",sdField,addrField,addrLit,ownerCode,ownerLit,ldField,valField,valLit,prevField)
  auditTextLength=auditText~length; auditLastSteps=steps; auditLastLine=lastLine
  return auditCount
::method recordWrite
  expose auditEnabled auditText auditOffsets auditTextLength auditLimit auditCount steps lastLine depth frameNames writerContext ownerCache ownerCacheCode ownerCacheLit ownerCacheDepth ownerCacheWriter ownerCacheSerial frameSerial auditLastWrite frameLastWrite auditLastSteps auditLastLine auditDict auditDictStrings auditDictLimit auditLastVal auditLastValCode auditLastValLit
  use strict arg address,before,after,previous
  if \auditEnabled then return 0
  if auditCount>=auditLimit then raise syntax 93.900 additional("LIMIT_AUDIT: memory journal exhausted")
  if ownerCacheDepth==depth & ownerCacheSerial==frameSerial & ownerCacheWriter==writerContext then do; ownerCode=ownerCacheCode; ownerLit=ownerCacheLit; end
  else do
    frame="<initialization>"
    if frameNames~hasIndex(depth) then frame=frameNames[depth]
    owner=frame
    if writerContext\="" then owner=owner||"/"||writerContext
    ownerCode=auditDict~at(owner); ownerLit=""
    if ownerCode==.nil then do
      if auditDictStrings~items<auditDictLimit then ownerCode=self~auditField(owner)
      else do
        if length(owner)<128 then ownerCode="01"x||d2c(length(owner)); else ownerCode="01"x||self~auditVarint(length(owner))
        ownerLit=owner
      end
    end
    ownerCache=owner; ownerCacheCode=ownerCode; ownerCacheLit=ownerLit; ownerCacheDepth=depth; ownerCacheWriter=writerContext; ownerCacheSerial=frameSerial
  end
  auditCount+=1; auditLastWrite=auditCount
  if writerContext=="" then frameLastWrite[depth+1]=auditCount
  if before==after then do; code="w"; afterField=""; afterLit=""; end
  else do
    code="W"
    if after==auditLastVal then do; afterField=auditLastValCode; afterLit=auditLastValLit; end
    else do
      afterLit=""
      if after==.nil then afterField="00"x
      else do
        afterField=auditDict~at(after)
        if afterField==.nil then do
          if auditDictStrings~items<auditDictLimit then afterField=self~auditField(after)
          else do
            if length(after)<128 then afterField="01"x||d2c(length(after)); else afterField="01"x||self~auditVarint(length(after))
            afterLit=after
          end
        end
      end
      auditLastVal=after; auditLastValCode=afterField; auditLastValLit=afterLit
    end
  end
  if before==auditLastVal then do; beforeField=auditLastValCode; beforeLit=auditLastValLit; end
  else do
    beforeLit=""
    if before==.nil then beforeField="00"x
    else do
      beforeField=auditDict~at(before)
      if beforeField==.nil then do
        if auditDictStrings~items<auditDictLimit then beforeField=self~auditField(before)
        else do
          if length(before)<128 then beforeField="01"x||d2c(length(before)); else beforeField="01"x||self~auditVarint(length(before))
          beforeLit=before
        end
      end
    end
    auditLastVal=before; auditLastValCode=beforeField; auditLastValLit=beforeLit
  end
  sd=steps-auditLastSteps; if sd>=0 then sd*=2; else sd=-2*sd-1
  if sd<128 then sdField=d2c(sd); else sdField=self~auditVarint(sd)
  ld=lastLine-auditLastLine; if ld>=0 then ld*=2; else ld=-2*ld-1
  if ld<128 then ldField=d2c(ld); else ldField=self~auditVarint(ld)
  pd=auditCount-previous; if pd>=0 then pd*=2; else pd=-2*pd-1; pd*=2
  if pd<128 then prevField=d2c(pd)
  else if pd<16384 then prevField=d2c(128+(pd//128))||d2c(pd%128)
  else prevField=self~auditVarint(pd)
  addrField=auditDict~at(address); addrLit=""
  if addrField==.nil then do
    if auditDictStrings~items<auditDictLimit then addrField=self~auditField(address)
    else do
      if length(address)<128 then addrField="01"x||d2c(length(address)); else addrField="01"x||self~auditVarint(length(address))
      addrLit=address
    end
  end
  if auditCount//256==1 then auditOffsets~append(d2x(auditTextLength,10),d2x(auditLastSteps,10),d2x(auditLastLine,8))
  auditText~append(code,sdField,addrField,addrLit,ownerCode,ownerLit,ldField,beforeField,beforeLit,afterField,afterLit,prevField)
  auditTextLength=auditText~length; auditLastSteps=steps; auditLastLine=lastLine
  return auditCount
/* v0.43: the EXPIRE row, identical to record("EXPIRE",...).
   v0.44: the address is the plain label, as in the other hot rows. */
::method recordExpire
  expose auditEnabled auditText auditOffsets auditTextLength auditLimit auditCount steps lastLine depth frameNames writerContext ownerCache ownerCacheCode ownerCacheLit ownerCacheDepth ownerCacheWriter ownerCacheSerial frameSerial auditLastSteps auditLastLine auditDict auditDictStrings auditDictLimit auditLastVal auditLastValCode auditLastValLit auditExpiredCode
  use strict arg address,before,previous
  if \auditEnabled then return 0
  if auditCount>=auditLimit then raise syntax 93.900 additional("LIMIT_AUDIT: memory journal exhausted")
  if ownerCacheDepth==depth & ownerCacheSerial==frameSerial & ownerCacheWriter==writerContext then do; ownerCode=ownerCacheCode; ownerLit=ownerCacheLit; end
  else do
    frame="<initialization>"
    if frameNames~hasIndex(depth) then frame=frameNames[depth]
    owner=frame
    if writerContext\="" then owner=owner||"/"||writerContext
    ownerCode=auditDict~at(owner); ownerLit=""
    if ownerCode==.nil then do
      if auditDictStrings~items<auditDictLimit then ownerCode=self~auditField(owner)
      else do
        if length(owner)<128 then ownerCode="01"x||d2c(length(owner)); else ownerCode="01"x||self~auditVarint(length(owner))
        ownerLit=owner
      end
    end
    ownerCache=owner; ownerCacheCode=ownerCode; ownerCacheLit=ownerLit; ownerCacheDepth=depth; ownerCacheWriter=writerContext; ownerCacheSerial=frameSerial
  end
  auditCount+=1
  if before=="<expired>" then do; code="e"; afterField=""; end
  else do
    code="E"
    if auditExpiredCode=="" then auditExpiredCode=self~auditField("<expired>")
    afterField=auditExpiredCode
  end
  if before==auditLastVal then do; beforeField=auditLastValCode; beforeLit=auditLastValLit; end
  else do
    beforeLit=""
    if before==.nil then beforeField="00"x
    else do
      beforeField=auditDict~at(before)
      if beforeField==.nil then do
        if auditDictStrings~items<auditDictLimit then beforeField=self~auditField(before)
        else do
          if length(before)<128 then beforeField="01"x||d2c(length(before)); else beforeField="01"x||self~auditVarint(length(before))
          beforeLit=before
        end
      end
    end
    auditLastVal=before; auditLastValCode=beforeField; auditLastValLit=beforeLit
  end
  sd=steps-auditLastSteps; if sd>=0 then sd*=2; else sd=-2*sd-1
  if sd<128 then sdField=d2c(sd); else sdField=self~auditVarint(sd)
  ld=lastLine-auditLastLine; if ld>=0 then ld*=2; else ld=-2*ld-1
  if ld<128 then ldField=d2c(ld); else ldField=self~auditVarint(ld)
  pd=auditCount-previous; if pd>=0 then pd*=2; else pd=-2*pd-1; pd*=2
  if pd<128 then prevField=d2c(pd)
  else if pd<16384 then prevField=d2c(128+(pd//128))||d2c(pd%128)
  else prevField=self~auditVarint(pd)
  addrField=auditDict~at(address); addrLit=""
  if addrField==.nil then do
    if auditDictStrings~items<auditDictLimit then addrField=self~auditField(address)
    else do
      if length(address)<128 then addrField="01"x||d2c(length(address)); else addrField="01"x||self~auditVarint(length(address))
      addrLit=address
    end
  end
  if auditCount//256==1 then auditOffsets~append(d2x(auditTextLength,10),d2x(auditLastSteps,10),d2x(auditLastLine,8))
  auditText~append(code,sdField,addrField,addrLit,ownerCode,ownerLit,ldField,beforeField,beforeLit,afterField,prevField)
  auditTextLength=auditText~length; auditLastSteps=steps; auditLastLine=lastLine
  return auditCount
::method effectAddress private
  use strict arg a
  if left(a,4)=="heap" & right(a,8)==".byte[0]" then return left(a,length(a)-8)
  return a
::method checkEffects
  expose auditEnabled frameNames depth frameLastWrite
  use strict arg lo,mid,hi
  if \auditEnabled | lo>mid | mid>=hi then return
  if \frameNames~hasIndex(depth) then return
  owner=frameNames[depth]
  /* A conflict needs a write by this frame on one side. The latest
     such write is tracked per depth as rows are recorded: a callee
     writes at a greater depth and cannot disturb this frame's entry,
     and this check runs before any later write, so the tracked id
     lies in [lo,hi] exactly when this frame wrote in the range.
     Scanning the range instead made call-heavy recursion quadratic
     (fib: every + rescanned both calls' journals). */
  lastWrite=frameLastWrite[depth+1]
  if lastWrite==.nil then return
  if lastWrite<lo | lastWrite>hi then return
  prior=.table~new
  do i=lo to mid
    ev=self~auditRow(i)
    if ev[5]\==owner then iterate
    if ev[3]\=="READ" & ev[3]\=="WRITE" then iterate
    key=self~effectAddress(ev[4])
    if prior~hasIndex(key) then do
      if prior[key][3]=="WRITE" then iterate
    end
    prior[key]=ev
  end
  do i=mid+1 to hi
    ev=self~auditRow(i)
    if ev[5]\==owner then iterate
    if ev[3]\=="READ" & ev[3]\=="WRITE" then iterate
    key=self~effectAddress(ev[4])
    if \prior~hasIndex(key) then iterate
    prev=prior[key]
    if ev[3]=="READ" & prev[3]=="READ" then iterate
    self~record("FAULT",ev[4],prev[1],"UB_UNSEQUENCED",ev[1])
    raise syntax 93.900 additional("UB_UNSEQUENCED: conflicting operand accesses to" ev[4] "events" prev[1] "and" ev[1])
  end
::method injectFaultAt
  expose faultAt
  use strict arg faultAt
::method injectAllocationFailure
  expose allocationFailures
  use strict arg name,ordinal,enabled=1
  if wordpos(name,"malloc calloc realloc")==0 | \datatype(ordinal,"W") then raise syntax 93.900 additional("INJECTED: invalid allocation fault coordinate")
  if ordinal<1 then raise syntax 93.900 additional("INJECTED: allocation ordinal must be positive")
  key=name||"#"||ordinal
  if enabled then allocationFailures[key]=1
  else allocationFailures~remove(key)
::method clearAllocationFailures
  expose allocationFailures
  allocationFailures=.table~new
::method allocationAttempt
  expose allocationFailures allocationCounts allocationCalls steps lastLine currentCallSite
  use strict arg name,size,overflow=0
  ordinal=1
  if allocationCounts~hasIndex(name) then ordinal=allocationCounts[name]+1
  allocationCounts[name]=ordinal
  key=name||"#"||ordinal
  reason="attempt"
  if overflow then reason="size-overflow"
  if allocationFailures~hasIndex(key) then reason="injected-null"
  ctx=self~faultCaller
  f=self~matchFault("allocation",name,ordinal)
  if f\==.nil then do
    reason="injected-null"
    self~markFault(f)
  end
  allocationCalls~append(.array~of(name,ordinal,steps,size,reason,lastLine,ctx,currentCallSite))
  if reason\=="attempt" then self~record("ALLOC_FAIL",key,size,reason)
  return reason=="attempt"
/* Bench debugger: values are typed and edits run only at pre-statement boundaries.
   Plans contain immutable labels/coordinates, not live Rexx objects. */
::attribute editEvents get
::attribute currentKind get
::attribute currentDepth get
::attribute variableTracing
::attribute variableTrace get
::attribute journalTracing
::attribute recordedJournal get
::attribute journalLimit
::attribute variableTraceLimit
::method editableCell private
  use strict arg c
  if \c~alive | c~readonly | c~isConst | c~isPadding then return 0
  return self~isIntegerType(c~type) | self~isPointerType(c~type)
::method collectChildren private
  use strict arg row,out,seen
  c=row[1]; name=row[2]; frame=row[3]; d=row[4]
  out~append(row)
  v=c~value
  if v~isA(.CArray) then do i=1 to v~cells~items
    child=v~cells[i]
    if child~alive & \seen~hasIndex(child~label) then do
      seen[child~label]=1
      self~collectChildren(.array~of(child,name||"["||(i-1)||"]",frame,d),out,seen)
    end
  end
  else if v~isA(.CStruct) then do f over v~fields
    child=v~member(f[2])
    if child~alive & \seen~hasIndex(child~label) then do
      seen[child~label]=1
      self~collectChildren(.array~of(child,name||"."||f[2],frame,d),out,seen)
    end
  end
::method liveCells private
  expose activeScopes frameNames depth startupRoots
  out=.array~new; roots=.array~new; seen=.table~new
  do c over startupRoots
    if c~alive then do
      seen[c~label]=1; roots~append(.array~of(c,c~label,"startup",0))
    end
  end
  do d=depth to 0 by -1
    if \activeScopes~hasIndex(d) then iterate
    f="global"
    if frameNames~hasIndex(d) then f=frameNames[d]
    activeScopes[d]~collectLocals(roots,seen,f,d)
  end
  do row over roots
    self~collectChildren(row,out,seen)
  end
  return out
::method variables
  /* Detached snapshot rows: label, name, frame, depth, type, display, writer, editable. */
  out=.array~new
  do row over self~liveCells
    c=row[1]; f=row[3]; d=row[4]
    if left(c~label,7)=="global:" then do; f="global"; d=0; end
    out~append(.array~of(c~label,row[2],f,d,c~type,c~describe,c~lastWriter,self~editableCell(c)))
  end
  return out
::method findLiveCell private
  use strict arg label
  do row over self~liveCells
    if row[1]~label==label then return row[1]
  end
  return .nil
::method editValue private
  use strict arg c,value
  numeric digits 40
  if \self~editableCell(c) then raise syntax 93.900 additional("DEBUG_EDIT: cell is not editable")
  t=c~type
  if self~isPointerType(t) then do
    if value=="NULL" | value=="0" then return 0
    raise syntax 93.900 additional("DEBUG_EDIT: pointer edits accept NULL only")
  end
  if \datatype(value,"W") then raise syntax 93.900 additional("DEBUG_EDIT: exact integer required")
  n=value+0; hi=.CNumbers~limit(t); lo=0
  if \.CNumbers~unsigned(t) then lo=-hi-1
  if n<lo | n>hi then raise syntax 93.900 additional("DEBUG_EDIT: integer out of target range")
  return .CNumbers~convert(t,n)
::method scheduleEdit
  expose edits nextEditId steps currentKind currentDepth pauseAt lastLine auditEnabled
  use strict arg label,value
  if pauseAt\=steps | steps<1 | left(currentKind,5)\=="stmt:" then raise syntax 93.900 additional("DEBUG_EDIT: pause at a statement boundary")
  if \auditEnabled then raise syntax 93.900 additional("DEBUG_EDIT: audit must be enabled")
  c=self~findLiveCell(label)
  if c==.nil then raise syntax 93.900 additional("DEBUG_EDIT: live cell label required")
  v=self~editValue(c,value)
  nextEditId+=1
  edits~append(.array~of(nextEditId,steps,currentKind,currentDepth,lastLine,label,c~type,c~describe,c~lastWriter,value))
  return nextEditId
::method editPlan
  expose edits
  out=.array~new
  do e over edits; out~append(e~copy); end
  return out
/* Restore a detached debugger plan. Runtime guards still verify each write. */
::method restoreEditPlan
  expose edits nextEditId
  use strict arg plan
  if \plan~isA(.array) then raise syntax 93.900 additional("DEBUG_EDIT: plan array required")
  if plan~items>100 | plan~items\=plan~size then raise syntax 93.900 additional("DEBUG_EDIT: plan budget or sparse array")
  out=.array~new; seen=.table~new; highest=0
  do row over plan
    if \row~isA(.array) then raise syntax 93.900 additional("DEBUG_EDIT: plan row required")
    if row~size\=10 | row~items\=10 then raise syntax 93.900 additional("DEBUG_EDIT: invalid plan row")
    do v over row
      if \v~isA(.string) then raise syntax 93.900 additional("DEBUG_EDIT: scalar plan field required")
      if length(v)>4096 then raise syntax 93.900 additional("DEBUG_EDIT: plan field budget")
    end
    do i over .array~of(1,2,4,5,9)
      if \datatype(row[i],"W") then raise syntax 93.900 additional("DEBUG_EDIT: invalid coordinate")
      if row[i]<0 | row[i]>1000000 then raise syntax 93.900 additional("DEBUG_EDIT: coordinate budget")
    end
    if row[1]<1 | row[2]<1 | left(row[3],5)\=="stmt:" | row[6]=="" | row[7]=="" then raise syntax 93.900 additional("DEBUG_EDIT: invalid boundary")
    if seen~hasIndex(row[1]+0) then raise syntax 93.900 additional("DEBUG_EDIT: duplicate edit ID")
    seen[row[1]+0]=1; highest=max(highest,row[1])
    out~append(row~copy)
  end
  edits=out; nextEditId=highest
::method discardEdit
  expose edits
  use strict arg id
  do i=1 to edits~items
    if edits[i][1]==id then do; edits~delete(i); return 1; end
  end
  return 0
::method clearEdits
  expose edits
  edits=.array~new
::method applyEdits private
  expose edits editEvents steps currentKind currentDepth lastLine writerContext auditEnabled
  do e over edits
    if e[2]\=steps then iterate
    if \auditEnabled then raise syntax 93.900 additional("DEBUG_EDIT: audit must be enabled")
    if e[3]\==currentKind | e[4]\=currentDepth | e[5]\=lastLine then raise syntax 93.900 additional("DEBUG_EDIT_STALE: boundary changed for edit" e[1])
    c=self~findLiveCell(e[6])
    if c==.nil then raise syntax 93.900 additional("DEBUG_EDIT_STALE: no live target for edit" e[1])
    if c~type\==e[7] | c~describe\==e[8] | c~lastWriter\=e[9] then raise syntax 93.900 additional("DEBUG_EDIT_STALE: target state changed for edit" e[1])
    v=self~editValue(c,e[10])
    prior=writerContext; writerContext="debugger:edit#"||e[1]
    c~assign(v)
    writerContext=prior
    editEvents~append(.array~of(e[1],steps,e[6],e[8],c~describe,c~lastWriter,e[9]))
  end
::method liveAllocations
  expose heapRegions
  out=.array~new
  do ar over heapRegions
    if ar~alive then out~append(.array~of(ar~label,ar~cells~items,ar~lifetimeWriter))
  end
  return out
::method faultCoordinates
  expose calls allocationCalls ioCoordinates
  out=.array~new
  do r over calls
    out~append(.array~of("dummy",r[1],r[2],r[3],r[7],r[8],r[10]))
  end
  do r over allocationCalls
    if r[5]=="attempt" then out~append(.array~of("allocation",r[1],r[2],r[3],r[6],r[7],r[8]))
  end
  do row over ioCoordinates; out~append(row~copy); end
  return out
::method allocationPolicy
  expose allocationFailures
  return allocationFailures~copy
::method restoreAllocationPolicy
  expose allocationFailures
  use strict arg plan
  allocationFailures=plan~copy
/* Source-level fault plans are detached, serializable scenario coordinates.
   Exact source line and caller invocation prevent retargeting another call. */
::attribute faultHits get
::method faultCaller private
  expose frameNames depth
  if frameNames~hasIndex(depth) then return frameNames[depth]
  return "<initialization>"
::method copyFaultRow private
  use strict arg f
  out=f~copy
  writes=.array~new
  do w over f[8]; writes~append(w~copy); end
  out[8]=writes
  return out
::method faultPlan
  expose faultPlan
  out=.array~new
  do f over faultPlan; out~append(self~copyFaultRow(f)); end
  return out
::method setFaultPlan
  expose faultPlan
  use strict arg plan
  faultPlan=self~validateFaultPlan(plan)
::method validateFaultPlan
  expose dummies
  use strict arg plan
  if \plan~isA(.array) then raise syntax 93.900 additional("EXPLORE: expected fault plan array")
  if plan~items>100 then raise syntax 93.900 additional("EXPLORE: plan budget")
  out=.array~new; seen=.table~new
  do f over plan
    if \f~isA(.array) then raise syntax 93.900 additional("EXPLORE: invalid fault row")
    if f~items\=9 then raise syntax 93.900 additional("EXPLORE: invalid fault row size")
    do i=1 to 7
      if \f[i]~isA(.string) then raise syntax 93.900 additional("EXPLORE: scalar fault coordinate required")
    end
    if \f[9]~isA(.string) then raise syntax 93.900 additional("EXPLORE: call site required")
    if \datatype(f[3],"W") | \datatype(f[4],"W") | \datatype(f[9],"W") then raise syntax 93.900 additional("EXPLORE: invalid ordinal or line")
    if f[3]<1 | f[4]<0 | f[9]<0 | f[5]=="" | f[6]=="" then raise syntax 93.900 additional("EXPLORE: invalid fault coordinate")
    if \f[8]~isA(.array) then raise syntax 93.900 additional("EXPLORE: expected output writes array")
    if f[8]~items>100 then raise syntax 93.900 additional("EXPLORE: output write budget")
    select
      when f[1]=="dummy" then do
        if \dummies~hasIndex(f[2]) then raise syntax 93.900 additional("EXPLORE: unregistered dummy" f[2])
        if f[7]\=="FAIL" & \datatype(f[7],"W") then raise syntax 93.900 additional("EXPLORE: integer or FAIL result required")
        if f[7]=="FAIL" & f[8]~items>0 then raise syntax 93.900 additional("EXPLORE: hard failure cannot write outputs")
        do w over f[8]
          if \w~isA(.array) then raise syntax 93.900 additional("EXPLORE: invalid output write")
          if w~items\=2 then raise syntax 93.900 additional("EXPLORE: invalid output write")
          if \w[1]~isA(.string) | \w[2]~isA(.string) then raise syntax 93.900 additional("EXPLORE: scalar output write required")
          if \datatype(w[1],"W") | \datatype(w[2],"W") then raise syntax 93.900 additional("EXPLORE: output write must be integer")
          if w[1]<1 | w[1]>dummies[f[2]][1] then raise syntax 93.900 additional("EXPLORE: invalid output argument")
        end
      end
      when f[1]=="allocation" then do
        if wordpos(f[2],"malloc calloc realloc")==0 | f[7]\=0 | f[8]~items>0 then raise syntax 93.900 additional("EXPLORE: invalid allocation fault")
      end
      when f[1]=="io" then do
        if wordpos(f[2],"fopen fread fwrite fclose fgetc getc fgets")==0 | f[8]~items>0 then raise syntax 93.900 additional("EXPLORE: invalid I/O fault target")
        if f[6]=="error" then do
          if f[7]\=0 then raise syntax 93.900 additional("EXPLORE: error byte count must be zero")
        end
        else if f[6]=="short" then do
          if wordpos(f[2],"fread fwrite")==0 | \datatype(f[7],"W") then raise syntax 93.900 additional("EXPLORE: invalid short transfer")
          if f[7]<1 | f[7]>10000 then raise syntax 93.900 additional("EXPLORE: invalid short byte count")
        end
        else raise syntax 93.900 additional("EXPLORE: unknown I/O fault variant")
      end
      otherwise raise syntax 93.900 additional("EXPLORE: unknown fault kind")
    end
    key=f[1]||":"||f[2]||"#"||f[3]
    if seen~hasIndex(key) then raise syntax 93.900 additional("EXPLORE: duplicate fault coordinate" key)
    seen[key]=1
    out~append(self~copyFaultRow(f))
  end
  return out
::method matchFault private
  expose faultPlan lastLine currentCallSite
  use strict arg kind,name,ordinal
  caller=self~faultCaller
  do f over faultPlan
    if f[1]==kind & f[2]==name & f[3]=ordinal then do
      if f[4]=lastLine & f[5]==caller & f[9]=currentCallSite then return f
      return .nil
    end
  end
  return .nil
::method markFault private
  expose faultHits steps
  use strict arg f
  event=self~record("INJECT",f[2]||"#"||f[3],"baseline",f[6])
  faultHits~append(.array~of(f[1],f[2],f[3],steps,f[4],f[5],f[6],event,f[9]))
::method setFiles
  expose fileSeeds
  use strict arg spec
  fileSeeds=.CVirtualFiles~validate(spec)
::method files
  expose fileSeeds
  out=.array~new
  do row over fileSeeds; out~append(row~copy); end
  return out
::method ioSnapshot
  expose fileStore
  return fileStore~snapshot
::method ioAttempt
  expose ioCounts ioCoordinates steps lastLine currentCallSite
  use strict arg name
  ordinal=1
  if ioCounts~hasIndex(name) then ordinal=ioCounts[name]+1
  ioCounts[name]=ordinal
  ioCoordinates~append(.array~of("io",name,ordinal,steps,lastLine,self~faultCaller,currentCallSite))
  f=self~matchFault("io",name,ordinal)
  if f\==.nil then self~markFault(f)
  return f
::method ioErrno
  expose globalScope
  use strict arg code
  if globalScope~has("__rexx_errno") then globalScope~lookup("__rexx_errno")~assign(code)
::method init
  expose clockMode clockStart clockCalls clockRealStart tmStatic tmText connectorLibraries defaultHeaders defaultLimits dialect fileSeeds fileStore ioCoordinates ioCounts inputPos eofSeen inputWriter argumentBytes startupRoots journalTracing recordedJournal journalLimit lastLine currentCallSite faultPlan faultHits stepLimit pauseAt faultAt tracing dummies headers input auditEnabled auditLimit cellLimit failOnLeak sinks allocationFailures edits nextEditId editEvents currentKind currentDepth variableTracing variableTrace variableTraceLimit variableTraceRows activeScopes frameNames depth heapRegions allocationCalls auditText auditOffsets auditTextLength auditCache auditCount auditRowId auditRowOffset auditRowEnd auditRowSteps auditRowLine auditRowBaseSteps auditRowBaseLine auditDict auditDictStrings auditDictChars auditDictLimit auditLastSteps auditLastLine auditLastVal auditLastValCode auditLastValLit auditExpiredCode ownerCache ownerCacheCode ownerCacheLit ownerCacheDepth ownerCacheWriter ownerCacheSerial frameSerial frameLastWrite layoutCache trace steps snapshot output
  dialect=.CDialect~new; self~foreignProvider=.nil; connectorLibraries=.table~new
  clockMode="deterministic"; clockStart=0; clockCalls=0; clockRealStart=0; tmStatic=.nil; tmText=.nil
  fileSeeds=.array~new; fileStore=.CVirtualFiles~new(self,fileSeeds); ioCoordinates=.array~new; ioCounts=.table~new
  argumentBytes=.array~new; startupRoots=.array~new
  inputPos=1; eofSeen=0; inputWriter=0
  journalTracing=0; journalLimit=250000; recordedJournal=.nil
  faultPlan=.array~new; faultHits=.array~new; lastLine=0; currentCallSite=0
  edits=.array~new; nextEditId=0; editEvents=.array~new; currentKind=""; currentDepth=0
  variableTracing=0; variableTrace=.array~new; variableTraceLimit=100000; variableTraceRows=0
  activeScopes=.table~new; frameNames=.table~new; depth=0; heapRegions=.array~new
  allocationCalls=.array~new; auditText=.mutableBuffer~new; auditOffsets=.mutableBuffer~new; auditTextLength=0; auditCache=.nil; auditCount=0; auditRowId=0; auditRowOffset=0; auditRowEnd=0; auditRowSteps=0; auditRowLine=0; auditRowBaseSteps=0; auditRowBaseLine=0; auditDict=.table~new; auditDictStrings=.array~new; auditDictChars=0; auditDictLimit=4096; auditLastSteps=0; auditLastLine=0; auditLastVal=.nil; auditLastValCode="00"x; auditLastValLit=""; auditExpiredCode=""; ownerCache=""; ownerCacheCode=""; ownerCacheLit=""; ownerCacheDepth=-1; ownerCacheWriter="x"; ownerCacheSerial=-1; frameSerial=0; frameLastWrite=.array~new; layoutCache=.table~new; trace=.array~new; steps=0; snapshot=""; output=""
  stepLimit=4000000; pauseAt=0; faultAt=0; tracing=0
  auditEnabled=1; auditLimit=2000000; cellLimit=100000; failOnLeak=0
  dummies=.table~new; headers=.table~new; input=""; sinks=.table~new; allocationFailures=.table~new
  math="#ifndef __REXX_MATH"||"0a"x||"#define __REXX_MATH 1"||"0a"x
  do n over .array~of("fabs","floor","ceil","trunc","round","sqrt","sin","cos","tan","exp","log")
    math=math||"double "||n||"(double x);"||"0a"x||"float "||n||"f(float x);"||"0a"x||"long double "||n||"l(long double x);"||"0a"x
  end
  headers["math.h"]=math||"#endif"
  headers["stdarg.h"]="#ifndef __REXX_STDARG"||"0a"x||"#define __REXX_STDARG 1"||"0a"x||"typedef __rexx_va_list va_list;"||"0a"x||"#define va_start(ap,last) __rexx_va_start(ap,last)"||"0a"x||"#define va_arg(ap,type) __rexx_va_arg(ap,type)"||"0a"x||"#define va_end(ap) __rexx_va_end(ap)"||"0a"x||"#define va_copy(dst,src) __rexx_va_copy(dst,src)"||"0a"x||"#endif"
  headers["stdio.h"]="#include <stddef.h>"||"0a"x||"#ifndef __REXX_STDIO"||"0a"x||"#define __REXX_STDIO 1"||"0a"x||"typedef void FILE;"||"0a"x||"#define stdin __rexx_stdin()"||"0a"x||"#define stdout __rexx_stdout()"||"0a"x||"int fprintf(FILE *, const char *, ...);"||"0a"x||"#define EOF -1"||"0a"x||"#define SEEK_SET 0"||"0a"x||"#define SEEK_CUR 1"||"0a"x||"#define SEEK_END 2"||"0a"x||"#ifndef NULL"||"0a"x||"#define NULL 0"||"0a"x||"#endif"||"0a"x||"#endif"
  headers["string.h"]="#include <stddef.h>"
  headers["wchar.h"]="#include <stddef.h>"
  headers["ctype.h"]="/* C locale byte classification and case conversion */"
  headers["stdalign.h"]="#define alignof _Alignof"||"0a"x||"#define __alignof_is_defined 1"
  /* x86-64 float.h: binary32, binary64, 80-bit extended long double. */
  headers["float.h"]="#ifndef __REXX_FLOAT"||"0a"x||"#define __REXX_FLOAT 1"||"0a"x||"#define FLT_RADIX 2"||"0a"x||"#define FLT_MANT_DIG 24"||"0a"x||"#define DBL_MANT_DIG 53"||"0a"x||"#define LDBL_MANT_DIG 64"||"0a"x||"#define FLT_DIG 6"||"0a"x||"#define DBL_DIG 15"||"0a"x||"#define LDBL_DIG 18"||"0a"x||"#define FLT_MIN_EXP (-125)"||"0a"x||"#define DBL_MIN_EXP (-1021)"||"0a"x||"#define LDBL_MIN_EXP (-16381)"||"0a"x||"#define FLT_MIN_10_EXP (-37)"||"0a"x||"#define DBL_MIN_10_EXP (-307)"||"0a"x||"#define LDBL_MIN_10_EXP (-4931)"||"0a"x||"#define FLT_MAX_EXP 128"||"0a"x||"#define DBL_MAX_EXP 1024"||"0a"x||"#define LDBL_MAX_EXP 16384"||"0a"x||"#define FLT_MAX_10_EXP 38"||"0a"x||"#define DBL_MAX_10_EXP 308"||"0a"x||"#define LDBL_MAX_10_EXP 4932"||"0a"x||"#define FLT_MAX 3.40282346638528859812e+38F"||"0a"x||"#define DBL_MAX 1.79769313486231570815e+308"||"0a"x||"#define LDBL_MAX 1.1897314953572317650212638530309702051698792317225e+4932L"||"0a"x||"#define FLT_EPSILON 1.19209289550781250000e-07F"||"0a"x||"#define DBL_EPSILON 2.22044604925031308085e-16"||"0a"x||"#define LDBL_EPSILON 1.0842021724855044340074528008699417114257812500000e-19L"||"0a"x||"#define FLT_MIN 1.17549435082228750797e-38F"||"0a"x||"#define DBL_MIN 2.22507385850720138309e-308"||"0a"x||"#define LDBL_MIN 3.3621031431120935062626778173217526025984415587200e-4932L"||"0a"x||"#define FLT_TRUE_MIN 1.40129846432481707092e-45F"||"0a"x||"#define DBL_TRUE_MIN 4.94065645841246544177e-324"||"0a"x||"#define LDBL_TRUE_MIN 3.6451995318824746025284059336194198225355005924388e-4951L"||"0a"x||"#define DECIMAL_DIG 21"||"0a"x||"#endif"
  headers["stdlib.h"]="#include <stddef.h>"||"0a"x||"#ifndef NULL"||"0a"x||"#define NULL 0"||"0a"x||"#endif"
  headers["stdlib.h"]=headers["stdlib.h"]||"0a"x||"#ifndef __REXX_SORT"||"0a"x||"#define __REXX_SORT 1"||"0a"x||"void qsort(void *,size_t,size_t,int (*)(const void *,const void *));"||"0a"x||"void *bsearch(const void *,const void *,size_t,size_t,int (*)(const void *,const void *));"||"0a"x||"#endif"
  headers["errno.h"]="#ifndef __REXX_ERRNO"||"0a"x||"#define __REXX_ERRNO 1"||"0a"x||"int __rexx_errno;"||"0a"x||"#define errno __rexx_errno"||"0a"x||"#define ERANGE 34"||"0a"x||"#define EIO 5"||"0a"x||"#define ENOENT 2"||"0a"x||"#define EACCES 13"||"0a"x||"#define EINVAL 22"||"0a"x||"#endif"
  headers["time.h"]="#include <stddef.h>"||"0a"x||"#ifndef __REXX_TIME"||"0a"x||"#define __REXX_TIME 1"||"0a"x||"typedef long time_t;"||"0a"x||"typedef long clock_t;"||"0a"x||"#define CLOCKS_PER_SEC 1000000"||"0a"x||"struct tm { int tm_sec; int tm_min; int tm_hour; int tm_mday; int tm_mon; int tm_year; int tm_wday; int tm_yday; int tm_isdst; };"||"0a"x||"time_t time(time_t *);"||"0a"x||"clock_t clock(void);"||"0a"x||"double difftime(time_t,time_t);"||"0a"x||"struct tm *gmtime(const time_t *);"||"0a"x||"struct tm *localtime(const time_t *);"||"0a"x||"time_t mktime(struct tm *);"||"0a"x||"char *asctime(const struct tm *);"||"0a"x||"char *ctime(const time_t *);"||"0a"x||"size_t strftime(char *, size_t, const char *, const struct tm *);"||"0a"x||"#ifndef NULL"||"0a"x||"#define NULL 0"||"0a"x||"#endif"||"0a"x||"#endif"
  headers["stdbool.h"]="#ifndef __REXX_STDBOOL"||"0a"x||"#define __REXX_STDBOOL 1"||"0a"x||"#define bool _Bool"||"0a"x||"#define true 1"||"0a"x||"#define false 0"||"0a"x||"#define __bool_true_false_are_defined 1"||"0a"x||"#endif"
  headers["stddef.h"]="#ifndef __REXX_STDDEF"||"0a"x||"#define __REXX_STDDEF 1"||"0a"x||"typedef unsigned long size_t;"||"0a"x||"typedef long ptrdiff_t;"||"0a"x||"typedef int wchar_t;"||"0a"x||"#ifndef NULL"||"0a"x||"#define NULL 0"||"0a"x||"#endif"||"0a"x||"#endif"
  headers["limits.h"]="#ifndef __REXX_LIMITS"||"0a"x||"#define __REXX_LIMITS 1"||"0a"x||"#define CHAR_BIT 8"||"0a"x||"#define MB_LEN_MAX 16"||"0a"x||"#define CHAR_MAX 127"||"0a"x||"#define CHAR_MIN (-127-1)"||"0a"x||"#define SCHAR_MAX 127"||"0a"x||"#define SCHAR_MIN (-127-1)"||"0a"x||"#define UCHAR_MAX 255"||"0a"x||"#define SHRT_MAX 32767"||"0a"x||"#define SHRT_MIN (-32767-1)"||"0a"x||"#define USHRT_MAX 65535"||"0a"x||"#define INT_MAX 2147483647"||"0a"x||"#define INT_MIN (-2147483647-1)"||"0a"x||"#define UINT_MAX 4294967295U"||"0a"x||"#define LONG_MAX 9223372036854775807L"||"0a"x||"#define LONG_MIN (-9223372036854775807L-1)"||"0a"x||"#define ULONG_MAX 18446744073709551615UL"||"0a"x||"#define LLONG_MAX 9223372036854775807LL"||"0a"x||"#define LLONG_MIN (-9223372036854775807LL-1)"||"0a"x||"#define ULLONG_MAX 18446744073709551615ULL"||"0a"x||"#endif"
  headers["stdint.h"]="#ifndef __REXX_STDINT"||"0a"x||"#define __REXX_STDINT 1"||"0a"x||"typedef signed char int8_t;"||"0a"x||"typedef unsigned char uint8_t;"||"0a"x||"#define INT8_MAX 127"||"0a"x||"#define INT8_MIN (-127-1)"||"0a"x||"#define UINT8_MAX 255"||"0a"x||"typedef signed char int_least8_t;"||"0a"x||"typedef unsigned char uint_least8_t;"||"0a"x||"#define INT_LEAST8_MAX 127"||"0a"x||"#define INT_LEAST8_MIN (-127-1)"||"0a"x||"#define UINT_LEAST8_MAX 255"||"0a"x||"typedef signed char int_fast8_t;"||"0a"x||"typedef unsigned char uint_fast8_t;"||"0a"x||"#define INT_FAST8_MAX 127"||"0a"x||"#define INT_FAST8_MIN (-127-1)"||"0a"x||"#define UINT_FAST8_MAX 255"||"0a"x||"typedef short int16_t;"||"0a"x||"typedef unsigned short uint16_t;"||"0a"x||"#define INT16_MAX 32767"||"0a"x||"#define INT16_MIN (-32767-1)"||"0a"x||"#define UINT16_MAX 65535"||"0a"x||"typedef short int_least16_t;"||"0a"x||"typedef unsigned short uint_least16_t;"||"0a"x||"#define INT_LEAST16_MAX 32767"||"0a"x||"#define INT_LEAST16_MIN (-32767-1)"||"0a"x||"#define UINT_LEAST16_MAX 65535"||"0a"x||"typedef long int_fast16_t;"||"0a"x||"typedef unsigned long uint_fast16_t;"||"0a"x||"#define INT_FAST16_MAX 9223372036854775807L"||"0a"x||"#define INT_FAST16_MIN (-9223372036854775807L-1)"||"0a"x||"#define UINT_FAST16_MAX 18446744073709551615UL"||"0a"x||"typedef int int32_t;"||"0a"x||"typedef unsigned int uint32_t;"||"0a"x||"#define INT32_MAX 2147483647"||"0a"x||"#define INT32_MIN (-2147483647-1)"||"0a"x||"#define UINT32_MAX 4294967295U"||"0a"x||"typedef int int_least32_t;"||"0a"x||"typedef unsigned int uint_least32_t;"||"0a"x||"#define INT_LEAST32_MAX 2147483647"||"0a"x||"#define INT_LEAST32_MIN (-2147483647-1)"||"0a"x||"#define UINT_LEAST32_MAX 4294967295U"||"0a"x||"typedef long int_fast32_t;"||"0a"x||"typedef unsigned long uint_fast32_t;"||"0a"x||"#define INT_FAST32_MAX 9223372036854775807L"||"0a"x||"#define INT_FAST32_MIN (-9223372036854775807L-1)"||"0a"x||"#define UINT_FAST32_MAX 18446744073709551615UL"||"0a"x||"typedef long int64_t;"||"0a"x||"typedef unsigned long uint64_t;"||"0a"x||"#define INT64_MAX 9223372036854775807L"||"0a"x||"#define INT64_MIN (-9223372036854775807L-1)"||"0a"x||"#define UINT64_MAX 18446744073709551615UL"||"0a"x||"typedef long int_least64_t;"||"0a"x||"typedef unsigned long uint_least64_t;"||"0a"x||"#define INT_LEAST64_MAX 9223372036854775807L"||"0a"x||"#define INT_LEAST64_MIN (-9223372036854775807L-1)"||"0a"x||"#define UINT_LEAST64_MAX 18446744073709551615UL"||"0a"x||"typedef long int_fast64_t;"||"0a"x||"typedef unsigned long uint_fast64_t;"||"0a"x||"#define INT_FAST64_MAX 9223372036854775807L"||"0a"x||"#define INT_FAST64_MIN (-9223372036854775807L-1)"||"0a"x||"#define UINT_FAST64_MAX 18446744073709551615UL"||"0a"x||"typedef long intptr_t;"||"0a"x||"typedef unsigned long uintptr_t;"||"0a"x||"typedef long intmax_t;"||"0a"x||"typedef unsigned long uintmax_t;"||"0a"x||"#define INTPTR_MAX 9223372036854775807L"||"0a"x||"#define INTPTR_MIN (-9223372036854775807L-1L)"||"0a"x||"#define INTMAX_MAX 9223372036854775807L"||"0a"x||"#define INTMAX_MIN (-9223372036854775807L-1L)"||"0a"x||"#define PTRDIFF_MAX 9223372036854775807L"||"0a"x||"#define PTRDIFF_MIN (-9223372036854775807L-1L)"||"0a"x||"#define UINTPTR_MAX 18446744073709551615UL"||"0a"x||"#define UINTMAX_MAX 18446744073709551615UL"||"0a"x||"#define SIZE_MAX 18446744073709551615UL"||"0a"x||"#define WCHAR_MIN (-2147483647-1)"||"0a"x||"#define WCHAR_MAX 2147483647"||"0a"x||"#endif"
  defaultLimits=headers["limits.h"]; defaultHeaders=headers~copy
::method setClock
  /* Host setting, before the run. Default deterministic: time() starts
     at clockStart (0 unless host gives one) and advances one second per
     time() call, so a replay fed the original start reproduces it.
     "real" is host opt-in only; guest code cannot ask for it. */
  expose clockMode clockStart
  numeric digits 20
  use strict arg mode,start=0
  if mode\=="deterministic" & mode\=="real" then raise syntax 93.900 additional("CLOCK: mode must be deterministic or real")
  if \start~datatype("N") | start//1\=0 then raise syntax 93.900 additional("CLOCK: start must be whole seconds")
  clockMode=mode; clockStart=start
::method clockMode
  expose clockMode; return clockMode
::method clockStart
  /* For a real run, the start actually used, so host can record/replay. */
  expose clockMode clockStart clockRealStart
  if clockMode=="real" & clockRealStart\=0 then return clockRealStart
  return clockStart
::method clockNow private
  expose clockMode clockStart clockCalls clockRealStart
  numeric digits 20
  clockCalls+=1
  if clockMode=="real" then do
    now=.DateTime~new~ticks
    if clockRealStart=0 then clockRealStart=now
    return now
  end
  return clockStart+clockCalls-1
::method registerHeader
  expose headers
  use strict arg name,source
  headers[name]=source
::method registerDummy
  expose dummies
  use strict arg name,arity,sequence
  if \sequence~isA(.array) then sequence=.array~of(sequence)
  if sequence~items=0 then raise syntax 93.900 additional("DUMMY: empty sequence")
  dummies[name]=.array~of(arity,sequence)
::method run
  expose tickPlain variableTracing tracing pauseAt faultAt fnCache invokeCache ownerCache ownerCacheDepth ownerCacheFrame ownerCacheWriter ownerCacheSerial auditLastWrite auditCount literalCache blockCache stmtCache clockCalls clockRealStart tmStatic tmText vaFrames connectorLibraries defaultHeaders defaultLimits dialect fileSeeds fileStore ioCoordinates ioCounts stdinPointer stdoutPointer eofSeen inputWriter startupRoots journalTracing recordedJournal journalLimit auditEnabled faultHits currentCallSite funcs structs steps depth trace snapshot calls counts frameSerial scopeSerial activeScopes headers globalScope staticCells constants lastLine output inputPos strings wideStrings auditText auditOffsets auditTextLength auditCache auditRowId auditRowOffset auditRowEnd auditRowSteps auditRowLine auditRowBaseSteps auditRowBaseLine auditDict auditDictStrings auditDictChars auditLastSteps auditLastLine auditLastVal auditLastValCode auditLastValLit auditExpiredCode ownerCacheCode ownerCacheLit frameLastWrite layoutCache frameNames writerContext objectSerial heapRegions heapLeaks cellCount failOnLeak pointerTokens allocationCounts allocationCalls editEvents currentKind currentDepth edits variableTrace variableTraceRows
  use strict arg source
  clockCalls=0; clockRealStart=0; tmStatic=.nil; tmText=.nil; self~pendingControl=.nil; self~discardedCall=.nil; self~discardedStmtExpr=.nil; self~valueUnused=0
  vaFrames=.table~new; startupRoots=.array~new; recordedJournal=.nil; stdinPointer=.nil; stdoutPointer=.nil; eofSeen=0; inputWriter=0
  if self~foreignProvider\==.nil then self~foreignProvider~beginRun
  seen=.table~new
  do library over connectorLibraries~allItems
    if seen~hasIndex(library) then iterate
    seen[library]=1; library~beginRun(self~pauseAt>0)
  end
  fileStore=.CVirtualFiles~new(self,fileSeeds); ioCoordinates=.array~new; ioCounts=.table~new
  if journalTracing then do
    if \auditEnabled then raise syntax 93.900 additional("JOURNAL: audit must be enabled")
    recordedJournal=.CRecordedJournal~new(journalLimit)
  end
  tickPlain=edits~items=0 & \variableTracing & recordedJournal==.nil & \tracing & pauseAt=0 & faultAt=0
  faultHits=.array~new; currentCallSite=0
  steps=0; depth=0; frameSerial=0; scopeSerial=0; lastLine=0
  editEvents=.array~new; currentKind=""; currentDepth=0
  variableTrace=.array~new; variableTraceRows=0
  output=""; inputPos=1; strings=.table~new; wideStrings=.table~new
  auditText=.mutableBuffer~new; auditOffsets=.mutableBuffer~new; auditTextLength=0; auditCache=.nil; auditRowId=0; auditRowOffset=0; auditRowEnd=0; auditRowSteps=0; auditRowLine=0; auditRowBaseSteps=0; auditRowBaseLine=0; auditDict=.table~new; auditDictStrings=.array~new; auditDictChars=0; auditLastSteps=0; auditLastLine=0; auditLastVal=.nil; auditLastValCode="00"x; auditLastValLit=""; auditExpiredCode=""; frameLastWrite=.array~new; layoutCache=.table~new; frameNames=.table~new; writerContext=""; objectSerial=0; fnCache=.table~new; invokeCache=.table~new; ownerCache=""; ownerCacheCode=""; ownerCacheLit=""; ownerCacheDepth=-1; ownerCacheFrame=""; ownerCacheWriter="x"; ownerCacheSerial=-1; auditLastWrite=0; auditCount=0; literalCache=.table~new; blockCache=.identityTable~new; stmtCache=.identityTable~new; heapRegions=.array~new; heapLeaks=.array~new; cellCount=0; pointerTokens=.table~new
  trace=.array~new; snapshot=""; calls=.array~new; counts=.table~new; activeScopes=.table~new; allocationCounts=.table~new; allocationCalls=.array~new
  runHeaders=headers~copy
  do k over defaultHeaders~allIndexes
    if headers[k]==defaultHeaders[k] then runHeaders[k]=dialect~header(k,headers[k])
  end
  if self~plainCharType=="uplainchar" & headers["limits.h"]==defaultLimits then do
    h=changestr("#define CHAR_MAX 127",runHeaders["limits.h"],"#define CHAR_MAX 255")
    runHeaders["limits.h"]=changestr("#define CHAR_MIN (-127-1)",h,"#define CHAR_MIN 0")
  end
  parser=.CParser~new(.CLexer~scan(source,runHeaders,dialect~macroTable,0,dialect),dialect)
  funcs=parser~program; structs=parser~structs; constants=parser~constants
  globalScope=.CScope~new(.nil,"global",self); staticCells=.table~new
  do decl over parser~globals
    gr=self~exec(decl,globalScope)
    if gr\==.nil then raise syntax 93.900 additional("GNU_STATEMENT_EXPRESSION: jump out of ({ .. }) at file scope")
  end
  v=self~invoke("main",self~mainArguments)
  do e over edits
    if e[2]>steps then raise syntax 93.900 additional("DEBUG_EDIT_STALE: edit boundary no longer reached" e[1])
  end
  do ar over heapRegions
    if ar~alive then do
      heapLeaks~append(.array~of(ar~label,ar~cells~items,ar~lifetimeWriter))
      self~record("LEAK",ar~label,ar~cells~items,"live at program exit",ar~lifetimeWriter)
    end
  end
  if failOnLeak & heapLeaks~items>0 then raise syntax 93.900 additional("SEC_LEAK: live heap allocations at exit")
  if v~isA(.CInteger) then return v~value
  return v
::method tick
  expose recordedJournal output calls allocationCalls faultHits editEvents steps stepLimit pauseAt faultAt tracing trace snapshot depth activeScopes lastLine currentKind currentDepth edits variableTracing variableTrace variableTraceLimit variableTraceRows tickPlain
  use strict arg kind="call",sc=.nil,line=0
  steps+=1
  if tickPlain then do
    if line>0 then lastLine=line
    if sc\==.nil then activeScopes[depth]=sc
    currentKind=kind; currentDepth=depth
    if steps>stepLimit then raise syntax 93.900 additional("LIMIT_STEPS: execution budget exhausted")
    return
  end
  if line>0 then lastLine=line
  if sc\==.nil then activeScopes[depth]=sc
  currentKind=kind; currentDepth=depth
  if edits~items>0 then self~applyEdits
  if variableTracing | recordedJournal\==.nil then vars=self~variables
  if recordedJournal\==.nil then recordedJournal~record(steps,depth,kind,lastLine,vars,self,length(output),calls~items,allocationCalls~items,faultHits~items,editEvents~items)
  if variableTracing then do
    variableTraceRows+=vars~items+1
    if variableTraceRows>variableTraceLimit then raise syntax 93.900 additional("LIMIT_TRACE: structured variable recording budget")
    variableTrace~append(.array~of(steps,depth,kind,lastLine,vars))
  end
  if tracing | steps=pauseAt | steps=faultAt then do
    snapshot=""
    do j=0 to depth
      if activeScopes~hasIndex(j) then snapshot=snapshot||activeScopes[j]~describe
    end
    if tracing then trace~append(.array~of(steps,depth,kind,line,snapshot))
  end
  if steps=pauseAt then raise syntax 93.900 additional("PAUSE: before step" steps)
  if steps=faultAt then raise syntax 93.900 additional("INJECTED: before step" steps)
  if steps>stepLimit then raise syntax 93.900 additional("LIMIT_STEPS: execution budget exhausted")
::method scope
  expose scopeSerial
  use strict arg parent
  scopeSerial+=1
  return .CScope~new(parent,"scope"||scopeSerial,self)
::method integer
  use strict arg v
  numeric digits 30
  return .CNumbers~raw(v)
::method truth
  use strict arg v
  if v~isA(.CPointer) then return v~nonnull
  if v~isA(.CFloat) then return \v~isZero
  return .CNumbers~raw(v) \= 0
::method functionAddress
  expose funcs fnCache dialect
  use strict arg name
  if fnCache~hasIndex(name) then return fnCache[name]
  f=funcs[name]
  sig="fn:"||f[1]||"("; sep=""
  do param over f[2]
    t=param[1]
    if param~items>2 & param[3]==1 then do
      t=.CTypeLayout~qualifiedPointer(t)
    end
    sig=sig||sep||t; sep=","
  end
  fp=.CFunctionPointer~new(name,sig||")","",dialect~extension("function-pointer-void")); fnCache[name]=fp; return fp
::method invokePointer
  use strict arg fp,args,calleeEvent=0,site=0
  if \fp~isA(.CPointer) then raise syntax 93.900 additional("TYPE: call requires function pointer")
  if \fp~nonnull then do
    self~record("FAULT","<indirect-call>","NULL","UB_NULL_CALL: null function pointer",calleeEvent)
    raise syntax 93.900 additional("UB_NULL_CALL: null function pointer")
  end
  if \fp~isA(.CFunctionPointer) then raise syntax 93.900 additional("TYPE: attempted call through object pointer")
  if fp~view\==fp~actual then do
    self~record("FAULT",fp~describe,fp~actual,"UB_CALL_TYPE: incompatible function signature",calleeEvent)
    raise syntax 93.900 additional("UB_CALL_TYPE: incompatible function signature")
  end
  self~record("CALL",fp~describe,fp~view,"indirect",calleeEvent)
  return self~invoke(fp~name,args,site)
/* v0.36: the call node whose value the program does not use (f(); as a whole statement).
   A function that runs off its end is defined when the caller does not use the value (C17 6.9.1p12). */
::attribute discardedCall
::attribute valueUnused
/* v0.41: a jump out of a statement expression. The statement expression
   stores the control row here and raises the marker condition; the nearest
   statement boundary (exec) turns it back into that row, so no part of the
   enclosing expression after the jump is evaluated. */
::attribute pendingControl
::attribute discardedStmtExpr
::method invoke
  expose vaFrames connectorLibraries funcs depth dummies calls counts steps stepLimit tickPlain currentKind currentDepth sinks frameSerial activeScopes globalScope frameNames writerContext lastLine currentCallSite invokeCache
  use strict arg n,args,site=0
  fallOk=self~valueUnused==1; self~valueUnused=0
  currentCallSite=site
  /* v0.43: the plain tick inlined, identical step, kind, depth and
     limit; the guest-fast answer and tick kind are cached per name
     for the run (registrations happen before a run, and the cache
     is cleared at each run), so a repeat guest call does not rescan
     the dummy, connector and catalogue tables. */
  cached=invokeCache~at(n)
  if tickPlain then do
    steps+=1
    if cached==.nil then currentKind="call:"||n
    else currentKind=cached[2]
    currentDepth=depth
    if steps>stepLimit then raise syntax 93.900 additional("LIMIT_STEPS: execution budget exhausted")
  end
  else self~tick("call:"||n)
  if sinks~items>0 then self~checkSinks(n,args)
  guestFast=0
  if cached\==.nil then guestFast=cached[1]
  else if funcs~hasIndex(n) & \dummies~hasIndex(n) & \connectorLibraries~hasIndex(n) then if funcs[n][3]\==.nil then do
    special=wordpos(n,"time clock difftime gmtime localtime mktime asctime ctime strftime qsort bsearch abs labs llabs memcmp strncmp strspn strcspn strlen strcmp printf fprintf sprintf snprintf scanf sscanf puts putchar getchar malloc calloc realloc free memcpy memmove memset strcpy strcat strncpy strchr strrchr strstr strdup isalnum isalpha isblank iscntrl isdigit isgraph islower isprint ispunct isspace isupper isxdigit tolower toupper strtol strtoul strtoll strtoull atoi atol atoll strtof strtod strtold atof fgets fgetc getc feof ferror clearerr fopen fread fwrite fclose fseek ftell rewind fflush gets system popen")>0 | .CFloat~mathType(n)\=""
    guestFast=\special; invokeCache[n]=.array~of(guestFast,"call:"||n)
  end
  if \guestFast then do
  if dummies~hasIndex(n) then do
    d=dummies[n]
    if d[1]\=args~items then raise syntax 93.900 additional("TYPE: dummy arity" n)
    if funcs~hasIndex(n) then do
      if funcs[n][2]~items\=args~items then raise syntax 93.900 additional("TYPE: declared arity" n)
    end
    ordinal=1
    if counts~hasIndex(n) then ordinal=counts[n]+1
    counts[n]=ordinal
    seq=d[2]; idx=min(ordinal,seq~items); outcome=seq[idx]
    shown=.array~new
    do a over args
      if a~isA(.CPointer) | a~isA(.CStruct) | a~isA(.CInteger) | a~isA(.CFloat) then shown~append(a~describe)
      else shown~append(a)
    end
    writes=.array~new
    if outcome~isA(.CDummyResult) then do
      writes=outcome~writes
      outcome=outcome~value
    end
    f=self~matchFault("dummy",n,ordinal)
    variant=""
    if f\==.nil then do
      outcome=f[7]; writes=f[8]; variant=f[6]
      self~markFault(f)
    end
    calls~append(.array~of(n,ordinal,steps,shown,outcome,writes,lastLine,self~faultCaller,variant,site))
    if outcome=="FAIL" then raise syntax 93.900 additional("DUMMY_FAIL: "||n||" #"||ordinal)
    writerContext="dummy:"||n||"#"||ordinal
    do w over writes
      if w[1]<1 | w[1]>args~items then raise syntax 93.900 additional("DUMMY: invalid output argument index")
      ptr=args[w[1]]
      if \ptr~isA(.CPointer) then raise syntax 93.900 additional("DUMMY: output argument is not a pointer")
      ptr~deref~assign(w[2])
    end
    writerContext=""
    if funcs~hasIndex(n) then do
      if funcs[n][1]=="void" then return .nil
      return .CCell~new(funcs[n][1])~assign(outcome)
    end
    return self~integer(outcome)
  end
  if connectorLibraries~hasIndex(n) then do
    if \funcs~hasIndex(n) then raise syntax 93.900 additional("CONNECTOR_TYPE: explicit C prototype required" n)
    if funcs[n][3]==.nil then do
      writerContext="connector:"||n
      v=self~invokeConnector(connectorLibraries[n],n,args,funcs[n])
      writerContext=""
      return v
    end
  end
  if wordpos(n,"time clock difftime gmtime localtime mktime asctime ctime strftime")>0 then do
    model=1
    if funcs~hasIndex(n) & funcs[n][3]\==.nil then model=0
    if model then do; writerContext="clock:"||n; v=self~builtin(n,args); writerContext=""; return v; end
  end
  if wordpos(n,"qsort bsearch")>0 then do
    model=1
    if funcs~hasIndex(n) then do
      f=funcs[n]
      if f[3]\==.nil then model=0
      else do
        sig="ptr:fn:int(ptr:const:void,ptr:const:void)"
        expected=.array~of("ptr:void",self~sizeType,self~sizeType,sig)
        rt="void"
        if n=="bsearch" then do; expected=.array~of("ptr:void","ptr:void",self~sizeType,self~sizeType,sig); rt="ptr:void"; end
        if f[1]\==rt | f[2]~items\=expected~items then raise syntax 93.900 additional("TYPE: incompatible sort declaration")
        do i=1 to expected~items
          if f[2][i][1]\==expected[i] & f[2][i][1]\=="ptr:const:void" then raise syntax 93.900 additional("TYPE: incompatible sort parameter type")
        end
      end
    end
    if model then return self~sortSearch(n,args)
  end
  mathType=.CFloat~mathType(n)
  if mathType\=="" then do
    model=1
    if funcs~hasIndex(n) then do
      f=funcs[n]
      if f[3]\==.nil then model=0
      else do
        if f[1]\==mathType | f[2]~items\=1 then raise syntax 93.900 additional("TYPE: incompatible math declaration" n)
        if f[2][1][1]\==mathType then raise syntax 93.900 additional("TYPE: incompatible math parameter" n)
      end
    end
    if model then do
      if args~items\=1 then raise syntax 93.900 additional("TYPE: math function arity" n)
      writerContext="math:"||n
      v=.CFloat~math(n,args[1],mathType); writerContext=""
      return v
    end
  end
  /* A guest-defined function always wins. Prototypes do not authorize
     arbitrary native symbols; only the fixed library catalogue below. */
  if wordpos(n,"abs labs llabs memcmp strncmp strspn strcspn")>0 | (self~foreignProvider\==.nil & wordpos(n,"strlen strcmp")>0) then do
    nativeAllowed=1
    if funcs~hasIndex(n) then do
      if funcs[n][3]\==.nil then nativeAllowed=0
      else do
        expected=self~libraryReturnType(n)
        if funcs[n][1]\==expected | funcs[n][2]~items\=self~libraryArity(n) then raise syntax 93.900 additional("TYPE: incompatible library declaration" n)
      end
    end
    if nativeAllowed then do
      writerContext="library:"||n
      v=self~checkedLibrary(n,args)
      writerContext=""
      return v
    end
  end
  if funcs~hasIndex(n) & wordpos(n,"printf fprintf sprintf snprintf scanf sscanf")>0 then do
    f=funcs[n]
    if f[3]==.nil then do
      p=f[2]; ch="ptr:"||self~plainCharType
      expected=.array~of(ch)
      if n=="sprintf" | n=="sscanf" then expected=.array~of(ch,ch)
      if n=="fprintf" then expected=.array~of("ptr:void",ch)
      if n=="snprintf" then expected=.array~of(ch,self~sizeType,ch)
      if f[1]\=="int" | p~items\=expected~items+1 then raise syntax 93.900 additional("TYPE: incompatible variadic library declaration" n)
      if p[p~items][1]\=="..." then raise syntax 93.900 additional("TYPE: incompatible variadic library declaration" n)
      do i=1 to expected~items
        qualified=1
        if i=1 & wordpos(n,"fprintf sprintf snprintf")>0 then qualified=0
        if n=="snprintf" & i=2 then qualified=0
        want=expected[i]
        if qualified & left(want,4)=="ptr:" then want="ptr:const:"||substr(want,5)
        if p[i][1]\==want & p[i][1]\==expected[i] then raise syntax 93.900 additional("TYPE: incompatible variadic library parameter" n)
        actual=p[i][1]==want & qualified
        if actual\=qualified then raise syntax 93.900 additional("TYPE: incompatible variadic parameter qualifier" n)
      end
      writerContext="builtin:"||n
      v=self~builtin(n,args); writerContext=""
      return v
    end
  end
  if funcs~hasIndex(n) then if funcs[n][3]==.nil & wordpos(n,"puts putchar getchar strlen strcmp malloc calloc realloc free memcpy memmove memset strcpy strcat strncpy strchr strrchr strstr strdup isalnum isalpha isblank iscntrl isdigit isgraph islower isprint ispunct isspace isupper isxdigit tolower toupper strtol strtoul strtoll strtoull atoi atol atoll strtof strtod strtold atof fgets fgetc getc feof ferror clearerr fopen fread fwrite fclose fseek ftell rewind fflush")>0 then do
    /* v0.39: a guest declaration of a catalogue library function with a
       declaration that differs from the header (00025: int strlen(char *))
       still links to the modelled function; the result is converted to
       the declared return type, as the ABI caller would read it. The
       variadic printf family keeps its strict qualifier check above. */
    writerContext="builtin:"||n
    v=self~builtin(n,args); writerContext=""
    if funcs[n][1]=="void" then return .nil
    return .CCell~new(funcs[n][1])~assign(v,1)
  end
  if \funcs~hasIndex(n) then do
    if n=="gets" then raise syntax 93.900 additional("SEC_UNBOUNDED_INPUT: gets removed from C11")
    if n=="system" | n=="popen" then raise syntax 93.900 additional("SEC_UNREGISTERED: external command execution requires a registered dummy")
    if wordpos(n,"puts putchar getchar printf fprintf sprintf snprintf scanf sscanf strlen strcmp malloc calloc realloc free memcpy memmove memset strcpy strcat strncpy strchr strrchr strstr strdup isalnum isalpha isblank iscntrl isdigit isgraph islower isprint ispunct isspace isupper isxdigit tolower toupper strtol strtoul strtoll strtoull atoi atol atoll strtof strtod strtold atof fgets fgetc getc feof ferror clearerr __rexx_stdin __rexx_stdout fopen fread fwrite fclose fseek ftell rewind fflush")>0 then do
      writerContext="builtin:"||n
      v=self~builtin(n,args)
      writerContext=""
      return v
    end
  end
  end
  depth+=1
  if depth>128 then raise syntax 93.900 additional("LIMIT_DEPTH: recursion budget exhausted")
  if \funcs~hasIndex(n) then raise syntax 93.900 additional("LINK: undefined function" n)
  f=funcs[n]; p=f[2]
  if f[3]==.nil then raise syntax 93.900 additional("LINK: undefined function" n)
  fixed=p~items; variadic=0
  if fixed>0 then if p[fixed][1]=="..." then do; fixed-=1; variadic=1; end
  if args~items<fixed | (\variadic & args~items\=fixed) then raise syntax 93.900 additional("TYPE: wrong arity" n)
  frameSerial+=1
  frameNames[depth]=n||"#"||frameSerial
  sc=.CScope~new(globalScope,n||"#"||frameSerial,self)
  if variadic then do
    extra=.array~new
    do i=fixed+1 to args~items
      v=args[i]
      if v~isA(.CStruct) then v=v~cloneValue
      else if v~isA(.CFloat) then do; if v~type=="float" then v=.CFloat~convert("double",v); end
      else if \v~isA(.CPointer) then v=.CNumbers~promote(v)
      extra~append(v)
    end
    vaFrames[depth]=.array~of(frameNames[depth],p[fixed][2],extra)
  end
  do i=1 to fixed
    t=p[i][1]
    if p[i]~items>2 then if p[i][3]==1 then t=.CTypeLayout~qualifiedPointer(t)
    c=sc~define(p[i][2],t); v=c~assign(args[i])
    if p[i]~items>=4 then if p[i][4]>0 then do
      if \v~isA(.CPointer) then raise syntax 93.900 additional("TYPE: static array parameter requires pointer")
      v~shift(p[i][4]-1)~deref
    end
    if p[i]~items>2 then if p[i][3]==2 then self~markConstDeep(c)
  end
  rr=self~execStmt(f[3],sc)
  if variadic then vaFrames~remove(depth)
  sc~close
  activeScopes~remove(depth); frameNames~remove(depth)
  depth-=1
  if rr==.nil then do
    if n="main" then return 0
    if f[1]="void" then return .nil
    if fallOk then return .nil
    raise syntax 93.900 additional("UB_RETURN: missing return" n)
  end
  if rr[1]\=="return" then raise syntax 93.900 additional("PARSE: loop control outside loop")
  if f[1]="void" then do
    if rr[2]\==.nil then raise syntax 93.900 additional("TYPE: void return with value")
    return .nil
  end
  if rr[2]==.nil then raise syntax 93.900 additional("TYPE: return value required")
  if f[1]=="int" & datatype(rr[2],"W") then if rr[2]>=-2147483648 & rr[2]<=2147483647 then return rr[2]+0
  return .CCell~new(f[1])~assign(rr[2])
::method exec
  /* Statement boundary. A jump out of a statement expression in this
     statement's own expression (a condition, an initializer, a return
     value) arrives as the marker condition and leaves as the control row
     it stored, exactly as a break or return statement would. A jump in a
     nested statement is caught by that statement's boundary first, so a
     loop still consumes its body's break and never its condition's. */
  use strict arg node,sc,target=""
  signal on syntax name execControl
  r=self~execInner(node,sc,target)
  return r
  execControl:
  if self~pendingControl==.nil | left(condition("O")~message,9)\=="$CONTROL$" then raise propagate
  r=self~pendingControl; self~pendingControl=.nil
  self~discardedCall=.nil; self~discardedStmtExpr=.nil
  return r
::method hasNodeKind private
  use strict arg node,kind
  if node[1]==kind then return 1
  do child over node
    if child~isA(.array) then if self~hasNodeKind(child,kind) then return 1
  end
  return 0
/* v0.42: exec() exists to turn a jump out of a statement expression
   into a control row. A statement whose subtree contains no statement
   expression cannot raise that marker, so it goes straight to
   execInner, saving a call and a signal setup per statement. */
::method execStmt private
  /* v0.43: the cache also carries the statement line and, for a
     block, whether it needs its own scope, both pure functions of
     the node; execInner then skips re-deriving them per execution. */
  expose stmtCache
  use strict arg node,sc,target=""
  cached=stmtCache~at(node)
  if cached==.nil then do
    has=self~hasNodeKind(node,"stmtexpr")
    line=0; tail=node[node~items]
    if tail~isA(.string) then do
      if datatype(tail,"W") then line=tail
    end
    need=-1
    if node[1]=="block" then do
      need=0
      do st over node[2]
        if st[1]=="decl" | st[1]=="decls" then need=1
      end
      if \need & self~hasNodeKind(node,"compound") then need=1
    end
    cached=.array~of(has,line,need); stmtCache[node]=cached
  end
  if cached[1] then return self~exec(node,sc,target)
  return self~execInner(node,sc,target,cached[2],cached[3])
::method execInner private
  expose structs staticCells tickPlain steps stepLimit depth activeScopes lastLine currentKind currentDepth blockCache
  use strict arg node,sc,target="",knownLine="",blockNeed=""
  kind=node[1]; line=knownLine
  if line=="" then do
    line=0; tail=node[node~items]
    if tail~isA(.string) then do
      if datatype(tail,"W") then line=tail
    end
  end
  /* v0.42: the plain tick inlined; identical step, line, scope and limit. */
  if tickPlain then do
    steps+=1
    if line>0 then lastLine=line
    activeScopes[depth]=sc
    if steps>stepLimit then raise syntax 93.900 additional("LIMIT_STEPS: execution budget exhausted")
  end
  else self~tick("stmt:"||kind,sc,line)
  select
    when kind=="expr" then do
      if node[2]~isA(.array) then do
        if node[2][1]=="call" | node[2][1]=="indirect" then self~discardedCall=node[2]
        if node[2][1]=="stmtexpr" then self~discardedStmtExpr=node[2]
      end
      self~eval(node[2],sc)
      self~discardedCall=.nil; self~discardedStmtExpr=.nil
    end
    when kind="if" then do
      if target\=="" then do
        if self~hasLabel(node[3],target) then return self~execStmt(node[3],sc,target)
        return self~execStmt(node[4],sc,target)
      end
      cv=self~eval(node[2],sc)
      if datatype(cv,"W") then cv=cv\=0
      else cv=self~truth(cv)
      if cv then return self~execStmt(node[3],sc)
      return self~execStmt(node[4],sc)
    end
    when kind="block" then do
      statements=node[2]; i=1
      /* v0.42: a block declaring nothing needs no scope of its own in a
         plain run (no tracing, pause, journal or edits to observe the
         empty scope); nested blocks still make theirs. This removes a
         scope allocation and close from every loop-body iteration. */
      inner=sc
      if \tickPlain then inner=self~scope(sc)
      else if blockNeed\="" then do
        if blockNeed then inner=self~scope(sc)
      end
      else do
        need=blockCache~at(node)
        if need==.nil then do
          need=0
          do st over statements
            if st[1]=="decl" | st[1]=="decls" then need=1
          end
          /* A compound literal defines its cell in the enclosing block
             scope and expires with it, so its presence also needs one. */
          if \need & self~hasNodeKind(node,"compound") then need=1
          blockCache[node]=need
        end
        if need then inner=self~scope(sc)
      end
      if target\=="" then do
        i=self~labelIndex(statements,target)
        if i=0 then raise syntax 93.900 additional("INTERNAL: missing goto route")
        self~skipDeclarations(statements,1,i-1,inner)
      end
      do while i<=statements~items
        r=self~execStmt(statements[i],inner,target); target=""
        if r\==.nil then do
          if r[1]=="goto" then do
            j=self~labelIndex(statements,r[2])
            if j>0 then do
              if j>i then self~skipDeclarations(statements,i+1,j-1,inner)
              else if j<i then self~checkBackward(statements,j,i-1)
              target=r[2]; i=j; iterate
            end
          end
          if inner\==sc then inner~close
          return r
        end
        i+=1
      end
      if inner\==sc then inner~close
    end
    when kind="while" | kind="do" then do
      first=1
      do forever
        if target=="" & (kind="while" | \first) then do
          cv=self~eval(node[2],sc)
          if datatype(cv,"W") then cv=cv\=0
          else cv=self~truth(cv)
          if \cv then leave
        end
        first=0
        r=self~execStmt(node[3],sc,target); target=""
        if r\==.nil then do
          if r[1]="break" then leave
          if r[1]\="continue" then return r
        end
      end
    end
    when kind=="for" then do
      /* v0.41: entry by goto into the body (00213). The initializer is
         skipped, its declarations made uninitialized, and the loop then
         runs its increment and test as usual. A jump out of a statement
         expression in the initializer, test or increment belongs to an
         enclosing loop or switch, not this one; the for scope is closed
         before it leaves. */
      inner=self~scope(sc); forScope=inner
      signal on syntax name forControl
      if target\=="" then do
        if wordpos(node[2][1],"decl decls")>0 then self~skipDeclarations(.array~of(node[2]),1,1,inner)
        pendingBody=1
      end
      else do
        r=self~execStmt(node[2],inner)
        if r\==.nil then do; inner~close; return r; end
        pendingBody=0
      end
      do forever
        if \pendingBody then do
          cv=self~eval(node[3],inner)
          if datatype(cv,"W") then cv=cv\=0
          else cv=self~truth(cv)
          if \cv then leave
        end
        r=self~execStmt(node[5],inner,target); target=""; pendingBody=0
        if r\==.nil then do
          if r[1]="break" then leave
          if r[1]\="continue" then do
            inner~close
            return r
          end
        end
        if node[4]\==.nil then self~eval(node[4],inner)
      end
      inner~close
    end
    when kind="return" then do
      if node[2]==.nil then return .array~of("return",.nil)
      v=self~eval(node[2],sc)
      if v~isA(.CStruct) then v=v~cloneValue
      return .array~of("return",v)
    end
    when kind="decl" then do
      /* v0.43: a plain automatic scalar with no initializer, array
         extent or const qualifier is exactly a scope define; the
         general declare (with its signal setup) handles the rest. */
      if node[4]==.nil & node[5]==.nil & node[6]=="auto" & node[8]==0 & left(node[2],7)\=="struct:" & left(node[2],6)\=="array:" & node[2]\=="__rexx_va_list" then sc~define(node[3],node[2])
      else self~declare(node,sc)
    end
    when kind="decls" then do
      do decl over node[2]
        r=self~execStmt(decl,sc)
        if r\==.nil then return r
      end
    end
    when kind="break" | kind="continue" then return .array~of(kind)
    when kind=="label" then do
      if target==node[2] then target=""
      return self~execStmt(node[3],sc,target)
    end
    when kind=="goto" then return .array~of("goto",node[2])
    when kind=="switch" then do
      numeric digits 40
      if target=="" then do
        v=.CNumbers~promote(self~eval(node[2],sc))
        typ=.CNumbers~type(v); value=.CNumbers~raw(v)
        seen=.table~new; fallback=""
        do arm over node[4]
          if arm[1]==.nil then fallback=arm[2]
          else do
            key=.CNumbers~raw(.CNumbers~convert(typ,arm[1]))
            if seen~hasIndex(key) then raise syntax 93.900 additional("TYPE: duplicate converted switch case")
            seen[key]=1
            if key==value then target=arm[2]
          end
        end
        if target=="" then target=fallback
        if target=="" then return .nil
      end
      r=self~execStmt(node[3],sc,target)
      if r\==.nil then do
        if r[1]=="break" then return .nil
        return r
      end
    end
    when kind="empty" | kind="typeDecl" then nop
    otherwise raise syntax 93.900 additional("INTERNAL: unknown statement")
  end
  return .nil
  forControl:
  if self~pendingControl\==.nil & left(condition("O")~message,9)=="$CONTROL$" then forScope~close
  raise propagate
::method declare private
  expose structs staticCells
  use strict arg node,sc
  /* A jump out of a statement expression in a static or file-scope
     initializer is not a jump at all in GCC: the initializer is not
     constant. Refuse by name instead of leaving the declaration. */
  signal on syntax name declControl
  t=node[2]
  if node[5]\==.nil then t="array"
  storage=node[6]
  if storage=="static" then do
    if staticCells~hasIndex(node[7]) then do
      sc~bind(node[3],staticCells[node[7]])
      return .nil
    end
    cell=.CCell~new(t,self); cell~label="static"||node[7]||":"||node[3]
    staticCells[node[7]]=cell; sc~bind(node[3],cell)
  end
  else cell=sc~define(node[3],t)
  if t="array" then do
    if node[5][1]=="inferArray" then do
      sz=self~inferAggregateExtent(node[5][2],node[5][3],sc)
    end
    else sz=self~integer(self~eval(node[5],sc))
    if sz<=0 | sz>10000 then raise syntax 93.900 additional("LIMIT_ARRAY: invalid or excessive size")
    cell~materialize(.CArray~new(sz,cell~label,node[2],structs,self))
    if node[4]\==.nil then do
      self~initializeArray(cell~value,node[4],sc)
    end
    else if storage\="auto" then cell~zero
  end
  else do
    if left(t,7)=="struct:" then cell~materialize(.CStruct~make(t,structs[substr(t,8)],structs,cell~label,self))
    if node[4]\==.nil then do
      if node[4][1]=="initlist" then self~initializeStruct(cell~value,node[4][2],sc)
      else cell~assign(self~eval(node[4],sc))
    end
    else if storage\="auto" then cell~zero
  end
  if node[8] then self~markConstDeep(cell)
  return
  declControl:
  if node[6]\="auto" & self~pendingControl\==.nil & left(condition("O")~message,9)=="$CONTROL$" then do
    self~pendingControl=.nil
    raise syntax 93.900 additional("GNU_STATEMENT_EXPRESSION: jump out of ({ .. }) in a static initializer")
  end
  raise propagate
::method markConstDeep
  use strict arg cell
  cell~isConst=1
  v=cell~value
  if v~isA(.CStruct) then do m over v~members~allItems; self~markConstDeep(m); end
  if v~isA(.CArray) then do m over v~cells; self~markConstDeep(m); end
::method labelIndex private
  use strict arg statements,target
  do j=1 to statements~items
    if self~hasLabel(statements[j],target) then return j
  end
  return 0
::method hasLabel private
  use strict arg node,target
  select
    when node[1]=="label" then return node[2]==target | self~hasLabel(node[3],target)
    when node[1]=="block" then return self~labelIndex(node[2],target)>0
    when node[1]=="if" then return self~hasLabel(node[3],target) | self~hasLabel(node[4],target)
    when wordpos(node[1],"while do")>0 then return self~hasLabel(node[3],target)
    when node[1]=="for" then return self~hasLabel(node[5],target)
    when node[1]=="switch" then return self~hasLabel(node[3],target)
    otherwise nop
  end
  return 0
::method checkBackward private
  use strict arg statements,lo,hi
  do i=lo to hi
    if wordpos(statements[i][1],"decl decls")>0 then raise syntax 93.900 additional("GOTO_UNSUPPORTED: backward transfer across declaration")
  end
::method skipDeclarations private
  use strict arg statements,lo,hi,sc
  do i=lo to hi
    node=statements[i]
    if node[1]=="decl" then self~skipDeclaration(node,sc)
    else if node[1]=="decls" then do
      do decl over node[2]; self~skipDeclaration(decl,sc); end
    end
  end
::method skipDeclaration private
  use strict arg decl,sc
  if decl[6]\=="auto" then raise syntax 93.900 additional("GOTO_UNSUPPORTED: transfer across static declaration")
  node=decl~copy; node[4]=.nil
  if node[5]\==.nil then do
    count=self~constInt(node[5],sc)
    if count==.nil then raise syntax 93.900 additional("GOTO_VLA: transfer into variable length array scope")
    if .CNumbers~raw(count)<1 | .CNumbers~raw(count)>10000 then raise syntax 93.900 additional("LIMIT_ARRAY: skipped array extent")
    node[5]=.array~of("num",.CNumbers~raw(count),node[9])
  end
  self~tick("goto:skipped-decl",sc,node[9])
  self~declare(node,sc)
::method inferAggregateExtent private
  use strict arg t,items,sc
  if self~positionalOnly(items) then do
    posn=.array~of(1); count=0
    do while posn[1]<=items~items
      prior=posn[1]; self~packRuntime(t,items,posn,sc); count+=1
      if prior=posn[1] then raise syntax 93.900 additional("DECL: empty aggregate initializer")
    end
    return count
  end
  cursor=0; extent=0
  do init over items
    if init[1]=="designIndex" then cursor=init[2]
    else if init[1]=="designMember" then raise syntax 93.900 additional("DECL: array initializer requires index designator")
    extent=max(extent,cursor+1); cursor+=1
  end
  return extent
::method positionalOnly private
  use strict arg items
  do init over items
    if wordpos(init[1],"designIndex designMember")>0 then return 0
  end
  return 1
::method packRuntime private
  expose structs
  use strict arg t,items,cursor,sc,whole=0
  node=items[cursor[1]]
  if \whole then do
    if node[1]=="initlist" then do; cursor[1]+=1; return node; end
    if left(t,7)=="struct:" then do
      if self~expressionType(node,sc)==t then do; cursor[1]+=1; return node; end
    end
    if left(t,6)=="array:" & node[1]=="wide" then do
      parse var t "array:" extent ":" et
      if et=="int" then do; cursor[1]+=1; return node; end
    end
    if left(t,6)=="array:" & node[1]=="string" then do
      parse var t "array:" extent ":" et
      if wordpos(et,"char schar uchar uplainchar")>0 then do; cursor[1]+=1; return node; end
    end
  end
  if left(t,7)=="struct:" then do
    out=.array~new
    do field over structs[substr(t,8)]
      if left(field[2],7)=="$bitpad" then iterate
      if cursor[1]>items~items then leave
      out~append(self~packRuntime(field[1],items,cursor,sc))
      if .CTypeLayout~isUnion(t) then leave
    end
    return .array~of("initlist",out)
  end
  if left(t,6)=="array:" then do
    parse var t "array:" extent ":" et
    out=.array~new
    do i=1 to extent
      if cursor[1]>items~items then leave
      out~append(self~packRuntime(et,items,cursor,sc))
    end
    return .array~of("initlist",out)
  end
  cursor[1]+=1
  return node
::method initializeArray
  use strict arg ar,initializers,sc
  t=ar~elementType
  if self~positionalOnly(initializers) & (left(t,7)=="struct:" | left(t,6)=="array:") then do
    posn=.array~of(1); packed=.array~new
    do while posn[1]<=initializers~items
      prior=posn[1]
      packed~append(self~packRuntime(t,initializers,posn,sc))
      if posn[1]=prior then raise syntax 93.900 additional("DECL: empty aggregate initializer")
    end
    initializers=packed
  end
  used=.table~new; cursor=1; plan=.array~new
  do init over initializers
    if init[1]=="designIndex" then do
      cursor=init[2]+1; init=init[3]
    end
    else if init[1]=="designMember" then raise syntax 93.900 additional("TYPE: array requires index designator")
    if cursor<1 | cursor>ar~cells~items then raise syntax 93.900 additional("DECL: too many initializers or array designator outside bounds")
    used[cursor]=1; plan~append(.array~of(cursor,init)); cursor+=1
  end
  do row over plan
    self~initializeMember(ar~at(row[1]-1),row[2],sc)
  end
  do i=1 to ar~cells~items
    if \used~hasIndex(i) then ar~at(i-1)~zero
  end
::method promotedInitializer private
  expose structs
  use strict arg typ,key,init
  path=.CTypeLayout~memberPath(typ,key,structs)
  if path==.nil then return .array~of(key,init)
  do j=path~items to 2 by -1
    init=.array~of("initlist",.array~of(.array~of("designMember",path[j][2],init)))
  end
  return .array~of(path[1][2],init)
::method initializeStruct
  use strict arg obj,initializers,sc
  fields=obj~fields
  if initializers~items>0 & self~positionalOnly(initializers) then do
    posn=.array~of(1)
    packed=self~packRuntime(obj~type,initializers,posn,sc,1)
    if posn[1]<=initializers~items then raise syntax 93.900 additional("DECL: too many struct initializers")
    initializers=packed[2]
  end
  if obj~isA(.CUnion) then do
    if initializers~items=0 then do; obj~zero; return; end
    /* Several designators may name members of one anonymous aggregate
       member; they merge into that member's initializer. */
    rows=.array~new; byName=.table~new
    do init over initializers
      name=fields[1][2]
      if init[1]=="designMember" then do; row=self~promotedInitializer(obj~type,init[2],init[3]); name=row[1]; init=row[2]; end
      else if init[1]=="designIndex" then raise syntax 93.900 additional("TYPE: union requires member designator")
      else if initializers~items>1 then raise syntax 93.900 additional("DECL: too many union initializers")
      if byName~hasIndex(name) then do
        prior=byName[name]
        if prior[2][1]=="initlist" & init[1]=="initlist" then do
          do item over init[2]; prior[2][2]~append(item); end
        end
        else prior[2]=init
      end
      else do
        row=.array~of(name,init); rows~append(row); byName[name]=row
      end
    end
    do row over rows
      c=obj~member(row[1]); self~initializeMember(c,row[2],sc)
      if c~isA(.CUnionMember) then c~zeroTail
    end
    return
  end
  used=.table~new; cursor=1; plan=.array~new
  do init over initializers
    if init[1]=="designMember" then do
      row=self~promotedInitializer(obj~type,init[2],init[3]); key=row[1]; init=row[2]; cursor=0
      do j=1 to fields~items
        if fields[j][2]==key then do; cursor=j; leave; end
      end
      if cursor=0 then raise syntax 93.900 additional("DECL: unknown initializer member" key)
    end
    else if init[1]=="designIndex" then raise syntax 93.900 additional("TYPE: struct requires member designator")
    if cursor>fields~items then raise syntax 93.900 additional("DECL: too many struct initializers")
    used[cursor]=1; plan~append(.array~of(cursor,init)); cursor+=1
  end
  do row over plan
    self~initializeMember(obj~member(fields[row[1]][2]),row[2],sc)
  end
  do i=1 to fields~items
    if \used~hasIndex(i) then obj~member(fields[i][2])~zero
  end
::method initializeMember
  expose structs
  use strict arg c,init,sc
  if c~value~isA(.CArray) then do
    ar=c~value; text=.nil; wide=.nil
    flexInit=0
    if ar~cells~items=0 & init[1]=="initlist" then flexInit=init[2]~items>0
    if flexInit then do
      /* GNU initialization of a flexible or zero-length member: the
         object carries the elements past sizeof the struct. */
      count=init[2]~items
      do item over init[2]
        if item[1]=="designIndex" then count=max(count,item[2]+1)
      end
      ar=.CArray~new(count,ar~label,ar~elementType,structs,self)
      c~materialize(ar)
    end
    if init[1]=="wide" then wide=init[2]
    else if init[1]=="initlist" then if init[2]~items=1 then if init[2][1][1]=="wide" then wide=init[2][1][2]
    if wide\==.nil & ar~elementType=="int" then do
      if words(wide)>ar~cells~items then raise syntax 93.900 additional("DECL: wide initializer exceeds array extent")
      do j=1 to ar~cells~items
        v=0; if j<=words(wide) then v=word(wide,j)
        ar~at(j-1)~assign(v)
      end
      return
    end
    if init[1]=="string" then text=init[2]
    else if init[1]=="initlist" then do
      if init[2]~items=1 then if init[2][1][1]=="string" then text=init[2][1][2]
    end
    if text\==.nil & wordpos(ar~elementType,"char schar uchar uplainchar")>0 then self~initializeStringArray(ar,text)
    else do
      if init[1]\=="initlist" then raise syntax 93.900 additional("TYPE: nested array requires explicit initializer braces")
      self~initializeArray(ar,init[2],sc)
    end
  end
  else if c~value~isA(.CStruct) & init[1]=="initlist" then self~initializeStruct(c~value,init[2],sc)
  else do
    do while init[1]=="initlist"
      if init[2]~items\=1 then raise syntax 93.900 additional("TYPE: scalar requires exactly one initializer")
      init=init[2][1]
    end
    if wordpos(init[1],"designIndex designMember")>0 then raise syntax 93.900 additional("TYPE: scalar initializer cannot have designator")
    c~assign(self~eval(init,sc))
  end
::method initializeStringArray private
  use strict arg ar,text
  if length(text)>ar~cells~items then raise syntax 93.900 additional("DECL: string initializer exceeds array extent")
  do i=1 to ar~cells~items
    v=0
    if i<=length(text) then v=c2d(substr(text,i,1))
    ar~at(i-1)~assign(v)
  end
::method compoundCell private
  expose structs
  use strict arg node,sc
  t=node[2]; key="$literal"||node[4]
  if sc~localHas(key) then c=sc~lookup(key)
  else do
    c=sc~define(key,t)
    if left(t,7)=="struct:" then c~materialize(.CStruct~make(t,structs[substr(t,8)],structs,c~label,self))
    if left(t,6)=="array:" then do
      parse var t "array:" extent ":" et
      c~materialize(.CArray~new(extent,c~label,et,structs,self))
    end
  end
  if left(t,7)=="struct:" then self~initializeStruct(c~value,node[3],sc)
  else if left(t,6)=="array:" then self~initializeMember(c,.array~of("initlist",node[3]),sc)
  else self~initializeMember(c,.array~of("initlist",node[3]),sc)
  return c
::method genericChoice private
  use strict arg node,sc
  t=self~expressionType(node[2],sc); fallback=.nil
  do row over node[3]
    if row[1]==t then return row[2]
    if row[1]=="$default" then fallback=row[2]
  end
  if fallback\==.nil then return fallback
  raise syntax 93.900 additional("GENERIC: no compatible association for" t)
::method lvalue
  use strict arg node,sc
  if node[1]=="generic" then return self~lvalue(self~genericChoice(node,sc),sc)
  if node[1]=="compound" then return self~compoundCell(node,sc)
  if node[1]="var" then return sc~lookup(node[2])
  if node[1]="index" then do
    p=self~eval(node[2],sc); i=self~integer(self~eval(node[3],sc))
    if \p~isA(.CPointer) then raise syntax 93.900 additional("TYPE: array or pointer required")
    /* v0.43: an in-bounds whole-allocation heap int, or a declared
       int array element, is the same cell shift/deref would return;
       anything else takes that path and faults exactly as before. */
    if p~view=="int" & p~region\==.nil then do
      region=p~region
      if region~heap then do
        if p~lower==.nil & region~alive then do
          off=p~offset+i*4
          if off>=0 & off+4<=region~cells~items & off//4=0 then return region~viewAt(off,"int")
        end
      end
      else if \region~isA(.CStackBytes) & region~elementType=="int" & region~alive then do
        idx=p~offset+i
        if idx>=0 & idx<region~cells~items then return region~cells[idx+1]
      end
    end
    return p~shift(i)~deref
  end
  if node[1]="member" then do
    if wordpos(node[2][1],"var member index compound stmtexpr")>0 | (node[2][1]=="unary" & node[2][2]=="*") then do
      cell=self~lvalue(node[2],sc); obj=cell~read
      if \obj~isA(.CStruct) then raise syntax 93.900 additional("TYPE: struct required")
      m=obj~member(node[3])
      if cell~isA(.CConstView) then return .CConstView~new(m)
      if cell~isA(.CCell) then if cell~isConst then return .CConstView~new(m)
      return m
    end
    obj=self~eval(node[2],sc)
    if \obj~isA(.CStruct) then raise syntax 93.900 additional("TYPE: struct required")
    return obj~member(node[3])
  end
  if node[1]=="unary" then do
    if node[2]=="*" then do
      p=self~eval(node[3],sc)
      if \p~isA(.CPointer) then raise syntax 93.900 additional("TYPE: dereference requires pointer")
      return p~deref
    end
  end
  if node[1]=="stmtexpr" then return self~stmtExpr(node,sc,1)
  raise syntax 93.900 additional("TYPE: lvalue required")
/* Type-only expression inspection: never evaluate, tick, read a cell,
   invoke a dummy, or modify storage in an unselected operand. */
::method pointerType
  use strict arg t
  if t=="int" then return "ptr"
  return "ptr:"||t
::method pointee
  use strict arg t
  if t=="ptr" then return "int"
  if left(t,4)=="ptr:" then return substr(t,5)
  raise syntax 93.900 additional("TYPE: pointer type required")
::method isPointerType
  use strict arg t
  return t=="ptr" | left(t,4)=="ptr:"
::method isIntegerType
  use strict arg t
  return wordpos(t,"bool char schar uchar uplainchar short ushort int uint long ulong long32 ulong32 llong ullong")>0
::method decayType
  use strict arg t
  if left(t,6)=="array:" then do
    parse var t "array:" extent ":" element
    return self~pointerType(element)
  end
  if left(t,3)=="fn:" then return self~pointerType(t)
  return t
::method callType
  use strict arg t
  t=self~pointee(t)
  if left(t,3)\=="fn:" then raise syntax 93.900 additional("TYPE: call requires a function pointer")
  depth=0
  do i=length(t) to 4 by -1
    ch=substr(t,i,1)
    if ch==")" then depth+=1
    if ch=="(" then do
      depth-=1
      if depth=0 then return substr(t,4,i-4)
    end
  end
  raise syntax 93.900 additional("TYPE: invalid function signature")
::method builtinReturnType
  expose funcs dummies
  use strict arg n
  if funcs~hasIndex(n) then return funcs[n][1]
  mt=.CFloat~mathType(n); if mt\=="" then return mt
  if wordpos(n,"abs labs llabs memcmp strncmp strspn strcspn")>0 then return self~libraryReturnType(n)
  if wordpos(n,"malloc calloc realloc memcpy memmove memset")>0 then return "ptr:void"
  if wordpos(n,"strcpy strcat strncpy strchr strrchr strstr strdup gets fgets")>0 then return "ptr:"||self~plainCharType
  if wordpos(n,"__rexx_stdin __rexx_stdout fopen")>0 then return "ptr:void"
  if n=="fread" | n=="fwrite" then return self~sizeType
  if n=="ftell" | n=="time" | n=="clock" then return self~longType
  if n=="difftime" then return "double"
  if n=="gmtime" | n=="localtime" then return "ptr:struct:tm"
  if n=="mktime" then return self~longType
  if n=="asctime" | n=="ctime" then return "ptr:"||self~plainCharType
  if n=="strftime" then return self~sizeType
  if wordpos(n,"strtol atol")>0 then return self~longType
  if n=="strtoul" then return "u"||self~longType
  if wordpos(n,"strtoll atoll")>0 then return "llong"
  if n=="strtof" then return "float"
  if n=="strtod" | n=="atof" then return "double"
  if n=="strtold" then return "ldouble"
  if n=="strtoull" then return "ullong"
  if n=="strlen" then return self~sizeType
  if n=="bsearch" then return "ptr:void"
  if n=="qsort" then return "void"
  if n=="free" | n=="clearerr" | n=="rewind" then return "void"
  if wordpos(n,"isalnum isalpha isblank iscntrl isdigit isgraph islower isprint ispunct isspace isupper isxdigit tolower toupper")>0 then return "int"
  if wordpos(n,"printf fprintf sprintf snprintf puts getchar putchar strcmp scanf sscanf system atoi fgetc getc feof ferror fclose fseek fflush")>0 | dummies~hasIndex(n) then return "int"
  raise syntax 93.900 additional("TYPE: no declared result type for" n)
::method isBitfieldExpr private
  expose structs
  use strict arg node,sc
  if node[1]=="generic" then return self~isBitfieldExpr(self~genericChoice(node,sc),sc)
  if node[1]\=="member" then return 0
  t=self~expressionType(node[2],sc,0)
  path=.CTypeLayout~memberPath(t,node[3],structs)
  if path==.nil then return 0
  return path[path~items]~items>=3
::method expressionType
  expose constants funcs structs
  use strict arg node,sc,decay=1
  select
    when node[1]=="generic" then t=self~expressionType(self~genericChoice(node,sc),sc,decay)
    when node[1]=="stmtexpr" then do
      /* v0.41: the type of ({ .. }) that declares names. A type-only
         scope carries the declarations of its top level, which are the
         ones its last expression can name; nothing is evaluated. */
      statements=node[2][2]; t="void"
      last=self~stmtExprLast(statements)
      if last[2]\==.nil then do
        inner=.CScope~new(sc,"$type",.nil)
        do st over statements
          if st[1]=="decl" then self~typeDeclare(st,inner)
          else if st[1]=="decls" then do decl over st[2]; self~typeDeclare(decl,inner); end
        end
        t=self~expressionType(last[2],inner,decay)
      end
    end
    when node[1]=="num" then t=.CNumbers~type(.CNumbers~literal(node[2],self~longType,self~dialect~early))
    when node[1]=="enumValue" then t="int"
    when node[1]=="va_arg" then t=node[3]
    when node[1]=="va_op" then t="void"
    when node[1]=="wide" then t="array:"||(words(node[2])+1)||":int"
    when node[1]=="string" then t="array:"||(length(node[2])+1)||":"||self~plainCharType
    when node[1]=="cast" | node[1]=="compound" then t=node[2]
    when wordpos(node[1],"sizeofType sizeofVar sizeofExpr alignofType")>0 then t=self~sizeType
    when node[1]=="var" then do
      n=node[2]
      if sc~has(n) then do
        c=sc~lookup(n); t=c~type
        if t=="array" then do
          ar=c~value; t="array:"||ar~cells~items||":"||ar~elementType
        end
        if c~isA(.CCell) then if c~isConst & \decay then t="const:"||t
      end
      else if constants~hasIndex(n) then t="int"
      else if funcs~hasIndex(n) then t=self~functionAddress(n)~view
      else raise syntax 93.900 additional("NAME: undeclared" n)
    end
    when node[1]=="index" then do
      a=self~expressionType(node[2],sc); b=self~expressionType(node[3],sc)
      if self~isPointerType(a) then t=self~pointee(a)
      else if self~isPointerType(b) then t=self~pointee(b)
      else raise syntax 93.900 additional("TYPE: array or pointer required")
    end
    when node[1]=="member" then do
      a=self~expressionType(node[2],sc,0); aConst=0
      if left(a,6)=="const:" then do; aConst=1; a=substr(a,7); end
      if left(a,7)\=="struct:" then raise syntax 93.900 additional("TYPE: struct required")
      if structs[substr(a,8)]==.nil then raise syntax 93.900 additional("TYPE: incomplete struct")
      path=.CTypeLayout~memberPath(a,node[3],structs)
      if path==.nil then raise syntax 93.900 additional("NAME: absent member" node[3])
      member=path[path~items]; t=member[1]
      if member~items>=3 & t=="uint" then if member[3]<32 then t="int"
      if aConst then t="const:"||t
    end
    when node[1]=="comma" then t=self~expressionType(node[3],sc)
    when node[1]=="ternary" then t=self~conditionalType(node[3],node[4],sc)
    when node[1]=="post" then t=self~expressionType(node[3],sc)
    when node[1]=="call" then do
      if sc~has(node[2]) then t=self~callType(self~expressionType(.array~of("var",node[2]),sc))
      else t=self~builtinReturnType(node[2])
    end
    when node[1]=="indirect" then t=self~callType(self~expressionType(node[2],sc))
    when node[1]=="unary" then do
      op=node[2]
      if op=="&" then do
        if self~isBitfieldExpr(node[3],sc) then raise syntax 93.900 additional("BITFIELD: address of bitfield")
        t=self~pointerType(self~expressionType(node[3],sc,0))
      end
      else if op=="*" then t=self~pointee(self~expressionType(node[3],sc))
      else if op=="!" then t="int"
      else do
        t=self~expressionType(node[3],sc)
        if wordpos(op,"+ - ~")>0 then t=.CNumbers~promoteType(t)
      end
    end
    when node[1]=="binary" then do
      op=node[2]
      if wordpos(op,"== != < > <= >= && ||")>0 then t="int"
      else if wordpos(op,"= += -= *= /= %= <<= >>= &= |= ^=")>0 then t=self~expressionType(node[3],sc,0)
      else do
        a=self~expressionType(node[3],sc); b=self~expressionType(node[4],sc)
        if op=="-" & self~isPointerType(a) & self~isPointerType(b) then t=self~ptrdiffType
        else if wordpos(op,"+ -")>0 & self~isPointerType(a) then t=a
        else if op=="+" & self~isPointerType(b) then t=b
        else if op=="<<" | op==">>" then t=.CNumbers~promoteType(a)
        else t=.CNumbers~commonTypes(a,b)
      end
    end
    otherwise raise syntax 93.900 additional("TYPE: unsupported expression type" node[1])
  end
  if decay then return self~decayType(.CTypeLayout~unqual(t))
  return t
::method constInt
  expose constants
  use strict arg node,sc
  signal on syntax name unknown
  select
    when node[1]=="num" then return .CNumbers~literal(node[2],self~longType,self~dialect~early)
    when node[1]=="enumValue" then return node[2]
    when node[1]=="sizeofType" then return .CNumbers~convert(self~sizeType,self~layout(node[2])[1])
    when node[1]=="alignofType" then return .CNumbers~convert(self~sizeType,self~layout(node[2])[2])
    when node[1]=="var" then do
      if \sc~has(node[2]) & constants~hasIndex(node[2]) then return constants[node[2]]
    end
    when node[1]=="cast" then do
      if self~isIntegerType(node[2]) then do
        v=self~constInt(node[3],sc)
        if v\==.nil then return .CNumbers~convert(node[2],v)
      end
    end
    when node[1]=="unary" then do
      if wordpos(node[2],"+ - ~ !")>0 then do
        v=self~constInt(node[3],sc)
        if v\==.nil then do
          if node[2]=="!" then return .CNumbers~raw(v)==0
          return .CNumbers~unary(node[2],v)
        end
      end
    end
    when node[1]=="ternary" then do
      c=self~constInt(node[2],sc); a=self~constInt(node[3],sc); b=self~constInt(node[4],sc)
      if c\==.nil & a\==.nil & b\==.nil then do
        typ=.CNumbers~common(a,b)
        if .CNumbers~raw(c)\=0 then return .CNumbers~convert(typ,a)
        return .CNumbers~convert(typ,b)
      end
    end
    when node[1]=="binary" then do
      if wordpos(node[2],"&& ||")>0 then do
        a=self~constInt(node[3],sc); b=self~constInt(node[4],sc)
        if a\==.nil & b\==.nil then do
          if node[2]=="&&" then return (.CNumbers~raw(a)\=0) & (.CNumbers~raw(b)\=0)
          return (.CNumbers~raw(a)\=0) | (.CNumbers~raw(b)\=0)
        end
      end
      if wordpos(node[2],"+ - * / % << >> & | ^ == != < > <= >=")>0 then do
        a=self~constInt(node[3],sc); b=self~constInt(node[4],sc)
        if a\==.nil & b\==.nil then return .CNumbers~binary(node[2],a,b)
      end
    end
    otherwise nop
  end
unknown:
  return .nil
::method isNullConstant
  use strict arg node,sc
  v=self~constInt(node,sc)
  if v==.nil then return 0
  if v~isA(.CFloat) then return 0
  return .CNumbers~raw(v)==0
::method conditionalType
  use strict arg yes,no,sc
  a=self~expressionType(yes,sc); b=self~expressionType(no,sc)
  if (self~isIntegerType(a) | .CFloat~isType(a)) & (self~isIntegerType(b) | .CFloat~isType(b)) then return .CNumbers~commonTypes(a,b)
  if a==b & (self~isPointerType(a) | left(a,7)=="struct:" | a=="void") then return a
  if self~isPointerType(a) & self~isIntegerType(b) then do
    if self~isNullConstant(no,sc) then return a
  end
  if self~isPointerType(b) & self~isIntegerType(a) then do
    if self~isNullConstant(yes,sc) then return b
  end
  if self~isPointerType(a) & self~isPointerType(b) then do
    aa=self~pointee(a); bb=self~pointee(b)
    ab=.CTypeLayout~unqual(aa); ba=.CTypeLayout~unqual(bb)
    if left(ab,3)\=="fn:" & left(ba,3)\=="fn:" then do
      et=""
      if ab==ba then et=ab
      else if ab=="void" | ba=="void" then et="void"
      if et\=="" then do
        if left(aa,6)=="const:" | left(bb,6)=="const:" then et="const:"||et
        return self~pointerType(et)
      end
    end
  end
  /* v0.36, GNU flavour: one side void and the other not; the whole has type void. */
  if (a=="void" | b=="void") & self~dialect~extension("void-conditional") then return "void"
  raise syntax 93.900 additional("TYPE: incompatible conditional operand types" a b)
::method stmtExprLast private
  /* The value statement of ({ .. }): its last statement, through any
     labels on it, when that is an expression statement. Returns
     [index, expression or .nil, label names]. */
  use strict arg statements
  labels=.array~new
  if statements~items=0 then return .array~of(0,.nil,labels)
  st=statements[statements~items]
  do while st[1]=="label"
    labels~append(st[2]); st=st[3]
  end
  if st[1]=="expr" then return .array~of(statements~items,st[2],labels)
  return .array~of(0,.nil,labels)
::method typeDeclare private
  use strict arg decl,inner
  t=decl[2]
  if decl[5]\==.nil then do
    if decl[5][1]=="inferArray" then extent=self~inferAggregateExtent(decl[5][2],decl[5][3],inner)
    else do
      count=self~constInt(decl[5],inner)
      if count==.nil then raise syntax 93.900 additional("GNU_STATEMENT_EXPRESSION: the type of ({ .. }) declaring a variable length array is not modeled here")
      extent=.CNumbers~raw(count)
    end
    if extent<1 | extent>10000 then raise syntax 93.900 additional("LIMIT_ARRAY: invalid or excessive size")
    t="array:"||extent||":"||t
  end
  cell=inner~define(decl[3],t)
  if decl[8] then cell~isConst=1
::method stmtExpr private
  /* v0.41, GNU flavour: ({ .. }). Its value is the value of its last
     statement when that is an expression (through labels on it);
     otherwise it has none. Statements run in their own scope, with goto
     routing inside it as in any block. A jump out of it -- return, break,
     continue, or goto to a label outside -- closes the scope, stores the
     control row and raises the marker condition; exec turns it back into
     the row at the nearest statement boundary, so the rest of the
     enclosing expression is not evaluated and side effects before the
     jump stand in order.
     As an lvalue GCC keeps only the form with nothing but empty
     statements before the last expression; any other form is refused
     before its body runs, as GCC rejects it. */
  use strict arg node,sc,wantLvalue
  statements=node[2][2]; last=self~stmtExprLast(statements)
  if wantLvalue then do
    if last[2]==.nil | last[3]~items>0 then raise syntax 93.900 additional("TYPE: lvalue required")
    do i=1 to statements~items-1
      if statements[i][1]\="empty" then raise syntax 93.900 additional("TYPE: lvalue required")
    end
  end
  discarded=self~discardedStmtExpr==node; self~discardedStmtExpr=.nil
  inner=self~scope(sc); value=.nil; i=1; target=""
  do while i<=statements~items
    if i=last[1] & (target=="" | last[3]~hasItem(target)) then do
      if wantLvalue then do
        cell=self~lvalue(last[2],inner)
        if left(cell~label,length(inner~label)+1)==inner~label||":" then do
          inner~close
          raise syntax 93.900 additional("TYPE: lvalue required")
        end
        inner~close
        return cell
      end
      if discarded & wordpos(last[2][1],"call indirect")>0 then self~discardedCall=last[2]
      value=self~eval(last[2],inner)
      leave
    end
    r=self~exec(statements[i],inner,target); target=""
    if r\==.nil then do
      if r[1]=="goto" then do
        j=self~labelIndex(statements,r[2])
        if j>0 then do
          if j>i then self~skipDeclarations(statements,i+1,j-1,inner)
          else if j<i then self~checkBackward(statements,j,i-1)
          target=r[2]; i=j; iterate
        end
      end
      inner~close
      self~pendingControl=r
      raise syntax 93.900 additional("$CONTROL$: jump out of statement expression")
    end
    i+=1
  end
  if value~isA(.CStruct) then value=value~cloneValue
  inner~close
  return value
/* v0.43: index evaluation with the identical tick, operand order,
   rows and faults. A whole-allocation heap int reads through the
   heap fast path without building shift/deref view objects; a
   declared int array element reads its cell directly. Everything
   else falls back to shift/deref/read with the already-evaluated
   base and index, so no operand is evaluated twice. */
::method evalIndex private
  expose tickPlain steps stepLimit
  use strict arg node,sc,ticked=0
  numeric digits 30
  if ticked then nop
  else if tickPlain then do
    steps+=1
    if steps>stepLimit then raise syntax 93.900 additional("LIMIT_STEPS: execution budget exhausted")
  end
  else self~tick("expr:index",sc,0)
  p=self~eval(node[2],sc); i=self~integer(self~eval(node[3],sc))
  if \p~isA(.CPointer) then raise syntax 93.900 additional("TYPE: array or pointer required")
  if p~view=="int" & p~region\==.nil then do
    region=p~region
    if region~heap then do
      if p~lower==.nil & region~alive then do
        off=p~offset+i*4
        if off>=0 & off+4<=region~cells~items & off//4=0 then return region~readValue(off,"int")
      end
    end
    else if \region~isA(.CStackBytes) & region~elementType=="int" & region~alive then do
      idx=p~offset+i
      if idx>=0 & idx<region~cells~items then return region~cells[idx+1]~read
    end
  end
  lv=p~shift(i)~deref
  v=lv~read
  if v~isA(.CHeapArray) then return v~decay
  if v~isA(.CArray) then do
    pp=.CPointer~new(.nil,v,0)
    if lv~isA(.CConstView) then return pp~asType("const:"||v~elementType)
    if lv~isA(.CCell) then if lv~isConst then return pp~asType("const:"||v~elementType)
    return pp
  end
  return v
::method eval
  expose constants auditCount funcs tickPlain steps stepLimit depth activeScopes lastLine currentKind currentDepth auditLastWrite literalCache
  use strict arg node,sc
  numeric digits 30
  kind=node[1]; line=0
  if kind=="binary" | kind=="call" | kind=="indirect" then line=node[5]
  else if kind\=="var" & kind\=="post" & kind\=="unary" & kind\=="index" & kind\=="member" then do
    tail=node[node~items]
    if tail~isA(.string) then do
      if datatype(tail,"W") then line=tail
    end
  end
  if tickPlain then do
    steps+=1
    if line>0 then lastLine=line
    if steps>stepLimit then raise syntax 93.900 additional("LIMIT_STEPS: execution budget exhausted")
  end
  else self~tick("expr:"||kind,sc,line)
  select
    when kind="binary" then do
      op=node[2]
      if op="=" then do
        c=.nil
        if node[3][1]=="var" then do
          vn=node[3]
          if vn[3]==sc then c=vn[4]
          else do
            c=sc~lookupOrNil(vn[2])
            if c\==.nil then do
              vn[3]=sc; vn[4]=c
            end
          end
        end
        if c==.nil then c=self~lvalue(node[3],sc)
        v=self~eval(node[4],sc)
        if line>0 then lastLine=line
        return c~assign(v)
      end
      if wordpos(op,"+= -= *= /= %= <<= >>= &= |= ^=")>0 then do
        c=.nil
        if node[3][1]=="var" then do
          vn=node[3]
          if vn[3]==sc then c=vn[4]
          else do
            c=sc~lookupOrNil(vn[2])
            if c\==.nil then do
              vn[3]=sc; vn[4]=c
            end
          end
        end
        if c==.nil then c=self~lvalue(node[3],sc)
        a=c~read; b=self~eval(node[4],sc)
        if line>0 then lastLine=line
        if datatype(a,"W") & datatype(b,"W") & ((c~isA(.CCell) | c~isA(.CHeapCell)) & c~type=="int") & wordpos(op,"+= -= *= /= %=")>0 then do
          select
            when op=="+=" then r=a+b
            when op=="-=" then r=a-b
            when op=="*=" then r=a*b
            otherwise do
              if b=0 then raise syntax 93.900 additional("UB_DIV_ZERO: division by zero")
              r=trunc(a/b)
              if r>2147483647 | r< -2147483648 then raise syntax 93.900 additional("UB_OVERFLOW: signed int range")
              if op=="%=" then r=a-r*b
            end
          end
          if r>2147483647 | r< -2147483648 then raise syntax 93.900 additional("UB_OVERFLOW: signed int range")
          return c~assign(r)
        end
        return c~assign(self~binary(left(op,length(op)-1),a,b))
      end
      start=auditCount+1
      /* v0.42: var/num operands evaluated inline, with the same tick,
         read event and literal value the eval call would produce. */
      vn=node[3]
      if vn[1]=="var" then do
        cell=.nil
        if vn[3]==sc then cell=vn[4]
        else do
          cell=sc~lookupOrNil(vn[2])
          if cell\==.nil then do
            if left(cell~type,5)=="array" then cell=.nil
            else do; vn[3]=sc; vn[4]=cell; end
          end
        end
        if cell==.nil then a=self~eval(vn,sc)
        else do
          if tickPlain then do
            steps+=1
            if steps>stepLimit then raise syntax 93.900 additional("LIMIT_STEPS: execution budget exhausted")
          end
          else self~tick("expr:var",sc,0)
          a=cell~read
        end
      end
      else if vn[1]=="num" then do
        if tickPlain then do
          steps+=1
          if datatype(vn[2],"W") & vn[2]>0 then lastLine=vn[2]
          if steps>stepLimit then raise syntax 93.900 additional("LIMIT_STEPS: execution budget exhausted")
        end
        else do
          nline=0; if datatype(vn[2],"W") then nline=vn[2]
          self~tick("expr:num",sc,nline)
        end
        a=literalCache~at(vn[2])
        if a==.nil then do
          a=.CNumbers~literal(vn[2],self~longType,self~dialect~early)
          literalCache[vn[2]]=a
        end
      end
      else if vn[1]=="index" then a=self~evalIndex(vn,sc)
      else a=self~eval(vn,sc)
      mid=auditCount
      if op="&&" then do
        if \self~truth(a) then return .CNumbers~mark(0,.CNumbers~taintOf(a))
        b=self~eval(node[4],sc)
        return .CNumbers~mark(self~truth(b),.CNumbers~joinTaint(.CNumbers~taintOf(a),.CNumbers~taintOf(b)))
      end
      if op="||" then do
        if self~truth(a) then return .CNumbers~mark(1,.CNumbers~taintOf(a))
        b=self~eval(node[4],sc)
        return .CNumbers~mark(self~truth(b),.CNumbers~joinTaint(.CNumbers~taintOf(a),.CNumbers~taintOf(b)))
      end
      wn=node[4]
      if wn[1]=="var" then do
        cellb=.nil
        if wn[3]==sc then cellb=wn[4]
        else do
          cellb=sc~lookupOrNil(wn[2])
          if cellb\==.nil then do
            if left(cellb~type,5)=="array" then cellb=.nil
            else do; wn[3]=sc; wn[4]=cellb; end
          end
        end
        if cellb==.nil then b=self~eval(wn,sc)
        else do
          if tickPlain then do
            steps+=1
            if steps>stepLimit then raise syntax 93.900 additional("LIMIT_STEPS: execution budget exhausted")
          end
          else self~tick("expr:var",sc,0)
          b=cellb~read
        end
      end
      else if wn[1]=="num" then do
        if tickPlain then do
          steps+=1
          if datatype(wn[2],"W") & wn[2]>0 then lastLine=wn[2]
          if steps>stepLimit then raise syntax 93.900 additional("LIMIT_STEPS: execution budget exhausted")
        end
        else do
          nline=0; if datatype(wn[2],"W") then nline=wn[2]
          self~tick("expr:num",sc,nline)
        end
        b=literalCache~at(wn[2])
        if b==.nil then do
          b=.CNumbers~literal(wn[2],self~longType,self~dialect~early)
          literalCache[wn[2]]=b
        end
      end
      else if wn[1]=="index" then b=self~evalIndex(wn,sc)
      else b=self~eval(wn,sc)
      if line>0 then lastLine=line
      /* v0.42: no WRITE since the left operand began means no unsequenced
         conflict is possible; checkEffects would scan and find none. */
      if auditLastWrite>=start then self~checkEffects(start,mid,auditCount)
      /* Plain untainted int operands, the CNumbers fast path inlined. */
      if datatype(a,"W") & datatype(b,"W") then do
        select
          when op=="+" then r=a+b
          when op=="*" then r=a*b
          when op=="<" then return a<b
          when op==">=" then return a>=b
          when op=="<=" then return a<=b
          when op=="==" then return a=b
          when op=="&" & (a=0 | a=1) & (b=0 | b=1) then return a&b
          when op=="-" then r=a-b
          when op=="%" then do
            if b=0 then raise syntax 93.900 additional("UB_DIV_ZERO: division by zero")
            r=trunc(a/b)
            if r>2147483647 | r< -2147483648 then raise syntax 93.900 additional("UB_OVERFLOW: signed int range")
            return a-r*b
          end
          when op=="!=" then return a\=b
          when op==">" then return a>b
          when op=="/" then do
            if b=0 then raise syntax 93.900 additional("UB_DIV_ZERO: division by zero")
            r=trunc(a/b)
          end
          when (op=="|" | op=="^") & (a=0 | a=1) & (b=0 | b=1) then do
            if op=="|" then return a|b
            return a\=b
          end
          otherwise r=.nil
        end
        if r\==.nil then do
          if r>2147483647 | r< -2147483648 then raise syntax 93.900 additional("UB_OVERFLOW: signed int range")
          return r
        end
      end
      return self~binary(op,a,b)
    end
    when kind="post" then do
      c=.nil
      if node[3][1]=="var" then do
        vn=node[3]
        if vn[3]==sc then c=vn[4]
        else do
          c=sc~lookupOrNil(vn[2])
          if c\==.nil then do
            vn[3]=sc; vn[4]=c
          end
        end
      end
      if c==.nil then c=self~lvalue(node[3],sc)
      old=c~read
      delta=1
      if node[2]="--" then delta=-1
      if line>0 then lastLine=line
      if datatype(old,"W") & ((c~isA(.CCell) | c~isA(.CHeapCell)) & c~type=="int") then do
        nv=old+delta
        if nv>2147483647 | nv< -2147483648 then raise syntax 93.900 additional("UB_OVERFLOW: signed int range")
        c~assign(nv)
      end
      else c~assign(self~binary("+",old,delta))
      return old
    end
    when kind="var" then do
      /* v0.42: the resolved cell cached on the node, keyed by the
         exact scope object; a different scope (recursion, a fresh
         block) misses and resolves again. */
      if node[3]==sc then lv=node[4]
      else do
        lv=sc~lookupOrNil(node[2])
        if lv\==.nil then do
          node[3]=sc; node[4]=lv
        end
      end
      if lv==.nil then do
        if constants~hasIndex(node[2]) then return constants[node[2]]
        if funcs~hasIndex(node[2]) then return self~functionAddress(node[2])
        lv=self~lvalue(node,sc)
      end
      v=lv~read
      if datatype(v,"W") then return v
      if v~isA(.CHeapArray) then return v~decay
      if v~isA(.CArray) then do
        pp=.CPointer~new(.nil,v,0)
        if lv~isA(.CConstView) then return pp~asType("const:"||v~elementType)
        if lv~isA(.CCell) then if lv~isConst then return pp~asType("const:"||v~elementType)
        return pp
      end
      return v
    end
    when kind="index" then return self~evalIndex(node,sc,1)
    when kind="member" | kind=="compound" then do
      lv=self~lvalue(node,sc)
      v=lv~read
      if datatype(v,"W") then return v
      if v~isA(.CHeapArray) then return v~decay
      if v~isA(.CArray) then do
        pp=.CPointer~new(.nil,v,0)
        if lv~isA(.CConstView) then return pp~asType("const:"||v~elementType)
        if lv~isA(.CCell) then if lv~isConst then return pp~asType("const:"||v~elementType)
        return pp
      end
      return v
    end
    when kind="num" then do
      /* v0.42: literal values are immutable; parse each spelling once. */
      lv=literalCache~at(node[2]); if lv\==.nil then return lv
      lv=.CNumbers~literal(node[2],self~longType,self~dialect~early)
      literalCache[node[2]]=lv
      return lv
    end
    when kind=="call" | kind=="indirect" then do
      a=.array~new; start=auditCount+1
      fp=.nil; indirect=0; calleeEvent=0
      if node[1]=="indirect" then do
        indirect=1; fp=self~eval(node[2],sc)
      end
      else do
        /* v0.43: callee resolution cached on the call node, keyed by
           the exact scope object, as variable cells are. */
        if node[7]==sc then calleeCell=node[8]
        else do
          calleeCell=sc~lookupOrNil(node[2])
          node[7]=sc
          if calleeCell==.nil then node[8]=0
          else node[8]=calleeCell
        end
        if calleeCell\==.nil & calleeCell\==0 then do
          indirect=1; fp=calleeCell~read
        end
      end
      if indirect & fp~isA(.CPointer) & auditCount>=start then do
        last=self~auditRow(auditCount)
        if last[3]=="READ" & last[8]==fp~describe then calleeEvent=last[1]
      end
      do e over node[3]
        mid=auditCount
        a~append(self~eval(e,sc))
        if auditLastWrite>=start then self~checkEffects(start,mid,auditCount)
      end
      if line>0 then lastLine=line
      self~valueUnused=self~discardedCall==node; self~discardedCall=.nil
      if indirect then return self~invokePointer(fp,a,calleeEvent,node[4])
      return self~invoke(node[2],a,node[4])
    end
    when kind="unary" then do
      op=node[2]
      if op="&" then do
        if node[3][1]=="var" then do
          n=node[3][2]
          if \sc~has(n) & funcs~hasIndex(n) then return self~functionAddress(n)
        end
        if node[3][1]=="unary" & node[3][2]=="*" then return self~eval(node[3][3],sc)
        if node[3][1]=="index" then do
          p=self~eval(node[3][2],sc)
          if \p~isA(.CPointer) then raise syntax 93.900 additional("TYPE: array or pointer required")
          return p~shift(self~integer(self~eval(node[3][3],sc)))
        end
        cell=self~lvalue(node[3],sc)
        if cell~isA(.CBitField) then raise syntax 93.900 additional("BITFIELD: address of bitfield")
        if cell~type=="__rexx_va_list" then raise syntax 93.900 additional("VA_LIST: opaque cursor address unsupported")
        if cell~type=="array" then do
          /* v0.40: &array is a pointer to the whole array, int (*)[3]. */
          ar=cell~value; view="array:"||ar~cells~items||":"||ar~elementType
          if cell~isA(.CCell) then if cell~isConst then view="const:"||view
          return .CPointer~new(cell,.nil,0,view)
        end
        if cell~isA(.CConstView) then return .CPointer~new(cell~backing)~asType("const:"||cell~type)
        p=.CPointer~new(cell)
        if cell~isA(.CCell) then if cell~isConst then do
          if cell~type=="ptr" | left(cell~type,4)=="ptr:" then raise syntax 93.900 additional("TYPE_CONST: address of const pointer object not modeled")
          return p~asType("const:"||cell~type)
        end
        return p
      end
      if op="++" | op="--" then do
        c=.nil
        if node[3][1]=="var" then do
          vn=node[3]
          if vn[3]==sc then c=vn[4]
          else do
            c=sc~lookupOrNil(vn[2])
            if c\==.nil then do
              vn[3]=sc; vn[4]=c
            end
          end
        end
        if c==.nil then c=self~lvalue(node[3],sc)
        delta=1
        if op="--" then delta=-1
        if line>0 then lastLine=line
        old=c~read
        if datatype(old,"W") & ((c~isA(.CCell) | c~isA(.CHeapCell)) & c~type=="int") then do
          nv=old+delta
          if nv>2147483647 | nv< -2147483648 then raise syntax 93.900 additional("UB_OVERFLOW: signed int range")
          return c~assign(nv)
        end
        return c~assign(self~binary("+",old,delta))
      end
      if op="*" then do
        fp=self~eval(node[3],sc)
        if fp~isA(.CFunctionPointer) then return fp
        if \fp~isA(.CPointer) then raise syntax 93.900 additional("TYPE: dereference requires pointer")
        v=fp~deref~read
        if v~isA(.CHeapArray) then return v~decay
      if v~isA(.CArray) then return .CPointer~new(.nil,v,0)
        return v
      end
      v=self~eval(node[3],sc)
      if op="!" then return .CNumbers~mark(\self~truth(v),.CNumbers~taintOf(v))
      return .CNumbers~unary(op,v)
    end
    when kind=="comma" then do
      if node[2][1]=="stmtexpr" then self~discardedStmtExpr=node[2]
      self~eval(node[2],sc)
      return self~eval(node[3],sc)
    end
    when kind="ternary" then do
      typ=self~conditionalType(node[3],node[4],sc)
      if self~truth(self~eval(node[2],sc)) then v=self~eval(node[3],sc)
      else v=self~eval(node[4],sc)
      if self~isIntegerType(typ) | .CFloat~isType(typ) then return .CNumbers~convert(typ,v)
      if self~isPointerType(typ) then return .CCell~new(typ)~assign(v)
      return v
    end
    when kind=="cast" then do
      if node[2]=="void" & node[3][1]=="stmtexpr" then self~discardedStmtExpr=node[3]
      v=self~eval(node[3],sc)
      if node[2]=="void" then return .nil
      if left(node[2],3)=="fn:" then raise syntax 93.900 additional("TYPE: cast to a function type is not modeled")
      if (left(node[2],4)=="ptr:" | node[2]=="ptr") & \v~isA(.CPointer) & \v~isA(.CFloat) then do
        /* Explicit integer-to-pointer cast: implementation-defined
           address, no modelled object behind it (00214). */
        addr=.CNumbers~raw(v)
        if addr=0 then return .CCell~new(node[2])~assign(v,1)
        unit=1; pointee="int"
        if left(node[2],4)=="ptr:" then pointee=substr(node[2],5)
        if pointee\="void" & left(pointee,3)\="fn:" then unit=self~layout(pointee)[1]
        return .CIntPointer~new(addr,pointee,unit)
      end
      if v~isA(.CIntPointer) & self~isIntegerType(node[2]) then return .CNumbers~convert(node[2],v~address)
      return .CCell~new(node[2])~assign(v,1)
    end
    when kind="string" then return self~stringLiteral(node[2])
    when kind=="generic" then return self~eval(self~genericChoice(node,sc),sc)
    when kind=="stmtexpr" then return self~stmtExpr(node,sc,0)
    when kind=="wide" then return self~wideLiteral(node[2])
    when kind=="enumValue" then return node[2]
    when kind=="va_arg" | kind=="va_op" then return self~vaOperation(node,sc)
    when kind=="sizeofType" then return .CNumbers~convert(self~sizeType,self~layout(node[2])[1])
    when kind=="alignofType" then return .CNumbers~convert(self~sizeType,self~layout(node[2])[2])
    when kind=="sizeofExpr" then do
      if self~isBitfieldExpr(node[2],sc) then raise syntax 93.900 additional("BITFIELD: sizeof bitfield")
      typ=self~expressionType(node[2],sc,0)
      return .CNumbers~convert(self~sizeType,self~layout(typ)[1])
    end
    when kind=="sizeofVar" then do
      cell=sc~lookup(node[2])
      if cell~type=="array" then do
        ar=cell~read
        return .CNumbers~convert(self~sizeType,ar~cells~items*self~layout(ar~elementType)[1])
      end
      return .CNumbers~convert(self~sizeType,self~layout(cell~type)[1])
    end
    otherwise raise syntax 93.900 additional("INTERNAL: unknown expression")
  end
/* Byte snapshots preserve tags, symbolic pointer fragments and partially
   initialized bitfields while swapping entire elements. */
::method sortSnapshot private
  use strict arg ptr,count
  data=.array~new
  do j=0 to count-1
    p=ptr~shift(j); c=p~deref
    tag=""; part=.nil
    if p~region\==.nil then if p~region~heap | p~region~isA(.CStackBytes) then do
      tag=p~region~tagAt(p~offset); part=p~region~partAt(p~offset)
    end
    if c~isA(.CUnionMember) then part=c~bytePart(0)
    data~append(.array~of(c~readRepresentation,tag,part,.CBitField~partialState(c)))
  end
  return data
::method sortRestore private
  use strict arg ptr,data
  do j=1 to data~items
    p=ptr~shift(j-1); c=p~deref; row=data[j]
    if c~readonly then c~reject("UB_READONLY: sorting read-only object")
    if c~isA(.CHeapCell) then c~region~transferByte(c~offset,row[1],row[2],row[3])
    else if c~isA(.CStackByte) then c~transfer(row[1],row[3])
    else if c~isA(.CUnionMember) then c~writeByte(0,row[1],row[3],1)
    else c~transferRepresentation(row[1])
    .CBitField~restorePartial(c,row[4])
  end
::method sortCompare private
  expose auditCount
  use strict arg fp,a,b,root
  start=auditCount+1
  /* A comparator receives const void views. Explicit typed casts still
     permit reading the original object. Modifying its array is refused. */
  v=self~invokePointer(fp,.array~of(a~asType("const:void"),b~asType("const:void")))
  do j=start to auditCount
    ev=self~auditRow(j)
    if wordpos(ev[3],"WRITE FREE")>0 then do
      if ev[4]==root | left(ev[4],length(root)+1)==root||"[" | left(ev[4],length(root)+1)==root||"." | left(ev[4],length(root)+1)==root||":" then raise syntax 93.900 additional("UB_CALLBACK: comparator mutated searched/sorted array")
    end
  end
  return .CNumbers~raw(v)
::method sortSearch private
  expose auditEnabled
  use strict arg n,args
  numeric digits 40
  if \auditEnabled then raise syntax 93.900 additional("CALLBACK: audit required")
  shift=0
  if n=="bsearch" then shift=1
  if args~items\=4+shift then raise syntax 93.900 additional("TYPE: sort/search arity")
  base=args[1+shift]; count=.CNumbers~raw(.CNumbers~convert(self~sizeType,args[2+shift]))
  size=.CNumbers~raw(.CNumbers~convert(self~sizeType,args[3+shift])); fp=args[4+shift]
  if \fp~isA(.CFunctionPointer) then raise syntax 93.900 additional("UB_NULL_CALL: comparator function required")
  if fp~actual\=="fn:int(ptr:const:void,ptr:const:void)" | fp~view\==fp~actual then raise syntax 93.900 additional("UB_CALL_TYPE: comparator signature")
  if size<1 | count>256 | count*size>10000 then raise syntax 93.900 additional("LIMIT_CALLBACK: sort/search extent")
  if count=0 then do
    if n=="bsearch" then return .CPointer~new(.nil,.nil,0,"void")
    return .nil
  end
  if \base~isA(.CPointer) then raise syntax 93.900 additional("TYPE: sort/search base pointer")
  if \base~nonnull then raise syntax 93.900 additional("UB_NULL: sort/search base")
  if n=="qsort" & left(base~elementType,6)=="const:" then raise syntax 93.900 additional("TYPE_CONST: sort destination")
  key=base~addressKey; root=key[1]~label
  b=base~asType("uchar")
  /* Preflight bounds; qsort must reject read-only or const destinations. */
  do j=0 to count*size-1
    c=b~shift(j)~deref
    if n=="qsort" then do
      if c~readonly then c~reject("UB_READONLY: sort destination")
      if c~isA(.CStackByte) then if c~backing~isConst then c~reject("TYPE_CONST: sort destination")
      if c~isA(.CCell) then if c~isConst then c~reject("TYPE_CONST: sort destination")
    end
  end
  if n=="bsearch" then do
    k=args[1]
    if \k~isA(.CPointer) then raise syntax 93.900 additional("TYPE: search key pointer")
    lo=0; hi=count
    do while lo<hi
      mid=trunc((lo+hi)/2); x=b~shift(mid*size)
      cmp=self~sortCompare(fp,k,x,root)
      if cmp=0 then return x~asType("void")
      if cmp<0 then hi=mid
      else lo=mid+1
    end
    return .CPointer~new(.nil,.nil,0,"void")
  end
  do i=1 to count-1
    j=i
    do while j>0
      a=b~shift((j-1)*size); x=b~shift(j*size)
      if self~sortCompare(fp,a,x,root)<=0 then leave
      left=self~sortSnapshot(a,size); right=self~sortSnapshot(x,size)
      self~sortRestore(a,right); self~sortRestore(x,left)
      j-=1
    end
  end
  return .nil
::method vaCell private
  use strict arg node,sc
  if node[1]\=="var" then raise syntax 93.900 additional("VA_LIST: cursor must be a named automatic object")
  c=sc~lookup(node[2])
  if c~type\=="__rexx_va_list" then raise syntax 93.900 additional("VA_LIST: va_list required")
  return c
::method vaOperation private
  expose vaFrames depth frameNames
  use strict arg node,sc
  if node[1]=="va_arg" then do
    c=self~vaCell(node[2],sc); v=c~read
    if \v~isA(.CVaCursor) then c~reject("VA_LIST: invalid cursor")
    if \vaFrames~hasIndex(v~frameDepth) then c~reject("VA_LIST: expired argument frame")
    if vaFrames[v~frameDepth][1]\==v~frameId | v~ended then c~reject("VA_LIST: expired or ended cursor")
    if v~index>v~args~items then c~reject("VA_LIST: argument list exhausted")
    a=v~args[v~index]; t=node[3]
    if a~isA(.CPointer) then do
      if t\==self~pointerType(a~elementType) then c~reject("VA_LIST: pointer argument type mismatch")
    end
    else if a~isA(.CStruct) then do
      if a~type\==t then c~reject("VA_LIST: aggregate argument type mismatch")
      a=a~cloneValue
    end
    else do
      at=.CNumbers~type(a)
      if at\==t then c~reject("VA_LIST: argument type mismatch")
    end
    c~assign(.CVaCursor~new(v~frameDepth,v~frameId,v~args,v~index+1),2)
    return a
  end
  op=node[2]; c=self~vaCell(node[3],sc)
  if op=="__rexx_va_start" then do
    if \vaFrames~hasIndex(depth) then c~reject("VA_LIST: va_start outside variadic call")
    f=vaFrames[depth]
    if node[4][1]\=="var" then c~reject("VA_LIST: va_start needs last named parameter")
    if node[4][2]\==f[2] then c~reject("VA_LIST: wrong last named parameter")
    if c~value\==.nil then if \c~value~ended then c~reject("VA_LIST: active cursor must be ended before restart")
    c~assign(.CVaCursor~new(depth,f[1],f[3],1),2)
  end
  else if op=="__rexx_va_copy" then do
    src=self~vaCell(node[4],sc)~read
    if src~ended then c~reject("VA_LIST: copying ended cursor")
    if c~value\==.nil then if \c~value~ended then c~reject("VA_LIST: destination cursor already active")
    c~assign(.CVaCursor~new(src~frameDepth,src~frameId,src~args,src~index),2)
  end
  else do
    v=c~read
    if v~ended then c~reject("VA_LIST: duplicate va_end")
    c~assign(.CVaCursor~new(v~frameDepth,v~frameId,v~args,v~index,1),2)
  end
  return .nil
::method binary
  use strict arg op,a,b
  numeric digits 30
  if a~isA(.CPointer) | b~isA(.CPointer) then do
    if op="+" then do
      if a~isA(.CPointer) then return a~shift(self~integer(b))
      return b~shift(self~integer(a))
    end
    if op="-" & a~isA(.CPointer) then do
      if b~isA(.CPointer) then do
        return a~difference(b)
      end
      return a~shift(-self~integer(b))
    end
    if wordpos(op,"< > <= >=")>0 & a~isA(.CPointer) & b~isA(.CPointer) then do
      diff=.CNumbers~raw(a~difference(b))
      select
        when op=="<" then return diff<0
        when op==">" then return diff>0
        when op=="<=" then return diff<=0
        otherwise return diff>=0
      end
    end
    if op="==" | op="!=" then do
      if \a~isA(.CPointer) then do
        if .CNumbers~raw(a)\=0 then raise syntax 93.900 additional("TYPE: pointer comparison requires pointer or zero")
        a=.CPointer~new(.nil)
      end
      if \b~isA(.CPointer) then do
        if .CNumbers~raw(b)\=0 then raise syntax 93.900 additional("TYPE: pointer comparison requires pointer or zero")
        b=.CPointer~new(.nil)
      end
      same=a~same(b)
      if op="==" then return same
      return \same
    end
    raise syntax 93.900 additional("TYPE: unsupported pointer operator" op)
  end
  return .CNumbers~binary(op,a,b)
::method wideLiteral private
  expose wideStrings structs
  use strict arg text
  if \wideStrings~hasIndex(text) then do
    ar=.CArray~new(words(text)+1,self~objectLabel("wideLiteral"),"int",structs,self)
    do j=1 to words(text)+1
      v=0; if j<=words(text) then v=word(text,j)
      c=ar~at(j-1); c~assign(v); c~readonly=1
    end
    wideStrings[text]=ar
  end
  return .CPointer~new(.nil,wideStrings[text],0)
::method stringLiteral
  expose strings structs
  use strict arg text
  if \strings~hasIndex(text) then do
    ar=.CArray~new(length(text)+1,self~objectLabel("literal"),self~plainCharType,structs,self)
    do j=1 to length(text)+1
      v=0
      if j<=length(text) then v=c2d(substr(text,j,1))
      c=ar~at(j-1); c~assign(v); c~readonly=1
    end
    strings[text]=ar
  end
  return .CPointer~new(.nil,strings[text],0)
::method readString
  use strict arg ptr
  if \ptr~isA(.CPointer) then raise syntax 93.900 additional("TYPE: string pointer required")
  if \ptr~nonnull then raise syntax 93.900 additional("UB_NULL: null string pointer")
  if wordpos(.CTypeLayout~unqual(ptr~elementType),"char schar uchar uplainchar")=0 then raise syntax 93.900 additional("TYPE: character pointer required")
  text=""
  do j=0 to 10000
    v=.CNumbers~raw(ptr~shift(j)~deref~read)
    if v=0 then return text
    if v<0 then v+=256
    text=text||d2c(v)
  end
  raise syntax 93.900 additional("LIMIT_STRING: string length budget")
::method allocate
  expose structs heapRegions
  use strict arg count,zero=0
  if count<0 | count>10000 then raise syntax 93.900 additional("LIMIT_HEAP: allocation exceeds byte-region budget")
  ar=.CHeap~new(count,self~objectLabel("heap"),structs,self)
  heapRegions~append(ar)
  if zero then do c over ar~cells
    c~zero
  end
  return .CPointer~new(.nil,ar,0,"void")
::method freePointer
  use strict arg p
  if \p~isA(.CPointer) then raise syntax 93.900 additional("UB_INVALID_FREE: pointer required")
  if \p~nonnull then return
  ar=p~region
  if ar==.nil then raise syntax 93.900 additional("UB_INVALID_FREE: not a heap region")
  if \ar~heap | p~offset\=0 then ar~fault(p~offset,"UB_INVALID_FREE: not allocation base")
  if \ar~alive then ar~fault(p~offset,"UB_DOUBLE_FREE: allocation already freed")
  ar~lifetimeWriter=self~record("FREE",ar~label,"live","expired",ar~lifetimeWriter)
  ar~expire
::method copyBytes
  use strict arg dst,src,count,overlapAllowed
  if count<0 | count>10000 then raise syntax 93.900 additional("LIMIT_COPY: byte-copy budget")
  if \dst~isA(.CPointer) | \src~isA(.CPointer) then raise syntax 93.900 additional("TYPE: byte pointers required")
  original=dst
  if left(dst~elementType,6)=="const:" then raise syntax 93.900 additional("TYPE_CONST: copy destination")
  dst=dst~asType("uchar"); src=src~asType("uchar")
  if wordpos(dst~elementType,"char schar uchar uplainchar")=0 | wordpos(src~elementType,"char schar uchar uplainchar")=0 then raise syntax 93.900 additional("TYPE: byte regions required")
  if count=0 then return original
  if \overlapAllowed & dst~region\==.nil & dst~region==src~region then do
    if dst~offset<src~offset+count & src~offset<dst~offset+count then dst~region~fault(dst~offset,"UB_OVERLAP: memcpy ranges overlap")
  end
  data=.array~new; targets=.array~new; metadata=.array~new; sourceKeys=.table~new
  do i=0 to count-1
    from=src~shift(i)~deref
    data~append(from~readRepresentation)
    sourceKeys[from~representationKey]=1
    tag=""; part=.nil
    if src~region\==.nil then do
      if src~region~heap | src~region~isA(.CStackBytes) then do
        tag=src~region~tagAt(src~offset+i); part=src~region~partAt(src~offset+i)
      end
    end
    if from~isA(.CUnionMember) then part=from~bytePart(0)
    metadata~append(.array~of(tag,part,.CBitField~partialState(from)))
    c=dst~shift(i)~deref
    if c~readonly then c~reject("UB_READONLY: copy to string literal")
    targets~append(c)
  end
  if \overlapAllowed then do c over targets
    if sourceKeys~hasIndex(c~representationKey) then c~reject("UB_OVERLAP: memcpy ranges overlap")
  end
  do i=1 to count
    c=targets[i]
    if c~isA(.CHeapCell) then c~region~transferByte(c~offset,data[i],metadata[i][1],metadata[i][2])
    else if c~isA(.CStackByte) then c~transfer(data[i],metadata[i][2])
    else if c~isA(.CUnionMember) then c~writeByte(0,data[i],metadata[i][2],1)
    else c~transferRepresentation(data[i])
    .CBitField~restorePartial(c,metadata[i][3])
  end
  return original
/* Numeric conversions are bounded C-locale operations; no host libc.
   The source string must be readable and NUL terminated. */
::method convertStringNumber private
  expose globalScope
  use strict arg n,args
  numeric digits 40
  simple=wordpos(n,"atoi atol atoll")>0
  if simple then do
    if args~items\=1 then raise syntax 93.900 additional("TYPE: integer conversion arity")
    base=10
  end
  else do
    if args~items\=3 then raise syntax 93.900 additional("TYPE: integer conversion arity")
    base=.CNumbers~raw(args[3])
    if base\=0 & (base<2 | base>36) then raise syntax 93.900 additional("API_ARGUMENT: unsupported conversion base")
  end
  p=args[1]; txt=self~readString(p)
  /* Deliberately conservative: all bytes of the source string carry input
     provenance, even if a suffix was not part of the number. */
  origin=self~stringTaint(p)
  i=1
  do while i<=length(txt) & pos(substr(txt,i,1),"20090a0b0c0d"x)>0
    i+=1
  end
  sign=1
  if i<=length(txt) then do
    if substr(txt,i,1)=="-" then do; sign=-1; i+=1; end
    else if substr(txt,i,1)=="+" then i+=1
  end
  if (base=0 | base=16) & i+2<=length(txt) then do
    if translate(substr(txt,i,2))=="0X" then do
      dig=pos(translate(substr(txt,i+2,1)),"0123456789ABCDEF")-1
      if dig>=0 then do; base=16; i+=2; end
    end
  end
  if base=0 then do
    base=10
    if i<=length(txt) then if substr(txt,i,1)=="0" then base=8
  end
  start=i; mag=0; overflow=0
  t=self~longType
  select
    when n=="atoi" then t="int"
    when n=="strtoul" then t="u"||self~longType
    when n=="strtoll" | n=="atoll" then t="llong"
    when n=="strtoull" then t="ullong"
    otherwise nop
  end
  cap=.CNumbers~limit(t)
  if sign<0 & \.CNumbers~unsigned(t) then cap+=1
  do while i<=length(txt)
    digit=pos(translate(substr(txt,i,1)),"0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ")-1
    if digit<0 | digit>=base then leave
    if \overflow then do
      mag=mag*base+digit
      if mag>cap then do; overflow=1; mag=cap; end
    end
    i+=1
  end
  if i=start then do; i=1; sign=1; mag=0; end
  if \simple then do
    ep=args[2]
    if \ep~isA(.CPointer) then do
      if .CNumbers~raw(ep)\=0 then raise syntax 93.900 additional("TYPE: conversion end pointer required")
      ep=.CPointer~new(.nil)
    end
    if ep~nonnull then do
      if ep~elementType\==("ptr:"||self~plainCharType) then raise syntax 93.900 additional("TYPE: conversion end pointer must be char **")
      ep~deref~assign(p~shift(i-1),1)
    end
  end
  if overflow then do
    if simple then raise syntax 93.900 additional("UB_CONVERSION_RANGE: "||n||" result not representable")
    self~record("RANGE",n,"integer conversion","ERANGE 34")
    if globalScope~has("__rexx_errno") then globalScope~lookup("__rexx_errno")~assign(34)
    if .CNumbers~unsigned(t) then sign=1
  end
  return .CNumbers~mark(.CNumbers~convert(t,mag*sign),origin)
/* v0.42: floating input, scanf %f/%lf/%Lf (and %e/%g/%a) and
   strtof/strtod/strtold/atof. The subject sequence is the C one:
   optional sign, then decimal digits with optional point and exponent,
   a hexadecimal float, or inf/infinity/nan. Conversion is exact: the
   digit string becomes a rational and .CFloat~fromRatio rounds it once
   to the target format, so a long double read is not a double read
   widened. Nonfinite values are not modelled anywhere in this engine,
   so inf/nan input and overflow refuse by name rather than inventing
   HUGE_VAL; a suppressed scanf conversion stores nothing and may
   consume them. Underflow gives the subnormal or zero the exact value
   rounds to. Returns .array(status,value,nextPos,underflow) with
   status ok, none, overflow or nonfinite. */
::method parseFloatInput private
  use strict arg text,p,endAt,typ,origin
  numeric digits 40
  i=p; sign=1
  if i<=endAt & (substr(text,i,1)=="-" | substr(text,i,1)=="+") then do
    if substr(text,i,1)=="-" then sign=-1
    i+=1
  end
  rest=""
  if i<=endAt then rest=translate(substr(text,i,min(8,endAt-i+1)))
  if left(rest,3)=="INF" then do
    if left(rest,8)=="INFINITY" then return .array~of("nonfinite",.nil,i+8,0)
    return .array~of("nonfinite",.nil,i+3,0)
  end
  if left(rest,3)=="NAN" then do
    j=i+3
    if j<=endAt & substr(text,j,1)=="(" then do
      k=j+1
      do while k<=endAt
        c=substr(text,k,1)
        if pos(translate(c),"ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_")=0 then leave
        k+=1
      end
      if k<=endAt & substr(text,k,1)==")" & k>j+1 then j=k+1
    end
    return .array~of("nonfinite",.nil,j,0)
  end
  /* hexadecimal float: 0x hexdigits [. hexdigits] [p exponent] */
  if i+1<=endAt & substr(text,i,1)=="0" & pos(translate(substr(text,i+1,1)),"X")>0 then do
    j=i+2; intStart=j
    do while j<=endAt & pos(translate(substr(text,j,1)),"0123456789ABCDEF")>0
      j+=1
    end
    intDigits=substr(text,intStart,j-intStart); fracDigits=""
    if j<=endAt & substr(text,j,1)=="." then do
      k=j+1; fracStart=k
      do while k<=endAt & pos(translate(substr(text,k,1)),"0123456789ABCDEF")>0
        k+=1
      end
      if intDigits\="" | k>fracStart then do
        fracDigits=substr(text,fracStart,k-fracStart); j=k
      end
    end
    if intDigits\="" | fracDigits\="" then do
      pexp=0
      if j<=endAt & pos(translate(substr(text,j,1)),"P")>0 then do
        k=j+1; esign=1
        if k<=endAt & (substr(text,k,1)=="-" | substr(text,k,1)=="+") then do
          if substr(text,k,1)=="-" then esign=-1
          k+=1
        end
        expStart=k; ev=0
        do while k<=endAt & pos(substr(text,k,1),"0123456789")>0
          if ev<100000 then ev=ev*10+substr(text,k,1)
          k+=1
        end
        if k>expStart then do; pexp=esign*ev; j=k; end
      end
      return self~floatHexValue(typ,sign,intDigits||fracDigits,length(fracDigits),pexp,origin,j)
    end
  end
  /* decimal float */
  j=i; intStart=j
  do while j<=endAt & pos(substr(text,j,1),"0123456789")>0
    j+=1
  end
  intDigits=substr(text,intStart,j-intStart); fracDigits=""
  if j<=endAt & substr(text,j,1)=="." then do
    k=j+1; fracStart=k
    do while k<=endAt & pos(substr(text,k,1),"0123456789")>0
      k+=1
    end
    if intDigits\="" | k>fracStart then do
      fracDigits=substr(text,fracStart,k-fracStart); j=k
    end
  end
  if intDigits=="" & fracDigits=="" then return .array~of("none",.nil,i,0)
  exp10=-length(fracDigits)
  if j<=endAt & pos(translate(substr(text,j,1)),"E")>0 then do
    k=j+1; esign=1
    if k<=endAt & (substr(text,k,1)=="-" | substr(text,k,1)=="+") then do
      if substr(text,k,1)=="-" then esign=-1
      k+=1
    end
    expStart=k; ev=0
    do while k<=endAt & pos(substr(text,k,1),"0123456789")>0
      if ev<100000 then ev=ev*10+substr(text,k,1)
      k+=1
    end
    if k>expStart then do; exp10+=esign*ev; j=k; end
  end
  return self~floatDecimalValue(typ,sign,intDigits||fracDigits,exp10,origin,j)
::method floatZero private
  use strict arg typ,sign,origin,nextPos,underflow
  par=.CFloat~params(typ); bits=0
  if sign<0 then bits=2**(par[1]+par[2])
  return .array~of("ok",.CFloat~new(typ,bits,origin),nextPos,underflow)
::method floatRounded private
  use strict arg typ,n,d,origin,nextPos,nonzero
  numeric digits 14000
  signal on syntax name floatRange
  v=.CFloat~fromRatio(typ,n,d,origin,n<0)
  par=.CFloat~params(typ)
  under=0
  if nonzero & trunc(v~bits/(2**par[1]))//(2**par[2])=0 then under=1
  return .array~of("ok",v,nextPos,under)
  floatRange:
  if left(condition("O")~message,11)=="FLOAT_RANGE" then return .array~of("overflow",.nil,nextPos,0)
  raise propagate
::method floatDecimalValue private
  use strict arg typ,sign,digits,exp10,origin,nextPos
  numeric digits 14000
  do while length(digits)>0 & left(digits,1)=="0"
    digits=substr(digits,2)
  end
  if digits=="" then return self~floatZero(typ,sign,origin,nextPos,0)
  do while right(digits,1)=="0"
    digits=left(digits,length(digits)-1); exp10+=1
  end
  /* Keep 400 significant digits plus a sticky digit: far beyond the
     19 a 64-bit significand can distinguish, and the sticky digit
     preserves the rounding direction at an exact tie. */
  if length(digits)>400 then do
    sticky=0
    if verify(substr(digits,401),"0")>0 then sticky=1
    exp10+=length(digits)-401
    digits=left(digits,400)||sticky
    do while right(digits,1)=="0"
      digits=left(digits,length(digits)-1); exp10+=1
    end
  end
  mag=length(digits)+exp10
  select
    when typ=="float" then do; maxMag=39; minMag=-44; end
    when typ=="double" then do; maxMag=309; minMag=-323; end
    otherwise do; maxMag=4933; minMag=-4950; end
  end
  if mag>maxMag then return .array~of("overflow",.nil,nextPos,0)
  if mag<minMag-1 then return self~floatZero(typ,sign,origin,nextPos,1)
  n=sign*(digits+0); d=1
  if exp10>=0 then n=n*10**exp10
  else d=10**(-exp10)
  return self~floatRounded(typ,n,d,origin,nextPos,1)
::method floatHexValue private
  use strict arg typ,sign,digits,fracLen,pexp,origin,nextPos
  numeric digits 14000
  do while length(digits)>0 & left(digits,1)=="0"
    digits=substr(digits,2)
  end
  if digits=="" then return self~floatZero(typ,sign,origin,nextPos,0)
  do while right(digits,1)=="0"
    digits=left(digits,length(digits)-1); pexp+=4
  end
  if length(digits)>64 then do
    sticky=0
    if verify(substr(digits,65),"0")>0 then sticky=1
    pexp+=4*(length(digits)-64)-1
    digits=left(digits,64)
    h=0
    do i=1 to length(digits)
      h=h*16+pos(translate(substr(digits,i,1)),"0123456789ABCDEF")-1
    end
    h=h*2+sticky
  end
  else do
    h=0
    do i=1 to length(digits)
      h=h*16+pos(translate(substr(digits,i,1)),"0123456789ABCDEF")-1
    end
  end
  k=pexp-4*fracLen
  par=.CFloat~params(typ)
  /* binary exponent of the leading bit, approximately from h's size */
  approx=k
  t=h
  do while t>=2
    t=trunc(t/2); approx+=1
  end
  if approx>par[3] then return .array~of("overflow",.nil,nextPos,0)
  if approx<1-par[3]-par[1]-1 then return self~floatZero(typ,sign,origin,nextPos,1)
  n=sign*h; d=1
  if k>=0 then n=n*2**k
  else d=2**(-k)
  return self~floatRounded(typ,n,d,origin,nextPos,1)
::method convertStringFloat private
  expose globalScope
  use strict arg n,args
  if self~dialect~early & wordpos(n,"strtof strtold")>0 then raise syntax 93.900 additional("DIALECT:" n "requires C99")
  typ="double"
  if n=="strtof" then typ="float"
  if n=="strtold" then typ="ldouble"
  if n=="atof" then do
    if args~items\=1 then raise syntax 93.900 additional("TYPE: float conversion arity")
  end
  else if args~items\=2 then raise syntax 93.900 additional("TYPE: float conversion arity")
  p=args[1]; txt=self~readString(p); origin=self~stringTaint(p)
  i=1
  do while i<=length(txt) & pos(substr(txt,i,1),"20090a0b0c0d"x)>0
    i+=1
  end
  row=self~parseFloatInput(txt,i,length(txt),typ,origin)
  consumed=i-1
  if row[1]\="none" then consumed=row[3]-1
  if n\=="atof" then do
    ep=args[2]
    if \ep~isA(.CPointer) then do
      if .CNumbers~raw(ep)\=0 then raise syntax 93.900 additional("TYPE: conversion end pointer required")
      ep=.CPointer~new(.nil)
    end
    if ep~nonnull then do
      if ep~elementType\==("ptr:"||self~plainCharType) then raise syntax 93.900 additional("TYPE: conversion end pointer must be char **")
      ep~deref~assign(p~shift(consumed),1)
    end
  end
  if row[1]=="none" then return .CFloat~new(typ,0,origin)
  if row[1]=="overflow" then raise syntax 93.900 additional("FLOAT_RANGE:" n "result not representable, nonfinite HUGE_VAL not modeled")
  if row[1]=="nonfinite" then raise syntax 93.900 additional("FLOAT: nonfinite" n "input not modeled")
  if row[4] then do
    self~record("RANGE",n,"float conversion","ERANGE 34")
    if globalScope~has("__rexx_errno") then globalScope~lookup("__rexx_errno")~assign(34)
  end
  return row[2]
::method virtualStdin private
  expose stdinPointer structs
  if stdinPointer==.nil then do
    ar=.CArray~new(1,"startup:stdin",self~plainCharType,structs,self)
    ar~at(0)~assign(0); ar~at(0)~readonly=1
    stdinPointer=.CPointer~new(.nil,ar,0,"void")
  end
  return stdinPointer
::method virtualStdout private
  expose stdoutPointer structs
  if stdoutPointer==.nil then do
    ar=.CArray~new(1,"startup:stdout",self~plainCharType,structs,self)
    ar~at(0)~assign(0); ar~at(0)~readonly=1
    stdoutPointer=.CPointer~new(.nil,ar,0,"void")
  end
  return stdoutPointer
::method checkStdin private
  use strict arg p
  if \p~isA(.CPointer) then raise syntax 93.900 additional("API_STREAM: virtual stdin required")
  if \p~same(self~virtualStdin) then raise syntax 93.900 additional("API_STREAM: virtual stdin required")
::method streamState
  expose input inputPos eofSeen inputWriter
  out=.directory~new; out["offset"]=max(0,inputPos-1)
  out["length"]=length(input); out["eof"]=eofSeen; out["writer"]=inputWriter
  return out
::method streamAdvance private
  expose inputPos eofSeen inputWriter
  use strict arg newPos,newEof
  before="offset="||(inputPos-1)||" eof="||eofSeen
  after="offset="||(newPos-1)||" eof="||newEof
  inputWriter=self~record("INPUT","startup:stdin",before,after,inputWriter)
  inputPos=newPos; eofSeen=newEof
/* Checked formatted input. Validate the entire format first; consume only
   guest input, never host stdin. Format policy deliberately forbids %n and
   unbounded writing strings. All writes use normal checked lvalues. */
::method scanPlan private
  use strict arg fmt
  plan=.array~new; i=1; ws="20090a0b0c0d"x
  do while i<=length(fmt)
    ch=substr(fmt,i,1); i+=1
    if pos(ch,ws)>0 then do
      plan~append(.array~of("space")); iterate
    end
    if ch\=="%" then do
      plan~append(.array~of("literal",ch)); iterate
    end
    if i>length(fmt) then raise syntax 93.900 additional("UB_FORMAT: unfinished scanf conversion")
    if substr(fmt,i,1)=="%" then do
      plan~append(.array~of("literal","%")); i+=1; iterate
    end
    suppress=0
    if substr(fmt,i,1)=="*" then do; suppress=1; i+=1; end
    width=0; hadWidth=0
    do while i<=length(fmt)
      ch=substr(fmt,i,1)
      if pos(ch,"0123456789")==0 then leave
      hadWidth=1; width=width*10+ch; i+=1
      if width>10000 then raise syntax 93.900 additional("LIMIT_SCAN: field width budget")
    end
    if hadWidth & width=0 then raise syntax 93.900 additional("UB_FORMAT: zero scanf field width")
    mod=""
    if i<=length(fmt) then do
      ch=substr(fmt,i,1)
      if ch=="h" | ch=="l" then do
        mod=ch; i+=1
        if substr(fmt,i,1)==ch then do; mod=mod||ch; i+=1; end
      end
      else if wordpos(ch,"j z t L")>0 then do; mod=ch; i+=1; end
    end
    if i>length(fmt) then raise syntax 93.900 additional("UB_FORMAT: unfinished scanf conversion")
    ch=substr(fmt,i,1); i+=1
    if ch=="n" then raise syntax 93.900 additional("SEC_FORMAT_N: scanf write-count conversion refused by policy")
    if wordpos(ch,"d i u o x X c s [ f e E g G a A")=0 then raise syntax 93.900 additional("API_FORMAT: unsupported scanf conversion" mod||ch)
    set=""; neg=0
    if ch=="[" then do
      if substr(fmt,i,1)=="^" then do; neg=1; i+=1; end
      if substr(fmt,i,1)=="]" then do; set="]"; i+=1; end
      close=pos("]",fmt,i)
      if close=0 then raise syntax 93.900 additional("UB_FORMAT: unterminated scanf scanset")
      raw=substr(fmt,i,close-i); i=close+1
      j=1
      do while j<=length(raw)
        c=substr(raw,j,1)
        if j+2<=length(raw) & substr(raw,j+1,1)=="-" then do
          lo=c2d(c); hi=c2d(substr(raw,j+2,1))
          if lo>hi then raise syntax 93.900 additional("API_FORMAT: descending scanf scanset range")
          set=set||xrange(d2c(lo),d2c(hi)); j+=3
        end
        else do; set=set||c; j+=1; end
      end
    end
    if ch=="s" | ch=="c" | ch=="[" then do
      if mod\=="" then raise syntax 93.900 additional("API_FORMAT: wide formatted input unsupported")
      if (ch=="s" | ch=="[") & \hadWidth & \suppress then raise syntax 93.900 additional("SEC_UNBOUNDED_INPUT: scanf string conversion has no field width")
      if ch=="c" & \hadWidth then width=1
      typ=self~plainCharType
    end
    else if wordpos(ch,"f e E g G a A")>0 then do
      /* v0.42: %f float, %lf double, %Lf long double (scanf lengths,
         unlike printf where %f and %lf both take double). */
      if self~dialect~early & (mod=="L" | ch=="a" | ch=="A") then raise syntax 93.900 additional("DIALECT: scanf float length requires C99")
      select
        when mod=="" then typ="float"
        when mod=="l" then typ="double"
        when mod=="L" then typ="ldouble"
        otherwise raise syntax 93.900 additional("API_FORMAT: unsupported scanf float length" mod)
      end
    end
    else do
      typ=self~formatIntegerType(mod,wordpos(ch,"u o x X")>0)
    end
    plan~append(.array~of("conversion",ch,width,suppress,typ,set,neg))
  end
  return plan
::method formatIntegerType private
  use strict arg mod,u
  if self~dialect~early & wordpos(mod,"hh ll j z t")>0 then raise syntax 93.900 additional("DIALECT: format length requires C99")
  select
    when mod=="" then t="int"
    when mod=="h" then t="short"
    when mod=="hh" then t="schar"
    when mod=="l" then t=self~longType
    when mod=="ll" then t="llong"
    when mod=="z" then t=substr(self~sizeType,2)
    when mod=="t" then t=self~ptrdiffType
    when mod=="j" then do
      t=self~longType
      if .CNumbers~bits(t)<64 then t="llong"
    end
    otherwise raise syntax 93.900 additional("API_FORMAT: unsupported integer length" mod)
  end
  if u then do
    if t=="schar" then return "uchar"
    return "u"||t
  end
  return t
::method formatIntegerArg private
  numeric digits 40
  use strict arg v,t,allowCounterpart=1
  if v~isA(.CPointer) | v==.nil then raise syntax 93.900 additional("UB_FORMAT: integer argument required")
  if \v~isA(.CInteger) & \v~isA(.string) then raise syntax 93.900 additional("UB_FORMAT: integer argument required")
  v=.CNumbers~promote(v); a=.CNumbers~type(v)
  if a==t then return v
  /* The modeled GCC-compatible policy accepts corresponding promoted signed
     and unsigned types only in their common representable range. It does
     not equate different ranks merely because an ABI gives the same width. */
  if allowCounterpart then do
    if .CNumbers~unsigned(t) then opposite=substr(t,2)
    else opposite="u"||t
    if a==opposite then do
      raw=.CNumbers~raw(v)
      if raw>=0 & raw<=min(.CNumbers~limit(a),.CNumbers~limit(t)) then return .CNumbers~convert(t,v)
    end
  end
  raise syntax 93.900 additional("UB_FORMAT: printf argument type does not match conversion")
::method formatString private
  use strict arg ptr,precision
  if \ptr~isA(.CPointer) then raise syntax 93.900 additional("UB_FORMAT: string pointer required")
  if \ptr~nonnull then raise syntax 93.900 additional("UB_NULL: null string pointer")
  if wordpos(.CTypeLayout~unqual(ptr~elementType),"char schar uchar uplainchar")=0 then raise syntax 93.900 additional("UB_FORMAT: character pointer required")
  text=""; origin=""; span=0; bound=10001
  if precision>=0 then bound=precision
  do j=0 to bound-1
    v=ptr~shift(j)~deref~read; span+=1
    origin=.CNumbers~joinTaint(origin,.CNumbers~taintOf(v))
    raw=.CNumbers~raw(v)
    if raw=0 then return .array~of(text,span,origin)
    if raw<0 then raw+=256
    text=text||d2c(raw)
  end
  if precision<0 then raise syntax 93.900 additional("LIMIT_STRING: string length budget")
  return .array~of(text,span,origin)
::method formatDigits private
  use strict arg num,c
  numeric digits 40
  if c=="x" then return translate(d2x(num),"abcdef","ABCDEF")
  if c=="X" then return d2x(num)
  if c=="o" then do
    piece=""
    do until num=0
      piece=(num//8)||piece; num=num%8
    end
    return piece
  end
  return num
::method scanFormatted private
  expose input inputPos eofSeen
  use strict arg name,args
  numeric digits 40
  fmtarg=1; origin="stdin"; text=input; p=inputPos
  if name=="sscanf" then do
    fmtarg=2
    if args~items<2 then raise syntax 93.900 additional("TYPE: sscanf arity")
    text=self~readString(args[1]); origin=self~stringTaint(args[1]); p=1
  end
  if args~items<fmtarg then raise syntax 93.900 additional("TYPE: scanf arity")
  fmt=self~readString(args[fmtarg])
  if self~stringTaint(args[fmtarg])\=="" then raise syntax 93.900 additional("SEC_TAINT: format sink" name)
  plan=self~scanPlan(fmt); argi=fmtarg+1
  /* Missing/wrong variadic arguments are refused before parsing input. */
  do row over plan
    if row[1]\=="conversion" then iterate
    if row[4] then iterate
    if argi>args~items then raise syntax 93.900 additional("UB_FORMAT: missing scanf destination")
    dest=args[argi]; argi+=1
    if \dest~isA(.CPointer) then raise syntax 93.900 additional("UB_FORMAT: scanf pointer destination required")
    if dest~elementType\==row[5] then raise syntax 93.900 additional("UB_FORMAT: scanf destination type does not match conversion")
  end
  argi=fmtarg+1; assigned=0; completed=0; hitEof=0; inputFailure=0
  ws="20090a0b0c0d"x; last=length(text)
  do row over plan
    if row[1]=="space" then do
      do while p<=last
        if pos(substr(text,p,1),ws)==0 then leave
        p+=1
      end
      if p>last then hitEof=1
      iterate
    end
    if row[1]=="literal" then do
      if p>last then do; hitEof=1; inputFailure=1; leave; end
      if substr(text,p,1)\==row[2] then leave
      p+=1; iterate
    end
    code=row[2]; width=row[3]; suppress=row[4]; typ=row[5]
    if code\=="c" & code\=="[" then do
      do while p<=last
        if pos(substr(text,p,1),ws)==0 then leave
        p+=1
      end
    end
    if p>last then do; hitEof=1; inputFailure=1; leave; end
    start=p; endAt=last
    if width>0 then endAt=min(last,p+width-1)
    values=.array~new
    if code=="s" | code=="c" | code=="[" then do
      if code=="c" then do
        if endAt-p+1<width then do; p=last+1; hitEof=1; inputFailure=1; leave; end
        p+=width
      end
      else do while p<=endAt
        byte=substr(text,p,1)
        if code=="s" & pos(byte,ws)>0 then leave
        if code=="[" then do
          match=pos(byte,row[6])>0
          if match==row[7] then leave
        end
        p+=1
        if p-start>10000 then raise syntax 93.900 additional("LIMIT_SCAN: input field budget")
      end
      if code\=="c" & p>last & (width=0 | p-start<width) then hitEof=1
      if p=start then leave
      if \suppress then do
        do k=start to p-1
          values~append(.CNumbers~mark(c2d(substr(text,k,1)),origin))
        end
        if code\=="c" then values~append(0)
      end
    end
    else if wordpos(code,"f e E g G a A")>0 then do
      row2=self~parseFloatInput(text,p,endAt,typ,origin)
      if row2[1]=="none" then do; p=row2[3]; leave; end
      p=row2[3]
      if p>last & (width=0 | p-start<width) then hitEof=1
      if \suppress then do
        if row2[1]=="overflow" then raise syntax 93.900 additional("UB_CONVERSION_RANGE: scanf result not representable")
        if row2[1]=="nonfinite" then raise syntax 93.900 additional("FLOAT: nonfinite scanf input not modeled")
        values~append(row2[2])
      end
    end
    else do
      sign=1; base=10; mag=0; digits=0
      if substr(text,p,1)=="-" | substr(text,p,1)=="+" then do
        if substr(text,p,1)=="-" then sign=-1
        p+=1
      end
      if code=="o" then base=8
      if code=="x" | code=="X" then base=16
      if code=="i" & p<=endAt then do
        if substr(text,p,1)=="0" then base=8
      end
      if (code=="i" | code=="x" | code=="X") & p+1<=endAt then do
        if translate(substr(text,p,2))=="0X" then do; base=16; p+=2; end
      end
      cap=.CNumbers~limit(typ)
      if sign<0 & \.CNumbers~unsigned(typ) then cap+=1
      overflow=0
      do while p<=endAt
        digit=pos(translate(substr(text,p,1)),"0123456789ABCDEF")-1
        if digit<0 | digit>=base then leave
        if \overflow then do
          mag=mag*base+digit
          if mag>cap then overflow=1
        end
        digits+=1; p+=1
        if digits>10000 then raise syntax 93.900 additional("LIMIT_SCAN: input field budget")
      end
      if p>last & (width=0 | p-start<width) then hitEof=1
      if digits=0 then leave
      if \suppress then do
        if overflow then raise syntax 93.900 additional("UB_CONVERSION_RANGE: scanf result not representable")
        values~append(.CNumbers~mark(.CNumbers~convert(typ,mag*sign),origin))
      end
    end
    if \suppress then do
      dest=args[argi]; argi+=1
      targets=.array~new
      if name=="sscanf" then do
        sk=args[1]~addressKey; dk=dest~addressKey
        if sk[1]\==.nil & sk[1]==dk[1] then do
          span=values~items*self~layout(typ)[1]
          if dk[2]<sk[2]+last+1 & sk[2]<dk[2]+span then raise syntax 93.900 additional("UB_OVERLAP: sscanf source and destination overlap")
        end
      end
      do k=1 to values~items
        c=dest~shift(k-1)~deref
        if c~readonly then c~reject("UB_READONLY: scanf destination")
        if c~isA(.CCell) then if c~isConst then c~reject("TYPE_CONST: scanf destination")
        targets~append(c)
      end
      do k=1 to values~items
        targets[k]~assign(values[k])
      end
      assigned+=1
    end
    completed+=1
    if name=="scanf" then self~streamAdvance(p,eofSeen | hitEof)
  end
  if name=="scanf" then do
    if p\=inputPos | (hitEof & \eofSeen) then self~streamAdvance(p,eofSeen | hitEof)
  end
  if inputFailure & completed=0 then return -1
  return assigned
/* Library ABI bridge. All byte reads are ordinary guest reads with provenance.
   Only numeric values and copied byte strings can reach the provider. */
/* Canonical library connector. Only host registered, declared functions can
   reach this path. The old optional Foreign Runtime libc path is independent. */
::method connectorAbi
  a=.directory~new; a["name"]=self~dialect~abi
  a["byteOrder"]="LE"; if self~byteOrder=="big" then a["byteOrder"]="BE"
  a["pointerBits"]=self~pointerBytes*8; a["intBits"]=32; a["longBits"]=.CNumbers~bits(self~longType)
  a["plainCharSigned"]=\ .CNumbers~unsigned(self~plainCharType)
  al=.directory~new; al["char"]=1; al["short"]=2; al["int"]=4; al["long"]=a["longBits"]/8; al["pointer"]=self~pointerBytes; al["longLong"]=8
  a["alignments"]=al
  return a
::method connectorInteger private
  numeric digits 40
  use strict arg t,v,p,exact=0
  if wordpos(t,"char schar uchar uplainchar short ushort int uint long ulong long32 ulong32 llong ullong")=0 then raise syntax 93.900 additional("CONNECTOR_TYPE: integer carrier required")
  if p~spec("signed")==.nil | p~spec("bits")==.nil then raise syntax 93.900 additional("CONNECTOR_TYPE: incomplete integer contract")
  if exact & (.CNumbers~bits(t)\=p~spec("bits") | (\ .CNumbers~unsigned(t))\=p~spec("signed")) then raise syntax 93.900 additional("CONNECTOR_TYPE: integer output width/sign mismatch")
  if v==.nil then return ""
  raw=.CNumbers~raw(v)
  lo=0; if \ .CNumbers~unsigned(t) then lo=-.CNumbers~limit(t)-1
  if raw<lo | raw>.CNumbers~limit(t) then raise syntax 93.900 additional("CONNECTOR_RANGE: value outside C carrier")
  return raw
::method connectorWritable private
  use strict arg c,byteOnly=0
  if \c~alive then raise syntax 93.900 additional("UB_DANGLING: connector destination")
  if c~readonly then raise syntax 93.900 additional("UB_READONLY: connector destination")
  b=c
  if b~isA(.CStackByte) | b~isA(.CByteAlias) then b=b~backing
  if b~isA(.CCell) then do
    if b~isConst then raise syntax 93.900 additional("TYPE_CONST: connector destination")
    if byteOnly & wordpos(b~type,"char schar uchar uplainchar")=0 then raise syntax 93.900 additional("CONNECTOR_TYPE: byte output into non-character declared object")
  end
  if c~isA(.CHeapCell) & byteOnly then do
    t=c~region~tagAt(c~offset)
    if t\=="" & wordpos(t,"char schar uchar uplainchar")=0 then raise syntax 93.900 additional("CONNECTOR_TYPE: byte output into typed non-character heap object")
  end
::method invokeConnector private
  expose steps lastLine auditEnabled auditLimit auditCount
  numeric digits 40
  use strict arg library,name,args,decl
  if \auditEnabled then raise syntax 93.900 additional("CONNECTOR_AUDIT: audit required")
  f=library~contract~functions[name]
  if f~stateful then raise syntax 93.900 additional("CONNECTOR_CONTRACT: stateful unsupported")
  if args~items\=f~params~items | args~items\=decl[2]~items then raise syntax 93.900 additional("CONNECTOR_TYPE: arity mismatch")
  if f~returns~spec("secret",0) then raise syntax 93.900 additional("CONNECTOR_SECRET: unsupported")
  vals=.directory~new; plans=.directory~new; inputs=.table~new; outputs=.table~new; origin=""; writesMax=0
  /* First pass: check scalar C types and canonicalize all length arguments. */
  do i=1 to f~params~items
    p=f~params[i]; t=decl[2][i][1]; a=args[i]
    if p~spec("secret",0) | p~spec("nullable",0) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: secret/nullable unsupported")
    if p~kind=="INT" then do
      dummy=self~connectorInteger(t,.nil,p)
      v=.CNumbers~convert(t,a)
      vals[p~name]=self~connectorInteger(t,v,p)
      origin=.CNumbers~joinTaint(origin,.CNumbers~taintOf(v))
    end
    else if t\=="ptr" & left(t,4)\=="ptr:" then raise syntax 93.900 additional("CONNECTOR_TYPE: pointer prototype required")
  end
  /* Second pass: read only validated bytes, build every destination plan
     without performing writes. Conservative overlap policy for all outputs. */
  do i=1 to f~params~items
    p=f~params[i]; t=decl[2][i][1]; a=args[i]
    if p~kind=="INT" then iterate
    if \a~isA(.CPointer) then raise syntax 93.900 additional("UB_NULL: connector requires nonnull object pointer")
    if \a~nonnull | a~isA(.CFunctionPointer) then raise syntax 93.900 additional("UB_NULL: connector requires nonnull object pointer")
    if a~region\==.nil then do
      if \a~region~alive then raise syntax 93.900 additional("UB_DANGLING: expired connector region")
    end
    else if \a~target~alive then raise syntax 93.900 additional("UB_DANGLING: expired connector object")
    if wordpos(p~kind,"INT_OUT BYTES_OUT")>0 & left(a~elementType,6)=="const:" then raise syntax 93.900 additional("TYPE_CONST: connector output pointer")
    et=substr(t,5); if t=="ptr" then et="int"
    if left(et,6)=="const:" & wordpos(p~kind,"INT_OUT BYTES_OUT")>0 then raise syntax 93.900 additional("TYPE_CONST: connector output prototype const")
    if left(et,6)=="const:" then et=substr(et,7)
    if p~kind=="INT_OUT" then do
      dummy=self~connectorInteger(et,.nil,p,1)
      if a~elementType\==et & a~elementType\=="void" then raise syntax 93.900 additional("CONNECTOR_TYPE: integer output pointer mismatch")
      ptr=a~asType(et); c=ptr~deref
      self~connectorWritable(c)
      bp=ptr~asType("uchar"); size=self~layout(et)[1]
      do j=0 to size-1
        b=bp~shift(j)~deref; key=b~representationKey
        if outputs~hasIndex(key) then raise syntax 93.900 additional("UB_OVERLAP: connector outputs overlap")
        outputs[key]=1
      end
      plans[p~name]=.array~of(p~kind,c,et); vals[p~name]=1
      writesMax+=size; iterate
    end
    if wordpos(et,"void char schar uchar uplainchar")=0 then raise syntax 93.900 additional("CONNECTOR_TYPE: byte parameter requires character/void prototype")
    if wordpos(p~kind,"BYTES_IN BYTES_OUT CSTRING_IN")=0 then raise syntax 93.900 additional("CONNECTOR_CONTRACT: unsupported parameter kind")
    if et\=="void" & a~elementType\==et & a~elementType\=="void" then raise syntax 93.900 additional("CONNECTOR_TYPE: incompatible character pointer argument")
    ptr=a~asType("uchar")
    if p~kind=="CSTRING_IN" then count=min(10000,p~spec("maxCount",10000))+1
    else do
      count=p~spec("count"); k=p~spec("lengthParam")
      if k\==.nil then do
        if \vals~hasIndex(k) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: invalid extent argument")
        count=vals[k]
      end
      if count==.nil then raise syntax 93.900 additional("CONNECTOR_CONTRACT: missing extent")
      if \datatype(count,"W") | count<0 | count>10000 then raise syntax 93.900 additional("LIMIT_COPY: connector byte extent")
    end
    data=""; targets=.array~new; ended=0
    do j=0 to count-1
      c=ptr~shift(j)~deref; key=c~representationKey
      if p~kind=="BYTES_OUT" then do
        self~connectorWritable(c,1)
        if outputs~hasIndex(key) then raise syntax 93.900 additional("UB_OVERLAP: connector outputs overlap")
        outputs[key]=1; targets~append(c)
      end
      else do
        inputs[key]=1
        v=c~read
        origin=.CNumbers~joinTaint(origin,.CNumbers~taintOf(v))
        b=d2c(.CNumbers~raw(.CNumbers~convert("uchar",v)))
        if p~kind=="CSTRING_IN" & b=="00"x then do; ended=1; leave; end
        data=data||b
      end
    end
    if p~kind=="CSTRING_IN" & \ended then raise syntax 93.900 additional("LIMIT_STRING: connector NUL not found")
    if p~kind=="BYTES_OUT" then do
      plans[p~name]=.array~of(p~kind,targets); vals[p~name]=count; writesMax+=count
    end
    else vals[p~name]=data
  end
  do k over outputs~allIndexes
    if inputs~hasIndex(k) then raise syntax 93.900 additional("UB_OVERLAP: connector input/output overlap")
  end
  rp=f~returns; rt=decl[1]; argIndex=0
  select
    when rp~kind=="VOID" then if rt\=="void" then raise syntax 93.900 additional("CONNECTOR_TYPE: void return mismatch")
    when rp~kind=="INT" then dummy=self~connectorInteger(rt,.nil,rp)
    when rp~kind=="RETURN_ARG" then do
      k=rp~spec("argument")
      do i=1 to f~params~items
        if k==f~params[i]~name | k==i then argIndex=i
      end
      if argIndex=0 | (rt\=="ptr" & left(rt,4)\=="ptr:") then raise syntax 93.900 additional("CONNECTOR_TYPE: pointer return mismatch")
      ptr=args[argIndex]
      if \ptr~isA(.CPointer) then raise syntax 93.900 additional("CONNECTOR_TYPE: return argument not pointer")
      /* Validate pointer conversion before the provider. */
      et=substr(rt,5); if rt=="ptr" then et="int"
      retPtr=ptr~asType(et)
    end
    otherwise raise syntax 93.900 additional("CONNECTOR_TYPE: unsupported return")
  end
  if auditCount+writesMax+4>=auditLimit then raise syntax 93.900 additional("LIMIT_AUDIT: connector commit budget")
  site=.directory~new; site["engine"]="C"; site["engineVersion"]="0.30"; site["line"]=lastLine; site["step"]=steps; site["caller"]=self~faultCaller; site["guestAbi"]=self~connectorAbi
  cid=self~record("CONNECTOR_CALL",name,library~contract~library,"canonical",0)
  signal on syntax name connectorCallFailed
  replyObj=library~call(name,vals,site)
  signal off syntax
  pending=0; ids=.array~new
  if plans~items>0 then pending=library~journal~items
  signal on syntax name connectorFailed
  if rp~kind=="INT" then ret=.CNumbers~mark(.CNumbers~convert(rt,self~connectorInteger(rt,replyObj~returnValue,rp)),origin)
  else if rp~kind=="RETURN_ARG" then ret=retPtr
  else ret=.nil
  /* All result types and capacities were validated by the core. */
  do p over f~params
    if \plans~hasIndex(p~name) then iterate
    plan=plans[p~name]; value=replyObj~outputs[p~name]
    start=auditCount+1
    if plan[1]=="INT_OUT" then plan[2]~assign(.CNumbers~mark(.CNumbers~convert(plan[3],value),origin))
    else do j=1 to length(value)
      plan[2][j]~assign(.CNumbers~mark(.CNumbers~convert("uchar",c2d(substr(value,j,1))),origin))
    end
    do j=start to auditCount
      if self~auditRow(j)[3]=="WRITE" then ids~append(j)
    end
  end
  if pending>0 then do
    if ids~items=0 then ids~append(self~record("CONNECTOR_EMPTY_WRITE",name,"","zero output bytes",cid))
    library~finishWrites(pending,ids)
    pending=0
  end
  self~record("CONNECTOR_RETURN",name,library~contract~library,replyObj~returnValue,cid)
  signal off syntax
  return ret
  connectorCallFailed:
  msg=condition("O")~message
  signal off syntax
  self~record("CONNECTOR_FAULT",name,library~contract~library,msg,cid)
  raise syntax 93.900 additional(msg)
  connectorFailed:
  msg=condition("O")~message
  signal off syntax
  if pending>0 then library~finishWrites(pending,ids,0)
  raise syntax 93.900 additional("CONNECTOR_COMMIT: "||msg)

::method libraryArity private
  use strict arg n
  if wordpos(n,"abs labs llabs strlen")>0 then return 1
  if wordpos(n,"memcmp strncmp")>0 then return 3
  return 2
::method libraryReturnType private
  use strict arg n
  if n=="labs" then return self~longType
  if n=="llabs" then return "llong"
  if wordpos(n,"strlen strspn strcspn")>0 then return self~sizeType
  return "int"
::method libraryPointer private
  use strict arg p,byteObject=0
  if \p~isA(.CPointer) then do
    if .CNumbers~raw(p)=0 then raise syntax 93.900 additional("UB_NULL: library input pointer")
    raise syntax 93.900 additional("TYPE: library input pointer")
  end
  if \p~nonnull then raise syntax 93.900 additional("UB_NULL: library input pointer")
  if p~isA(.CFunctionPointer) then raise syntax 93.900 additional("TYPE: library input object pointer")
  if byteObject then p=p~asType("uchar")
  if wordpos(.CTypeLayout~unqual(p~elementType),"char schar uchar uplainchar")=0 then raise syntax 93.900 additional("TYPE: library character pointer")
  return p
::method libraryByte private
  use strict arg p,i
  v=p~shift(i)~deref~read
  return .array~of(d2c(.CNumbers~raw(.CNumbers~convert("uchar",v))),.CNumbers~taintOf(v))
::method libraryString private
  use strict arg p
  p=self~libraryPointer(p)
  data=""; origin=""
  do i=0 to 10000
    b=self~libraryByte(p,i); data=data||b[1]; origin=.CNumbers~joinTaint(origin,b[2])
    if b[1]=="00"x then return .array~of(data,origin)
  end
  raise syntax 93.900 additional("LIMIT_STRING: library input budget")
::method checkedLibrary private
  expose dialect auditEnabled
  numeric digits 40
  use strict arg n,args
  if args~items\=self~libraryArity(n) then raise syntax 93.900 additional("TYPE: library arity" n)
  provider=self~foreignProvider
  if provider\==.nil then do
    if dialect~name\=="iso" | dialect~abi\=="linux-lp64" | self~byteOrder\=="little" then raise syntax 93.900 additional("FOREIGN_ABI: native provider requires ISO Linux LP64")
    if \auditEnabled then raise syntax 93.900 additional("FOREIGN_AUDIT: native calls require audit")
  end
  typ=self~libraryReturnType(n); origin=""; payload=.array~new
  select
    when wordpos(n,"abs labs llabs")>0 then do
      v=.CNumbers~convert(typ,args[1]); raw=.CNumbers~raw(v); origin=.CNumbers~taintOf(v)
      if raw<(-.CNumbers~limit(typ)) then raise syntax 93.900 additional("UB_OVERFLOW: absolute value unrepresentable")
      payload~append(raw)
      if provider==.nil then answer=abs(raw)
    end
    when n=="memcmp" | n=="strncmp" then do
      count=.CNumbers~raw(.CNumbers~convert(self~sizeType,args[3]))
      if count>10000 then raise syntax 93.900 additional("LIMIT_COPY: library input budget")
      origin=.CNumbers~taintOf(args[3])
      p=self~libraryPointer(args[1],n=="memcmp"); q=self~libraryPointer(args[2],n=="memcmp")
      a=""; b=""
      do i=0 to count-1
        x=self~libraryByte(p,i); y=self~libraryByte(q,i)
        a=a||x[1]; b=b||y[1]
        origin=.CNumbers~joinTaint(origin,.CNumbers~joinTaint(x[2],y[2]))
        if n=="strncmp" & (x[1]\==y[1] | x[1]=="00"x) then leave
      end
      /* For strncmp the first mismatch or NUL is decisive. Reduce the
         native extent to observed bytes, never fabricate unread guest data. */
      payload=.array~of(a,b,length(a))
      if provider==.nil then do
        answer=0
        if a\==b then do
          if a<<b then answer=-1
          else answer=1
        end
      end
    end
    otherwise do
      x=self~libraryString(args[1]); a=x[1]; origin=x[2]; payload~append(a)
      if n=="strlen" then do
        if provider==.nil then answer=length(a)-1
      end
      else do
        y=self~libraryString(args[2]); b=y[1]; origin=.CNumbers~joinTaint(origin,y[2]); payload~append(b)
        if provider==.nil then do
          if n=="strcmp" then do
            answer=0
            if a\==b then do
              if a<<b then answer=-1
              else answer=1
            end
          end
          else do
            answer=0
            do i=1 to length(a)-1
              found=pos(substr(a,i,1),left(b,length(b)-1))>0
              if (n=="strspn" & \found) | (n=="strcspn" & found) then leave
              answer+=1
            end
          end
        end
      end
    end
  end
  if provider\==.nil then do
    detail=.CForeignReplay~payloadKey(payload)
    event=self~record("FOREIGN_CALL",n,provider~identity,detail)
    answer=provider~invokeChecked(n,payload)
    if \datatype(answer,"W") then raise syntax 93.900 additional("FOREIGN_RESULT: noninteger return")
    if answer>.CNumbers~limit(typ) | (\.CNumbers~unsigned(typ) & answer<(-.CNumbers~limit(typ)-1)) | (.CNumbers~unsigned(typ) & answer<0) then raise syntax 93.900 additional("FOREIGN_RESULT: outside return carrier")
    self~record("FOREIGN_RETURN",n,provider~identity,answer,event)
    /* C specifies only the sign, not the magnitude of comparison results. */
    if wordpos(n,"memcmp strcmp strncmp")>0 then answer=sign(answer)
  end
  return .CNumbers~mark(.CNumbers~convert(typ,answer),origin)
::method tmFloorDiv private
  use strict arg a,b
  numeric digits 20
  q=a%b
  if a//b\=0 & ((a<0)\=(b<0)) then q-=1
  return q
::method tmCivil private
  /* Days since 1970-01-01 -> .array~(year,month,day), proleptic Gregorian. */
  use strict arg z
  numeric digits 20
  z+=719468
  era=self~tmFloorDiv(z,146097)
  doe=z-era*146097
  yoe=(doe-doe%1460+doe%36524-doe%146096)%365
  y=yoe+era*400
  doy=doe-(365*yoe+yoe%4-yoe%100)
  mp=(5*doy+2)%153
  d=doy-(153*mp+2)%5+1
  m=mp+3; if mp>=10 then m=mp-9
  if m<=2 then y+=1
  return .array~of(y,m,d)
::method tmDays private
  /* Civil date -> days since 1970-01-01. Month 1..12, day may overflow. */
  use strict arg y,m,d
  numeric digits 20
  if m<=2 then y-=1
  era=self~tmFloorDiv(y,400)
  yoe=y-era*400
  mp=m-3; if m<=2 then mp=m+9
  doy=(153*mp+2)%5+d-1
  doe=yoe*365+yoe%4-yoe%100+doy
  return era*146097+doe-719468
::method tmFields private
  /* Epoch seconds -> 9 tm fields (UTC), as an array in struct order. */
  use strict arg t
  numeric digits 20
  if t>253402300799 | t<(-62167219200) then raise syntax 93.900 additional("RANGE: time_t outside struct tm years 0..9999")
  days=self~tmFloorDiv(t,86400); secs=t-days*86400
  c=self~tmCivil(days)
  wday=(days+4)//7; if wday<0 then wday+=7
  yday=days-self~tmDays(c[1],1,1)
  return .array~of(secs//60,(secs//3600)%60,secs%3600,c[3],c[2]-1,c[1]-1900,wday,yday,0)
::method tmEpoch private
  /* tm fields (array) -> epoch seconds, normalising out-of-range fields
     the way mktime does: months and days and clock fields may overflow. */
  use strict arg f
  numeric digits 20
  months=f[6]*12+f[5]
  y=1900+self~tmFloorDiv(months,12); mon=months-self~tmFloorDiv(months,12)*12+1
  days=self~tmDays(y,mon,1)+(f[4]-1)
  return days*86400+f[3]*3600+f[2]*60+f[1]
::method tmEpochArg private
  use strict arg p,n
  if \p~isA(.CPointer) then do
    if .CNumbers~raw(p)=0 then raise syntax 93.900 additional("UB_NULL:" n "null time_t pointer")
    raise syntax 93.900 additional("TYPE:" n "requires time_t pointer")
  end
  if \p~nonnull then raise syntax 93.900 additional("UB_NULL:" n "null time_t pointer")
  return .CNumbers~raw(p~deref~read)
::method tmObject private
  use strict arg p,n
  if \p~isA(.CPointer) then do
    if .CNumbers~raw(p)=0 then raise syntax 93.900 additional("UB_NULL:" n "null struct tm pointer")
    raise syntax 93.900 additional("TYPE:" n "requires struct tm pointer")
  end
  if \p~nonnull then raise syntax 93.900 additional("UB_NULL:" n "null struct tm pointer")
  obj=p~deref~read
  if \obj~isA(.CStruct) then raise syntax 93.900 additional("TYPE:" n "requires struct tm")
  return obj
::method tmRead private
  use strict arg p,n
  obj=self~tmObject(p,n); f=.array~new
  do i=1 to 9
    f~append(.CNumbers~raw(obj~member(word("tm_sec tm_min tm_hour tm_mday tm_mon tm_year tm_wday tm_yday tm_isdst",i))~read))
  end
  return f
::method tmPointer private
  /* The one static struct tm gmtime/localtime return, overwritten by
     each call exactly as C specifies. */
  expose tmStatic structs
  use strict arg f
  if tmStatic==.nil then do
    if \structs~hasIndex("tm") then raise syntax 93.900 additional("TYPE: struct tm is not defined; include <time.h>")
    tmStatic=.CCell~new("struct:tm",self); tmStatic~label="library:tm"
    tmStatic~materialize(.CStruct~make("struct:tm",structs["tm"],structs,tmStatic~label,self))
  end
  obj=tmStatic~value
  do i=1 to 9
    obj~member(word("tm_sec tm_min tm_hour tm_mday tm_mon tm_year tm_wday tm_yday tm_isdst",i))~assign(f[i])
  end
  return .CPointer~new(tmStatic)
::method tmTextPointer private
  expose tmText structs
  use strict arg text
  if tmText==.nil then do
    ar=.CArray~new(64,"library:tmtext",self~plainCharType,structs,self)
    tmText=.CCell~new("array",self); tmText~label="library:tmtext"; tmText~materialize(ar)
  end
  ar=tmText~value
  do i=1 to length(text)
    ar~at(i-1)~assign(c2d(substr(text,i,1)))
  end
  ar~at(length(text))~assign(0)
  return .CPointer~new(.nil,ar,0)
::method tmCheckFields private
  use strict arg f,n
  if f[5]<0 | f[5]>11 | f[7]<0 | f[7]>6 | f[4]<1 | f[4]>31 | f[3]<0 | f[3]>23 | f[2]<0 | f[2]>59 | f[1]<0 | f[1]>61 then raise syntax 93.900 additional("RANGE:" n "struct tm field out of range")
::method tmAsctime private
  use strict arg f
  self~tmCheckFields(f,"asctime")
  return word("Sun Mon Tue Wed Thu Fri Sat",f[7]+1) word("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec",f[5]+1) right(f[4],2) right(f[3],2,"0")":"right(f[2],2,"0")":"right(f[1],2,"0") f[6]+1900||"0a"x
::method tmPad private
  use strict arg v,width,pad
  t=v""
  if pad=="-" then return t
  if length(t)>=width then return t
  if pad=="0" | pad=="" then return right(t,width,"0")
  return right(t,width)
::method tmStrftime private
  use strict arg args
  numeric digits 20
  dst=args[1]; max=.CNumbers~raw(.CNumbers~convert(self~sizeType,args[2]))
  fmt=self~readString(args[3]); f=self~tmRead(args[4],"strftime")
  self~tmCheckFields(f,"strftime")
  if \dst~isA(.CPointer) then raise syntax 93.900 additional("TYPE: strftime destination pointer")
  out=""; i=1
  do while i<=length(fmt)
    ch=substr(fmt,i,1)
    if ch\="%" then do; out=out||ch; i+=1; iterate; end
    i+=1
    if i>length(fmt) then raise syntax 93.900 additional("STRFTIME: trailing % in format")
    pad=""; width=0
    do while pos(substr(fmt,i,1),"-_0")>0
      pad=substr(fmt,i,1); i+=1
    end
    do while i<=length(fmt) & datatype(substr(fmt,i,1),"W")
      width=width*10+substr(fmt,i,1); i+=1
    end
    if i>length(fmt) then raise syntax 93.900 additional("STRFTIME: trailing % in format")
    spec=substr(fmt,i,1); i+=1
    year=f[6]+1900; hour12=f[3]//12; if hour12=0 then hour12=12
    select
      when spec=="%" then piece="%"
      when spec=="n" then piece="0a"x
      when spec=="t" then piece="09"x
      when spec=="Y" then piece=self~tmPad(year,max(width,4),pad)
      when spec=="y" then piece=self~tmPad(year//100,2,"0")
      when spec=="C" then piece=self~tmPad(self~tmFloorDiv(year,100),2,"0")
      when spec=="m" then piece=self~tmPad(f[5]+1,max(width,2),pad)
      when spec=="d" then piece=self~tmPad(f[4],max(width,2),pad)
      when spec=="e" then piece=self~tmPad(f[4],2," ")
      when spec=="H" then piece=self~tmPad(f[3],max(width,2),pad)
      when spec=="k" then piece=self~tmPad(f[3],2," ")
      when spec=="I" then piece=self~tmPad(hour12,max(width,2),pad)
      when spec=="l" then piece=self~tmPad(hour12,2," ")
      when spec=="M" then piece=self~tmPad(f[2],max(width,2),pad)
      when spec=="S" then piece=self~tmPad(f[1],max(width,2),pad)
      when spec=="j" then piece=self~tmPad(f[8]+1,max(width,3),pad)
      when spec=="p" then do; piece="AM"; if f[3]>=12 then piece="PM"; end
      when spec=="P" then do; piece="am"; if f[3]>=12 then piece="pm"; end
      when spec=="a" then piece=word("Sun Mon Tue Wed Thu Fri Sat",f[7]+1)
      when spec=="A" then piece=word("Sunday Monday Tuesday Wednesday Thursday Friday Saturday",f[7]+1)
      when spec=="b" | spec=="h" then piece=word("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec",f[5]+1)
      when spec=="B" then piece=word("January February March April May June July August September October November December",f[5]+1)
      when spec=="w" then piece=f[7]
      when spec=="u" then do; piece=f[7]; if piece=0 then piece=7; end
      when spec=="U" then piece=self~tmPad((f[8]-f[7]+7)%7,2,"0")
      when spec=="W" then do; wd=f[7]-1; if wd<0 then wd=6; piece=self~tmPad((f[8]-wd+7)%7,2,"0"); end
      when spec=="F" then piece=self~tmPad(year,4,"0")"-"right(f[5]+1,2,"0")"-"right(f[4],2,"0")
      when spec=="D" | spec=="x" then piece=right(f[5]+1,2,"0")"/"right(f[4],2,"0")"/"right(year//100,2,"0")
      when spec=="T" | spec=="X" then piece=right(f[3],2,"0")":"right(f[2],2,"0")":"right(f[1],2,"0")
      when spec=="R" then piece=right(f[3],2,"0")":"right(f[2],2,"0")
      when spec=="r" then do; ap="AM"; if f[3]>=12 then ap="PM"; piece=right(hour12,2,"0")":"right(f[2],2,"0")":"right(f[1],2,"0") ap; end
      when spec=="c" then piece=word("Sun Mon Tue Wed Thu Fri Sat",f[7]+1) word("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec",f[5]+1) right(f[4],2) right(f[3],2,"0")":"right(f[2],2,"0")":"right(f[1],2,"0") year
      when spec=="s" then piece=self~tmEpoch(f)
      when spec=="z" then piece="+0000"
      when spec=="Z" then piece="UTC"
      when spec=="G" | spec=="g" | spec=="V" then do
        days=self~tmDays(year,f[5]+1,f[4])
        isoWd=f[7]; if isoWd=0 then isoWd=7
        thurs=days+(4-isoWd)
        isoYear=self~tmCivil(thurs)[1]
        week=(thurs-self~tmDays(isoYear,1,1))%7+1
        if spec=="G" then piece=self~tmPad(isoYear,4,pad)
        else if spec=="g" then piece=self~tmPad(isoYear//100,2,"0")
        else piece=self~tmPad(week,2,"0")
      end
      otherwise raise syntax 93.900 additional("STRFTIME: unsupported conversion %"spec)
    end
    out=out||piece
    if length(out)>10000 then raise syntax 93.900 additional("LIMIT_STRING: strftime budget")
  end
  if length(out)+1>max then return .CNumbers~convert(self~sizeType,0)
  do i=1 to length(out)
    dst~shift(i-1)~deref~assign(c2d(substr(out,i,1)))
  end
  dst~shift(length(out))~deref~assign(0)
  return .CNumbers~convert(self~sizeType,length(out))

::method builtin
  expose clockMode clockCalls tmStatic tmText output input inputPos eofSeen fileStore structs
  numeric digits 40
  use strict arg n,args
  if n=="scanf" | n=="sscanf" then return self~scanFormatted(n,args)
  if wordpos(n,"fopen fread fwrite fclose fseek ftell rewind fflush")>0 then return fileStore~call(n,args)
  if wordpos(n,"fgetc getc")>0 & args~items=1 then do
    if fileStore~recognizes(args[1]) then return fileStore~call(n,args)
  end
  if n=="fgets" & args~items=3 then do
    if fileStore~recognizes(args[3]) then return fileStore~call(n,args)
  end
  if wordpos(n,"feof ferror clearerr")>0 & args~items=1 then do
    if fileStore~recognizes(args[1]) then return fileStore~call(n,args)
  end
  if n=="time" then do
    if args~items\=1 then raise syntax 93.900 additional("TYPE: time arity")
    now=self~clockNow
    p=args[1]
    if p~isA(.CPointer) then do
      if p~nonnull then do
        if left(p~elementType,6)=="const:" then raise syntax 93.900 additional("TYPE_CONST: time destination")
        p~deref~assign(.CNumbers~convert(self~longType,now))
      end
    end
    else if .CNumbers~raw(p)\=0 then raise syntax 93.900 additional("TYPE: time pointer or NULL")
    return .CNumbers~convert(self~longType,now)
  end
  if n=="clock" then do
    if args~items\=0 then raise syntax 93.900 additional("TYPE: clock arity")
    if clockMode=="real" then return .CNumbers~convert(self~longType,((.DateTime~new~ticks-self~clockStart)*1000000)//1)
    clockCalls+=1
    return .CNumbers~convert(self~longType,(clockCalls-1)*1000)
  end
  if n=="difftime" then do
    if args~items\=2 then raise syntax 93.900 additional("TYPE: difftime arity")
    return .CFloat~convert("double",.CNumbers~raw(args[1])-.CNumbers~raw(args[2]))
  end
  if n=="gmtime" | n=="localtime" then do
    /* localtime is UTC here: the host timezone is never consulted, so a
       deterministic run stays deterministic. Named in README. */
    if args~items\=1 then raise syntax 93.900 additional("TYPE:" n "arity")
    return self~tmPointer(self~tmFields(self~tmEpochArg(args[1],n)))
  end
  if n=="ctime" then do
    if args~items\=1 then raise syntax 93.900 additional("TYPE: ctime arity")
    return self~tmTextPointer(self~tmAsctime(self~tmFields(self~tmEpochArg(args[1],n))))
  end
  if n=="asctime" then do
    if args~items\=1 then raise syntax 93.900 additional("TYPE: asctime arity")
    return self~tmTextPointer(self~tmAsctime(self~tmRead(args[1],n)))
  end
  if n=="mktime" then do
    if args~items\=1 then raise syntax 93.900 additional("TYPE: mktime arity")
    f=self~tmRead(args[1],n)
    epoch=self~tmEpoch(f)
    /* mktime writes the normalised fields back, tm_isdst 0 in UTC. */
    nf=self~tmFields(epoch)
    obj=self~tmObject(args[1],n)
    do i=1 to 9
      obj~member(word("tm_sec tm_min tm_hour tm_mday tm_mon tm_year tm_wday tm_yday tm_isdst",i))~assign(nf[i])
    end
    return .CNumbers~convert(self~longType,epoch)
  end
  if n=="strftime" then do
    if args~items\=4 then raise syntax 93.900 additional("TYPE: strftime arity")
    return self~tmStrftime(args)
  end
  select
    when n=="malloc" | n=="calloc" then do
      if n=="malloc" then do
        if args~items\=1 then raise syntax 93.900 additional("TYPE: malloc arity")
        nbytes=.CNumbers~raw(.CNumbers~convert(self~sizeType,args[1]))
        if \self~allocationAttempt("malloc",nbytes) then return .CPointer~new(.nil,.nil,0,"void")
        return self~allocate(nbytes)
      end
      if args~items\=2 then raise syntax 93.900 additional("TYPE: calloc arity")
      numeric digits 40
      count=.CNumbers~raw(.CNumbers~convert(self~sizeType,args[1]))*.CNumbers~raw(.CNumbers~convert(self~sizeType,args[2]))
      if \self~allocationAttempt("calloc",count,count>.CNumbers~limit(self~sizeType)) then return .CPointer~new(.nil,.nil,0,"void")
      return self~allocate(count,1)
    end
    when n=="free" then do
      if args~items\=1 then raise syntax 93.900 additional("TYPE: free arity")
      p=args[1]
      if \p~isA(.CPointer) then p=.CCell~new("ptr:void")~assign(p)
      if left(p~elementType,6)=="const:" then raise syntax 93.900 additional("TYPE_CONST: free argument")
      self~freePointer(p); return .nil
    end
    when n=="realloc" then do
      if args~items\=2 then raise syntax 93.900 additional("TYPE: realloc arity")
      p=args[1]; count=.CNumbers~raw(.CNumbers~convert(self~sizeType,args[2]))
      if \p~isA(.CPointer) then p=.CCell~new("ptr:void")~assign(p)
      if left(p~elementType,6)=="const:" then raise syntax 93.900 additional("TYPE_CONST: realloc argument")
      if \p~nonnull then do
        if \self~allocationAttempt("realloc",count) then return .CPointer~new(.nil,.nil,0,"void")
        return self~allocate(count)
      end
      ar=p~region
      if ar==.nil then raise syntax 93.900 additional("UB_INVALID_FREE: realloc nonheap pointer")
      if \ar~heap | p~offset\=0 | \ar~alive then ar~fault(p~offset,"UB_INVALID_FREE: invalid realloc pointer")
      if \self~allocationAttempt("realloc",count) then return .CPointer~new(.nil,.nil,0,"void")
      if count=0 then do
        self~freePointer(p); return .CPointer~new(.nil)
      end
      q=self~allocate(count)
      do i=0 to min(count,ar~cells~items)-1
        old=ar~at(i)
        if old~value\==.nil then q~region~transferByte(i,old~read,ar~tagAt(i),ar~partAt(i))
        else do
          state=.CBitField~partialState(old)
          if state\==.nil then do
            q~region~transferByte(i,.nil,ar~tagAt(i),ar~partAt(i))
            .CBitField~restore(q~region~at(i),state)
          end
        end
      end
      self~freePointer(p); return q
    end
    when n=="memcpy" | n=="memmove" then do
      if args~items\=3 then raise syntax 93.900 additional("TYPE: copy arity")
      return self~copyBytes(args[1],args[2],.CNumbers~raw(.CNumbers~convert(self~sizeType,args[3])),n=="memmove")
    end
    when n=="memset" then do
      if args~items\=3 then raise syntax 93.900 additional("TYPE: memset arity")
      p=args[1]; count=.CNumbers~raw(.CNumbers~convert(self~sizeType,args[3]))
      if count<0 | count>10000 then raise syntax 93.900 additional("LIMIT_COPY: memset budget")
      if \p~isA(.CPointer) then raise syntax 93.900 additional("TYPE: memset pointer")
      original=p
      if left(p~elementType,6)=="const:" then raise syntax 93.900 additional("TYPE_CONST: memset destination")
      p=p~asType("uchar")
      if wordpos(.CTypeLayout~unqual(p~elementType),"char schar uchar uplainchar")=0 then raise syntax 93.900 additional("TYPE: byte regions required")
      v=.CNumbers~convert("uchar",args[2]); targets=.array~new
      do i=0 to count-1
        c=p~shift(i)~deref
        if c~readonly then c~reject("UB_READONLY: memset string literal")
        targets~append(c)
      end
      do c over targets
        c~assign(v)
      end
      return original
    end
    when n=="strcpy" | n=="strcat" then do
      if args~items\=2 then raise syntax 93.900 additional("TYPE: string copy arity")
      dst=args[1]; src=args[2]
      count=length(self~readString(src))+1
      if n=="strcat" then dst=dst~shift(length(self~readString(dst)))
      self~copyBytes(dst,src,count,0)
      return args[1]
    end
    when wordpos(n,"isalnum isalpha isblank iscntrl isdigit isgraph islower isprint ispunct isspace isupper isxdigit tolower toupper")>0 then do
      if args~items\=1 then raise syntax 93.900 additional("TYPE: ctype arity")
      v=.CNumbers~convert("int",args[1]); c=.CNumbers~raw(v)
      if c< -1 | c>255 then raise syntax 93.900 additional("UB_CTYPE: argument must be EOF or unsigned char")
      upper=c>=65 & c<=90; lower=c>=97 & c<=122; digit=c>=48 & c<=57
      graph=c>=33 & c<=126; blank=c=9 | c=32; space=blank | (c>=10 & c<=13)
      select
        when n=="isalnum" then r=upper | lower | digit
        when n=="isalpha" then r=upper | lower
        when n=="isblank" then r=blank
        when n=="iscntrl" then r=(c>=0 & c<=31) | c=127
        when n=="isdigit" then r=digit
        when n=="isgraph" then r=graph
        when n=="islower" then r=lower
        when n=="isprint" then r=c>=32 & c<=126
        when n=="ispunct" then r=graph & \upper & \lower & \digit
        when n=="isspace" then r=space
        when n=="isupper" then r=upper
        when n=="isxdigit" then r=digit | (c>=65 & c<=70) | (c>=97 & c<=102)
        when n=="tolower" then r=c+32*upper
        otherwise r=c-32*lower
      end
      return .CNumbers~convert("int",self~taint(r,.CNumbers~taintOf(v)))
    end
    when n=="strchr" | n=="strrchr" then do
      if args~items\=2 then raise syntax 93.900 additional("TYPE: string search arity")
      p=self~libraryPointer(args[1]); target=d2c(.CNumbers~raw(.CNumbers~convert("uchar",args[2])))
      found=-1
      do i=0 to 10000
        b=self~libraryByte(p,i)
        if b[1]==target & (found<0 | n=="strrchr") then found=i
        if b[1]=="00"x then do
          if found>=0 then return p~shift(found)
          return .CPointer~new(.nil,.nil,0,self~plainCharType)
        end
      end
      raise syntax 93.900 additional("LIMIT_STRING: string search budget")
    end
    when n=="strstr" then do
      if args~items\=2 then raise syntax 93.900 additional("TYPE: strstr arity")
      p=self~libraryPointer(args[1]); needle=self~readString(args[2])
      if needle=="" then return p
      hay=self~readString(p); at=pos(needle,hay)
      if at=0 then return .CPointer~new(.nil,.nil,0,self~plainCharType)
      return p~shift(at-1)
    end
    when n=="strdup" then do
      if args~items\=1 then raise syntax 93.900 additional("TYPE: strdup arity")
      count=length(self~readString(args[1]))+1
      if \self~allocationAttempt("malloc",count) then return .CPointer~new(.nil,.nil,0,self~plainCharType)
      p=self~allocate(count)~asType(self~plainCharType)
      self~copyBytes(p,args[1],count,0)
      return p
    end
    when n=="strncpy" then do
      if args~items\=3 then raise syntax 93.900 additional("TYPE: strncpy arity")
      count=.CNumbers~raw(.CNumbers~convert(self~sizeType,args[3]))
      if count>10000 then raise syntax 93.900 additional("LIMIT_COPY: strncpy budget")
      dst=self~libraryPointer(args[1]); src=self~libraryPointer(args[2])
      /* Read only the permitted source prefix; validate all destinations
         before modifying any and reject overlapping source/destination. */
      data=.array~new; targets=.array~new; sourceKeys=.table~new; ended=0
      do i=0 to count-1
        if ended then v=.CNumbers~convert("uchar",0)
        else do
          c=src~shift(i)~deref; v=c~read; sourceKeys[c~representationKey]=1
          ended=.CNumbers~raw(v)=0
        end
        data~append(v); c=dst~shift(i)~deref
        if c~readonly then c~reject("UB_READONLY: strncpy destination")
        targets~append(c)
      end
      do c over targets
        if sourceKeys~hasIndex(c~representationKey) then c~reject("UB_OVERLAP: strncpy ranges overlap")
      end
      do i=1 to count
        targets[i]~assign(data[i])
      end
      return args[1]
    end
    when wordpos(n,"strtol strtoul strtoll strtoull atoi atol atoll")>0 then return self~convertStringNumber(n,args)
    when wordpos(n,"strtof strtod strtold atof")>0 then return self~convertStringFloat(n,args)
    when n=="__rexx_stdout" then do
      if args~items\=0 then raise syntax 93.900 additional("TYPE: stdout arity")
      return self~virtualStdout
    end
    when n=="__rexx_stdin" then do
      if args~items\=0 then raise syntax 93.900 additional("TYPE: stdin arity")
      return self~virtualStdin
    end
    when wordpos(n,"feof ferror clearerr")>0 then do
      if args~items\=1 then raise syntax 93.900 additional("TYPE: stream status arity")
      self~checkStdin(args[1])
      if n=="feof" then return eofSeen
      if n=="clearerr" then do; self~streamAdvance(inputPos,0); return .nil; end
      return 0
    end
    when n=="getchar" | n=="fgetc" | n=="getc" then do
      if n=="getchar" then do
        if args~items\=0 then raise syntax 93.900 additional("TYPE: getchar arity")
      end
      else do
        if args~items\=1 then raise syntax 93.900 additional("TYPE: fgetc arity")
        self~checkStdin(args[1])
      end
      if inputPos>length(input) then do; self~streamAdvance(inputPos,1); return -1; end
      byteValue=c2d(substr(input,inputPos,1)); self~streamAdvance(inputPos+1,eofSeen)
      return self~taint(byteValue,"stdin")
    end
    when n=="fgets" then do
      if args~items\=3 then raise syntax 93.900 additional("TYPE: fgets arity")
      p=args[1]; count=.CNumbers~raw(.CNumbers~convert("int",args[2]))
      self~checkStdin(args[3])
      if count<1 then raise syntax 93.900 additional("API_ARGUMENT: fgets size must be positive")
      if count>10001 then raise syntax 93.900 additional("LIMIT_STRING: fgets size budget")
      if \p~isA(.CPointer) then raise syntax 93.900 additional("TYPE: fgets character pointer required")
      if wordpos(.CTypeLayout~unqual(p~elementType),"char schar uchar uplainchar")=0 then raise syntax 93.900 additional("TYPE: fgets character pointer required")
      if \p~nonnull then raise syntax 93.900 additional("UB_NULL: fgets destination")
      if count>1 & inputPos>length(input) then do
        self~streamAdvance(inputPos,1); return .CPointer~new(.nil,.nil,0,self~plainCharType)
      end
      data=.array~new; nextPos=inputPos; nextEof=eofSeen
      do while data~items<count-1
        if nextPos>length(input) then do; nextEof=1; leave; end
        ch=substr(input,nextPos,1); nextPos+=1
        data~append(self~taint(c2d(ch),"stdin"))
        if ch=="0a"x then leave
      end
      data~append(0); targets=.array~new
      do i=1 to data~items
        c=p~shift(i-1)~deref
        if c~readonly then c~reject("UB_READONLY: fgets destination")
        targets~append(c)
      end
      do i=1 to data~items; targets[i]~assign(data[i]); end
      self~streamAdvance(nextPos,nextEof)
      return p~asType(self~plainCharType)
    end
    when n=="putchar" then do
      if args~items\=1 then raise syntax 93.900 additional("TYPE: putchar arity")
      c=.CNumbers~raw(.CNumbers~convert("uchar",args[1]))
      output=output||d2c(c)
      return c
    end
    when n=="puts" then do
      if args~items\=1 then raise syntax 93.900 additional("TYPE: puts arity")
      output=output||self~readString(args[1])||"0a"x
      return 0
    end
    when n=="strlen" then do
      if args~items\=1 then raise syntax 93.900 additional("TYPE: strlen arity")
      return .CNumbers~convert(self~sizeType,length(self~readString(args[1])))
    end
    when n=="strcmp" then do
      if args~items\=2 then raise syntax 93.900 additional("TYPE: strcmp arity")
      a=self~readString(args[1]); b=self~readString(args[2])
      if a==b then return 0
      if a<<b then return -1
      return 1
    end
    when wordpos(n,"printf fprintf sprintf snprintf")>0 then do
      fmtarg=1
      if n=="sprintf" | n=="fprintf" then fmtarg=2
      if n=="snprintf" then fmtarg=3
      if args~items<fmtarg then raise syntax 93.900 additional("TYPE: formatted output arity")
      fmt=self~readString(args[fmtarg])
      if self~stringTaint(args[fmtarg])\="" then raise syntax 93.900 additional("SEC_TAINT: format sink" n)
      ix=1; argi=fmtarg+1; out=""; outTaint=""
      sources=.array~of(.array~of(args[fmtarg],length(fmt)+1))
      do while ix<=length(fmt)
        c=substr(fmt,ix,1); ix+=1
        if c\="%" then do
          out=out||c; iterate
        end
        c=substr(fmt,ix,1); ix+=1
        if c=="%" then do
          out=out||"%"; iterate
        end
        field=0; precision=-1; flags=""; sign=""; prefix=""
        do while ix<=length(fmt)
          if pos(c,"-+ #0")==0 then leave
          if pos(c,flags)=0 then flags=flags||c
          c=substr(fmt,ix,1); ix+=1
        end
        leftAlign=pos("-",flags)>0; zeroPad=pos("0",flags)>0
        if c=="*" then do
          if argi>args~items then raise syntax 93.900 additional("UB_FORMAT: missing printf width")
          v=self~formatIntegerArg(args[argi],"int",0); argi+=1
          outTaint=.CNumbers~joinTaint(outTaint,.CNumbers~taintOf(v))
          field=.CNumbers~raw(v)
          if field<0 then do; field=-field; leftAlign=1; end
          c=substr(fmt,ix,1); ix+=1
        end
        else do while c\=="" & pos(c,"0123456789")>0
          field=field*10+c
          if field>10000 then raise syntax 93.900 additional("LIMIT_FORMAT: field width")
          c=substr(fmt,ix,1); ix+=1
        end
        if field>10000 then raise syntax 93.900 additional("LIMIT_FORMAT: field width")
        if c=="." then do
          precision=0; c=substr(fmt,ix,1); ix+=1
          if c=="*" then do
            if argi>args~items then raise syntax 93.900 additional("UB_FORMAT: missing printf precision")
            v=self~formatIntegerArg(args[argi],"int",0); argi+=1
            outTaint=.CNumbers~joinTaint(outTaint,.CNumbers~taintOf(v))
            precision=max(-1,.CNumbers~raw(v))
            c=substr(fmt,ix,1); ix+=1
          end
          else do while c\=="" & pos(c,"0123456789")>0
            precision=precision*10+c
            if precision>10000 then raise syntax 93.900 additional("LIMIT_FORMAT: precision")
            c=substr(fmt,ix,1); ix+=1
          end
          if precision>10000 then raise syntax 93.900 additional("LIMIT_FORMAT: precision")
        end
        width=""
        if c=="h" | c=="l" then do
          width=c; c=substr(fmt,ix,1); ix+=1
          if c==width then do; width=width||c; c=substr(fmt,ix,1); ix+=1; end
        end
        else if wordpos(c,"j z t L")>0 then do; width=c; c=substr(fmt,ix,1); ix+=1; end
        if c=="n" then raise syntax 93.900 additional("SEC_FORMAT_N: printf write-count conversion refused by policy")
        if c=="" | ix>length(fmt)+1 then raise syntax 93.900 additional("UB_FORMAT: unfinished printf conversion")
        if argi>args~items then raise syntax 93.900 additional("UB_FORMAT: missing printf argument")
        v=args[argi]; argi+=1
        select
          when c=="s" & width="" then do
            if verify(flags,"-")>0 then raise syntax 93.900 additional("UB_FORMAT: invalid string flags")
            row=self~formatString(v,precision)
            piece=row[1]; sources~append(.array~of(v,row[2]))
            outTaint=.CNumbers~joinTaint(outTaint,row[3])
            zeroPad=0
          end
          when c=="c" & width="" then do
            if verify(flags,"-")>0 | precision>=0 then raise syntax 93.900 additional("UB_FORMAT: invalid character flags or precision")
            v=self~formatIntegerArg(v,"int"); piece=d2c(.CNumbers~raw(.CNumbers~convert("uchar",v)))
            zeroPad=0
          end
          when wordpos(c,"f F e E g G a A")>0 & (width=="" | width=="l" | width=="L") then do
            if \v~isA(.CFloat) then raise syntax 93.900 additional("UB_FORMAT: floating argument required")
            /* %Lf takes a long double and nothing else; %f takes the
               double a float promotes to. A mismatch is refused, never
               silently narrowed or widened. */
            if width=="L" then do
              if v~type\=="ldouble" then raise syntax 93.900 additional("UB_FORMAT: long double argument required")
            end
            else do
              if v~type=="ldouble" then raise syntax 93.900 additional("UB_FORMAT: long double argument needs L length")
              v=.CFloat~convert("double",v)
            end
            if precision>100 then raise syntax 93.900 additional("LIMIT_FORMAT: floating precision")
            if v~negative then sign="-"
            else if pos("+",flags)>0 then sign="+"
            else if pos(" ",flags)>0 then sign=" "
            upper=wordpos(c,"F E G A")>0; alternate=pos("#",flags)>0
            select
              when wordpos(c,"f F")>0 then do
                if precision<0 then precision=6
                piece=v~fixed(precision,alternate)
              end
              when wordpos(c,"e E")>0 then do
                if precision<0 then precision=6
                piece=v~scientific(precision,alternate,upper)
              end
              when wordpos(c,"g G")>0 then do
                if precision<0 then precision=6
                piece=v~general(precision,alternate,upper)
              end
              otherwise piece=v~hexFloat(precision,alternate,upper)
            end
            /* Zero padding goes after a 0x prefix, as for integers. */
            if left(piece,2)=="0x" | left(piece,2)=="0X" then do; prefix=left(piece,2); piece=substr(piece,3); end
          end
          when wordpos(c,"d i u x X o")>0 then do
            u=wordpos(c,"u x X o")>0
            t=self~formatIntegerType(width,u)
            v=self~formatIntegerArg(v,.CNumbers~promoteType(t))
            v=.CNumbers~convert(t,v)
            num=.CNumbers~raw(v)
            if \u then do
              if num<0 then do; sign="-"; num=-num; end
              else if pos("+",flags)>0 then sign="+"
              else if pos(" ",flags)>0 then sign=" "
            end
            piece=self~formatDigits(num,c)
            if precision=0 & num=0 then piece=""
            if precision>length(piece) then piece=copies("0",precision-length(piece))||piece
            if pos("#",flags)>0 then do
              select
                when c=="o" then do; if left(piece,1)\=="0" then prefix="0"; end
                when c=="x" & num\=0 then prefix="0x"
                when c=="X" & num\=0 then prefix="0X"
                when c=="x" | c=="X" then nop
                otherwise raise syntax 93.900 additional("UB_FORMAT: invalid alternate format")
              end
            end
            if precision>=0 then zeroPad=0
          end
          otherwise raise syntax 93.900 additional("API_FORMAT: unsupported printf conversion" width||c)
        end
        outTaint=.CNumbers~joinTaint(outTaint,.CNumbers~taintOf(v))
        gap=max(0,field-length(sign)-length(prefix)-length(piece))
        if leftAlign then piece=sign||prefix||piece||copies(" ",gap)
        else if zeroPad then piece=sign||prefix||copies("0",gap)||piece
        else piece=copies(" ",gap)||sign||prefix||piece
        out=out||piece
        if length(out)>100000 then raise syntax 93.900 additional("LIMIT_FORMAT: output size")
      end
      if length(out)>100000 then raise syntax 93.900 additional("LIMIT_FORMAT: output size")
      if n=="printf" then output=output||out
      else if n=="fprintf" then do
        stream=args[1]
        if \stream~isA(.CPointer) then raise syntax 93.900 additional("API_STREAM: fprintf stream required")
        if stream~same(self~virtualStdout) then output=output||out
        else do
          if \fileStore~recognizes(stream) then raise syntax 93.900 additional("API_STREAM: fprintf requires stdout or virtual file")
          /* Use the same audited virtual file writer, including bounded
             transfer, fault injection and taint. No host file is opened. */
          if length(out)>10000 then raise syntax 93.900 additional("LIMIT_FILE: formatted transfer request")
          ar=.CArray~new(max(1,length(out)),self~objectLabel("fprintf"),self~plainCharType,structs,self)
          do j=1 to length(out)
            ar~at(j-1)~assign(self~taint(c2d(substr(out,j,1)),outTaint))
          end
          ptr=.CPointer~new(.nil,ar,0)
          count=.CNumbers~raw(fileStore~call("fwrite",.array~of(ptr,1,length(out),stream)))
          ar~expire
          if count\=length(out) then return -1
        end
      end
      else do
        count=length(out)+1
        if n=="snprintf" then count=min(count,.CNumbers~raw(.CNumbers~convert(self~sizeType,args[2])))
        if count>0 then do
          p=args[1]
          if \p~isA(.CPointer) then raise syntax 93.900 additional("TYPE: formatted output destination pointer")
          if wordpos(.CTypeLayout~unqual(p~elementType),"char schar uchar uplainchar")=0 then raise syntax 93.900 additional("TYPE: formatted output requires character destination")
          targets=.array~new
          dk=p~addressKey
          do source over sources
            if source[2]=0 then iterate
            sk=source[1]~addressKey
            if dk[1]\==.nil & dk[1]==sk[1] then do
              if dk[2]<sk[2]+source[2] & sk[2]<dk[2]+count then raise syntax 93.900 additional("UB_OVERLAP: formatted output source and destination overlap")
            end
          end
          do j=0 to count-1
            cell=p~shift(j)~deref
            if cell~readonly then cell~reject("UB_READONLY: formatted output destination")
            if cell~isA(.CCell) then if cell~isConst then cell~reject("TYPE_CONST: formatted output destination")
            targets~append(cell)
          end
          do j=1 to count-1
            targets[j]~assign(self~taint(c2d(substr(out,j,1)),outTaint))
          end
          targets[count]~assign(0)
        end
      end
      return length(out)
    end
    otherwise raise syntax 93.900 additional("INTERNAL: unknown builtin")
  end
::method layout
  /* v0.43: layout is a pure function of the type, this run's struct
     definitions and the dialect pointer size; the cache is cleared
     at each run and on a dialect change. Callers only read the row. */
  expose structs layoutCache
  use strict arg typ
  info=layoutCache~at(typ)
  if info\==.nil then return info
  info=.CTypeLayout~layout(typ,structs,self~pointerBytes)
  layoutCache[typ]=info
  return info
 
::class CTypeLayout
::method unqual class
  use strict arg t
  if left(t,6)=="const:" then return substr(t,7)
  return t
::method qualifiedPointer class
  use strict arg t
  if t=="ptr" then et="int"
  else if left(t,4)=="ptr:" then et=substr(t,5)
  else raise syntax 93.900 additional("TYPE_CONST: pointer type required")
  if wordpos(et,"void bool char schar uchar uplainchar short ushort int uint long ulong long32 ulong32 llong ullong float double ldouble")==0 & left(et,7)\=="struct:" & left(et,6)\=="array:" & left(et,4)\=="ptr:" & et\=="ptr" & left(et,6)\=="const:" then raise syntax 93.900 additional("TYPE_CONST: const pointee must be scalar or void")
  return "ptr:const:"||et
::method pointerCompatible class
  use strict arg actual,expected
  a=self~unqual(actual); b=self~unqual(expected)
  if left(actual,6)=="const:" & left(expected,6)\=="const:" then raise syntax 93.900 additional("TYPE_CONST: discarded const pointer qualifier")
  if a==b then return 1
  if a=="void" | b=="void" then do
    if left(a,3)\=="fn:" & left(b,3)\=="fn:" then return 1
  end
  return 0
::method isUnion class
  use strict arg typ
  return left(typ,13)=="struct:$union"
::method memberNames class
  use strict arg typ,defs
  out=.array~new
  do f over defs[substr(typ,8)]
    if left(f[2],5)=="$anon" then do n over self~memberNames(f[1],defs); out~append(n); end
    else if left(f[2],7)\=="$bitpad" then out~append(f[2])
  end
  return out
::method memberPath class
  use strict arg typ,name,defs
  fs=defs[substr(typ,8)]
  if fs==.nil then return .nil
  do f over fs
    if f[2]==name then return .array~of(f)
    if left(f[2],5)=="$anon" then do
      tail=self~memberPath(f[1],name,defs)
      if tail\==.nil then do
        out=.array~of(f)
        do row over tail; out~append(row); end
        return out
      end
    end
  end
  return .nil
::method hasBitfields class
  use strict arg fs
  if fs==.nil then return 0
  do f over fs; if f~items>=3 then return 1; end
  return 0
::method visibleFields class
  use strict arg fs
  out=.array~new
  do f over fs; if left(f[2],7)\=="$bitpad" then out~append(f); end
  return out
/* Int allocation units; allocation proceeds from low address toward high
   address. The selected guest byte order maps bit position within each byte.
   Ordinary fields follow the next available byte and their own alignment. */
::method isPacked class
  use strict arg typ,defs
  if left(typ,7)\=="struct:" then return 0
  return defs~hasIndex(substr(typ,8)||"$packed")
::method fieldPlan class
  use strict arg typ,fs,defs,pointerBytes
  numeric digits 40
  bits=0; align=1; rows=.array~new; union=self~isUnion(typ); packed=self~isPacked(typ,defs)
  do f over fs
    if f~items>=3 then do
      w=f[3]; named=left(f[2],7)\=="$bitpad"
      if w=0 then do
        if \union & \packed then bits=trunc((bits+31)/32)*32
        rows~append(.array~of(f,0,0))
        iterate
      end
      if named & \packed then align=max(align,4)
      if union then do
        start=0; bits=max(bits,w)
      end
      else do
        if \packed & bits//32+w>32 then bits=trunc((bits+31)/32)*32
        start=bits; bits+=w
      end
      rows~append(.array~of(f,trunc(start/8),start))
    end
    else do
      info=self~layout(f[1],defs,pointerBytes)
      if \packed then align=max(align,info[2])
      if union then do; at=0; bits=max(bits,info[1]*8); end
      else do
        memberAlign=info[2]; if packed then memberAlign=1
        at=trunc((trunc((bits+7)/8)+memberAlign-1)/memberAlign)*memberAlign
        bits=(at+info[1])*8
      end
      rows~append(.array~of(f,at,-1))
    end
  end
  size=trunc((trunc((bits+7)/8)+align-1)/align)*align
  return .array~of(size,align,rows)
::method layout class
  use strict arg typ,structs,pointerBytes
  numeric digits 40
  typ=self~unqual(typ)
  if left(typ,3)=="fn:" then raise syntax 93.900 additional("TYPE: sizeof or alignof a function type is not modeled")
  if typ=="ptr" | left(typ,4)=="ptr:" then return .array~of(pointerBytes,pointerBytes)
  if left(typ,6)=="array:" then do
    parse var typ "array:" extent ":" et
    info=self~layout(et,structs,pointerBytes)
    return .array~of(extent*info[1],info[2])
  end
  if left(typ,7)=="struct:" then do
    offset=0; maxAlign=1
    if structs[substr(typ,8)]==.nil then raise syntax 93.900 additional("TYPE: incomplete struct layout")
    if self~hasBitfields(structs[substr(typ,8)]) then do
      plan=self~fieldPlan(typ,structs[substr(typ,8)],structs,pointerBytes)
      return .array~of(plan[1],plan[2])
    end
    packed=self~isPacked(typ,structs)
    do field over structs[substr(typ,8)]
      info=self~layout(field[1],structs,pointerBytes); size=info[1]; align=info[2]
      if packed then align=1
      if self~isUnion(typ) then offset=max(offset,size)
      else offset=trunc((offset+align-1)/align)*align+size
      maxAlign=max(maxAlign,align)
    end
    return .array~of(trunc((offset+maxAlign-1)/maxAlign)*maxAlign,maxAlign)
  end
  size=.CNumbers~bits(typ)/8
  return .array~of(size,size)

/* Pure historical result provider. No foreign runtime is loaded. A replay
   must match the exact ordered symbol and byte/scalar payload or refuse;
   it may not manufacture an answer for a divergent branch. */
::class CForeignReplay public
::attribute identity get
::method payloadKey class
  use strict arg payload
  detail=""
  do item over payload; detail=detail||" "||length(item)||":"||c2x(item); end
  return detail
::method init
  expose entries cursor identity
  use strict arg audit
  if \audit~isA(.array) then raise syntax 93.900 additional("FOREIGN_REPLAY: audit array required")
  entries=.array~new; pending=.nil; source=""
  do row over audit
    if \row~isA(.array) then raise syntax 93.900 additional("FOREIGN_REPLAY: invalid audit row")
    if row~items\=9 then raise syntax 93.900 additional("FOREIGN_REPLAY: invalid audit row shape")
    if row[3]=="FOREIGN_CALL" then do
      if pending\==.nil then raise syntax 93.900 additional("FOREIGN_REPLAY: incomplete call")
      if source=="" then source=row[7]
      if row[7]\==source then raise syntax 93.900 additional("FOREIGN_REPLAY: mixed providers")
      pending=row~copy
    end
    else if row[3]=="FOREIGN_RETURN" then do
      if pending==.nil then raise syntax 93.900 additional("FOREIGN_REPLAY: orphan result")
      if row[9]\=pending[1] | row[4]\==pending[4] | row[7]\==source then raise syntax 93.900 additional("FOREIGN_REPLAY: call/result mismatch")
      if \datatype(row[8],"W") then raise syntax 93.900 additional("FOREIGN_REPLAY: noninteger recorded result")
      entries~append(.array~of(row[4],pending[8],row[8]))
      pending=.nil
    end
  end
  if pending\==.nil then raise syntax 93.900 additional("FOREIGN_REPLAY: incomplete final call")
  identity="recorded:"||source; cursor=0
::method beginRun
  expose cursor
  cursor=0
::method invokeChecked
  expose entries cursor
  use strict arg name,payload
  i=cursor+1
  if i>entries~items then raise syntax 93.900 additional("FOREIGN_REPLAY: recording exhausted")
  row=entries[i]
  if row[1]\==name | row[2]\==self~class~payloadKey(payload) then raise syntax 93.900 additional("FOREIGN_REPLAY: divergent call" name)
  cursor=i
  return row[3]
::method consumed
  expose cursor
  return cursor
::method total
  expose entries
  return entries~items

::class CDummyResult public
::attribute value get
::attribute writes get
::method init
  expose value writes
  use strict arg value,writes=.nil
  if writes==.nil then writes=.array~new

::class CDebugSession public
::attribute engine get
::attribute position get
::attribute status get
::attribute result get
::method init
  expose engine source position status result
  use strict arg source,engine=.nil
  if engine==.nil then engine=.CEngine~new
  position=0; status="READY"; result=.nil
::method runTo
  expose engine source position status result
  use strict arg boundary
  engine~pauseAt=boundary
  signal on syntax name stopped
  result=engine~run(source)
  signal off syntax
  position=engine~steps
  status="RETURN"
  return status
  stopped:
  result=condition("O")~message
  position=engine~steps
  status="REFUSE"
  if left(result,6)=="PAUSE:" then status="PAUSE"
  return status
::method step
  expose position
  return self~runTo(position+1)
::method rewind
  use strict arg boundary
  if boundary<1 then boundary=1
  return self~runTo(boundary)
::method variables
  expose engine
  return engine~variables
::method edit
  expose engine position status
  use strict arg label,value
  if status\=="PAUSE" then raise syntax 93.900 additional("DEBUG_EDIT: session must be paused")
  id=engine~scheduleEdit(label,value)
  self~runTo(position)
  return id
::method removeEdit
  expose engine position
  use strict arg id
  if \engine~discardEdit(id) then return 0
  self~runTo(position)
  return 1
::method clearEdits
  expose engine position
  engine~clearEdits
  return self~runTo(position)
::method capture
  expose engine source position status result
  savedResult=result
  rec=.directory~new
  rec["source"]=source; rec["position"]=position; rec["status"]=status; rec["result"]=savedResult
  rec["output"]=engine~output; rec["variables"]=engine~variables; rec["stream"]=engine~streamState; rec["files"]=engine~ioSnapshot
  rec["editPlan"]=engine~editPlan; rec["liveAllocations"]=engine~liveAllocations
  rec["trace"]=self~copyRows(engine~trace)
  rec["audit"]=self~copyRows(engine~auditEvents)
  foreign=engine~foreignJournal
  if foreign~items>0 then rec["foreignJournal"]=foreign
  rec["edits"]=self~copyRows(engine~editEvents)
  rec["allocations"]=self~copyRows(engine~allocationCalls)
  rec["faultCoordinates"]=engine~faultCoordinates
  rec["faultPlan"]=engine~faultPlan
  rec["faultHits"]=self~copyRows(engine~faultHits)
  api=.array~new
  do r over engine~calls
    rr=r~copy; rr[4]=r[4]~copy; rr[6]=self~copyRows(r[6])
    if rr[5]~isA(.CPointer) | rr[5]~isA(.CInteger) | rr[5]~isA(.CFloat) | rr[5]~isA(.CStruct) then rr[5]=rr[5]~describe
    api~append(rr)
  end
  rec["apiCalls"]=api
  vt=.array~new
  do row over engine~variableTrace
    vt~append(.array~of(row[1],row[2],row[3],row[4],self~copyRows(row[5])))
  end
  rec["variableTrace"]=vt
  rec["recording"]=.nil
  if engine~recordedJournal\==.nil then rec["recording"]=engine~recordedJournal~plain
  rec=self~plainValue(rec)
  result=savedResult
  return rec
::method plainValue private
  use strict arg v
  if v==.nil then return .nil
  if v~isA(.string) then return v
  if v~isA(.array) then do
    out=.array~new
    do x over v; out~append(self~plainValue(x)); end
    return out
  end
  if v~isA(.directory) then do
    out=.directory~new
    do k over v~allIndexes; out[k]=self~plainValue(v[k]); end
    return out
  end
  if v~isA(.CPointer) | v~isA(.CInteger) | v~isA(.CFloat) | v~isA(.CStruct) | v~isA(.CArray) then return v~describe
  raise syntax 93.900 additional("CAPTURE: non-plain value")
::method copyRows private
  use strict arg rows
  copy=.array~new
  do row over rows; copy~append(row~copy); end
  return copy
::method exploreAllocations
  expose engine position status result
  use strict arg cap=100
  if \datatype(cap,"W") | cap<1 | cap>1000 then raise syntax 93.900 additional("EXPLORE: invalid scenario cap")
  saved=engine~allocationPolicy
  currentStatus=self~finish
  base=.array~of(status,result,position,engine~liveAllocations)
  calls=.array~new
  do a over engine~allocationCalls
    if a[5]=="attempt" then calls~append(a~copy)
  end
  out=.array~new
  do i=1 to min(cap,calls~items)
    a=calls[i]
    engine~restoreAllocationPolicy(saved)
    engine~injectAllocationFailure(a[1],a[2])
    currentStatus=self~finish
    hit=0
    do actual over engine~allocationCalls
      if actual[1]==a[1] & actual[2]=a[2] & actual[5]=="injected-null" then hit=1
    end
    out~append(.array~of(a[1],a[2],a[3],status,result,position,engine~liveAllocations,hit))
  end
  engine~restoreAllocationPolicy(saved)
  currentStatus=self~finish
  return .array~of(base,out,calls~items,out~items)
/* A scenario is a detached capture plus its parent timeline and fault plan.
   Explore breadth first, using calls actually reached on each parent. */
::method planKey private
  use strict arg plan
  parts=.array~new
  do f over plan
    key=""
    do i=1 to 6
      key=key||length(f[i])||":"||f[i]
    end
    key=key||length(f[9])||":"||f[9]
    parts~append(key)
  end
  parts~sort
  key=""
  do part over parts; key=key||length(part)||":"||part; end
  return key
::method coordinateUsed private
  use strict arg plan,kind,name,ordinal
  do f over plan
    if f[1]==kind & f[2]==name & f[3]=ordinal then return 1
  end
  return 0
::method candidateFaults private
  use strict arg cap,cat,alloc,io
  out=.array~new; plan=cap["faultPlan"]
  do callRow over cap["apiCalls"]
    if self~coordinateUsed(plan,"dummy",callRow[1],callRow[2]) then iterate
    do alt over cat
      if alt[1]\==callRow[1] then iterate
      out~append(.array~of("dummy",callRow[1],callRow[2],callRow[7],callRow[8],alt[2],alt[3],alt[4],callRow[10]))
      if out~items>=1000 then return .array~of(out,1)
    end
  end
  if alloc then do a over cap["allocations"]
    if a[5]\=="attempt" then iterate
    if self~coordinateUsed(plan,"allocation",a[1],a[2]) then iterate
    out~append(.array~of("allocation",a[1],a[2],a[6],a[7],"NULL",0,.array~new,a[8]))
    if out~items>=1000 then return .array~of(out,1)
  end
  if io then do a over cap["faultCoordinates"]
    if a[1]\=="io" then iterate
    if self~coordinateUsed(plan,"io",a[2],a[3]) then iterate
    out~append(.array~of("io",a[2],a[3],a[5],a[6],"error",0,.array~new,a[7]))
    if out~items>=1000 then return .array~of(out,1)
  end
  return .array~of(out,0)
::method captureWeight private
  use strict arg c
  n=c["audit"]~items+c["trace"]~items+c["apiCalls"]~items+c["allocations"]~items+c["variables"]~items+1
  do row over c["variableTrace"]; n+=row[5]~items+1; end
  if c["recording"]\==.nil then n+=c["recording"]["weight"]
  do a over c["audit"]
    if a[3]=="FILE_WRITE" then n+=trunc((length(a[7])+length(a[8])+63)/64)
  end
  do a over c["files"]["entries"]; n+=trunc((length(a[2])+63)/64); end
  return n
::method exploreFaults
  expose engine
  use strict arg catalog,cap=32,maxDepth=2,includeAlloc=1,rowBudget=250000,includeIO=0
  if \datatype(cap,"W") | \datatype(maxDepth,"W") | \datatype(rowBudget,"W") then raise syntax 93.900 additional("EXPLORE: integer bounds required")
  if cap<1 | cap>100 | maxDepth<1 | maxDepth>3 | rowBudget<1 | rowBudget>1000000 then raise syntax 93.900 additional("EXPLORE: invalid bounds")
  if \catalog~isA(.array) then raise syntax 93.900 additional("EXPLORE: alternative catalog array required")
  if catalog~items>100 then raise syntax 93.900 additional("EXPLORE: catalog budget")
  cat=.array~new; labels=.table~new
  do alt over catalog
    if \alt~isA(.array) then raise syntax 93.900 additional("EXPLORE: invalid alternative")
    if alt~items\=4 then raise syntax 93.900 additional("EXPLORE: expected name,label,value,writes")
    probe=.array~of("dummy",alt[1],1,0,"<catalog>",alt[2],alt[3],alt[4],0)
    checked=engine~validateFaultPlan(.array~of(probe))
    f=checked[1]
    key=length(f[2])||":"||f[2]||f[6]
    if labels~hasIndex(key) then raise syntax 93.900 additional("EXPLORE: duplicate alternative label")
    labels[key]=1
    cat~append(.array~of(f[2],f[6],f[7],f[8]))
  end
  saved=engine~faultPlan
  self~finish
  base=self~capture
  nodes=.array~new; seen=.table~new
  seen[self~planKey(saved)]=1
  out=.directory~new; out["baseline"]=base; out["scenarios"]=nodes
  out["attempted"]=0; out["limit"]=""; out["rows"]=self~captureWeight(base)
  if out["rows"]>rowBudget then do
    out["limit"]="row-budget-baseline"
    return out
  end
  parent=0
  do while parent<=nodes~items
    if parent=0 then do
      c=base; level=0
    end
    else do
      node=nodes[parent]; c=node["capture"]; level=node["depth"]
      if c["faultHits"]~items<c["faultPlan"]~items then do
        parent+=1; iterate
      end
    end
    if level<maxDepth & c["faultPlan"]~items<100 then do
      candidates=self~candidateFaults(c,cat,includeAlloc,includeIO)
      do f over candidates[1]
        plan=c["faultPlan"]~copy; plan~append(f)
        key=self~planKey(plan)
        if seen~hasIndex(key) then iterate
        if out["attempted"]>=cap then do
          out["limit"]="scenario-cap"; leave
        end
        seen[key]=1
        engine~setFaultPlan(plan)
        self~finish
        branch=self~capture
        out["attempted"]+=1
        weight=self~captureWeight(branch)
        if out["rows"]+weight>rowBudget then do
          out["limit"]="row-budget"; leave
        end
        out["rows"]+=weight
        node=.directory~new
        node["id"]=nodes~items+1; node["parent"]=parent; node["depth"]=level+1
        node["capture"]=branch; node["added"]=branch["faultPlan"][branch["faultPlan"]~items]
        node["allReached"]=(branch["faultHits"]~items=branch["faultPlan"]~items)
        nodes~append(node)
      end
      if out["limit"]=="" & candidates[2] then out["limit"]="candidate-cap"
    end
    if out["limit"]\=="" then leave
    parent+=1
  end
  engine~setFaultPlan(saved)
  self~finish
  return out
::method finish
  return self~runTo(0)

/* IEEE-754 finite binary32/binary64 model. Exact integer ratios are
   rounded only at conversion and each elementary arithmetic operation. */
::class CFloat
::attribute type get
::attribute bits get
::attribute taint get
::method init
  expose type bits taint
  use strict arg type,bits,taint=""
::method isType class
  use strict arg t
  return wordpos(t,"float double ldouble")>0
::method params class
  use strict arg t
  if t=="float" then return .array~of(23,8,127)
  if t=="double" then return .array~of(52,11,1023)
  /* 80-bit extended: 64-bit significand with explicit integer bit is the
     same value grid as 63 stored fraction bits, 15 exponent bits, bias
     16383; the byte representation is translated at the object edge. */
  if t=="ldouble" then return .array~of(63,15,16383)
  raise syntax 93.900 additional("FLOAT: unsupported format")
::method fromBits class
  use strict arg t,bits,taint=""
  numeric digits 12000
  p=self~params(t); exp=trunc(bits/(2**p[1]))//(2**p[2])
  if exp=2**p[2]-1 then raise syntax 93.900 additional("FLOAT: nonfinite representation not modeled")
  return self~new(t,bits,taint)
/* The 16-byte object representation of long double on x86-64: the 80-bit
   extended value little-endian in the low ten bytes, six padding bytes
   above it (zero here; the ABI leaves them unspecified). Other formats
   are their own representation. */
::method representationBits
  expose type bits
  numeric digits 40
  if type\=="ldouble" then return bits
  sign=trunc(bits/2**78); rest=bits//2**78
  exp=trunc(rest/2**63); frac=rest//2**63
  sig=frac; if exp>0 then sig=frac+2**63
  return sign*2**79+exp*2**64+sig
::method fromRepresentation class
  use strict arg t,n,taint=""
  numeric digits 40
  if t\=="ldouble" then return self~fromBits(t,n,taint)
  if n>=2**80 then do
    /* Padding bytes above the 80-bit value carry no value. */
    if trunc(n/2**80)\=0 then n=n//2**80
  end
  sign=trunc(n/2**79); rest=n//2**79
  exp=trunc(rest/2**64); sig=rest//2**64
  if exp=32767 then raise syntax 93.900 additional("FLOAT: nonfinite representation not modeled")
  integerBit=trunc(sig/2**63); frac=sig//2**63
  if exp>0 & integerBit=0 then raise syntax 93.900 additional("FLOAT: unnormal long double representation not modeled")
  if exp=0 & integerBit=1 then raise syntax 93.900 additional("FLOAT: pseudo-denormal long double representation not modeled")
  return self~new(t,sign*2**78+exp*2**63+frac,taint)
::method negative
  expose type bits
  numeric digits 40
  p=.CFloat~params(type)
  return trunc(bits/(2**(p[1]+p[2])))=1
::method isZero
  expose type bits
  numeric digits 40
  p=.CFloat~params(type)
  return bits//(2**(p[1]+p[2]))=0
::method negate
  expose type bits taint
  numeric digits 40
  p=.CFloat~params(type); sign=2**(p[1]+p[2])
  if self~negative then return .CFloat~new(type,bits-sign,taint)
  return .CFloat~new(type,bits+sign,taint)
::method ratio
  expose type bits
  numeric digits 12000
  p=.CFloat~params(type); unit=2**p[1]
  significand=bits//unit; exponent=trunc(bits/unit)//(2**p[2])
  if exponent=0 then power=1-p[3]-p[1]
  else do; significand+=unit; power=exponent-p[3]-p[1]; end
  if self~negative then significand=-significand
  if significand=0 then return .array~of(0,1)
  if power>=0 then return .array~of(significand*(2**power),1)
  return .array~of(significand,2**(-power))
::method roundQuotient class
  use strict arg n,d
  numeric digits 12000
  q=trunc(n/d); r=n-q*d
  if 2*r>d | (2*r=d & q//2=1) then q+=1
  return q
::method fromRatio class
  use strict arg t,n,d,taint="",negativeZero=0
  numeric digits 12000
  if d<=0 then raise syntax 93.900 additional("FLOAT: invalid rational denominator")
  p=self~params(t); unit=2**p[1]; sign=0
  if n<0 | (n=0 & negativeZero) then sign=2**(p[1]+p[2])
  n=abs(n)
  if n=0 then return self~new(t,sign,taint)
  e=0
  do while n<d
    if n*2**512<d then do; n*=2**512; e-=512; end
    else do; n*=2; e-=1; end
    if e< -(p[3]+200) then return self~new(t,sign,taint)
  end
  do while n>=2*d
    if n>=d*2**513 then do; d*=2**512; e+=512; end
    else do; d*=2; e+=1; end
    if e>p[3]+2 then raise syntax 93.900 additional("FLOAT_RANGE: overflow")
  end
  emin=1-p[3]; emax=p[3]
  if e<emin then do; d*=2**(emin-e); e=emin; end
  q=self~roundQuotient(n*unit,d)
  if q>=2*unit then do; q=trunc(q/2); e+=1; end
  if e>emax then raise syntax 93.900 additional("FLOAT_RANGE: overflow")
  if q<unit then encoded=sign+q
  else encoded=sign+(e+p[3])*unit+q-unit
  return self~new(t,encoded,taint)
::method literal class
  use strict arg txt
  numeric digits 12000
  t="double"; txt=translate(txt)
  if right(txt,1)=="F" then do; t="float"; txt=left(txt,length(txt)-1); end
  else if right(txt,1)=="L" then do; t="ldouble"; txt=left(txt,length(txt)-1); end
  exp=0
  if pos("E",txt)>0 then do
    parse var txt txt "E" exp
    limit=400; if t=="ldouble" then limit=5000
    if \datatype(exp,"W") | abs(exp)>limit then raise syntax 93.900 additional("FLOAT: invalid or excessive exponent")
  end
  if pos(".",txt)>0 then parse var txt a "." b
  else do; a=txt; b=""; end
  ds=a||b
  if ds=="" | length(ds)>400 | verify(ds,"0123456789")>0 then raise syntax 93.900 additional("LEX: invalid floating literal")
  n=ds+0; scale=exp-length(b); d=1
  if scale>=0 then n*=10**scale
  else d=10**(-scale)
  return self~fromRatio(t,n,d)
::method convert class
  use strict arg t,v
  if v~isA(.CFloat) then do
    if v~type==t then return v
    r=v~ratio
    return self~fromRatio(t,r[1],r[2],v~taint,v~negative)
  end
  return self~fromRatio(t,.CNumbers~raw(v),1,.CNumbers~taintOf(v))
::method truncateInteger
  numeric digits 12000
  r=self~ratio
  return trunc(r[1]/r[2])
::method binary class
  use strict arg op,a,b
  numeric digits 12000
  t=.CNumbers~commonTypes(.CNumbers~type(a),.CNumbers~type(b))
  a=self~convert(t,a); b=self~convert(t,b)
  x=a~ratio; y=b~ratio
  left=x[1]*y[2]; right=y[1]*x[2]; den=x[2]*y[2]
  if op=="==" then return left=right
  if op=="!=" then return left\=right
  if op=="<" then return left<right
  if op==">" then return left>right
  if op=="<=" then return left<=right
  if op==">=" then return left>=right
  neg=0
  select
    when op=="+" then do; num=left+right; neg=a~negative & b~negative; end
    when op=="-" then do; num=left-right; neg=a~negative & \b~negative; end
    when op=="*" then do; num=x[1]*y[1]; neg=a~negative\=b~negative; end
    when op=="/" then do
      if y[1]=0 then raise syntax 93.900 additional("FLOAT_DIV_ZERO: nonfinite result not modeled")
      num=left; den=x[2]*y[1]; neg=a~negative\=b~negative
      if den<0 then do; den=-den; num=-num; end
    end
    otherwise raise syntax 93.900 additional("TYPE: invalid floating operator" op)
  end
  return self~fromRatio(t,num,den,.CNumbers~joinTaint(a~taint,b~taint),neg)
::method mathType class
  use strict arg n
  if wordpos(n,"fabs floor ceil trunc round sqrt sin cos tan exp log")>0 then return "double"
  if right(n,1)=="f" then if wordpos(left(n,length(n)-1),"fabs floor ceil trunc round sqrt sin cos tan exp log")>0 then return "float"
  if right(n,1)=="l" then if wordpos(left(n,length(n)-1),"fabs floor ceil trunc round sqrt sin cos tan exp log")>0 then return "ldouble"
  return ""
::method approxDecimal class
  use strict arg t,x,origin
  /* Decimal coefficients are rounded to the target once, using the same
     exact rational quantizer as source literals. */
  numeric digits 140
  if x=0 then return self~new(t,0,origin)
  negative=x<0
  /* literal above would round to binary64 too early for float. Instead use
     the decimal string's exact integer ratio directly. */
  txt=format(abs(x),,120,0)
  parse var txt a "." b
  num=(a||b)+0
  if negative then num=-num
  return self~fromRatio(t,num,10**length(b),origin)
::method math class
  use strict arg n,v,t
  numeric digits 140
  if t=="float" | t=="ldouble" then n=left(n,length(n)-1)
  a=self~convert(t,v); r=a~ratio; origin=a~taint
  if n=="fabs" then do
    if a~negative then return a~negate
    return a
  end
  if wordpos(n,"floor ceil trunc round")>0 then do
    numeric digits 12000
    q=trunc(r[1]/r[2]); rem=r[1]-q*r[2]
    if n=="floor" & rem<0 then q-=1
    if n=="ceil" & rem>0 then q+=1
    if n=="round" & 2*abs(rem)>=r[2] then do
      if rem<0 then q-=1
      else q+=1
    end
    return self~fromRatio(t,q,1,origin,a~negative)
  end
  if n=="sqrt" then do
    if r[1]<0 then raise syntax 93.900 additional("FLOAT_DOMAIN: sqrt negative")
    if r[1]=0 then return a
    /* Exact midpoint comparison after scaling to target significand. */
    numeric digits 12000
    p=self~params(t); unit=2**p[1]; nn=r[1]; dd=r[2]; e=0
    do while nn<dd; nn*=4; e-=1; end
    do while nn>=4*dd; dd*=4; e+=1; end
    emin=1-p[3]; if e<emin then do; dd*=4**(emin-e); e=emin; end
    target=nn*unit*unit; lo=0; hi=2*unit
    do while hi-lo>1
      mid=trunc((lo+hi)/2)
      if mid*mid*dd<=target then lo=mid
      else hi=mid
    end
    if 4*target>dd*(2*lo+1)**2 | (4*target=dd*(2*lo+1)**2 & lo//2=1) then lo+=1
    if lo=2*unit then do; lo=unit; e+=1; end
    if lo<unit then return self~new(t,lo,origin)
    return self~new(t,(e+p[3])*unit+lo-unit,origin)
  end
  x=r[1]/r[2]
  if wordpos(n,"sin cos tan")>0 then do
    if abs(x)>16 then raise syntax 93.900 additional("FLOAT_RANGE: trigonometric range not modeled")
    if x=0 then do
      if n=="cos" then return self~fromRatio(t,1,1,origin)
      return a
    end
    sx=x; term=x; cx=1; ct=1
    do j=1 to 180
      term=-term*x*x/((2*j)*(2*j+1)); sx+=term
      ct=-ct*x*x/((2*j-1)*(2*j)); cx+=ct
      if abs(term)<1e-125 & abs(ct)<1e-125 then leave
    end
    if n=="sin" then z=sx
    else if n=="cos" then z=cx
    else do
      if abs(cx)<1e-100 then raise syntax 93.900 additional("FLOAT_RANGE: tangent near pole")
      z=sx/cx
    end
  end
  else if n=="exp" then do
    if abs(x)>64 then raise syntax 93.900 additional("FLOAT_RANGE: exponential range not modeled")
    z=1; term=1
    do j=1 to 640
      term=term*x/j; z+=term
      if abs(term)<1e-125 then leave
    end
  end
  else if n=="log" then do
    if x<=0 then raise syntax 93.900 additional("FLOAT_DOMAIN: log nonpositive")
    e=0
    do while x<1; x*=2; e-=1; end
    do while x>=2; x/=2; e+=1; end
    u=(x-1)/(x+1); term=u; z=u
    w=1/3; wt=w; l2=w
    do j=1 to 180
      term*=u*u; z+=term/(2*j+1)
      wt*=w*w; l2+=wt/(2*j+1)
    end
    z=2*(z+e*l2)
  end
  else raise syntax 93.900 additional("FLOAT: math function unavailable")
  if abs(z)<1e-110 & z\=0 then raise syntax 93.900 additional("FLOAT_RANGE: transcendental value too small for qualified approximation")
  return self~approxDecimal(t,z,origin)
::method fixed
  use strict arg digits,alternate=0
  numeric digits 12000
  r=self~ratio
  q=.CFloat~roundQuotient(abs(r[1])*10**digits,r[2])
  text=format(q,,0,0)
  if digits=0 then do
    if alternate then return text||"."
    return text
  end
  text=right(text,max(length(text),digits+1),"0")
  return left(text,length(text)-digits)||"."||right(text,digits)
/* v0.40: exact decimal digits for %e and %g. Returns the significand
   rounded to count significant digits (half to even, on the exact ratio)
   and the decimal exponent of its leading digit. */
::method decimalDigits private
  use strict arg count
  numeric digits 12000
  r=self~ratio; num=abs(r[1]); den=r[2]
  if num=0 then return .array~of(copies("0",count),0)
  lo=-5000; hi=5000
  do while hi-lo>1
    mid=trunc((lo+hi)/2)
    if mid>=0 then below=num<den*10**mid
    else below=num*10**(-mid)<den
    if below then hi=mid
    else lo=mid
  end
  e=lo; shift=count-1-e
  if shift>=0 then q=.CFloat~roundQuotient(num*10**shift,den)
  else q=.CFloat~roundQuotient(num,den*10**(-shift))
  if q>=10**count then do; q=trunc(q/10); e+=1; end
  return .array~of(right(format(q,,0,0),count,"0"),e)
::method scientific
  use strict arg digits,alternate=0,upper=0
  row=self~decimalDigits(digits+1); ds=row[1]; e=row[2]
  text=left(ds,1)
  if digits>0 then text=text||"."||substr(ds,2)
  else if alternate then text=text||"."
  mark="e"; if upper then mark="E"
  sign="+"; if e<0 then do; sign="-"; e=-e; end
  return text||mark||sign||right(e,max(2,length(e)),"0")
::method general
  use strict arg precision,alternate=0,upper=0
  if precision=0 then precision=1
  row=self~decimalDigits(precision); ds=row[1]; e=row[2]
  if precision>e & e>=-4 then do
    if e>=0 then do
      text=left(ds,e+1)
      if length(ds)>e+1 then text=text||"."||substr(ds,e+2)
      else if alternate then text=text||"."
    end
    else text="0."||copies("0",-e-1)||ds
  end
  else do
    text=left(ds,1)
    if precision>1 then text=text||"."||substr(ds,2)
    else if alternate then text=text||"."
    mark="e"; if upper then mark="E"
    sign="+"; ae=e; if ae<0 then do; sign="-"; ae=-ae; end
    text=text||mark||sign||right(ae,max(2,length(ae)),"0")
  end
  if \alternate & pos(".",text)>0 then do
    parse var text head "." tail
    expPart=""
    if pos("e",tail)>0 then parse var tail tail "e" expPart
    if pos("E",tail)>0 then parse var tail tail "E" expPart
    do while right(tail,1)=="0"; tail=left(tail,length(tail)-1); end
    text=head
    if tail\="" then text=text||"."||tail
    if expPart\="" then do
      mark="e"; if upper then mark="E"
      text=text||mark||expPart
    end
  end
  return text
/* %a: hexadecimal floating, exact. Precision -1 keeps every digit the
   format holds and drops trailing zeros, as glibc prints it: a long
   double leads with the top nibble of its 64-bit significand (0xc.cccp-7
   for 0.1L), a double or float with 1. */
::method hexFloat
  expose type bits
  use strict arg precision,alternate=0,upper=0
  numeric digits 40
  p=.CFloat~params(type); unit=2**p[1]; total=p[1]+1
  frac=bits//unit; exponent=trunc(bits/unit)//(2**p[2])
  leadBits=1; if type=="ldouble" then leadBits=4
  if exponent=0 then do; sig=frac; e=1-p[3]; if frac=0 then e=0; end
  else do; sig=unit+frac; e=exponent-p[3]; end
  bigE=e-(leadBits-1); if sig=0 then bigE=0
  trim=precision<0
  if trim then precision=trunc((total-leadBits+3)/4)
  keep=leadBits+precision*4; drop=total-keep
  if drop>0 then do
    divisor=2**drop; q=trunc(sig/divisor); rem=sig-q*divisor
    if 2*rem>divisor | (2*rem=divisor & q//2=1) then q+=1
    if q>=2**keep then do; q=2**(keep-1); bigE+=1; end
  end
  else q=sig*2**(-drop)
  lead=trunc(q/2**(precision*4)); rest=q//2**(precision*4)
  digits=""
  if precision>0 then digits=right(translate(d2x(rest),"abcdef","ABCDEF"),precision,"0")
  if trim then do while right(digits,1)=="0"; digits=left(digits,length(digits)-1); end
  text="0x"||translate(d2x(lead),"abcdef","ABCDEF")
  if digits\="" then text=text||"."||digits
  else if alternate then text=text||"."
  sign="+"; if bigE<0 then do; sign="-"; bigE=-bigE; end
  text=text||"p"||sign||bigE
  if upper then text=translate(text)
  return text
::method describe
  expose type bits taint
  numeric digits 40
  return "0x"||d2x(bits)||"<"||type||";taint="||taint||">"

::class CVaCursor
::attribute frameDepth get
::attribute frameId get
::attribute args get
::attribute index get
::attribute ended get
::method init
  expose frameDepth frameId args index ended
  use strict arg frameDepth,frameId,args,index,ended=0
::method describe
  expose frameId index ended
  return "va_list:"||frameId||":"||index||":"||ended

::class CInteger
::attribute type get
::attribute value get
::attribute taint get
::method init
  expose type value taint
  use strict arg type,value,taint=""
::method describe
  expose type value taint
  if taint\="" then return value||"<"||type||";taint="||taint||">"
  return value||"<"||type||">"

::class CNumbers
::method taintOf class
  use strict arg v
  if v~isA(.CInteger) | v~isA(.CFloat) then return v~taint
  return ""
::method joinTaint class
  use strict arg a,b
  if a="" then return b
  if b="" | a==b then return a
  if wordpos(b,a)>0 then return a
  return a b
::method mark class
  use strict arg v,origin
  origin=self~joinTaint(self~taintOf(v),origin)
  if origin="" then return v
  if v~isA(.CFloat) then return .CFloat~fromBits(v~type,v~bits,origin)
  return .CInteger~new(self~type(v),self~raw(v),origin)
::method raw class
  use strict arg v
  numeric digits 40
  if datatype(v,"W") then return v+0
  if v~isA(.CInteger) then return v~value
  raise syntax 93.900 additional("TYPE: integer required")
::method type class
  use strict arg v
  if datatype(v,"W") then return "int"
  if v~isA(.CInteger) | v~isA(.CFloat) then return v~type
  self~raw(v)
  return "int"
::method bits class
  use strict arg t
  select
    when wordpos(t,"bool char schar uchar uplainchar")>0 then return 8
    when wordpos(t,"short ushort")>0 then return 16
    when wordpos(t,"int uint long32 ulong32 float")>0 then return 32
    when wordpos(t,"long ulong llong ullong double")>0 then return 64
    when t=="ldouble" then return 128
    otherwise raise syntax 93.900 additional("TYPE: unsupported integer type" t)
  end
::method rank class
  use strict arg t
  if t=="bool" then return 0
  if wordpos(t,"llong ullong")>0 then return 5
  if wordpos(t,"long ulong long32 ulong32")>0 then return 4
  if wordpos(t,"int uint")>0 then return 3
  if wordpos(t,"short ushort")>0 then return 2
  return 1
::method unsigned class
  use strict arg t
  return t=="bool" | left(t,1)=="u"
::method modulus class
  use strict arg t
  numeric digits 40
  return 2**self~bits(t)
::method limit class
  use strict arg t
  numeric digits 40
  if t=="bool" then return 1
  m=self~modulus(t)
  if self~unsigned(t) then return m-1
  return m/2-1
::method convert class
  use strict arg t,v
  numeric digits 40
  if t=="int" & datatype(v,"W") then do
    if v>=-2147483648 & v<=2147483647 then return v+0
  end
  origin=self~taintOf(v)
  if .CFloat~isType(t) then return .CFloat~convert(t,v)
  if t=="bool" then do
    if v~isA(.CPointer) then n=v~nonnull
    else if v~isA(.CFloat) then n=\v~isZero
    else n=self~raw(v)\=0
    return .CInteger~new(t,n,origin)
  end
  if v~isA(.CFloat) then do
    n=v~truncateInteger
    if self~unsigned(t) then lo=0
    else lo=-self~limit(t)-1
    if n<lo | n>self~limit(t) then raise syntax 93.900 additional("UB_FLOAT_CAST: integer range")
  end
  else n=self~raw(v)
  m=self~modulus(t)
  n=n-trunc(n/m)*m
  if n<0 then n+=m
  if \self~unsigned(t) & n>=m/2 then n-=m
  if t=="int" & origin="" then return n
  return .CInteger~new(t,n,origin)
::method checked class
  use strict arg t,n
  numeric digits 40
  if \self~unsigned(t) then do
    hi=self~limit(t)
    if n>hi | n< -hi-1 then raise syntax 93.900 additional("UB_OVERFLOW: signed" t "range")
  end
  return self~convert(t,n)
::method literal class
  use strict arg txt,longType="long",early=0
  numeric digits 40
  txt=translate(txt); suffix=""
  if left(txt,2)\=="0X" & left(txt,2)\=="0B" then if pos(".",txt)>0 | pos("E",txt)>0 then return .CFloat~literal(txt)
  if left(txt,2)=="0X" & (pos(".",txt)>0 | pos("P",txt)>0) then raise syntax 93.900 additional("FLOAT: hexadecimal floating literal not modeled")
  do while length(txt)>0
    if pos(right(txt,1),"UL")=0 then leave
    suffix=right(txt,1)||suffix
    txt=left(txt,length(txt)-1)
  end
  if suffix\="" & wordpos(suffix,"U L LL UL LU ULL LLU")=0 then raise syntax 93.900 additional("LEX: invalid integer suffix")
  base=10
  if left(txt,2)=="0X" then do
    base=16; txt=substr(txt,3)
  end
  else if left(txt,2)=="0B" then do
    base=2; txt=substr(txt,3)
  end
  else if length(txt)>1 & left(txt,1)=="0" then base=8
  if txt="" then raise syntax 93.900 additional("LEX: empty integer literal")
  n=0
  do i=1 to length(txt)
    digit=pos(substr(txt,i,1),"0123456789ABCDEF")-1
    if digit<0 | digit>=base then raise syntax 93.900 additional("LEX: invalid integer literal")
    n=n*base+digit
    if n>18446744073709551615 then raise syntax 93.900 additional("LEX: integer literal out of range")
  end
  u=pos("U",suffix)>0; l=pos("L",suffix)>0; ll=pos("LL",suffix)>0
  if early then do
    if ll then raise syntax 93.900 additional("DIALECT: long long literal requires C99")
    select
      when u & l then candidates="ulong"
      when u then candidates="uint ulong"
      when l then candidates="long ulong"
      when base=10 then candidates="int long ulong"
      otherwise candidates="int uint long ulong"
    end
  end
  else if ll then candidates="llong ullong"
  else if l then candidates="long ulong llong ullong"
  else candidates="int uint long ulong llong ullong"
  do j=1 to words(candidates)
    t=word(candidates,j)
    if t=="long" then t=longType
    else if t=="ulong" then t="u"||longType
    if u & \self~unsigned(t) then iterate
    if \early & \u & base=10 & self~unsigned(t) then iterate
    if n<=self~limit(t) then return self~convert(t,n)
  end
  raise syntax 93.900 additional("LEX: integer literal out of range")
::method promote class
  use strict arg v
  if datatype(v,"W") then return v
  if v~isA(.CFloat) then return v
  if self~rank(self~type(v))<3 then return self~convert("int",v)
  return v
::method common class
  use strict arg a,b
  return self~commonTypes(self~type(a),self~type(b))
::method promoteType class
  use strict arg t
  if .CFloat~isType(t) then return t
  self~bits(t)
  if self~rank(t)<3 then return "int"
  return t
::method commonTypes class
  use strict arg ta,tb
  if ta=="ldouble" | tb=="ldouble" then return "ldouble"
  if ta=="double" | tb=="double" then return "double"
  if ta=="float" | tb=="float" then return "float"
  ta=self~promoteType(ta); tb=self~promoteType(tb)
  if ta==tb then return ta
  ra=self~rank(ta); rb=self~rank(tb)
  ua=self~unsigned(ta); ub=self~unsigned(tb)
  if ua=ub then do
    if ra>=rb then return ta
    return tb
  end
  if ua then do
    ut=ta; st=tb
  end
  else do
    ut=tb; st=ta
  end
  if self~rank(ut)>=self~rank(st) then return ut
  if self~bits(st)>self~bits(ut) then return st
  return "u"||st
::method unsignedBits class
  use strict arg t,v
  numeric digits 40
  n=self~raw(v)
  if n<0 then n+=self~modulus(t)
  return n
::method bitop class
  use strict arg t,op,a,b
  numeric digits 40
  a=self~unsignedBits(t,a); b=self~unsignedBits(t,b)
  mask=1; n=0
  do i=1 to self~bits(t)
    x=a//2; y=b//2
    select
      when op=="&" then bit=x&y
      when op=="|" then bit=x|y
      when op=="^" then bit=x\=y
      otherwise bit=\x
    end
    if bit then n+=mask
    mask*=2; a=trunc(a/2); b=trunc(b/2)
  end
  return self~convert(t,n)
::method unary class
  use strict arg op,v
  return self~mark(self~unaryResult(op,v),self~taintOf(v))
::method unaryResult class
  use strict arg op,v
  numeric digits 40
  if v~isA(.CFloat) then do
    if op=="-" then return v~negate
    if op=="+" then return v
    raise syntax 93.900 additional("TYPE: invalid floating unary operator")
  end
  v=self~promote(v); t=self~type(v); n=self~raw(v)
  if op=="-" then return self~checked(t,-n)
  if op=="~" then return self~bitop(t,"~",n,0)
  return v
::method binary class
  use strict arg op,a,b
  /* Plain untainted int operands are the common case; the general path
     below gives the same answers through convert/checked/mark. */
  if datatype(a,"W") & datatype(b,"W") then do
    numeric digits 30
    select
      when op=="+" then r=a+b
      when op=="-" then r=a-b
      when op=="*" then r=a*b
      when op=="/" | op=="%" then do
        if b=0 then raise syntax 93.900 additional("UB_DIV_ZERO: division by zero")
        r=trunc(a/b)
        if op=="%" then return a-r*b
      end
      when op=="==" then return a=b
      when op=="!=" then return a\=b
      when op=="<" then return a<b
      when op==">" then return a>b
      when op=="<=" then return a<=b
      when op==">=" then return a>=b
      otherwise r=.nil
    end
    if r\==.nil then do
      if r>2147483647 | r< -2147483648 then raise syntax 93.900 additional("UB_OVERFLOW: signed int range")
      return r
    end
  end
  return self~mark(self~binaryResult(op,a,b),self~joinTaint(self~taintOf(a),self~taintOf(b)))
::method binaryResult class
  use strict arg op,a,b
  numeric digits 40
  if a~isA(.CFloat) | b~isA(.CFloat) then return .CFloat~binary(op,a,b)
  if op=="<<" | op==">>" then do
    a=self~promote(a); t=self~type(a); n=self~raw(a); count=self~raw(b)
    if count<0 | count>=self~bits(t) then raise syntax 93.900 additional("UB_SHIFT: shift count out of range")
    factor=2**count
    if op=="<<" then do
      if n<0 then raise syntax 93.900 additional("UB_SHIFT: left shift of negative signed value")
      return self~checked(t,n*factor)
    end
    q=trunc(n/factor)
    if n<0 & q*factor\=n then q-=1
    return self~convert(t,q)
  end
  t=self~common(a,b); a=self~raw(self~convert(t,a)); b=self~raw(self~convert(t,b))
  select
    when op=="+" then return self~checked(t,a+b)
    when op=="-" then return self~checked(t,a-b)
    when op=="*" then return self~checked(t,a*b)
    when op=="/" | op=="%" then do
      if b=0 then raise syntax 93.900 additional("UB_DIV_ZERO: division by zero")
      q=self~raw(self~checked(t,trunc(a/b)))
      if op=="/" then return self~convert(t,q)
      return self~convert(t,a-q*b)
    end
    when wordpos(op,"& | ^")>0 then return self~bitop(t,op,a,b)
    when op=="==" then return a=b
    when op=="!=" then return a\=b
    when op=="<" then return a<b
    when op==">" then return a>b
    when op=="<=" then return a<=b
    when op==">=" then return a>=b
    otherwise raise syntax 93.900 additional("INTERNAL: unknown numeric operator" op)
  end

/* Compact linear source recording. Architecture Tom Dyer, inspired by
   KL10 JournalPointedState and Claude's Objective-C recording design.
   C-specific adaptation: ChatGPT. Each boundary retains one delta text,
   not a directory of journal nodes. No runtime dependency.
   All fields use decimal byte lengths, so binary strings remain lossless. */
::class CRecordedJournal public
::attribute count get
::attribute weight get
::method init
 expose data points count weight lastAudit limit activeKeys cursor
 use strict arg limit=250000
 data=.table~new; points=.array~new; activeKeys=.array~new
 count=0; weight=0; lastAudit=0; cursor=0
::method pack private
 use strict arg rows
 b=.mutableBuffer~new
 do v over rows; b~append(length(v)||":"||v); end
 return b~string
::method unpack private
 use strict arg s
 out=.array~new
 do while s\==""
   parse var s n ":" rest
   if \datatype(n,"W") then raise syntax 93.900 additional("JOURNAL: malformed field length")
   if n<0 | n>length(rest) then raise syntax 93.900 additional("JOURNAL: malformed field extent")
   out~append(left(rest,n)); s=substr(rest,n+1)
 end
 return out
::method record
 expose data points count weight lastAudit limit activeKeys cursor
 use strict arg step,depth,kind,line,vars,audit,outputLength,apiCount,allocationCount,hitCount,editCount
 if step\=count+1 | cursor\=count then raise syntax 93.900 additional("JOURNAL: nonsequential boundary")
 proposed=.table~new; keys=.table~new; order=.array~new
 do v over vars
   key="V:"||c2x(v[1]); keys[key]=1; order~append(key)
   proposed[key]=self~pack(v)
 end
 do key over activeKeys
   if \keys~hasIndex(key) then proposed[key]=.nil
 end
 proposed["@order"]=self~pack(order)
 do i=lastAudit+1 to audit~auditCount
   ev=audit~auditRow(i); addr=ev[4]
   if left(addr,4)\=="heap" then iterate
   if ev[3]=="ALLOC" & pos("[",addr)=0 then do
     if datatype(substr(addr,5),"W") then proposed["H:"||addr]=self~pack(.array~of(addr,"live",ev[8],ev[1]))
   end
   else if ev[3]=="FREE" & pos("[",addr)=0 then do
     key="H:"||addr
     v=.nil
     if proposed~hasIndex(key) then v=proposed[key]
     else if data~hasIndex(key) then v=data[key]
     if v\==.nil then do
       r=self~unpack(v); r[2]="expired"; r[4]=ev[1]; proposed[key]=self~pack(r)
     end
   end
   else if ev[3]=="WRITE" | ev[3]=="ALLOC" then do
     if pos("[",addr)>0 then proposed["B:"||addr]=self~pack(.array~of(addr,ev[8],ev[1]))
   end
 end
 b=.mutableBuffer~new; changes=0; ks=proposed~allIndexes; ks~sort
 do key over ks
   old=.nil
   if data~hasIndex(key) then old=data[key]
   new=proposed[key]
   if old==new then iterate
   /* absent is distinct from the empty string */
   oldText=""; oldExists=(old\==.nil)
   newText=""; newExists=(new\==.nil)
   if oldExists then oldText=old
   if newExists then newText=new
   b~append(self~pack(.array~of(key,oldExists,oldText,newExists,newText)))
   changes+=1
 end
 if weight+changes+1>limit then raise syntax 93.900 additional("LIMIT_JOURNAL: recorded delta budget")
 text=b~string
 self~apply(text,1)
 points~append(.array~of(step,depth,kind,line,audit~auditCount,outputLength,apiCount,allocationCount,hitCount,editCount,text))
 count+=1; cursor=count; weight+=changes+1; lastAudit=audit~auditCount; activeKeys=order
::method apply private
 expose data
 use strict arg text,forward
 fields=self~unpack(text)
 if fields~items//5\=0 then raise syntax 93.900 additional("JOURNAL: incomplete delta")
 do i=1 to fields~items by 5
   key=fields[i]; exists=fields[i+1]; value=fields[i+2]
   if forward then do; exists=fields[i+3]; value=fields[i+4]; end
   if exists\=="0" & exists\=="1" then raise syntax 93.900 additional("JOURNAL: invalid presence flag")
   if exists then data[key]=value
   else data~remove(key)
 end
::method moveTo private
 expose data points count cursor
 use strict arg step
 if \datatype(step,"W") then raise syntax 93.900 additional("JOURNAL: step integer required")
 if step<1 | step>count then raise syntax 93.900 additional("JOURNAL: step outside recording")
 if step<cursor-step then do; data=.table~new; cursor=0; end
 do while cursor>step; self~apply(points[cursor][11],0); cursor-=1; end
 do while cursor<step; cursor+=1; self~apply(points[cursor][11],1); end
::method atStep
 expose data points count
 use strict arg step
 self~moveTo(step)
 p=points[step]; order=self~unpack(data["@order"])
 vars=.array~new
 do key over order; vars~append(self~unpack(data[key])); end
 out=.directory~new
 out["step"]=p[1]; out["depth"]=p[2]; out["kind"]=p[3]; out["line"]=p[4]
 out["variables"]=vars; out["auditCount"]=p[5]; out["outputLength"]=p[6]
 out["apiCount"]=p[7]; out["allocationCount"]=p[8]; out["faultHits"]=p[9]; out["editCount"]=p[10]
 return out
::method heapPage
 expose data
 use strict arg step,first=1,count=50
 self~moveTo(step)
 keys=data~allIndexes; keys~sort
 page=.array~new; total=0
 do key over keys
   if left(key,2)\=="H:" & left(key,2)\=="B:" then iterate
   total+=1
   if total>=first & total<first+count then do
     row=.array~of(left(key,1))
     do v over self~unpack(data[key]); row~append(v); end
     page~append(row)
   end
 end
 out=.directory~new; out["step"]=step; out["first"]=first; out["total"]=total; out["rows"]=page
 return out
::method variablePage
 expose count
 use strict arg first,amount
 page=.array~new
 do step=first to min(count,first+amount-1)
   p=self~atStep(step)
   page~append(.array~of(p["step"],p["depth"],p["kind"],p["line"],p["variables"]))
 end
 return page
::method plain
 expose points count weight
 out=.directory~new; out["schema"]="C_RECORDING/1"; out["engine"]="0.30"
 out["count"]=count; out["weight"]=weight
 p=.array~new
 do row over points; p~append(row~copy); end
 out["steps"]=p
 return out
::method fromPlain class
 use strict arg rec
 j=self~new(1000000)
 j~loadPlain(rec)
 return j
::method loadPlain private
 expose data points count weight cursor limit
 use strict arg rec
 if \rec~isA(.directory) then raise syntax 93.900 additional("JOURNAL: directory required")
 if rec["schema"]\=="C_RECORDING/1" | (rec["engine"]\=="0.9" & rec["engine"]\=="0.10" & rec["engine"]\=="0.11" & rec["engine"]\=="0.12" & rec["engine"]\=="0.13" & rec["engine"]\=="0.14" & rec["engine"]\=="0.15" & rec["engine"]\=="0.16" & rec["engine"]\=="0.17" & rec["engine"]\=="0.18" & rec["engine"]\=="0.19" & rec["engine"]\=="0.20" & rec["engine"]\=="0.21" & rec["engine"]\=="0.22" & rec["engine"]\=="0.23" & rec["engine"]\=="0.24" & rec["engine"]\=="0.25" & rec["engine"]\=="0.26" & rec["engine"]\=="0.27" & rec["engine"]\=="0.28" & rec["engine"]\=="0.29" & rec["engine"]\=="0.30") then raise syntax 93.900 additional("JOURNAL: schema or engine mismatch")
 if \rec["steps"]~isA(.array) then raise syntax 93.900 additional("JOURNAL: step array required")
 if rec["count"]\=rec["steps"]~items | rec["count"]>100001 then raise syntax 93.900 additional("JOURNAL: incomplete recording")
 do p over rec["steps"]
   if \p~isA(.array) then raise syntax 93.900 additional("JOURNAL: invalid step")
   if p~items\=11 | p[1]\=count+1 then raise syntax 93.900 additional("JOURNAL: invalid step coordinate")
   do i=1 to 10
     if i=3 then iterate
     if \datatype(p[i],"W") then raise syntax 93.900 additional("JOURNAL: invalid step mark")
     if p[i]<0 then raise syntax 93.900 additional("JOURNAL: negative mark")
   end
   fields=self~unpack(p[11])
   if fields~items//5\=0 then raise syntax 93.900 additional("JOURNAL: incomplete delta")
   seen=.table~new
   do i=1 to fields~items by 5
     key=fields[i]
     if key\=="@order" & left(key,2)\=="V:" & left(key,2)\=="H:" & left(key,2)\=="B:" then raise syntax 93.900 additional("JOURNAL: unknown key")
     if seen~hasIndex(key) then raise syntax 93.900 additional("JOURNAL: duplicate delta")
     seen[key]=1
     if fields[i+1]\=="0" & fields[i+1]\=="1" then raise syntax 93.900 additional("JOURNAL: malformed old flag")
     if data~hasIndex(key)\=fields[i+1] then raise syntax 93.900 additional("JOURNAL: old presence mismatch")
     if fields[i+1] then if data[key]\==fields[i+2] then raise syntax 93.900 additional("JOURNAL: old value mismatch")
   end
   self~apply(p[11],1)
   if \data~hasIndex("@order") then raise syntax 93.900 additional("JOURNAL: missing variable order")
   do key over self~unpack(data["@order"])
     if \data~hasIndex(key) then raise syntax 93.900 additional("JOURNAL: missing variable row")
     if self~unpack(data[key])~items\=8 then raise syntax 93.900 additional("JOURNAL: invalid variable row")
   end
   points~append(p~copy); count+=1; cursor=count; weight+=fields~items%5+1
   if weight>limit then raise syntax 93.900 additional("JOURNAL: recording budget")
 end
 if weight\=rec["weight"] then raise syntax 93.900 additional("JOURNAL: weight mismatch")

/* Optional cold evidence envelope. The µMI can simply return capture;
   Bench may use its own persistence. This portable helper has no I/O,
   no interpreter evaluation and no external class dependencies. */
::class CRecordingEnvelope public
::method freeze class
 use strict arg capture
 self~validate(capture)
 body="C_CAPTURE/1"||"0a"x||self~encode(capture,0)||"0a"x
 if length(body)>2097152 then raise syntax 93.900 additional("FREEZE: envelope byte budget")
 return body||"SHA256 "||.CBenchSHA256~digest(body)||"0a"x
::method load class
 use strict arg text
 if \text~isA(.string) then raise syntax 93.900 additional("FREEZE: text required")
 if length(text)>2097224 then raise syntax 93.900 additional("FREEZE: envelope byte budget")
 p=lastpos("0a"x||"SHA256 ",text)
 if p=0 then raise syntax 93.900 additional("FREEZE: digest missing")
 body=left(text,p)
 if substr(text,p+1)\=="SHA256 "||.CBenchSHA256~digest(body)||"0a"x then raise syntax 93.900 additional("FREEZE: SHA-256 mismatch")
 if left(body,12)\=="C_CAPTURE/1"||"0a"x then raise syntax 93.900 additional("FREEZE: unsupported schema")
 parser=.CEnvelopeReader~new(substr(body,13,length(body)-13))
 c=parser~parse
 self~validate(c)
 return c
::method encode class private
 use strict arg v,depth
 if depth>64 then raise syntax 93.900 additional("FREEZE: nesting budget")
 if v==.nil then return "N"
 if v~isA(.string) then do
   t=c2x(v); return "S"||length(t)||":"||t
 end
 b=.mutableBuffer~new
 if v~isA(.array) then do
   b~append("A"||v~items||":")
   do x over v; b~append(self~encode(x,depth+1)); end
   return b~string
 end
 if v~isA(.directory) then do
   keys=v~allIndexes; keys~sort
   b~append("D"||keys~items||":")
   do k over keys; b~append(self~encode(k,depth+1),self~encode(v[k],depth+1)); end
   return b~string
 end
 raise syntax 93.900 additional("FREEZE: non-plain value")
::method validate class private
 use strict arg c
 if \c~isA(.directory) then raise syntax 93.900 additional("FREEZE: capture directory required")
 do k over .array~of("source","output","status","position","result","recording","audit","variables","apiCalls","allocations","faultCoordinates","faultHits","faultPlan","editPlan","edits","liveAllocations","trace","variableTrace")
   if \c~hasIndex(k) then raise syntax 93.900 additional("FREEZE: missing capture field" k)
 end
 if \c["source"]~isA(.string) | \c["output"]~isA(.string) then raise syntax 93.900 additional("FREEZE: invalid source/output")
 if wordpos(c["status"],"RETURN REFUSE PAUSE READY")==0 then raise syntax 93.900 additional("FREEZE: invalid result status")
 if \datatype(c["position"],"W") then raise syntax 93.900 additional("FREEZE: invalid position")
 do k over .array~of("audit","variables","apiCalls","allocations","faultCoordinates","faultHits","faultPlan","editPlan","edits","liveAllocations","trace","variableTrace")
   if \c[k]~isA(.array) then raise syntax 93.900 additional("FREEZE: invalid capture array" k)
 end
 j=.CRecordedJournal~fromPlain(c["recording"])
 if j~count>c["position"] then raise syntax 93.900 additional("FREEZE: journal beyond final position")
 a=c["audit"]
 do i=1 to a~items
   if \a[i]~isA(.array) then raise syntax 93.900 additional("FREEZE: invalid audit row")
   if a[i]~items\=9 | a[i][1]\=i then raise syntax 93.900 additional("FREEZE: audit coordinate")
 end
 do p over c["recording"]["steps"]
   if p[5]>a~items | p[6]>length(c["output"]) | p[7]>c["apiCalls"]~items | p[8]>c["allocations"]~items | p[9]>c["faultHits"]~items | p[10]>c["edits"]~items then raise syntax 93.900 additional("FREEZE: truncated evidence")
 end
 return 1

::class CEnvelopeReader
::method init
 expose text cursor nodes
 use strict arg text
 cursor=1; nodes=0
::method parse
 expose text cursor
 c=self~value(0)
 if cursor\=length(text)+1 then raise syntax 93.900 additional("FREEZE: trailing bytes")
 return c
::method size private
 expose text cursor
 p=pos(":",text,cursor)
 if p=0 | p-cursor>8 | p=cursor then raise syntax 93.900 additional("FREEZE: missing length")
 n=substr(text,cursor,p-cursor)
 if verify(n,"0123456789")\=0 then raise syntax 93.900 additional("FREEZE: invalid length")
 cursor=p+1
 return n
::method value private
 expose text cursor nodes
 use strict arg depth
 nodes+=1
 if depth>64 | nodes>1000000 then raise syntax 93.900 additional("FREEZE: decode budget")
 t=substr(text,cursor,1); cursor+=1
 if t=="N" then return .nil
 n=self~size
 select
   when t=="S" then do
     if n//2\=0 | cursor+n-1>length(text) then raise syntax 93.900 additional("FREEZE: truncated string")
     s=substr(text,cursor,n); cursor+=n
     if n>0 then if verify(s,"0123456789ABCDEF")\=0 then raise syntax 93.900 additional("FREEZE: invalid byte encoding")
     return x2c(s)
   end
   when t=="A" then do
     if n>length(text)-cursor+1 then raise syntax 93.900 additional("FREEZE: truncated array")
     a=.array~new
     do i=1 to n; a~append(self~value(depth+1)); end
     return a
   end
   when t=="D" then do
     if n>length(text)-cursor+1 then raise syntax 93.900 additional("FREEZE: truncated directory")
     d=.directory~new
     do i=1 to n
       k=self~value(depth+1)
       if \k~isA(.string) then raise syntax 93.900 additional("FREEZE: key must be string")
       if d~hasIndex(k) then raise syntax 93.900 additional("FREEZE: duplicate key")
       d[k]=self~value(depth+1)
     end
     return d
   end
   otherwise raise syntax 93.900 additional("FREEZE: unknown type")
 end
/* SHA-256 for detached evidence bytes. No native executable or host I/O.
   FIPS 180-4 32-bit arithmetic; independently checked with hashlib. */
::class CBenchSHA256 public
::method digest class
 use strict arg bytes
 numeric digits 30
 m=4294967296
 khex="428a2f98 71374491 b5c0fbcf e9b5dba5 3956c25b 59f111f1 923f82a4 ab1c5ed5 d807aa98 12835b01 243185be 550c7dc3 72be5d74 80deb1fe 9bdc06a7 c19bf174 e49b69c1 efbe4786 0fc19dc6 240ca1cc 2de92c6f 4a7484aa 5cb0a9dc 76f988da 983e5152 a831c66d b00327c8 bf597fc7 c6e00bf3 d5a79147 06ca6351 14292967 27b70a85 2e1b2138 4d2c6dfc 53380d13 650a7354 766a0abb 81c2c92e 92722c85 a2bfe8a1 a81a664b c24b8b70 c76c51a3 d192e819 d6990624 f40e3585 106aa070 19a4c116 1e376c08 2748774c 34b0bcb5 391c0cb3 4ed8aa4a 5b9cca4f 682e6ff3 748f82ee 78a5636f 84c87814 8cc70208 90befffa a4506ceb bef9a3f7 c67178f2"
 k=.array~new
 do i=1 to 64; k~append(x2d(word(khex,i))); end
 h=.array~new
 hx="6a09e667 bb67ae85 3c6ef372 a54ff53a 510e527f 9b05688c 1f83d9ab 5be0cd19"
 do i=1 to 8; h~append(x2d(word(hx,i))); end
 n=length(bytes)
 pad=(56-(n+1)//64+64)//64
 bytes=bytes||"80"x||copies("00"x,pad)||d2c(n*8,8)
 do offset=1 to length(bytes) by 64
   w=.array~new(64)
   do i=1 to 16; w[i]=c2d(substr(bytes,offset+4*(i-1),4)); end
   do i=17 to 64
     x=w[i-15]; y=w[i-2]
     s0=self~xor3(self~ror(x,7),self~ror(x,18),x%8)
     s1=self~xor3(self~ror(y,17),self~ror(y,19),y%1024)
     w[i]=(w[i-16]+s0+w[i-7]+s1)//m
   end
   a=h[1]; b=h[2]; c=h[3]; d=h[4]; e=h[5]; f=h[6]; g=h[7]; hh=h[8]
   do i=1 to 64
     s1=self~xor3(self~ror(e,6),self~ror(e,11),self~ror(e,25))
     ch=c2d(bitxor(bitand(d2c(e,4),d2c(f,4)),bitand(bitxor(d2c(e,4),"ffffffff"x),d2c(g,4))))
     t1=(hh+s1+ch+k[i]+w[i])//m
     s0=self~xor3(self~ror(a,2),self~ror(a,13),self~ror(a,22))
     maj=c2d(bitxor(bitxor(bitand(d2c(a,4),d2c(b,4)),bitand(d2c(a,4),d2c(c,4))),bitand(d2c(b,4),d2c(c,4))))
     t2=(s0+maj)//m
     hh=g; g=f; f=e; e=(d+t1)//m; d=c; c=b; b=a; a=(t1+t2)//m
   end
   v=.array~of(a,b,c,d,e,f,g,hh)
   do i=1 to 8; h[i]=(h[i]+v[i])//m; end
 end
 out=""
 do x over h; out=out||d2x(x,8); end
 return translate(out,"abcdef","ABCDEF")
::method ror class private
 use strict arg x,n
 numeric digits 30
 p=2**n
 return x%p+(x//p)*(2**(32-n))
::method xor3 class private
 use strict arg a,b,c
 numeric digits 30
 return c2d(bitxor(bitxor(d2c(a,4),d2c(b,4)),d2c(c,4)))

/* Stateless source worker. The recipe is ordinary detached data, not a service
   protocol, interpreter object, live checkpoint or permission to use the host. */
::class CWorkerRecipe public
::method create class
  use strict arg source,flavour=.nil
  if flavour==.nil then flavour=.CDialect~new
  if \flavour~isA(.CDialect) then raise syntax 93.900 additional("DIALECT: flavour object required")
  r=.directory~new
  r["dialect"]=flavour~name; r["standard"]=flavour~standard; r["abi"]=flavour~abi; r["dialectOptions"]=flavour~options
  r["schema"]="C_RUN/1"; r["engine"]="0.30"; r["source"]=source; r["input"]=""; r["argv"]=.array~new
  do k over .array~of("headers","dummies","sinks","faultPlan","editPlan","files")
    r[k]=.array~new
  end
  r["stopAt"]=0; r["stepLimit"]=250000; r["cellLimit"]=100000
  r["auditLimit"]=200000; r["journalLimit"]=250000; r["failOnLeak"]=0
  return r
::method scalar class private
  use strict arg v,cap
  if \v~isA(.string) then raise syntax 93.900 additional("RECIPE: scalar required")
  if length(v)>cap then raise syntax 93.900 additional("RECIPE: scalar budget")
  return v
::method number class private
  use strict arg v,lo,hi
  self~scalar(v,20)
  if \datatype(v,"W") then raise syntax 93.900 additional("RECIPE: integer required")
  if v<lo | v>hi then raise syntax 93.900 additional("RECIPE: integer budget")
  return v+0
::method rows class private
  use strict arg v,cap
  if \v~isA(.array) then raise syntax 93.900 additional("RECIPE: array required")
  if v~items>cap | v~size\=v~items then raise syntax 93.900 additional("RECIPE: array budget or sparse array")
  return v
::method row class private
  use strict arg v,n
  self~rows(v,n)
  if v~items\=n then raise syntax 93.900 additional("RECIPE: wrong row length")
  return v
::method clone class private
  use strict arg v,depth=0
  if depth>6 then raise syntax 93.900 additional("RECIPE: nesting budget")
  if v~isA(.array) then do
    self~rows(v,100)
    out=.array~new
    do item over v; out~append(self~clone(item,depth+1)); end
    return out
  end
  return self~scalar(v,4096)
::method run class
  use strict arg spec,flavour=.nil
  if \spec~isA(.directory) then raise syntax 93.900 additional("RECIPE: directory required")
  keys=.array~of("schema","engine","source","input","argv","files","headers","dummies","sinks","faultPlan","editPlan","stopAt","stepLimit","cellLimit","auditLimit","journalLimit","failOnLeak","dialect","standard","abi","dialectOptions")
  if spec~items\=keys~items then raise syntax 93.900 additional("RECIPE: unknown or missing field")
  do k over keys
    if \spec~hasIndex(k) then raise syntax 93.900 additional("RECIPE: missing field" k)
  end
  if self~scalar(spec["schema"],32)\=="C_RUN/1" | self~scalar(spec["engine"],32)\=="0.30" then raise syntax 93.900 additional("RECIPE: schema or engine mismatch")
  if wordpos(self~scalar(spec["abi"],64),"linux-lp64 aix-power64-integer aix-power32-integer")=0 then raise syntax 93.900 additional("ABI_UNSUPPORTED: "||spec["abi"])
  if flavour==.nil then do
    if spec["dialect"]\=="iso" then raise syntax 93.900 additional("DIALECT: trusted flavour module required")
    flavour=.CDialect~new(self~scalar(spec["standard"],8))
  end
  if \flavour~isA(.CDialect) then raise syntax 93.900 additional("DIALECT: flavour object required")
  if spec["dialect"]\==flavour~name | spec["standard"]\==flavour~standard | spec["abi"]\==flavour~abi then raise syntax 93.900 additional("DIALECT: flavour selection mismatch")
  opts=spec["dialectOptions"]; expected=flavour~options
  if \opts~isA(.directory) then raise syntax 93.900 additional("DIALECT: options directory required")
  if opts~items\=expected~items then raise syntax 93.900 additional("DIALECT: option mismatch")
  do k over expected~allIndexes
    if \opts~hasIndex(k) then raise syntax 93.900 additional("DIALECT: missing flavour option" k)
    if self~scalar(opts[k],128)\==expected[k] then raise syntax 93.900 additional("DIALECT: flavour option mismatch" k)
  end
  r=self~create(self~scalar(spec["source"],262144),flavour)
  r["input"]=self~scalar(spec["input"],262144)
  e=.CEngine~new; e~dialect=flavour
  e~input=r["input"]; e~journalTracing=1
  e~setArguments(spec["argv"]); r["argv"]=e~arguments
  e~setFiles(spec["files"]); r["files"]=e~files
  r["stepLimit"]=self~number(spec["stepLimit"],1,4000000); e~stepLimit=r["stepLimit"]
  r["stopAt"]=self~number(spec["stopAt"],0,r["stepLimit"])
  r["cellLimit"]=self~number(spec["cellLimit"],1,100000); e~cellLimit=r["cellLimit"]
  r["auditLimit"]=self~number(spec["auditLimit"],1,2000000); e~auditLimit=r["auditLimit"]
  r["journalLimit"]=self~number(spec["journalLimit"],1,250000); e~journalLimit=r["journalLimit"]
  r["failOnLeak"]=self~number(spec["failOnLeak"],0,1); e~failOnLeak=r["failOnLeak"]
  seen=.table~new; total=0
  do h over self~rows(spec["headers"],64)
    self~row(h,2)
    name=self~scalar(h[1],256); body=self~scalar(h[2],262144)
    total+=length(body)
    if name=="" | seen~hasIndex(name) | total>262144 then raise syntax 93.900 additional("RECIPE: duplicate/empty header or header budget")
    seen[name]=1; e~registerHeader(name,body)
    r["headers"]~append(.array~of(name,body))
  end
  seen=.table~new; outcomes=0; writeCount=0
  do d over self~rows(spec["dummies"],64)
    self~row(d,3)
    name=self~scalar(d[1],128); arity=self~number(d[2],0,64)
    if name=="" | seen~hasIndex(name) then raise syntax 93.900 additional("RECIPE: duplicate or empty dummy")
    seen[name]=1; seq=.array~new; saved=.array~new
    do o over self~rows(d[3],100)
      outcomes+=1
      if outcomes>1000 then raise syntax 93.900 additional("RECIPE: total dummy outcome budget")
      self~row(o,2)
      value=self~scalar(o[1],64)
      if value\=="FAIL" & \datatype(value,"W") then raise syntax 93.900 additional("RECIPE: dummy result integer or FAIL")
      writes=.array~new
      do w over self~rows(o[2],64)
        writeCount+=1
        if writeCount>4000 then raise syntax 93.900 additional("RECIPE: total dummy write budget")
        self~row(w,2)
        idx=self~number(w[1],1,arity); v=self~scalar(w[2],64)
        if \datatype(v,"W") then raise syntax 93.900 additional("RECIPE: dummy write integer required")
        writes~append(.array~of(idx,v))
      end
      if value=="FAIL" & writes~items>0 then raise syntax 93.900 additional("RECIPE: FAIL cannot write")
      seq~append(.CDummyResult~new(value,writes)); saved~append(.array~of(value,writes))
    end
    if seq~items=0 then raise syntax 93.900 additional("RECIPE: empty dummy sequence")
    e~registerDummy(name,arity,seq); r["dummies"]~append(.array~of(name,arity,saved))
  end
  do sn over self~rows(spec["sinks"],100)
    self~row(sn,3)
    name=self~scalar(sn[1],128); i=self~number(sn[2],1,64); kind=self~scalar(sn[3],128)
    if name=="" | kind=="" then raise syntax 93.900 additional("RECIPE: empty sink name/kind")
    e~registerSink(name,i,kind); r["sinks"]~append(.array~of(name,i,kind))
  end
  /* Shape and size checked before engine-level semantic guards. */
  do f over self~rows(spec["faultPlan"],100)
    self~row(f,9)
    do i=1 to 7; self~scalar(f[i],4096); end
    self~scalar(f[9],64)
    do w over self~rows(f[8],100)
      self~row(w,2); self~scalar(w[1],64); self~scalar(w[2],64)
    end
    r["faultPlan"]~append(self~clone(f))
  end
  e~setFaultPlan(r["faultPlan"])
  e~restoreEditPlan(spec["editPlan"]); r["editPlan"]=e~editPlan
  d=.CDebugSession~new(r["source"],e)
  d~runTo(r["stopAt"])
  c=d~capture; c["recipe"]=r
  /* A non-hit is evidence, not a successful injection. */
  c["pendingFaults"]=r["faultPlan"]~items-c["faultHits"]~items
  c["pendingEdits"]=r["editPlan"]~items-c["edits"]~items
  return c

/* Virtual byte files. No Stream, ADDRESS, host filesystem or libc calls.
   Paths are literal keys, not resolved through the host. */
::class CVirtualFiles
::method validate class
  use strict arg spec
  if \spec~isA(.array) then raise syntax 93.900 additional("VFILE: array required")
  if spec~dimension>1 | spec~size\=spec~items | spec~items>64 then raise syntax 93.900 additional("VFILE: file list budget or shape")
  out=.array~new; seen=.table~new; total=0
  do r over spec
    if \r~isA(.array) then raise syntax 93.900 additional("VFILE: file row required")
    if r~dimension\=1 | r~size\=2 | r~items\=2 then raise syntax 93.900 additional("VFILE: expected [path,bytes]")
    if \r[1]~isA(.string) | \r[2]~isA(.string) then raise syntax 93.900 additional("VFILE: byte strings required")
    path=r[1]; bytes=r[2]
    if path=="" | length(path)>256 | pos("00"x,path)>0 | seen~hasIndex(path) then raise syntax 93.900 additional("VFILE: invalid or duplicate path")
    total+=length(bytes)
    if length(bytes)>65536 | total>262144 then raise syntax 93.900 additional("VFILE: content budget")
    seen[path]=1; out~append(.array~of(path,bytes))
  end
  return out
::method init
  expose engine files paths handles journalBytes tags
  use strict arg engine,seeds
  files=.table~new; paths=.array~new; handles=.array~new; journalBytes=0; tags=.table~new
  do r over seeds
    paths~append(r[1]); files[r[1]]=.array~of(r[2],0); tags[r[1]]=.table~new
  end
::method snapshot
  expose files paths handles
  out=.directory~new; rows=.array~new; hs=.array~new
  do path over paths
    rows~append(.array~of(path,files[path][1],files[path][2]))
  end
  do h over handles
    hs~append(.array~of(h[1]~describe,h[2],h[3],h[4],h[5],h[6],h[7],h[8],h[9]))
  end
  out["entries"]=rows; out["handles"]=hs
  return out
::method recognizes
  expose handles
  use strict arg ptr
  if \ptr~isA(.CPointer) then return 0
  do h over handles; if ptr~same(h[1]) then return 1; end
  return 0
::method handle private
  expose handles
  use strict arg p
  if p~isA(.CPointer) then do h over handles
    if p~same(h[1]) then do
      if \h[6] then raise syntax 93.900 additional("UB_STREAM_CLOSED: closed virtual file")
      return h
    end
  end
  raise syntax 93.900 additional("API_STREAM: virtual file handle required")
::method state private
  use strict arg h
  return "offset="||h[4]||" eof="||h[5]||" open="||h[6]||" error="||h[7]
::method mark private
  expose engine
  use strict arg h,before,action
  h[8]=engine~record(action,h[1]~describe,before,self~state(h),h[8])
::method origin private
  expose tags
  use strict arg path,offset
  if tags[path]~hasIndex(offset) then return tags[path][offset]
  return ""
::method change private
  expose engine files paths journalBytes tags
  use strict arg path,bytes,detail,origins=.nil
  before=""; prior=0; isNew=\files~hasIndex(path)
  if \isNew then do; before=files[path][1]; prior=files[path][2]; end
  else if paths~items>=64 then raise syntax 93.900 additional("LIMIT_FILE: file count")
  total=length(bytes)
  do key over paths
    if key\==path then total+=length(files[key][1])
  end
  if length(bytes)>65536 | total>262144 then raise syntax 93.900 additional("LIMIT_FILE: content budget")
  if detail=="truncate/create" then do
    posn=0; oldBytes=before; newBytes=""; origins=.array~new
  end
  else do
    parse var detail "offset=" posn " bytes=" hex
    newBytes=x2c(hex)
    oldBytes=substr(before,posn+1,min(length(newBytes),max(0,length(before)-posn)))
  end
  oldTags=.mutableBuffer~new; newTags=.mutableBuffer~new
  do i=0 to length(oldBytes)-1
    tag=self~origin(path,posn+i)
    oldTags~append(length(tag)||":"||tag)
  end
  do tag over origins
    newTags~append(length(tag)||":"||tag)
  end
  oldDetail="length="||length(before)||" offset="||posn||" bytes="||c2x(oldBytes)||" exists="||(\isNew)||" origins="||c2x(oldTags~string)
  newDetail="length="||length(bytes)||" offset="||posn||" bytes="||c2x(newBytes)||" exists=1 origins="||c2x(newTags~string)
  journalBytes+=length(oldDetail)+length(newDetail)
  if journalBytes>2097152 then raise syntax 93.900 additional("LIMIT_FILE: journal byte budget")
  id=engine~record("FILE_WRITE","vfile:"||c2x(path),oldDetail,newDetail,prior)
  if isNew then paths~append(path)
  if isNew | detail=="truncate/create" then tags[path]=.table~new
  do i=1 to origins~items
    tag=origins[i]
    if tag=="" then tags[path]~remove(posn+i-1)
    else tags[path][posn+i-1]=tag
  end
  files[path]=.array~of(bytes,id)
::method call
  expose engine files paths handles
  use strict arg name,args
  numeric digits 40
  if name=="fopen" then do
    if args~items\=2 then raise syntax 93.900 additional("TYPE: fopen arity")
    path=engine~readString(args[1]); mode=engine~readString(args[2])
    if path=="" | length(path)>256 then raise syntax 93.900 additional("API_ARGUMENT: virtual path length")
    if wordpos(mode,"r rb r+ rb+ r+b w wb w+ wb+ w+b a ab a+ ab+ a+b")==0 then raise syntax 93.900 additional("API_ARGUMENT: unsupported fopen mode")
    f=engine~ioAttempt(name)
    if f\==.nil then do; engine~ioErrno(5); return .CPointer~new(.nil,.nil,0,"void"); end
    m=left(mode,1); plus=pos("+",mode)>0
    if m=="r" & \files~hasIndex(path) then do; engine~ioErrno(2); return .CPointer~new(.nil,.nil,0,"void"); end
    if handles~items>=128 then raise syntax 93.900 additional("LIMIT_FILE: handle budget")
    if m=="w" | \files~hasIndex(path) then self~change(path,"","truncate/create")
    label="vfile:handle"||(handles~items+1)
    ar=.CArray~new(1,label,engine~plainCharType,.table~new,engine)
    ar~at(0)~assign(0); ar~at(0)~readonly=1
    ptr=.CPointer~new(.nil,ar,0,"void")
    posn=0
    if m=="a" then posn=length(files[path][1])
    h=.array~of(ptr,path,mode,posn,0,1,0,0,plus)
    handles~append(h); self~mark(h,"closed","FILE_OPEN")
    return ptr
  end
  if name=="fread" | name=="fwrite" then do
    if args~items\=4 then raise syntax 93.900 additional("TYPE: file transfer arity")
    h=self~handle(args[4]); p=args[1]
    size=.CNumbers~raw(.CNumbers~convert(engine~sizeType,args[2]))
    count=.CNumbers~raw(.CNumbers~convert(engine~sizeType,args[3]))
    requested=size*count
    if requested=0 then return .CNumbers~convert(engine~sizeType,0)
    if requested>10000 then raise syntax 93.900 additional("LIMIT_FILE: transfer request")
    f=engine~ioAttempt(name); cap=requested; injected=0
    if f\==.nil then do
      if f[6]=="short" & f[7]>=requested then raise syntax 93.900 additional("EXPLORE: short fault cap must be below request")
      cap=min(cap,f[7]); injected=1
    end
    before=self~state(h); mode=h[3]; path=h[2]; bytes=files[path][1]
    if (name=="fread" & left(mode,1)\=="r" & \h[9]) | (name=="fwrite" & left(mode,1)=="r" & \h[9]) then do
      h[7]=1; engine~ioErrno(13); self~mark(h,before,"FILE_IO"); return .CNumbers~convert(engine~sizeType,0)
    end
    if injected then do; h[7]=1; engine~ioErrno(5); end
    if cap=0 then do; self~mark(h,before,"FILE_IO"); return .CNumbers~convert(engine~sizeType,0); end
    if \p~isA(.CPointer) then raise syntax 93.900 additional("TYPE: file buffer pointer required")
    if name=="fread" & left(p~elementType,6)=="const:" then raise syntax 93.900 additional("TYPE_CONST: fread destination")
    p=p~asType("uchar")
    if name=="fread" then do
      actual=min(cap,max(0,length(bytes)-h[4]))
      targets=.array~new
      do i=0 to actual-1
        c=p~shift(i)~deref
        if c~readonly then c~reject("UB_READONLY: fread destination")
        targets~append(c)
      end
      do i=1 to actual
        origin=.CNumbers~joinTaint(self~origin(path,h[4]+i-1),"file:"||c2x(path))
        targets[i]~assign(.CNumbers~mark(c2d(substr(bytes,h[4]+i,1)),origin))
      end
      if actual<cap then h[5]=1
      engine~record("FILE_READ","vfile:"||c2x(path),"offset="||h[4],"bytes="||actual,files[path][2])
      h[4]+=actual; self~mark(h,before,"FILE_IO")
      return .CNumbers~convert(engine~sizeType,trunc(actual/size))
    end
    posn=h[4]
    if left(mode,1)=="a" then posn=length(bytes)
    if posn+cap>65536 then raise syntax 93.900 additional("LIMIT_FILE: file extent")
    data=""; origins=.array~new
    do i=0 to cap-1
      v=p~shift(i)~deref~read
      data=data||d2c(.CNumbers~raw(.CNumbers~convert("uchar",v)))
      origins~append(.CNumbers~taintOf(v))
    end
    if posn>length(bytes) then bytes=bytes||copies("00"x,posn-length(bytes))
    changed=overlay(data,bytes,posn+1)
    self~change(path,changed,"offset="||posn||" bytes="||c2x(data),origins)
    h[4]=posn+cap; self~mark(h,before,"FILE_IO")
    return .CNumbers~convert(engine~sizeType,trunc(cap/size))
  end
  if wordpos(name,"fgetc getc fgets")>0 then do
    lineMode=name=="fgets"; streamArg=1; count=1
    if lineMode then do
      if args~items\=3 then raise syntax 93.900 additional("TYPE: fgets arity")
      streamArg=3; p=args[1]; count=.CNumbers~raw(.CNumbers~convert("int",args[2]))
      if count<1 then raise syntax 93.900 additional("API_ARGUMENT: fgets size must be positive")
      if count>10001 then raise syntax 93.900 additional("LIMIT_STRING: fgets size budget")
      if \p~isA(.CPointer) then raise syntax 93.900 additional("TYPE: fgets character pointer required")
      if \p~nonnull then raise syntax 93.900 additional("UB_NULL: fgets destination")
      if wordpos(.CTypeLayout~unqual(p~elementType),"char schar uchar uplainchar")=0 then raise syntax 93.900 additional("TYPE: fgets character pointer required")
    end
    else if args~items\=1 then raise syntax 93.900 additional("TYPE: character input arity")
    h=self~handle(args[streamArg]); before=self~state(h); path=h[2]; bytes=files[path][1]
    fail=-1
    if lineMode then fail=.CPointer~new(.nil,.nil,0,engine~plainCharType)
    injected=engine~ioAttempt(name)
    if injected\==.nil | (left(h[3],1)\=="r" & \h[9]) then do
      h[7]=1; err=13; if injected\==.nil then err=5
      engine~ioErrno(err); self~mark(h,before,"FILE_IO"); return fail
    end
    posn=h[4]
    if \lineMode then do
      if posn>=length(bytes) then do
        h[5]=1; self~mark(h,before,"FILE_IO"); return fail
      end
      origin=.CNumbers~joinTaint(self~origin(path,posn),"file:"||c2x(path))
      v=.CNumbers~mark(c2d(substr(bytes,posn+1,1)),origin)
      engine~record("FILE_READ","vfile:"||c2x(path),"offset="||posn,"bytes=1",files[path][2])
      h[4]+=1; self~mark(h,before,"FILE_IO"); return v
    end
    if count>1 & posn>=length(bytes) then do
      h[5]=1; self~mark(h,before,"FILE_IO"); return fail
    end
    data=.array~new; nextEof=h[5]
    do while data~items<count-1
      if posn>=length(bytes) then do; nextEof=1; leave; end
      ch=substr(bytes,posn+1,1)
      origin=.CNumbers~joinTaint(self~origin(path,posn),"file:"||c2x(path))
      data~append(.CNumbers~mark(c2d(ch),origin)); posn+=1
      if ch=="0a"x then leave
    end
    data~append(0); targets=.array~new
    do i=1 to data~items
      c=p~shift(i-1)~deref
      if c~readonly then c~reject("UB_READONLY: fgets destination")
      targets~append(c)
    end
    do i=1 to data~items; targets[i]~assign(data[i]); end
    engine~record("FILE_READ","vfile:"||c2x(path),"offset="||h[4],"bytes="||(posn-h[4]),files[path][2])
    h[4]=posn; h[5]=nextEof; self~mark(h,before,"FILE_IO")
    return p~asType(engine~plainCharType)
  end
  if name=="fseek" then do
    if args~items\=3 then raise syntax 93.900 additional("TYPE: fseek arity")
    h=self~handle(args[1]); before=self~state(h)
    delta=.CNumbers~raw(.CNumbers~convert(engine~longType,args[2])); whence=.CNumbers~raw(args[3])
    select
      when whence=0 then posn=delta
      when whence=1 then posn=h[4]+delta
      when whence=2 then posn=length(files[h[2]][1])+delta
      otherwise posn=-1
    end
    if posn<0 | posn>65536 then do; engine~ioErrno(22); return -1; end
    h[4]=posn; h[5]=0; self~mark(h,before,"FILE_SEEK"); return 0
  end
  if args~items\=1 then raise syntax 93.900 additional("TYPE: file operation arity")
  h=self~handle(args[1]); before=self~state(h)
  select
    when name=="ftell" then return .CNumbers~convert(engine~longType,h[4])
    when name=="feof" then return h[5]
    when name=="ferror" then return h[7]
    when name=="clearerr" then do; h[5]=0; h[7]=0; self~mark(h,before,"FILE_STATUS"); return .nil; end
    when name=="rewind" then do; h[4]=0; h[5]=0; h[7]=0; self~mark(h,before,"FILE_SEEK"); return .nil; end
    when name=="fflush" then return 0
    when name=="fclose" then do
      f=engine~ioAttempt(name); h[6]=0; self~mark(h,before,"FILE_CLOSE")
      if f\==.nil then do; engine~ioErrno(5); return -1; end
      return 0
    end
    otherwise raise syntax 93.900 additional("INTERNAL: unknown file operation")
  end

/* A cold, source-free file/handle history reader. All moves use audit
   deltas, never an interpreter replay. v0.14 through v0.22 file formats are accepted. */
::class CFileRecordedView public
::method fromCapture class
  use strict arg capture
  return self~new(capture)
::method init
  expose audit steps files pathOrder handles handleOrder meta cursor maxAudit
  use strict arg capture
  if \capture~isA(.directory) then raise syntax 93.900 additional("FILE_HISTORY: capture required")
  if \capture~hasIndex("recipe") | \capture~hasIndex("recording") | \capture~hasIndex("files") then raise syntax 93.900 additional("FILE_HISTORY: worker capture required")
  if (capture["recipe"]["engine"]\=="0.14" & capture["recipe"]["engine"]\=="0.15" & capture["recipe"]["engine"]\=="0.16" & capture["recipe"]["engine"]\=="0.17" & capture["recipe"]["engine"]\=="0.18" & capture["recipe"]["engine"]\=="0.19" & capture["recipe"]["engine"]\=="0.20" & capture["recipe"]["engine"]\=="0.21" & capture["recipe"]["engine"]\=="0.22" & capture["recipe"]["engine"]\=="0.23" & capture["recipe"]["engine"]\=="0.24" & capture["recipe"]["engine"]\=="0.25" & capture["recipe"]["engine"]\=="0.26" & capture["recipe"]["engine"]\=="0.27" & capture["recipe"]["engine"]\=="0.28" & capture["recipe"]["engine"]\=="0.29" & capture["recipe"]["engine"]\=="0.30") | capture["recording"]["engine"]\==capture["recipe"]["engine"] then raise syntax 93.900 additional("FILE_HISTORY: unsupported engine")
  audit=.array~new
  do ev over capture["audit"]; audit~append(ev~copy); end
  steps=.array~new
  do row over capture["recording"]["steps"]; steps~append(row[5]); end
  files=.table~new; pathOrder=.array~new; handles=.table~new; handleOrder=.array~new; meta=.table~new
  do r over .CVirtualFiles~validate(capture["recipe"]["files"])
    files[r[1]]=.array~of(r[2],0)
  end
  do r over capture["files"]["entries"]; pathOrder~append(r[1]); end
  do h over capture["files"]["handles"]; meta[h[1]]=h~copy; handleOrder~append(h[1]); end
  cursor=0; maxAudit=audit~items
::method parsePatch private
  use strict arg txt
  parse var txt "length=" extent " offset=" off " bytes=" hex " exists=" exists " origins=" tags
  if \datatype(extent,"W") | \datatype(off,"W") then raise syntax 93.900 additional("FILE_HISTORY: invalid extent")
  if extent<0 | extent>65536 | off<0 | off>65536 then raise syntax 93.900 additional("FILE_HISTORY: bounds")
  if exists\=="0" & exists\=="1" then raise syntax 93.900 additional("FILE_HISTORY: presence")
  if length(hex)//2\=0 | length(tags)//2\=0 then raise syntax 93.900 additional("FILE_HISTORY: hex extent")
  if verify(hex,"0123456789ABCDEF")>0 | verify(tags,"0123456789ABCDEF")>0 then raise syntax 93.900 additional("FILE_HISTORY: hex data")
  return .array~of(extent,off,x2c(hex),exists,x2c(tags))
::method patch private
  expose files
  use strict arg ev,forward
  path=x2c(substr(ev[4],7)); old=self~parsePatch(ev[7]); new=self~parsePatch(ev[8])
  if forward then do; a=old; b=new; prior=ev[9]; writer=ev[1]; end
  else do; a=new; b=old; prior=ev[1]; writer=ev[9]; end
  if files~hasIndex(path)\=a[4] then raise syntax 93.900 additional("FILE_HISTORY: presence mismatch")
  current=""
  if a[4] then do
    current=files[path][1]
    if files[path][2]\=prior then raise syntax 93.900 additional("FILE_HISTORY: writer mismatch")
  end
  if length(current)\=a[1] then raise syntax 93.900 additional("FILE_HISTORY: length mismatch")
  if length(a[3])>0 then if substr(current,a[2]+1,length(a[3]))\==a[3] then raise syntax 93.900 additional("FILE_HISTORY: old bytes mismatch")
  if \b[4] then do; files~remove(path); return; end
  nextBytes=left(current,b[1],"00"x)
  if length(b[3])>0 then do
    if b[2]+length(b[3])>b[1] then raise syntax 93.900 additional("FILE_HISTORY: patch extent")
    nextBytes=overlay(b[3],nextBytes,b[2]+1)
  end
  files[path]=.array~of(nextBytes,writer)
::method handlePatch private
  expose handles meta
  use strict arg ev,forward
  key=ev[4]
  if \meta~hasIndex(key) then raise syntax 93.900 additional("FILE_HISTORY: unknown handle")
  if forward then do; txt=ev[8]; writer=ev[1]; prior=ev[9]; end
  else do; txt=ev[7]; writer=ev[9]; prior=ev[1]; end
  if prior>0 then do
    if \handles~hasIndex(key) then raise syntax 93.900 additional("FILE_HISTORY: missing handle")
    if handles[key][8]\=prior then raise syntax 93.900 additional("FILE_HISTORY: handle writer mismatch")
  end
  if txt=="closed" then do; handles~remove(key); return; end
  parse var txt "offset=" off " eof=" eof " open=" opened " error=" err
  do v over .array~of(off,eof,opened,err)
    if \datatype(v,"W") then raise syntax 93.900 additional("FILE_HISTORY: invalid handle state")
  end
  h=meta[key]~copy; h[4]=off; h[5]=eof; h[6]=opened; h[7]=err; h[8]=writer
  handles[key]=h
::method apply private
  use strict arg ev,forward
  if ev[3]=="FILE_WRITE" then self~patch(ev,forward)
  else if wordpos(ev[3],"FILE_OPEN FILE_IO FILE_SEEK FILE_STATUS FILE_CLOSE")>0 then self~handlePatch(ev,forward)
::method atAudit
  expose audit files pathOrder handles handleOrder cursor maxAudit
  use strict arg n
  if \datatype(n,"W") then raise syntax 93.900 additional("FILE_HISTORY: audit index")
  if n<0 | n>maxAudit then raise syntax 93.900 additional("FILE_HISTORY: audit bounds")
  do while cursor>n; self~apply(audit[cursor],0); cursor-=1; end
  do while cursor<n; cursor+=1; self~apply(audit[cursor],1); end
  out=.directory~new; out["auditCount"]=n
  rows=.array~new; hs=.array~new
  do path over pathOrder
    if files~hasIndex(path) then rows~append(.array~of(path,files[path][1],files[path][2]))
  end
  do key over handleOrder
    if handles~hasIndex(key) then hs~append(handles[key]~copy)
  end
  out["entries"]=rows; out["handles"]=hs
  return out
::method atStep
  expose steps
  use strict arg n
  if \datatype(n,"W") then raise syntax 93.900 additional("FILE_HISTORY: step index")
  if n<1 | n>steps~items then raise syntax 93.900 additional("FILE_HISTORY: step bounds")
  return self~atAudit(steps[n])
::method whyByte
  expose audit files
  use strict arg path,offset,n
  self~atAudit(n)
  if \datatype(offset,"W") then raise syntax 93.900 additional("FILE_HISTORY: byte offset")
  if \files~hasIndex(path) then raise syntax 93.900 additional("FILE_HISTORY: path absent")
  if offset<0 | offset>=length(files[path][1]) then raise syntax 93.900 additional("FILE_HISTORY: byte bounds")
  address="vfile:"||c2x(path)
  out=.directory~new; out["path"]=path; out["offset"]=offset; out["byte"]=substr(files[path][1],offset+1,1)
  out["writer"]=0; out["origin"]="file:"||c2x(path)
  do i=n to 1 by -1
    ev=audit[i]
    if ev[3]\=="FILE_WRITE" | ev[4]\==address then iterate
    old=self~parsePatch(ev[7]); new=self~parsePatch(ev[8])
    if offset>=new[2] & offset<new[2]+length(new[3]) then do
      tail=new[5]; k=offset-new[2]+1
      do j=1 to k
        parse var tail sz ":" rest
        if \datatype(sz,"W") then raise syntax 93.900 additional("FILE_HISTORY: origin length")
        if sz<0 | sz>length(rest) then raise syntax 93.900 additional("FILE_HISTORY: origin bounds")
        tag=left(rest,sz); tail=substr(rest,sz+1)
      end
      out["writer"]=ev[1]; out["origin"]=.CNumbers~joinTaint(tag,out["origin"]); leave
    end
    if offset>=old[1] & offset<new[1] then do; out["writer"]=ev[1]; leave; end
  end
  return out
