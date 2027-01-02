/* CilRegex.cls - oorexx_asm_machine_dotnet v0.1-dev36
 *
 * Regular expressions as System.Text.RegularExpressions has them: a parser that says what is wrong with a pattern in the words of .NET and at
 * its place, and a matcher that goes back.  It is a program of ooRexx and not of CIL, because a matcher on the chip would be a
 * thousand times slower.  guest/Regex.cs has the classes (Regex, Match, Group, Capture) and asks here by Alchemy.Kernel.
 * A text is two bytes for each UTF-16 code unit.  Each part of a pattern has a direction: behind (?<= it is read backwards, as on .NET.
 * Measured: tests/assemblies/csharp136.cs on .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1, and random patterns (csharp138.cs).
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::requires "CilLetters.cls"
::options digits 20

/* ---- a set of characters ---- */
::class CilRegexSet public
::constant module_version "0.1-dev36"
::constant module_lastChanged "2027-01-02"
::attribute negated
::attribute minus                            /* a set that is taken away: [a-z-[aeiou]] */
::attribute fold
::method init
  expose items known negated minus fold runtime
  use arg fold=.false,runtime=8
  items=.array~new; known=.stem~new; known[]=""; negated=.false; minus=.nil
::method range
  expose items
  use arg low,high
  items~append(.array~of("R",low,high)); return self
::method categories                          /* the numbers of categories; not: all others.  "S": white space */
  expose items
  use arg list,not=.false
  items~append(.array~of("C",list,not)); return self
::method has                                 /* a code unit as a number -> 1 or 0 */
  expose items known negated minus fold runtime
  use arg u
  r=known[u]; if r\=="" then return r
  same=.array~of(u)
  if fold then do
    small=.CilUnicode~lower(u); big=.CilUnicode~upper(small); if small\=u then same~append(small)
    if big\=u & big\=small then if .CilUnicode~lower(big)=small then same~append(big)      /* U+017F has the capital S, and is not the same as S for .NET (measured) */
    k=wordpos(small,"107 229 969 454 457 460 499 952 223"); if k>0 then same~append(word("8490 8491 8486 453 456 459 498 1012 7838",k))
  end
  r=0
  do i over items while r=0
    if i[1]=="R" then do v over same; if v>=i[2] & v<=i[3] then r=1; end
    else do
      if i[2]=="S" then in=.CilUnicode~isSpace(u); else in=(wordpos(.CilUnicode~category(u,runtime),i[2])>0)
      if in\=i[3] then r=1
    end
  end
  if negated then r=1-r
  if r then if minus\==.nil then if minus~has(u) then r=0
  known[u]=r; return r

/* ---- the parser: as the one of .NET goes through a pattern, so that the place of a fault is the same ---- */
::class CilRegex public
::constant module_version "0.1-dev36"
::constant module_lastChanged "2027-01-02"
::constant IGNORECASE 1
::constant WORDS "0 1 2 3 4 5 8 18"
::attribute fault get                        /* "": none; or offset TAB text */
::attribute numbers get                      /* the numbers of the groups, in order */
::attribute names get                        /* their names */
::attribute code get
::attribute backwards get
::method init
  expose units size options runtime fault numbers names slots code backwards
  use arg wide,options,runtime
  size=wide~length%2; units=.array~new(max(1,size)); do i=1 to size; units[i]=c2d(wide~substr(2*i-1,2)); end
  fault=""; backwards=self~on(64); code=.nil
  slots=.table~new                           /* number or name -> number */
  self~groups; if fault\=="" then return
  tree=self~tree; if fault\=="" then return
  code=.array~new; self~emit(self~ending(tree,.false)); self~put("y")
::method on                                  /* i 1, m 2, n 4, s 16, x 32, right to left 64, ECMAScript 256 */
  expose options
  use arg bit
  return options%bit//2=1
::method say private                         /* what is wrong, where the parser stands */
  expose fault at
  use arg text
  if fault=="" then fault=at"09"x||text
  raise syntax 93.900 array("regex")
::method ch private                          /* the code unit at a place, from 0; "" behind the end */
  expose units size
  use arg i
  if i<0 | i>=size then return ""
  return units[i+1]
::method is private                          /* is this character at the place? */
  expose units size
  use arg i,c
  if i>=size then return .false
  return units[i+1]=c2d(c)
::method wordChar private
  use arg u
  if u=="" then return .false
  return u=8204 | u=8205 | wordpos(.CilUnicode~category(u),self~WORDS)>0
::method digit private
  use arg u
  if u=="" then return .false
  return u>=48 & u<=57
::method special private                     /* \ * + ? | { [ ( ) ^ $ . */
  use arg u
  return wordpos(u,"92 42 43 63 124 123 91 40 41 94 36 46")>0
::method trueQuantifier private
  expose at size
  c=self~ch(at); if c=="" then return .false
  if c\=123 then return c=42 | c=43 | c=63
  i=at+1; if \self~digit(self~ch(i)) then return .false
  do while self~digit(self~ch(i)); i=i+1; end
  if self~is(i,"}") then return .true
  if \self~is(i,",") then return .false
  i=i+1; do while self~digit(self~ch(i)); i=i+1; end
  return self~is(i,"}")
::method blank private                       /* white space and comments */
  expose at size
  do forever
    if self~on(32) then do
      do while at<size; if \.CilUnicode~isSpace(self~ch(at)) then leave; at=at+1; end
      if self~is(at,"#") then do; do while at<size; if self~is(at,"0A"x) then leave; at=at+1; end; iterate; end
    end
    if at+2<size & self~is(at,"(") & self~is(at+1,"?") & self~is(at+2,"#") then do
      do while at<size; if self~is(at,")") then leave; at=at+1; end
      if at>=size then self~say("Unterminated (?#...) comment.")
      at=at+1; iterate
    end
    return
  end
::method decimal private
  expose at
  n=0
  do while self~digit(self~ch(at))
    d=self~ch(at)-48; at=at+1
    if n*10+d>2147483647 then self~say("Quantifier and capture group numbers must be less than or equal to Int32.MaxValue.")
    n=n*10+d
  end
  return n
::method capname private
  expose at
  from=at; do while self~wordChar(self~ch(at)); at=at+1; end
  return self~part(from,at)
::method part private                        /* a part of the pattern, in UTF-8 */
  use arg from,end_
  w=""; do i=from to end_-1; w=w||d2c(self~ch(i),2); end
  return .CilLetters~narrow(w)
::method setOptions private
  expose at size options
  off=.false
  do while at<size
    u=self~ch(at)
    if u=45 then off=.true
    else if u=43 then off=.false
    else do
      if u>127 then return
      b=pos(d2c(u)~lower,"imnsx"); if b=0 then return
      b=word("1 2 4 16 32",b)
      if off then do; if self~on(b) then options=options-b; end
      else if \self~on(b) then options=options+b
    end
    at=at+1
  end
::method hex private
  expose at size
  use arg c
  n=0
  if at+c<=size then do while c>0
    u=self~ch(at); at=at+1; d=-1
    if u<128 then d=pos(d2c(u)~upper,"0123456789ABCDEF")-1
    if d<0 then leave
    n=n*16+d; c=c-1
  end
  if c>0 then self~say("Insufficient or invalid hexadecimal digits.")
  return n
::method charEscape private                  /* behind a backslash: -> a code unit */
  expose at size
  u=self~ch(at); at=at+1
  if u>=48 & u<=55 then do
    at=at-1; n=0
    do 3 while at<size; d=self~ch(at)-48; if d<0 | d>7 then leave; at=at+1; n=n*8+d; if self~on(256) & n>=32 then leave; end
    return n//256
  end
  if u<128 then select case d2c(u)
    when "x" then return self~hex(2)
    when "u" then return self~hex(4)
    when "a" then return 7
    when "b" then return 8
    when "e" then return 27
    when "f" then return 12
    when "n" then return 10
    when "r" then return 13
    when "t" then return 9
    when "v" then return 11
    when "c" then do
      if at>=size then self~say("Missing control character.")
      c=self~ch(at); at=at+1; if c>=97 & c<=122 then c=c-32
      if c>=64 & c<96 then return c-64
      self~say("Unrecognized control character.")
    end
    otherwise nop
  end
  if \self~on(256) & self~wordChar(u) then self~say("Unrecognized escape sequence \"self~part(at-1,at)".")
  return u
::method property private                    /* \p{Lu} -> what categories takes, or a range */
  expose at size
  use arg set,not
  if at+2>=size then self~say("Incomplete \p{X} character escape.")
  at=at+1; if \self~is(at-1,"{") then self~say("Malformed \p{X} character escape.")
  from=at; do while at<size; if \(self~wordChar(self~ch(at)) | self~is(at,"-")) then leave; at=at+1; end
  name=self~part(from,at)
  if at>=size then self~say("Incomplete \p{X} character escape.")
  at=at+1; if \self~is(at-1,"}") then self~say("Incomplete \p{X} character escape.")
  n=wordpos(name,"Lu Ll Lt Lm Lo Mn Mc Me Nd Nl No Zs Zl Zp Cc Cf Cs Co Pc Pd Ps Pe Pi Pf Po Sm Sc Sk So Cn")
  if n>0 then list=n-1
  else do
    n=wordpos(name,"L M N Z C P S")
    if n>0 then list=.array~of("0 1 2 3 4","5 6 7","8 9 10","11 12 13","14 15 16 17 29","18 19 20 21 22 23 24","25 26 27 28")[n]
    else do
      r=.nil
      do b over .array~of("IsBasicLatin 0 7F","IsLatin-1Supplement 80 FF","IsLatinExtended-A 100 17F","IsLatinExtended-B 180 24F","IsGreek 370 3FF","IsGreekandCoptic 370 3FF","IsCyrillic 400 4FF","IsHebrew 590 5FF","IsArabic 600 6FF","IsThai E00 E7F","IsGeneralPunctuation 2000 206F","IsCurrencySymbols 20A0 20CF","IsArrows 2190 21FF","IsMathematicalOperators 2200 22FF","IsBoxDrawing 2500 257F","IsHiragana 3040 309F","IsKatakana 30A0 30FF","IsCJKUnifiedIdeographs 4E00 9FFF","IsHangulSyllables AC00 D7AF")
        if word(b,1)==name then r=b
      end
      if r==.nil then do
        if name~left(2)=="Is" then call fault "NOT_MODELLED","the property" name "of a regular expression","The categories, and 19 of the blocks of Unicode, are known."
        self~say("Unknown property '"name"'.")
      end
      low=word(r,2)~x2d; high=word(r,3)~x2d
      if \not then set~range(low,high)
      else do; if low>0 then set~range(0,low-1); if high<65535 then set~range(high+1,65535); end
      return
    end
  end
  set~categories(list,not)
::method short private                       /* \d \w \s and their capitals, for a set */
  use arg set,c
  not=(c~upper==c); e=self~on(256)
  select case c~lower
    when "d" then if e then r="48 57"; else do; set~categories("8",not); return; end
    when "w" then if e then r="48 57 65 90 95 95 97 122 304 304"; else do; set~categories(self~WORDS,not); return; end
    otherwise if e then r="9 13 32 32"; else do; set~categories("S",not); return; end
  end
  last=-1
  do while r\==""
    parse var r low high r
    if \not then set~range(low,high); else if low-1>=last+1 then set~range(last+1,low-1)
    last=high
  end
  if not then set~range(last+1,65535)
::method charClass private                   /* behind [ */
  expose at size runtime
  use arg only=.false
  set=.CilRegexSet~new(self~on(1),runtime); in=.false; first=.true; closed=.false; previous=0
  if self~is(at,"^") then do; at=at+1; set~negated=.true; if self~on(256) & self~is(at,"]") then first=.false; end
  do while at<size
    made=.false; u=self~ch(at); at=at+1; skip=.false
    select
      when u=93 then if \first then do; closed=.true; leave; end
      when u=92 & at<size then do
        c=self~ch(at); at=at+1; if c<128 then c=d2c(c); else c=""
        select
          when c\=="" & pos(c,"dDsSwW")>0 then do; if \only then do; if in then self~say("Cannot include class \"c" in character range."); self~short(set,c); end; skip=.true; end
          when c=="p" | c=="P" then do; if in & \only then self~say("Cannot include class \"c" in character range."); self~property(set,c=="P"); skip=.true; end
          when c=="-" then do
            if \only then if in then do; if previous>45 then self~say("[x-y] range in reverse order."); set~range(previous,45); in=.false; previous=0; end; else set~range(45,45)
            skip=.true
          end
          otherwise at=at-1; u=self~charEscape; made=.true
        end
      end
      when u=91 then if self~is(at,":") & \in then do; save=at; at=at+1; if at+1>=size then at=save; else if \self~is(at,":") then at=save; else if \self~is(at+1,"]") then at=save; else at=at+2; end
      otherwise nop
    end
    if skip then do; first=.false; iterate; end
    select
      when in then do
        in=.false
        if \only then select
          when u=91 & \made & \first then do; set~range(previous,previous); set~minus=self~charClass(only); if at<size & \self~is(at,"]") then self~say("A subtraction must be the last element in a character class."); end
          when previous>u then self~say("[x-y] range in reverse order.")
          otherwise set~range(previous,u)
        end
      end
      when at+1<size & self~is(at,"-") & \self~is(at+1,"]") then do; previous=u; in=.true; at=at+1; end
      when at<size & u=45 & \made & self~is(at,"[") & \first then do
        at=at+1; inner=self~charClass(only); if \only then do; set~minus=inner; if at<size & \self~is(at,"]") then self~say("A subtraction must be the last element in a character class."); end
      end
      otherwise set~range(u,u)
    end
    first=.false
  end
  if \closed then self~say("Unterminated [] set.")
  return set
/* The first way through the pattern: which groups there are (named ones get the numbers behind all others) */
::method groups private
  expose at size options slots numbers names fault auto
  signal on syntax name wrong
  at=0; auto=1; slots~put(0,"0"); named=.array~new; hold=.array~new; begin=options; ignore=.false
  do while at<size
    u=self~ch(at); at=at+1
    select
      when u=92 then if at<size then self~backslash(.true)
      when u=35 then if self~on(32) then do; at=at-1; self~blank; end
      when u=91 then self~charClass(.true)
      when u=41 then if hold~items>0 then options=hold~delete(hold~items)
      when u=40 then do
        if self~is(at,"?") & self~is(at+1,"#") then do; at=at-1; self~blank; end
        else do
          hold~append(options)
          if self~is(at,"?") then do
            at=at+1
            if at+1<size & (self~is(at,"<") | self~is(at,"'")) then do
              at=at+1; c=self~ch(at)
              if c\=48 & self~wordChar(c) then if self~digit(c) then do; n=self~decimal; slots~put(n,n~string); end
              else do; n=self~capname; if \slots~hasIndex("N"n) then do; slots~put(-1,"N"n); named~append(n); end; end
            end
            else do
              self~setOptions
              if at<size then if self~is(at,")") then do; at=at+1; hold~delete(hold~items); end
              else if self~is(at,"(") then do; ignore=.true; iterate; end
            end
          end
          else if \self~on(4) & \ignore then do; slots~put(auto,auto~string); auto=auto+1; end
        end
        ignore=.false
      end
      otherwise nop
    end
  end
  do n over named; do while slots~hasIndex(auto~string); auto=auto+1; end; slots~put(auto,auto~string); slots~put(auto,"N"n); end
  numbers=.array~new; do k over slots~allIndexes; if datatype(k,"W") then numbers~append(k); end
  numbers=numbers~sortWith(.NumericComparator~new)
  names=.array~new; do n over numbers; t=n; do k over named; if slots["N"k]=n then t=k; end; names~append(t); end
  options=begin; return
wrong:
  if fault=="" then raise propagate
::method backslash private                   /* -> a node; only: on the first way, .nil */
  expose at size runtime slots
  use arg only=.false
  u=self~ch(at); if u<128 then c=d2c(u); else c=""
  if c\=="" then do
    if pos(c,"bBAGZz")>0 then do; at=at+1; return .array~of("anchor",c); end
    if pos(c,"dDsSwW")>0 then do; at=at+1; set=.CilRegexSet~new(.false,runtime); self~short(set,c); return .array~of("set",set); end
    if c=="p" | c=="P" then do; at=at+1; set=.CilRegexSet~new(.false,runtime); self~property(set,c=="P"); return .array~of("set",set); end
  end
  back=at; angled=.false; close=""
  if c=="k" then do
    if at+1<size then do; at=at+1; x=self~ch(at); at=at+1; if x=60 | x=39 then do; angled=.true; close=word("> '",1+(x=39)); end; end
    if \angled | at>=size then self~say("Malformed \k<...> named back reference.")
  end
  else if (c=="<" | c=="'") & at+1<size then do; angled=.true; close=word("> '",1+(c=="'")); at=at+1; end
  x=self~ch(at)
  select
    when angled & self~digit(x) then do
      n=self~decimal; at=at+1
      if self~is(at-1,close) then do; if only then return .nil; if slots~hasIndex(n~string) then return .array~of("back",n); self~say("Reference to undefined group number" n"."); end
    end
    when \angled & self~digit(x) & x\=48 then do
      if self~on(256) then do                  /* as many digits as there is a group for */
        n=-1; v=x-48; p=at; do while v<=self~most; if slots~hasIndex(v~string) then do; n=v; at=p+1; end; p=p+1; if \self~digit(self~ch(p)) then leave; v=v*10+self~ch(p)-48; end
        if only then return .nil; if n>=0 then return .array~of("back",n)
      end
      else do
        n=self~decimal; if only then return .nil
        if slots~hasIndex(n~string) then return .array~of("back",n)
        if n<=9 then self~say("Reference to undefined group number" n".")
      end
    end
    when angled & self~wordChar(x) then do
      n=self~capname; at=at+1
      if self~is(at-1,close) then do; if only then return .nil; if slots~hasIndex("N"n) then return .array~of("back",slots["N"n]); self~say("Reference to undefined group name '"n"'."); end
    end
    otherwise nop
  end
  at=back; u=self~charEscape
  return self~one(u)
::method most private
  expose slots
  m=0; do k over slots~allIndexes; if datatype(k,"W") then m=max(m,k); end
  return m
::method one private                         /* one code unit */
  expose runtime
  use arg u
  if self~on(1) then do
    small=.CilUnicode~lower(u)
    if small\=u | .CilUnicode~upper(small)\=small | small=223 then do; set=.CilRegexSet~new(.true,runtime); set~range(u,u); return .array~of("set",set); end
  end
  return .array~of("text",d2c(u,2))
/* The second way: the tree.  A node is an array: text w, set s, anchor c, back n, seq nodes, alt nodes, loop node min max lazy,
   capture number taken node, look ahead wanted node, atomic node, has number yes no, test node yes no.  The last of those with a
   direction is .true when it is read backwards. */
::method tree private
  expose at size options fault slots auto
  signal on syntax name wrong
  at=0; auto=1; stack=.array~new; hold=.array~new; ignore=.false
  group=.array~of("whole",self~on(64)); alt=.array~new; seq=.array~new; unit=.nil; quant=.false; done=.array~new
  do while at<size
    was=quant; quant=.false
    self~blank
    from=at
    do while at<size
      u=self~ch(at)
      if self~special(u) then if \(u=123 & \self~trueQuantifier) then leave
      if self~on(32) then if u=35 | .CilUnicode~isSpace(u) then leave
      at=at+1
    end
    upto=at; self~blank
    select
      when at>=size then u=33
      when self~special(self~ch(at)) then do; u=self~ch(at); quant=(u=42 | u=43 | u=63 | u=123); at=at+1; end
      otherwise u=32
    end
    if from<upto then do
      was=.false
      do i=from to upto-1-quant; seq~append(self~way(self~one(self~ch(i)))); end
      if quant then unit=self~way(self~one(self~ch(upto-1)))
    end
    if u=33 then leave                         /* the end */
    if u=32 then iterate
    c=d2c(u)
    select
      when c=="[" then unit=self~way(.array~of("set",self~charClass))
      when c=="(" then do
        hold~append(options); g=self~open(group,ignore); ignore=g[2]
        if g[1]==.nil then do; hold~delete(hold~items); iterate; end
        stack~append(.array~of(group,alt,seq,done)); group=g[1]; alt=.array~new; seq=.array~new; done=.array~new; unit=.nil
        iterate
      end
      when c=="|" then do
        if group[1]=="has" | group[1]=="test" then done~append(.array~of("seq",seq,self~on(64))); else alt~append(.array~of("seq",seq,self~on(64)))
        seq=.array~new; iterate
      end
      when c==")" then do
        if stack~items=0 then self~say("Too many )'s.")
        unit=self~close(group,alt,seq,done); s=stack~delete(stack~items); group=s[1]; alt=s[2]; seq=s[3]; done=s[4]
        options=hold~delete(hold~items)
        if group[1]=="test" & done~items=0 then do; done~append(unit); unit=.nil; iterate; end
      end
      when c=="\" then do; if at>=size then self~say("Illegal \ at end of pattern."); unit=self~way(self~backslash); end
      when c=="^" then unit=.array~of("anchor",word("A ^",1+self~on(2)))
      when c=="$" then unit=.array~of("anchor",word("Z $",1+self~on(2)))
      when c=="." then do
        set=.CilRegexSet~new; if self~on(16) then set~range(0,65535); else set~~range(0,9)~range(11,65535)
        unit=self~way(.array~of("set",set))
      end
      otherwise
        if unit==.nil then if was then self~say("Nested quantifier '"c"'."); else self~say("Quantifier '"c"' following nothing.")
        at=at-1
    end
    self~blank
    if at>=size then do; seq~append(unit); unit=.nil; quant=.false; iterate; end
    if \self~trueQuantifier then do; seq~append(unit); unit=.nil; quant=.false; iterate; end
    quant=.true; c=d2c(self~ch(at)); at=at+1
    select case c
      when "*" then do; min=0; max=-1; end
      when "?" then do; min=0; max=1; end
      when "+" then do; min=1; max=-1; end
      otherwise
        min=self~decimal; max=min
        if self~is(at,",") then do; at=at+1; if self~is(at,"}") then max=-1; else max=self~decimal; end
        at=at+1
    end
    self~blank; lazy=.false
    if self~is(at,"?") then do; at=at+1; lazy=.true; end
    if max>=0 & min>max then self~say("Illegal {x,y} with x > y.")
    seq~append(.array~of("loop",unit,min,max,lazy)); unit=.nil
  end
  if unit\==.nil then seq~append(unit)
  if stack~items>0 then self~say("Not enough )'s.")
  return self~close(group,alt,seq,done)
wrong:
  if fault=="" then raise propagate
  return .nil
::method way private                         /* with the direction that holds here */
  use arg node
  if node[1]=="anchor" then return node
  if node[1]=="back" then return .array~of("back",node[2],self~on(64),self~on(1))
  return .array~of(node[1],node[2],self~on(64))
::method open private                        /* behind ( -> the head of a group and whether the next one is no capture, or .nil for (?i) */
  expose at size options slots auto runtime
  use arg group,ignore
  if \self~is(at,"?") | self~is(at+1,")") then do
    if self~on(4) | ignore then return .array~of(.array~of("group"),.false)
    auto=auto+1; return .array~of(.array~of("capture",auto-1,-1),.false)
  end
  /* only a plain ( puts ignore back: behind (?(?=a) the next plain group is no capture for .NET either, though it was given a number (measured) */
  at=at+1; bad="Unrecognized grouping construct."; name="Invalid group name: Group names must begin with a word character."
  if at>=size then self~say(bad)
  c=self~ch(at); at=at+1; if c<128 then c=d2c(c); else c="00"x
  if self~on(64) then back=64; else back=0
  select
    when c==":" then return .array~of(.array~of("group"),ignore)
    when c=="=" | c=="!" then do; options=options-back; return .array~of(.array~of("look",c=="="),ignore); end
    when c==">" then return .array~of(.array~of("atomic"),ignore)
    when c=="<" | c=="'" then do
      close=word("> '",1+(c=="'")); if at>=size then self~say(bad)
      x=self~ch(at); at=at+1
      if (x=61 | x=33) then do; if c=="'" then self~say(bad); options=options-back+64; return .array~of(.array~of("look",x=61),ignore); end
      at=at-1; n=-1; less=-1; go=.false
      select
        when self~digit(x) then do
          n=self~decimal; if \slots~hasIndex(n~string) then n=-1
          if at<size & \self~is(at,close) & \self~is(at,"-") then self~say(name)
          if n=0 then self~say("Capture number cannot be zero.")
        end
        when self~wordChar(x) then do
          t=self~capname; if slots~hasIndex("N"t) then n=slots["N"t]
          if at<size & \self~is(at,close) & \self~is(at,"-") then self~say(name)
        end
        when x=45 then go=.true
        otherwise self~say(name)
      end
      if (n\=-1 | go) & at+1<size & self~is(at,"-") then do
        at=at+1; x=self~ch(at)
        select
          when self~digit(x) then do; less=self~decimal; if \slots~hasIndex(less~string) then self~say("Reference to undefined group number" less"."); end
          when self~wordChar(x) then do; t=self~capname; if \slots~hasIndex("N"t) then self~say("Reference to undefined group name '"t"'."); less=slots["N"t]; end
          otherwise self~say(name)
        end
        if at<size & \self~is(at,close) then self~say(name)
      end
      if (n\=-1 | less\=-1) & at<size then do; at=at+1; if self~is(at-1,close) then return .array~of(.array~of("capture",n,less),ignore); end
      self~say(bad)
    end
    when c=="(" then do
      p=at; x=self~ch(at)
      if self~digit(x) then do
        n=self~decimal; at=at+1
        if self~is(at-1,")") then do; if slots~hasIndex(n~string) then return .array~of(.array~of("has",n),ignore); self~say("Conditional alternation refers to an undefined group number" n"."); end
        at=min(at,size); self~say("Conditional alternation is missing a closing parenthesis after the group number" n".")
      end
      if self~wordChar(x) then do; t=self~capname; if slots~hasIndex("N"t) & self~is(at,")") then do; at=at+1; return .array~of(.array~of("has",slots["N"t]),ignore); end; end
      at=p-1
      if self~is(at+1,"?") & at+2<size then do
        if self~is(at+2,"#") then self~say("Alternation conditions cannot be comments.")
        if self~is(at+2,"'") | (self~is(at+2,"<") & at+3<size & \self~is(at+3,"!") & \self~is(at+3,"=")) then self~say("Alternation conditions do not capture and cannot be named.")
      end
      return .array~of(.array~of("test"),.true)
    end
    otherwise
      at=at-1; if group[1]\=="test" | runtime>=11 then self~setOptions          /* (?(?=a)(?i:b)|c) is an error until .NET 11 (measured) */
      if at>=size then self~say(bad)
      x=self~ch(at); at=at+1
      if x=41 then return .array~of(.nil,ignore)
      if x\=58 then self~say(bad)
      return .array~of(.array~of("group"),ignore)
  end
::method close private                       /* the node of a group */
  use arg group,alt,seq,done
  last=.array~of("seq",seq,self~on(64))
  if group[1]=="has" | group[1]=="test" then do
    done~append(last); most=2+(group[1]=="test"); if done~items>most then self~say("Too many | in (?()|).")
    empty=.array~of("seq",.array~new,.false)
    if group[1]=="has" then do; no=empty; if done~items>1 then no=done[2]; return .array~of("has",group[2],done[1],no); end
    no=empty; if done~items>2 then no=done[3]; return .array~of("test",done[1],done[2],no)
  end
  if alt~items>0 then do; alt~append(last); last=.array~of("alt",alt); end
  select case group[1]
    when "capture" then return .array~of("capture",group[2],group[3],last)
    when "look" then return .array~of("look",group[2],last)
    when "atomic" then return .array~of("atomic",last)
    otherwise return last
  end

/* ---- from the tree to steps ---- */
::method put private
  expose code
  code~append(arg(1,"A")); return code~items
::method emit private
  expose code marks
  use arg n
  if \var("MARKS") then marks=0
  select case n[1]
    when "text" then do
      if code~items>0 then do; l=code~lastItem; if l[1]=="c" & l[3]=n[3] & l~items=3 & \self~aimed(code~items+1) then do; if n[3] then l[2]=n[2]l[2]; else l[2]=l[2]n[2]; return; end; end
      self~put("c",n[2],n[3])
    end
    when "set" then self~put("s",n[2],n[3])
    when "anchor" then self~put("a",n[2])
    when "back" then self~put("b",n[2],n[3],n[4])
    when "seq" then do
      if n[3] then do i=n[2]~items to 1 by -1; self~emit(n[2][i]); end
      else do x over n[2]; self~emit(x); end
    end
    when "alt" then do
      ends=.array~new
      do i=1 to n[2]~items-1
        p=self~put("p",0,0); self~aim(p,2,code~items+1); self~emit(n[2][i]); ends~append(self~put("j",0)); self~aim(p,3,code~items+1)
      end
      self~emit(n[2][n[2]~items]); do e over ends; self~aim(e,2,code~items+1); end
    end
    when "loop" then do
      x=self~only(n[2])
      if x[1]=="atomic" & \n[5] then do         /* (?>c{1,3})* is one loop for .NET, which gives nothing back: (?>c{1,3})*c does not find c (measured) */
        y=self~only(x[2])
        if y[1]=="loop" then do
          z=self~only(y[2]); low=y[3]; high=y[4]; if y[5] then high=low
          if (z[1]=="text" | z[1]=="set") & \(n[3]=0 & low>1) & \(high>=0 & high<2*low) & high\=0 then do
            low=low*n[3]; if high<0 | n[4]<0 then high=-1; else high=high*n[4]
            self~emit(.array~of("atomic",.array~of("loop",z,low,high,.false))); return
          end
        end
      end
      if x[1]=="text" | x[1]=="set" then do
        set=x[2]; if x[1]=="text" then do; u=x[2]~c2d; set=.CilRegexSet~new; set~range(u,u); end
        self~put("r",set,n[3],n[4],n[5],x[3]); return
      end
      marks=marks+1; id=marks
      self~put("l",id); t=self~put("t",id,n[3],n[4],n[5],code~items+2,0); self~aim(t,6,t+1)
      self~emit(x); self~put("j",t); self~aim(t,7,code~items+1)
    end
    when "capture" then do; marks=marks+1; id=marks; self~put("(",id); self~emit(n[4]); self~put(")",n[2],n[3],id); end
    when "look" then do; p=self~put("k",n[2],0); self~emit(self~ending(n[3],.false)); self~put("y"); self~aim(p,3,code~items+1); end
    when "atomic" then do; p=self~put("g",0); self~emit(self~ending(n[2],.false)); self~put("y"); self~aim(p,2,code~items+1); end
    when "has" then do; p=self~put("h",n[2],0); self~emit(n[3]); q=self~put("j",0); self~aim(p,3,code~items+1); self~emit(n[4]); self~aim(q,2,code~items+1); end
    when "test" then do
      p=self~put("e",0,0); self~emit(self~ending(n[2],.false)); self~put("y"); self~aim(p,2,code~items+1); self~emit(n[3]); q=self~put("j",0); self~aim(p,3,code~items+1); self~emit(n[4]); self~aim(q,2,code~items+1)
    end
    otherwise call fault "INTERNAL_ERROR","no step for the node" n[1]
  end
::method ending private                      /* .NET gives nothing back in what stands last.  Inside a balancing group, which can fail after it, that is to be seen:
                                                (?<1>a)(?<-1>(?<-1>b)?) finds nothing in ab, and (?<-1>b)?? there does (measured) */
  use arg n,balance
  select case n[1]
    when "seq" then do
      if n[3] then return n; l=n[2]~copy; if l~items>0 then l[l~items]=self~ending(l[l~items],balance)
      return .array~of("seq",l,.false)
    end
    when "capture" then return .array~of("capture",n[2],n[3],self~ending(n[4],balance | n[3]\=-1))
    when "alt" then do; l=.array~new; do x over n[2]; l~append(self~ending(x,balance)); end; n=.array~of("alt",l); end
    when "has" then n=.array~of("has",n[2],self~ending(n[3],balance),self~ending(n[4],balance))
    when "test" then n=.array~of("test",n[2],self~ending(n[3],balance),self~ending(n[4],balance))
    when "loop" then nop
    otherwise return n
  end
  if balance then return .array~of("atomic",n)
  return n
::method only private                        /* a node that is alone in a sequence */
  use arg n
  do while n[1]=="seq"; if n[2]~items\=1 then leave; n=n[2][1]; end
  return n
::method aim private                         /* a step that goes to another; text is never joined across such a place */
  expose code aims
  use arg p,k,goal
  if \var("AIMS") then aims=.set~new
  code[p][k]=goal; aims~put(goal)
::method aimed private
  expose aims
  use arg goal
  if \var("AIMS") then return .false
  return aims~hasIndex(goal)

/* ---- the matcher ----  -> .nil, or an array: for each group in the order of numbers an array of its captures (start, length) */
/* A pattern is made once.  -> this class's object, which may have a fault */
::method made class
  expose all
  use arg pattern,options,runtime
  if \var("ALL") then all=.table~new
  key=runtime options pattern; r=all[key]
  if r==.nil then do
    r=self~new(.CilLetters~wide(pattern),options,runtime)
    if all~items>200 then all~empty
    all[key]=r
  end
  return r
::method match
  expose code w size start cap reg undo names numbers backwards steps ceiling
  use arg w,from,previous,ceiling=0             /* previous: the length of the match before, or -1.  ceiling: how often it may go back (0: always), "late" when that was too often */
  steps=0
  size=w~length%2; start=from; step=1; if backwards then step=-1
  if previous=0 then do; if backwards then if start=0 then return .nil; if \backwards then if start=size then return .nil; end      /* \G stays where the match before ended */
  first=code[1]; p=1; do while first[1]=="("; p=p+1; first=code[p]; end
  if first[1]=="r" then if first[3]=0 then first=.array~of("")
  p=start; if previous=0 then p=start+step
  do forever
    go=.true
    select case first[1]
      when "c" then do
        if backwards then go=(p*2>=first[2]~length); else do; f=w~pos(first[2],2*p+1); do while f>0 & f//2=0; f=w~pos(first[2],f+1); end; if f=0 then return .nil; p=f%2; end
      end
      when "s", "r" then do; q=p; if backwards then q=p-1; if q<0 | q>=size then go=.false; else go=first[2]~has(c2d(w~substr(2*q+1,2))); end
      when "a" then if first[2]=="A" & \backwards then if p>0 then return .nil
      otherwise nop
    end
    if go then do
      cap=.stem~new; cap[]=.nil; reg=.stem~new; reg[]=0; undo=.array~new
      e=self~run(1,p); if ceiling>0 & steps>=ceiling then return "late"
      if e>=0 then do
        cap[0]=.array~of(.nil,min(p,e),abs(e-p)); r=.array~new
        do n over numbers; l=.array~new; c=cap[n]; do while c\==.nil; if c[3]>=0 then l~insert(.array~of(c[2],c[3]),.nil); c=c[1]; end; r~append(l); end
        return r
      end
    end
    p=p+step; if p<0 | p>size then return .nil
  end
::method under0 private
  call fault "NOT_MODELLED","the use of a balancing group that stands to the left of the group it takes back","Until .NET 11 such a capture has a length below 0."
::method keep private                        /* what goes back when the matcher goes back */
  expose undo cap reg
  use arg what,n,value
  if what=="C" then do; undo~append(.array~of("C",n,cap[n])); cap[n]=value; end
  else do; undo~append(.array~of("R",n,reg[n])); reg[n]=value; end
::method back private
  expose undo cap reg
  use arg items
  do while undo~items>items; u=undo~delete(undo~items); if u[1]=="C" then cap[u[2]]=u[3]; else reg[u[2]]=u[3]; end
::method unit private
  expose w size
  use arg i
  if i<0 | i>=size then return -1
  return c2d(w~substr(2*i+1,2))
::method wordAt private
  use arg i
  u=self~unit(i); if u<0 then return .false
  if u<128 then return pos(d2c(u),"_ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789")>0
  return self~wordChar(u)
::method run private                         /* from a step and a place -> the place at the end, or -1 */
  expose runtime code w size start cap reg undo steps ceiling
  use arg pc,p
  stack=.array~new
  do forever
    i=code[pc]; good=.true
    select case i[1]
      when "c" then do
        n=i[2]~length
        if i[3] then do; if 2*p>=n then good=(w~substr(2*p-n+1,n)==i[2]); else good=.false; if good then p=p-n%2; end
        else do; good=(w~match(2*p+1,i[2])); if good then p=p+n%2; end
        pc=pc+1
      end
      when "s" then do
        if i[3] then do; if p>0 then good=i[2]~has(c2d(w~substr(2*p-1,2))); else good=.false; p=p-1; end
        else do; if p<size then good=i[2]~has(c2d(w~substr(2*p+1,2))); else good=.false; p=p+1; end
        pc=pc+1
      end
      when "r" then do                         /* set min max lazy backwards: many of one kind */
        set=i[2]; most=i[4]; if i[6] then room=p; else room=size-p
        if most<0 | most>room then most=room
        want=most; if i[5] then want=i[3]
        n=0
        if want>room then good=.false
        else if i[6] then do while n<want; if \set~has(c2d(w~substr(2*(p-n)-1,2))) then leave; n=n+1; end
        else do while n<want; if \set~has(c2d(w~substr(2*(p+n)+1,2))) then leave; n=n+1; end
        if n<i[3] then good=.false
        if good then do
          s=1; if i[6] then s=-1
          if i[5] then do; if n<most then stack~append(.array~of("L",pc+1,p+s*n,s,most-n,set,undo~items)); end
          else if n>i[3] then stack~append(.array~of("G",pc+1,p+s*n,s,n-i[3],undo~items))
          p=p+s*n
        end
        pc=pc+1
      end
      when "a" then do; good=self~anchor(i[2],p); pc=pc+1; end
      when "j" then pc=i[2]
      when "p" then do; stack~append(.array~of("P",i[3],p,undo~items)); pc=i[2]; end
      when "(" then do; self~keep("R",i[2],p); pc=pc+1; end
      when ")" then do
        s=min(reg[i[4]],p); e=max(reg[i[4]],p)
        if i[3]\=-1 then do
          c=cap[i[3]]
          if c==.nil then good=.false
          else do
            a=c[2]; b=a+c[3]; if c[3]<0 then self~under0
            select
              when s>=b then do; e=s; s=b; end
              when e<=a then do; s=a; if runtime>=11 then e=a; end      /* from right to left.  Until .NET 11 the capture has a length below 0 then, and is none at the end (measured) */
              otherwise e=min(e,b); s=max(s,a)
            end
            self~keep("C",i[3],c[1])
          end
        end
        if good & i[2]\=-1 then self~keep("C",i[2],.array~of(cap[i[2]],s,e-s))
        pc=pc+1
      end
      when "l" then do; self~keep("R",i[2],0); self~keep("R","L"i[2],-1); pc=pc+1; end
      when "t" then do                         /* id min max lazy body end: an iteration without a character ends the loop once min are done */
        n=reg[i[2]]; last=reg["L"i[2]]
        select
          when n<i[3] then enter=1
          when (i[4]>=0 & n>=i[4]) | (n>0 & last=p) then enter=0
          when i[5] then do; stack~append(.array~of("T",i,p,n,undo~items)); enter=0; end
          otherwise stack~append(.array~of("P",i[7],p,undo~items)); enter=1
        end
        if enter then do; self~keep("R",i[2],n+1); self~keep("R","L"i[2],p); pc=i[6]; end
        else pc=i[7]
      end
      when "b" then do                         /* group, backwards, without regard to case */
        c=cap[i[2]]
        if c==.nil then good=self~ecma
        else do
          n=c[3]; if n<0 then self~under0; if i[3] then q=p-n; else q=p
          if q<0 | q+n>size then good=.false
          else do
            x=w~substr(2*c[2]+1,2*n); y=w~substr(2*q+1,2*n); good=(x==y)
            if \good & i[4] then good=(.CilLetters~cased(x,.false,.false,.false)==.CilLetters~cased(y,.false,.false,.false))
            if i[3] then p=q; else p=p+n
          end
        end
        pc=pc+1
      end
      when "k" then do
        u=undo~items; e=self~run(pc+1,p); good=((e>=0)=i[2])
        if \i[2] then self~back(u)
        pc=i[3]
      end
      when "g" then do; e=self~run(pc+1,p); good=(e>=0); if good then p=e; pc=i[2]; end
      when "h" then do; c=cap[i[2]]; if c\==.nil then do; if c[3]<0 then self~under0; pc=pc+1; end; else pc=i[3]; end
      when "e" then do; if self~run(pc+1,p)>=0 then pc=i[2]; else pc=i[3]; end
      when "y" then return p
      otherwise call fault "INTERNAL_ERROR","no step" i[1]
    end
    if good then iterate
    steps=steps+1; if ceiling>0 & steps>=ceiling then return -1
    do forever                                 /* go back */
      if stack~items=0 then return -1
      s=stack[stack~items]
      select case s[1]
        when "P" then do; stack~delete(stack~items); self~back(s[4]); pc=s[2]; p=s[3]; leave; end
        when "G" then do
          self~back(s[6]); pc=s[2]; p=s[3]-s[4]; s[3]=p; s[5]=s[5]-1; if s[5]=0 then stack~delete(stack~items); leave
        end
        when "L" then do
          self~back(s[7]); q=s[3]; if s[4]<0 then q=q-1
          if \s[6]~has(c2d(w~substr(2*q+1,2))) then do; stack~delete(stack~items); iterate; end
          pc=s[2]; p=s[3]+s[4]; s[3]=p; s[5]=s[5]-1; if s[5]=0 then stack~delete(stack~items); leave
        end
        when "T" then do                       /* a lazy loop: one more iteration */
          stack~delete(stack~items); self~back(s[5]); t=s[2]; p=s[3]; self~keep("R",t[2],s[4]+1); self~keep("R","L"t[2],p); pc=t[6]; leave
        end
      end
    end
  end
::method ecma private
  return self~on(256)
::method anchor private
  expose size start
  use arg c,p
  select case c
    when "A" then return p=0
    when "^" then return p=0 | self~unit(p-1)=10
    when "$" then return p=size | self~unit(p)=10
    when "Z" then return p=size | (p=size-1 & self~unit(p)=10)
    when "z" then return p=size
    when "G" then return p=start
    when "b" then return self~wordAt(p-1)\=self~wordAt(p)
    otherwise return self~wordAt(p-1)=self~wordAt(p)
  end
