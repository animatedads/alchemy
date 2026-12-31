/* CilStrings.cls - oorexx_asm_machine_dotnet v0.1-dev12
 *
 * The methods of System.String that programs use most, the tests of System.Char, and System.Text.StringBuilder.
 *
 * A string of the CLI is a row of UTF-16 code units, and every index and length counts those.  The heap keeps the text
 * as UTF-8.  Here a text is turned into its code units (two bytes each, the high one first), the work is done on that,
 * and the result is turned back.  So an index is right for every text, also one with characters beyond U+FFFF.
 *
 * What is done is the plain comparison of code units (ordinal).  The runtime compares by the culture of the machine in
 * IndexOf(string), StartsWith(string), EndsWith(string), Compare and CompareTo; for texts of plain ASCII without control
 * characters every culture gives what the plain comparison gives for the first three, so those are done for such texts
 * and refused by name for others.  Compare and CompareTo put texts in the order of the culture: done only where every
 * culture and the plain order agree (texts of a-z and 0-9), as Sort is.  Upper and lower case: ASCII letters.
 *
 * A StringBuilder is an object of the heap whose text is the heap key SB.n, so it is on the tape.
 * Every text of an exception here was read from the output of the .NET runtimes 8 to 11 (tests/assemblies/csharp16.cs).
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 */
::requires "CilCore.cls"
::requires "CilFloat.cls"
::requires "CilCollections.cls"
::options digits 45

::class CilStrings public
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-31"
::method init
  expose env
  use arg env
::method cpu
  expose env
  return env~cpu
::method heap
  expose env
  return env~cpu~heap
::method has
  use arg o
  parse value o~name with owner "::" member
  if owner=="System.Text.StringBuilder" then return .true
  if owner=="System.Char" then return member\=="ToString"
  if owner=="System.Array" then return member=="Reverse"
  if owner\=="System.String" then return .false
  return wordpos(member,"Concat Format get_Length get_Chars op_Equality op_Inequality ToString")=0
/* ---------- UTF-8 <-> code units ---------- */
::method wide class                        /* UTF-8 -> two bytes for every UTF-16 code unit */
  use arg text
  if verify(text,xrange("00"x,"7F"x))=0 then do
    out=.mutableBuffer~new
    do i=1 to text~length; out~append("00"x,text~subchar(i)); end
    return out~string
  end
  out=.mutableBuffer~new; i=1; n=text~length
  do while i<=n
    c=c2d(text~subchar(i))
    select
      when c<128 then do; u=c; k=1; end
      when c<224 then do; u=(c-192)*64+c2d(text~subchar(i+1))-128; k=2; end
      when c<240 then do; u=((c-224)*64+c2d(text~subchar(i+1))-128)*64+c2d(text~subchar(i+2))-128; k=3; end
      otherwise u=(((c-240)*64+c2d(text~subchar(i+1))-128)*64+c2d(text~subchar(i+2))-128)*64+c2d(text~subchar(i+3))-128; k=4
    end
    if u>65535 then do
      u=u-65536
      out~append(d2c(55296+u%1024,2),d2c(56320+u//1024,2))
    end
    else out~append(d2c(u,2))
    i=i+k
  end
  return out~string
::method narrow class                      /* code units -> UTF-8; a half of a pair that stands alone is written as it is */
  use arg w
  out=.mutableBuffer~new; i=1; n=w~length
  do while i<n
    u=c2d(w~substr(i,2)); i=i+2
    if u>=55296 & u<56320 & i<n then do
      v=c2d(w~substr(i,2))
      if v>=56320 & v<57344 then do; u=65536+(u-55296)*1024+v-56320; i=i+2; end
    end
    select
      when u<128 then out~append(d2c(u))
      when u<2048 then out~append(d2c(192+u%64),d2c(128+u//64))
      when u<65536 then out~append(d2c(224+u%4096),d2c(128+(u%64)//64),d2c(128+u//64))
      otherwise out~append(d2c(240+u%262144),d2c(128+(u%4096)//64),d2c(128+(u%64)//64),d2c(128+u//64))
    end
  end
  return out~string
::method find class                        /* the code unit index (from 0) of needle in w at or after index from; or -1 */
  use arg w,needle,from=0
  p=2*from+1
  do forever
    p=w~pos(needle,p)
    if p=0 then return -1
    if p//2=1 then return p%2
    p=p+1
  end
::method findLast class
  use arg w,needle
  p=w~length
  do while p>=1
    p=w~lastPos(needle,p)
    if p=0 then return -1
    if p//2=1 then return p%2
    p=p+needle~length-2                      /* a find that begins in the middle of a code unit: go on with those that begin before it */
  end
  return -1
::method plain class                       /* ASCII without control characters: where every culture compares as the code units do */
  use arg text
  return verify(text,xrange("20"x,"7E"x))=0
/* ---------- helpers of the base library ---------- */
::method text                              /* the UTF-8 text of a string value; null throws for the object of a method */
  use arg v,what="a string"
  if v~v=0 then self~cpu~throw("System.NullReferenceException",what "is null","Object reference not set to an instance of an object.")
  return self~heap~object(v~v)~text
::method string
  use arg utf8
  return .CilValue~new("O",self~heap~newString(utf8))
::method bool
  use arg b
  if b then return .CilValue~new("I4",1)
  return .CilValue~new("I4",0)
::method unit                              /* a char of the chip -> its two bytes */
  use arg v
  n=v~v; if n<0 then n=n+65536
  return d2c(n//65536,2)
::method range                             /* ArgumentOutOfRangeException with the text of the runtime */
  use arg text
  self~cpu~throw("System.ArgumentOutOfRangeException","an index outside the text",text)
::method needText                          /* an argument that must not be null -> its text */
  use arg v,name
  if v~v=0 then self~cpu~throw("System.ArgumentNullException","the argument" name "is null","Value cannot be null. (Parameter '"name"')")
  return self~heap~object(v~v)~text
::method cultureFree                       /* refuse what the culture of the machine would decide */
  use arg o,a,b
  if \self~class~plain(a) | \self~class~plain(b) then call fault "NOT_MODELLED",o~signature 'of "'a'" and "'||b||'"',"The runtime compares these by the culture of the machine. Texts of plain ASCII are compared here; for others use the char form or StringComparison.Ordinal."
::method serve
  expose env
  use arg o,args
  parse value o~name with owner "::" member
  select case owner
    when "System.Text.StringBuilder" then return self~builder(o,member,args)
    when "System.Char" then return self~character(o,member,args)
    when "System.Array" then return self~reverse(o,args)
    otherwise return self~ofString(o,member,args)
  end
::method ofString
  expose env
  use arg o,member,args
  cpu=self~cpu; heap=self~heap; c=self~class
  types=o~paramTypes~toString("L",",")~changeStr("valuetype System.StringSplitOptions","opts")~changeStr("valuetype System.StringComparison","cmp")
  key=member"("types")"
  /* the static ones */
  select
    when key=="IsNullOrEmpty(string)" then do
      if args[1]~v=0 then return self~bool(.true)
      return self~bool(heap~object(args[1]~v)~text=="")
    end
    when key=="IsNullOrWhiteSpace(string)" then do
      if args[1]~v=0 then return self~bool(.true)
      return self~bool(self~trimmed(c~wide(heap~object(args[1]~v)~text),"B","")=="")
    end
    when key=="Equals(string,string)" | key=="Equals(string,string,cmp)" | (key=="Equals(string)" & args~items=2) | key=="Equals(string,cmp)" | key=="Equals(object)" then do
      how=4; if types~right(3)=="cmp" then how=args[args~items]~v
      if key=="Equals(object)" then if args[2]~v\=0 then if heap~object(args[2]~v)~type\=="string" then return self~bool(.false)
      if \o~instance then nop; else if args[1]~v=0 then self~text(args[1])
      if args[1]~v=0 | args[2]~v=0 then return self~bool(args[1]~v=args[2]~v)
      return self~bool(self~compared(o,heap~object(args[1]~v)~text,heap~object(args[2]~v)~text,how)=0)
    end
    when key=="CompareOrdinal(string,string)" | key=="Compare(string,string,cmp)" | key=="Compare(string,string)" | key=="CompareTo(string)" then do
      how=4
      if key=="Compare(string,string,cmp)" then how=args[3]~v
      if key=="Compare(string,string)" | key=="CompareTo(string)" then how=0
      if key=="CompareTo(string)" then self~text(args[1])
      if args[1]~v=0 | args[2]~v=0 then return .CilValue~new("I4",sign((args[1]~v\=0)-(args[2]~v\=0)))
      return .CilValue~new("I4",self~compared(o,heap~object(args[1]~v)~text,heap~object(args[2]~v)~text,how))
    end
    when member=="Join" then return self~joined(o,types,args)
    when key==".ctor(char,int32)" then do
      if args[2]~v<0 then self~range("count ('"args[2]~v"') must be a non-negative value. (Parameter 'count')"||"0A"x"Actual value was" args[2]~v".")
      return self~string(c~narrow(copies(self~unit(args[1]),args[2]~v)))
    end
    when key==".ctor(char[])" then do
      if args[1]~v=0 then return self~string("")
      w=""
      do k=0 to heap~object(args[1]~v)~length-1; w=w||self~unit(heap~element(args[1]~v,k)); end
      return self~string(c~narrow(w))
    end
    otherwise nop
  end
  /* the methods of a string */
  t=self~text(args[1],"the string of" o~signature)
  w=c~wide(t); n=w~length%2
  select
    when key=="Substring(int32)" | key=="Substring(int32,int32)" then do
      from=args[2]~v
      if from<0 then self~range("startIndex ('"from"') must be a non-negative value. (Parameter 'startIndex')"||"0A"x"Actual value was" from".")
      if from>n then self~range("startIndex cannot be larger than length of string. (Parameter 'startIndex')")
      count=n-from
      if args~items=3 then do
        count=args[3]~v
        if count<0 then self~range("length ('"count"') must be a non-negative value. (Parameter 'length')"||"0A"x"Actual value was" count".")
        if from+count>n then self~range("Index and length must refer to a location within the string. (Parameter 'length')")
      end
      return self~string(c~narrow(w~substr(2*from+1,2*count)))
    end
    when wordpos(key,"IndexOf(char) IndexOf(char,int32) IndexOf(string) IndexOf(string,int32) LastIndexOf(char) LastIndexOf(string) Contains(char) Contains(string) StartsWith(char) StartsWith(string) EndsWith(char) EndsWith(string)")>0 then do
      if o~paramTypes[1]=="char" then needle=self~unit(args[2])
      else do
        other=self~needText(args[2],"value")
        if member\=="Contains" then self~cultureFree(o,t,other)
        needle=c~wide(other)
      end
      from=0
      if args~items=3 then do
        from=args[3]~v
        if from<0 | from>n then self~range("Index was out of range. Must be non-negative and less than or equal to the size of the collection. (Parameter 'startIndex')")
      end
      select case member
        when "IndexOf" then do
          if needle=="" then return .CilValue~new("I4",from)
          return .CilValue~new("I4",c~find(w,needle,from))
        end
        when "LastIndexOf" then do
          if needle=="" then call fault "NOT_MODELLED",o~signature "of an empty text"
          return .CilValue~new("I4",c~findLast(w,needle))
        end
        when "Contains" then return self~bool(needle=="" | c~find(w,needle)>=0)
        when "StartsWith" then return self~bool(w~left(needle~length)==needle & w~length>=needle~length)
        otherwise return self~bool(w~right(needle~length)==needle & w~length>=needle~length)
      end
    end
    when wordpos(key,"ToUpper() ToLower() ToUpperInvariant() ToLowerInvariant()")>0 then do
      if verify(t,xrange("00"x,"7F"x))>0 then call fault "NOT_MODELLED",o~signature 'of "'t'"',"Upper and lower case are done for texts of ASCII; other letters need the tables of Unicode."
      if member~left(7)=="ToUpper" then return self~string(t~upper)
      return self~string(t~lower)
    end
    when member=="Trim" | member=="TrimStart" | member=="TrimEnd" then do
      set=""
      if args~items=2 then do
        if o~paramTypes[1]=="char" then set=self~unit(args[2])
        else if args[2]~v\=0 then do k=0 to heap~object(args[2]~v)~length-1; set=set||self~unit(heap~element(args[2]~v,k)); end
      end
      return self~string(c~narrow(self~trimmed(w,word("B L T",wordpos(member,"Trim TrimStart TrimEnd")),set)))
    end
    when key=="Replace(string,string)" then do
      old=self~needText(args[2],"oldValue")
      if old=="" then cpu~throw("System.ArgumentException","Replace of an empty text","The value cannot be an empty string. (Parameter 'oldValue')")
      new=""; if args[3]~v\=0 then new=heap~object(args[3]~v)~text
      return self~string(c~narrow(self~replaced(w,c~wide(old),c~wide(new))))
    end
    when key=="Replace(char,char)" then return self~string(c~narrow(self~replaced(w,self~unit(args[2]),self~unit(args[3]))))
    when wordpos(key,"PadLeft(int32) PadLeft(int32,char) PadRight(int32) PadRight(int32,char)")>0 then do
      total=args[2]~v; fill="0020"x; if args~items=3 then fill=self~unit(args[3])
      if total<0 then self~range("totalWidth ('"total"') must be a non-negative value. (Parameter 'totalWidth')"||"0A"x"Actual value was" total".")
      if total<=n then return args[1]
      if member=="PadLeft" then return self~string(c~narrow(copies(fill,total-n)||w))
      return self~string(c~narrow(w||copies(fill,total-n)))
    end
    when key=="Insert(int32,string)" then do
      at=args[2]~v; new=self~needText(args[3],"value")
      if at<0 then self~range("startIndex ('"at"') must be a non-negative value. (Parameter 'startIndex')"||"0A"x"Actual value was" at".")
      if at>n then self~range("startIndex ('"at"') must be less than or equal to '"n"'. (Parameter 'startIndex')"||"0A"x"Actual value was" at".")
      return self~string(c~narrow(w~left(2*at)||c~wide(new)||w~substr(2*at+1)))
    end
    when key=="Remove(int32)" | key=="Remove(int32,int32)" then do
      at=args[2]~v
      if at<0 then self~range("startIndex ('"at"') must be a non-negative value. (Parameter 'startIndex')"||"0A"x"Actual value was" at".")
      if args~items=2 then do
        if at>n then self~range("startIndex cannot be larger than length of string. (Parameter 'startIndex')")
        return self~string(c~narrow(w~left(2*at)))
      end
      count=args[3]~v
      if count<0 then self~range("count ('"count"') must be a non-negative value. (Parameter 'count')"||"0A"x"Actual value was" count".")
      if at+count>n then self~range("Index and count must refer to a location within the string. (Parameter 'count')")
      return self~string(c~narrow(w~left(2*at)||w~substr(2*(at+count)+1)))
    end
    when member=="Split" then return self~split(o,types,w,args)
    when key=="ToCharArray()" then do
      a=heap~newArray("char",n)
      do k=0 to n-1; heap~setElement(a,k,.CilValue~new("I4",c2d(w~substr(2*k+1,2)))); end
      return .CilValue~new("O",a)
    end
    otherwise env~refuse(o)
  end
  return .nil
/* how: 4 Ordinal, 5 OrdinalIgnoreCase, anything else the culture.  -> -1, 0, 1; for Ordinal the difference the runtime gives */
::method compared
  use arg o,a,b,how
  c=self~class
  if how=5 then do
    if verify(a||b,xrange("00"x,"7F"x))>0 then call fault "NOT_MODELLED",o~signature "without regard to case, of texts beyond ASCII"
    a=a~upper; b=b~upper
  end
  if how=4 then do
    /* Ordinal, as the runtime walks it (measured: "ab" against "a" is 98, "BBb..a" against "BB" is 4): the first
       code unit, then the second, then two at a time while the shorter text lasts; a text that has ended counts as a
       zero there.  When nothing differs: the difference of the lengths. */
    if a==b then return 0
    x=c~wide(a)||"0000"x; y=c~wide(b)||"0000"x
    least=min(x~length,y~length)%2-1
    do k=0 to 1
      d=c2d(x~substr(2*k+1,2,"00"x))-c2d(y~substr(2*k+1,2,"00"x))
      if d\=0 then return d
    end
    /* Personality: .NET 8, 9 and 10 take two code units at a time and so look one past the end of a shorter text of
       odd length ("abcd" against "abc" is 100, the d); .NET 11 stops at the end of the shorter one (it is 1). */
    eleven=(self~cpu~program~runtime>=11)
    do k=2 to least-1 by 2
      do j=k to k+1
        if eleven & j>=least then leave
        d=c2d(x~substr(2*j+1,2,"00"x))-c2d(y~substr(2*j+1,2,"00"x))
        if d\=0 then return d
      end
    end
    return (x~length-y~length)%2
  end
  if how=5 then do
    x=c~wide(a); y=c~wide(b)
    do k=1 to min(x~length,y~length) by 2
      d=c2d(x~substr(k,2))-c2d(y~substr(k,2))
      if d\=0 then return sign(d)
    end
    return sign(x~length-y~length)
  end
  /* by the culture: only where every culture and the plain order agree */
  if verify(a||b,"abcdefghijklmnopqrstuvwxyz0123456789")>0 then call fault "NOT_MODELLED",o~signature 'of "'a'" and "'||b||'"',"The order of texts is that of the culture of the machine. Texts of a-z and 0-9 are compared, where every culture agrees; or use CompareOrdinal."
  if a==b then return 0
  if a<<b then return -1
  return 1
::method trimmed                           /* code units; side B, L or T; set: the units to take away, "" for white space */
  use arg w,side,set
  if set=="" then set="0020 0009 000A 000B 000C 000D 0085 00A0 2028 2029 3000 FEFF"~space(0)~x2c
  a=1; b=w~length%2
  if side\=="T" then do while a<=b
    if self~class~find(set,w~substr(2*a-1,2))<0 then leave
    a=a+1
  end
  if side\=="L" then do while b>=a
    if self~class~find(set,w~substr(2*b-1,2))<0 then leave
    b=b-1
  end
  return w~substr(2*a-1,2*(b-a+1))
::method replaced                          /* every place of old in the code units, from the left, without overlap */
  use arg w,old,new
  out=.mutableBuffer~new; at=0; n=w~length%2
  do forever
    p=self~class~find(w,old,at)
    if p<0 then leave
    out~append(w~substr(2*at+1,2*(p-at)),new)
    at=p+old~length%2
  end
  out~append(w~substr(2*at+1))
  return out~string
/* Split: by one char, by any of several, by a text, or at white space; with a count and with options
   (1 RemoveEmptyEntries, 2 TrimEntries). */
::method split
  expose env
  use arg o,types,w,args
  heap=self~heap; c=self~class
  seps=.array~new; count=""; options=0; first=o~paramTypes[1]
  select
    when first=="char" then seps~append(self~unit(args[2]))
    when first=="char[]" then do
      if args[2]~v\=0 then do k=0 to heap~object(args[2]~v)~length-1; seps~append(self~unit(heap~element(args[2]~v,k))); end
    end
    when first=="string" then do
      if args[2]~v\=0 then if heap~object(args[2]~v)~text\=="" then seps~append(c~wide(heap~object(args[2]~v)~text))
    end
    otherwise env~refuse(o)
  end
  select case types
    when "char[]" then nop
    when "char,opts", "char[],opts", "string,opts" then options=args[3]~v
    when "char,int32,opts", "char[],int32,opts", "string,int32,opts" then do; count=args[3]~v; options=args[4]~v; end
    when "char[],int32" then count=args[3]~v
    otherwise env~refuse(o)
  end
  if count\=="" then if count<0 then self~range("Count cannot be less than zero. (Parameter 'count')")
  if seps~items=0 & first\=="string" then do k over "0020 0009 000A 000B 000C 000D 0085 00A0"~makearray(" "); seps~append(k~x2c); end
  if options>3 | options<0 then env~refuse(o)
  parts=.array~new; at=0; n=w~length%2
  do while seps~items>0
    if count\=="" then if parts~items>=count-1 then do
      /* the last entry is all that is left.  Measured, with RemoveEmptyEntries: empty entries before it are passed over */
      if options//2=1 & count>1 then do forever
        best=-1; size=0
        do s over seps
          p=c~find(w,s,at)
          if p>=0 then if best<0 | p<best then do; best=p; size=s~length%2; end
        end
        if best<0 then leave
        piece=w~substr(2*at+1,2*(best-at))
        if options>=2 then piece=self~trimmed(piece,"B","")
        if piece\=="" then leave
        at=best+size
      end
      leave
    end
    best=-1; size=0
    do s over seps
      p=c~find(w,s,at)
      if p>=0 then if best<0 | p<best then do; best=p; size=s~length%2; end
    end
    if best<0 then leave
    piece=w~substr(2*at+1,2*(best-at))
    if options>=2 then piece=self~trimmed(piece,"B","")
    at=best+size
    if options//2=1 & piece=="" then iterate
    parts~append(piece)
  end
  piece=w~substr(2*at+1)
  if options>=2 then piece=self~trimmed(piece,"B","")
  if \(options//2=1 & piece=="") then parts~append(piece)
  if count\=="" then if count=0 then parts=.array~new
  a=heap~newArray("string",parts~items)
  do k=1 to parts~items; heap~setElement(a,k-1,self~string(c~narrow(parts[k]))); end
  return .CilValue~new("O",a)
/* String.Join: a separator (a text or a char) and an array of strings or objects, a list, or strings one by one. */
::method joined
  expose env
  use arg o,types,args
  heap=self~heap
  if o~paramTypes[1]=="char" then sep=self~class~narrow(self~unit(args[1]))
  else do; sep=""; if args[1]~v\=0 then sep=heap~object(args[1]~v)~text; end
  texts=.array~new
  if args~items\=2 then env~refuse(o)
  if args[2]~v=0 then self~cpu~throw("System.ArgumentNullException","Join of nothing","Value cannot be null. (Parameter 'values')")
  ob=heap~object(args[2]~v)
  select
    when ob~type~right(2)=="[]" then do k=0 to ob~length-1
      texts~append(self~shownElement(o,ob~elementType,heap~element(args[2]~v,k)))
    end
    when ob~type~left(39)=="class System.Collections.Generic.List`1" then do
      parse value ob~type with "<" inner
      inner=inner~left(inner~length-1)
      items=heap~at("C."args[2]~v)
      if items\==.nil then do v over items; texts~append(self~shownElement(o,inner,v)); end
    end
    otherwise call fault "NOT_MODELLED",o~signature "of" heap~describe(args[2]~v),"Arrays and List<T> are joined."
  end
  return self~string(texts~toString("L",sep))
::method shownElement
  expose env
  use arg o,type,v
  if v~kind=="O" then do
    if v~v=0 then return ""
    return env~shownObject(o,v)
  end
  return env~shown(o,type,v)
/* ---------- System.Char ---------- */
::method character
  expose env
  use arg o,member,args
  types=o~paramTypes~toString("L",",")
  if types=="string,int32" then do
    w=self~class~wide(self~needText(args[1],"s"))
    if args[2]~v<0 | args[2]~v>=w~length%2 then self~range("Specified argument was out of the range of valid values. (Parameter 'index')")
    u=c2d(w~substr(2*args[2]~v+1,2))
  end
  else do
    if types\=="char" then env~refuse(o)
    u=args[1]~v; if u<0 then u=u+65536
  end
  if u>127 then call fault "NOT_MODELLED",o~signature "of the character U+"u~d2x(4),"The tests of a character are done for ASCII; others need the tables of Unicode."
  ch=d2c(u)
  select case member
    when "IsDigit", "IsNumber" then return self~bool(datatype(ch,"W") & ch\==" ")
    when "IsLetter" then return self~bool(datatype(ch,"M"))
    when "IsLetterOrDigit" then return self~bool(datatype(ch,"A"))
    when "IsUpper" then return self~bool(datatype(ch,"U"))
    when "IsLower" then return self~bool(datatype(ch,"L"))
    when "IsWhiteSpace" then return self~bool(u=32 | (u>=9 & u<=13))
    when "IsPunctuation" then return self~bool(pos(ch,"!""#%&'()*,-./:;?@[\]_{}")>0)
    when "IsControl" then return self~bool(u<32 | u=127)
    when "ToUpper", "ToUpperInvariant" then return .CilValue~new("I4",c2d(ch~upper))
    when "ToLower", "ToLowerInvariant" then return .CilValue~new("I4",c2d(ch~lower))
    when "GetNumericValue" then do
      if datatype(ch,"W") & ch\==" " then return .CilValue~new("R8",cilFloatFromInteger(ch,8))
      return .CilValue~new("R8",cilFloatFromInteger(-1,8))
    end
    otherwise env~refuse(o)
  end
/* Array.Reverse of a whole array */
::method reverse
  expose env
  use arg o,args
  heap=self~heap
  if args~items\=1 then env~refuse(o)
  if args[1]~v=0 then self~cpu~throw("System.ArgumentNullException","Reverse of null","Value cannot be null. (Parameter 'array')")
  n=heap~object(args[1]~v)~length; all=.array~new
  do k=0 to n-1; all~append(heap~element(args[1]~v,k)); end
  do k=0 to n-1; heap~setElement(args[1]~v,k,all[n-k]); end
  return .nil
/* ---------- System.Text.StringBuilder ---------- */
::method builder
  expose env
  use arg o,member,args
  cpu=self~cpu; heap=self~heap; c=self~class
  types=o~paramTypes~toString("L",",")
  key=member"("types")"
  me=args[1]
  if me~kind\=="O" then env~refuse(o)
  if me~v=0 then cpu~throw("System.NullReferenceException","the StringBuilder of" o~signature "is null","Object reference not set to an instance of an object.")
  if member==".ctor" then do
    t=""
    select case types
      when "" then nop
      when "int32" then nop
      when "string" then if args[2]~v\=0 then t=heap~object(args[2]~v)~text
      otherwise env~refuse(o)
    end
    heap~set("SB."me~v,t)
    return .nil
  end
  t=heap~at("SB."me~v); if t==.nil then t=""
  select
    when member=="Append" then do
      select
        when types=="string" then do; add=""; if args[2]~v\=0 then add=heap~object(args[2]~v)~text; end
        when types=="char" then add=c~narrow(self~unit(args[2]))
        when types=="char,int32" then add=c~narrow(copies(self~unit(args[2]),args[3]~v))
        when types=="object" then add=self~shownElement(o,"object",args[2])
        when args~items=2 then add=env~shown(o,types,args[2])
        otherwise env~refuse(o)
      end
      heap~set("SB."me~v,t||add); return me
    end
    when key=="AppendLine()" then do; heap~set("SB."me~v,t||"0A"x); return me; end
    when key=="AppendLine(string)" then do
      add=""; if args[2]~v\=0 then add=heap~object(args[2]~v)~text
      heap~set("SB."me~v,t||add||"0A"x); return me
    end
    when member=="AppendFormat" then do
      rest=.array~new
      do k=2 to args~items; rest~append(args[k]); end
      r=.CilCollections~new(env)~format(o,rest)
      heap~set("SB."me~v,t||heap~object(r~v)~text); return me
    end
    when key=="ToString()" then return self~string(t)
    when key=="get_Length()" then return .CilValue~new("I4",cilUtf16Length(t))
    when key=="Clear()" then do; heap~set("SB."me~v,""); return me; end
    when key=="Equals(class System.Text.StringBuilder)" then do
      if args[2]~v=0 then return self~bool(.false)
      other=heap~at("SB."args[2]~v); if other==.nil then other=""
      return self~bool(other==t)
    end
    otherwise nop
  end
  w=c~wide(t); n=w~length%2
  select
    when key=="get_Chars(int32)" | key=="set_Chars(int32,char)" then do
      at=args[2]~v
      if at<0 | at>=n then cpu~throw("System.IndexOutOfRangeException","character" at "of a StringBuilder of" n,"Index was outside the bounds of the array.")
      if member=="get_Chars" then return .CilValue~new("I4",c2d(w~substr(2*at+1,2)))
      heap~set("SB."me~v,c~narrow(w~left(2*at)||self~unit(args[3])||w~substr(2*at+3))); return .nil
    end
    when key=="set_Length(int32)" then do
      to=args[2]~v
      if to<0 then self~range("Index was out of range. Must be non-negative and less than or equal to the size of the collection. (Parameter 'value')")
      if to<=n then w=w~left(2*to); else w=w||copies("0000"x,to-n)
      heap~set("SB."me~v,c~narrow(w)); return .nil
    end
    when key=="Insert(int32,string)" then do
      at=args[2]~v
      if at<0 | at>n then self~range("Index was out of range. Must be non-negative and less than or equal to the size of the collection. (Parameter 'index')")
      add=""; if args[3]~v\=0 then add=heap~object(args[3]~v)~text
      heap~set("SB."me~v,c~narrow(w~left(2*at)||c~wide(add)||w~substr(2*at+1))); return me
    end
    when key=="Remove(int32,int32)" | key=="ToString(int32,int32)" then do
      at=args[2]~v; count=args[3]~v
      if at<0 then self~range("Index was out of range. Must be non-negative and less than or equal to the size of the collection. (Parameter 'startIndex')")
      if count<0 | at+count>n then self~range("Index was out of range. Must be non-negative and less than or equal to the size of the collection. (Parameter 'length')")
      if member=="ToString" then return self~string(c~narrow(w~substr(2*at+1,2*count)))
      heap~set("SB."me~v,c~narrow(w~left(2*at)||w~substr(2*(at+count)+1))); return me
    end
    when key=="Replace(string,string)" then do
      old=self~needText(args[2],"oldValue")
      if old=="" then cpu~throw("System.ArgumentException","Replace of an empty text","The value cannot be an empty string. (Parameter 'oldValue')")
      new=""; if args[3]~v\=0 then new=heap~object(args[3]~v)~text
      heap~set("SB."me~v,c~narrow(self~replaced(w,c~wide(old),c~wide(new)))); return me
    end
    when key=="Replace(char,char)" then do
      heap~set("SB."me~v,c~narrow(self~replaced(w,self~unit(args[2]),self~unit(args[3])))); return me
    end
    otherwise env~refuse(o)
  end
  return .nil
