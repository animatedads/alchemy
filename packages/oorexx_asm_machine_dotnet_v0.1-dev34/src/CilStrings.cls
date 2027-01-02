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
::constant module_version "0.1-dev32"
::constant module_lastChanged "2027-01-01"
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
  return wordpos(member,"Concat Format Create get_Length get_Chars op_Equality op_Inequality ToString")=0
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
/* IndexOf, LastIndexOf and their kin with a place, a length and a comparison (dev29).  In every culture of this flavour
   texts of plain ASCII are found as the code units stand; without regard to case they are found in capitals. */
::method searched private
  use arg o,key,member,types,args,t,w,n
  c=self~class; cpu=self~cpu; heap=self~heap; kinds=types~makeArray(","); how=4; last=(member~left(4)=="Last")
  given=args~section(2)
  if kinds~lastItem=="cmp" then do
    how=given~lastItem~v; given=given~section(1,given~items-1); kinds=kinds~section(1,kinds~items-1)
  end
  else if kinds[1]=="string" & member\=="Contains" then how=0
  sets=.array~new
  select
    when member~right(3)=="Any" then do
      if given[1]~v=0 then cpu~throw("System.ArgumentNullException",member "of null","Value cannot be null. (Parameter 'anyOf')")
      do k=0 to heap~object(given[1]~v)~length-1; sets~append(self~unit(heap~element(given[1]~v,k))); end
    end
    when kinds[1]=="char" then sets~append(self~unit(given[1]))
    otherwise
      name="value"; if member=="Replace" then name="oldValue"
      other=self~needText(given[1],name)
      if how<0 | how>5 then cpu~throw("System.ArgumentException",member "with a comparison that is none","The string comparison type passed in is currently not supported. (Parameter 'comparisonType')")
      if how<4 then self~cultureFree(o,t,other)
      sets~append(c~wide(other))
  end
  if how<0 | how>5 then cpu~throw("System.ArgumentException",member "with a comparison that is none","The string comparison type passed in is currently not supported. (Parameter 'comparisonType')")
  hay=w
  if how//2=1 then do
    do x over sets~~append(w); if verify(x,xrange("00"x,"7F"x))>0 then call fault "NOT_MODELLED",o~signature "of letters beyond ASCII","Without regard to case, texts of ASCII are compared."; end
    sets~delete(sets~last); hay=w~upper; do k=1 to sets~items; sets[k]=sets[k]~upper; end
  end
  needle=sets[1]
  select
    when member=="Contains" then return self~bool(needle=="" | c~find(hay,needle)>=0)
    when member=="StartsWith" then return self~bool(hay~length>=needle~length & hay~left(needle~length)==needle)
    when member=="EndsWith" then return self~bool(hay~length>=needle~length & hay~right(needle~length)==needle)
    when member=="Replace" then do
      if needle=="" then cpu~throw("System.ArgumentException","Replace of an empty text","The value cannot be an empty string. (Parameter 'oldValue')")
      new=""; if given[2]~v\=0 then new=c~wide(heap~object(given[2]~v)~text)
      out=.mutableBuffer~new; at=0
      do forever
        p=c~find(hay,needle,at); if p<0 then leave
        out~append(w~substr(2*at+1,2*(p-at)),new); at=p+needle~length%2
      end
      return self~string(c~narrow(out~append(w~substr(2*at+1))~string))
    end
    otherwise nop
  end
  bad="Count must be positive and count must refer to a location within the string/array/collection. (Parameter 'count')"
  if last then do
    from=n-1; if given~items>1 then from=given[2]~v
    if n=0 then do; if needle=="" then return .CilValue~new("I4",0); return .CilValue~new("I4",-1); end
    count=from+1; if given~items>2 then count=given[3]~v
    if from<0 | from>n then self~range("Index was out of range. Must be non-negative and less than the size of the collection. (Parameter 'startIndex')")
    if from=n then do; if kinds[1]=="char" | member~right(3)=="Any" then self~range("Index was out of range. Must be non-negative and less than the size of the collection. (Parameter 'startIndex')"); from=from-1; if count>0 then count=count-1; end
    if count<0 | from-count+1<0 then self~range(bad)
    if needle=="" then return .CilValue~new("I4",from+1)
    low=from-count+1; best=-1
    do x over sets
      size=x~length%2
      do p=from-size+1 to low by -1; if p<=best then leave; if hay~substr(2*p+1,2*size)==x then do; best=p; leave; end; end
    end
    return .CilValue~new("I4",best)
  end
  from=0; if given~items>1 then from=given[2]~v
  if from<0 | from>n then self~range("Index was out of range. Must be non-negative and less than or equal to the size of the collection. (Parameter 'startIndex')")
  count=n-from; if given~items>2 then count=given[3]~v
  if count<0 | from+count>n then self~range(bad)
  if sets~items=0 then return .CilValue~new("I4",-1)
  if needle=="" then return .CilValue~new("I4",from)
  best=-1; part=hay~left(2*(from+count))
  do x over sets; p=c~find(part,x,from); if p>=0 then if best<0 | p<best then best=p; end
  return .CilValue~new("I4",best)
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
    when member=="Compare" & (types=="string,string,bool" | types~left(28)=="string,int32,string,int32,in") then do      /* dev29 */
      how=0; if types~right(4)=="bool" then how=args~lastItem~v; if types~right(3)=="cmp" then how=args~lastItem~v
      second=2; if types\=="string,string,bool" then second=3
      x=args[1]~v; y=args[second]~v
      if x\=0 then x=c~wide(heap~object(x)~text); else x=.nil
      if y\=0 then y=c~wide(heap~object(y)~text); else y=.nil
      if second=3 then do
        long=args[5]~v
        if long<0 then self~range("length1 ('"long"') must be a non-negative value. (Parameter 'length1')"||"0A"x"Actual value was" long".")
        if x\==.nil then do; if args[2]~v<0 | args[2]~v>x~length%2 then env~refuse(o); x=x~substr(2*args[2]~v+1)~left(min(2*long,x~length-2*args[2]~v)); end
        if y\==.nil then do; if args[4]~v<0 | args[4]~v>y~length%2 then env~refuse(o); y=y~substr(2*args[4]~v+1)~left(min(2*long,y~length-2*args[4]~v)); end
      end
      if x==.nil | y==.nil then return .CilValue~new("I4",sign((x\==.nil)-(y\==.nil)))
      if how=1 | how=3 then how=5      /* without regard to case: only the sign is laid down */
      return .CilValue~new("I4",self~compared(o,c~narrow(x),c~narrow(y),how))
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
    when key==".ctor(char[],int32,int32)" then do      /* dev29 */
      if args[1]~v=0 then cpu~throw("System.ArgumentNullException","new string of null","Value cannot be null. (Parameter 'value')")
      size=heap~object(args[1]~v)~length; from=args[2]~v; count=args[3]~v
      if from<0 then self~range("startIndex ('"from"') must be a non-negative value. (Parameter 'startIndex')"||"0A"x"Actual value was" from".")
      if count<0 then self~range("length ('"count"') must be a non-negative value. (Parameter 'length')"||"0A"x"Actual value was" count".")
      if from>size-count then self~range("startIndex ('"from"') must be less than or equal to '"size-count"'. (Parameter 'startIndex')"||"0A"x"Actual value was" from".")
      out=.mutableBuffer~new; do k=from to from+count-1; out~append(self~unit(heap~element(args[1]~v,k))); end
      return self~string(c~narrow(out~string))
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
    when wordpos(member,"IndexOf LastIndexOf IndexOfAny LastIndexOfAny")>0 | (right(types,3)=="cmp" & wordpos(member,"Contains StartsWith EndsWith Replace")>0) then return self~searched(o,key,member,types,args,t,w,n)      /* dev29 */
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
    when key=="CopyTo(int32,char[],int32,int32)" then do      /* dev29 */
      from=args[2]~v; a=args[3]~v; into=args[4]~v; count=args[5]~v
      if a=0 then cpu~throw("System.ArgumentNullException","CopyTo null","Value cannot be null. (Parameter 'destination')")
      if count<0 then self~range("count ('"count"') must be a non-negative value. (Parameter 'count')"||"0A"x"Actual value was" count".")
      if from<0 then self~range("sourceIndex ('"from"') must be a non-negative value. (Parameter 'sourceIndex')"||"0A"x"Actual value was" from".")
      if into<0 then self~range("destinationIndex ('"into"') must be a non-negative value. (Parameter 'destinationIndex')"||"0A"x"Actual value was" into".")
      if count>n-from then self~range("sourceIndex ('"count"') must be less than or equal to '"n-from"'. (Parameter 'sourceIndex')"||"0A"x"Actual value was" count".")
      if into>heap~object(a)~length-count then self~range("destinationIndex ('"into"') must be less than or equal to '"heap~object(a)~length-count"'. (Parameter 'destinationIndex')"||"0A"x"Actual value was" into".")
      do k=0 to count-1; heap~setElement(a,into+k,.CilValue~new("I4",c2d(w~substr(2*(from+k)+1,2)))); end
      return .nil
    end
    when key=="ReplaceLineEndings()" | key=="ReplaceLineEndings(string)" then do
      new="000A"x; if args~items=2 then new=c~wide(self~needText(args[2],"replacementText"))
      x=self~replaced(w,"000D000A"x,"000A"x)
      do e over .array~of("000D"x,"000C"x,"0085"x,"2028"x,"2029"x); x=self~replaced(x,e,"000A"x); end
      return self~string(c~narrow(self~replaced(x,"000A"x,new)))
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
  /* by the culture */
  r=cilTextOrder(a,b); if r\=="" then return r
  call fault "NOT_MODELLED",o~signature 'of "'a'" and "'||b||'"',"Texts of ASCII without control characters are compared; or use CompareOrdinal."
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
    when first=="string[]" then do             /* dev29 */
      if args[2]~v\=0 then do k=0 to heap~object(args[2]~v)~length-1
        x=heap~element(args[2]~v,k); if x~v\=0 then if heap~object(x~v)~text\=="" then seps~append(c~wide(heap~object(x~v)~text))
      end
      if seps~items=0 then first="char[]"      /* none is given: white space */
    end
    otherwise env~refuse(o)
  end
  select case types
    when "char[]" then nop
    when "string[],opts" then options=args[3]~v
    when "string[],int32,opts" then do; count=args[3]~v; options=args[4]~v; end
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
/* ---------- System.Text.StringBuilder ----------
   Every check of an argument and its text was measured (csharp75.cs) (dev26).  The text is the heap key SB.n; the room it has
   (Capacity) is SBC.n, kept as .NET makes it grow when text is appended; after anything else that grows it, it is not known. */
::method unitsOf                           /* the code units of a string, a char[] or a StringBuilder */
  use arg v
  heap=self~heap; ob=heap~object(v~v)
  if ob~type=="string" then return self~class~wide(ob~text)
  if ob~type=="class System.Text.StringBuilder" then do
    t=heap~at("SB."v~v); if t==.nil then t=""
    return self~class~wide(t)
  end
  w=.mutableBuffer~new
  do k=0 to ob~length-1; w~append(d2c(wrap(heap~element(v~v,k)~v,2),2)); end
  return w~string
::constant OVER "Index was out of range. Must be non-negative and less than or equal to the size of the collection. (Parameter '"
::method notNegative                       /* ArgumentOutOfRangeException.ThrowIfNegative */
  use arg value,name
  if value<0 then self~range(name "('"value"') must be a non-negative value. (Parameter '"name"')"||"0A"x"Actual value was" value".")
::method nullArgument
  use arg name
  self~cpu~throw("System.ArgumentNullException",name "is null","Value cannot be null. (Parameter '"name"')")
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
    t=""; room=16
    select case types
      when "" then nop
      when "int32" then room=args[2]~v
      when "int32,int32" then do
        room=args[2]~v; if args[3]~v\=2147483647 then if room>args[3]~v then self~range("Capacity exceeds maximum capacity. (Parameter 'capacity')"); else env~refuse(o)
      end
      when "string" then if args[2]~v\=0 then t=heap~object(args[2]~v)~text
      when "string,int32" then do; room=args[3]~v; if args[2]~v\=0 then t=heap~object(args[2]~v)~text; end
      when "string,int32,int32,int32" then do
        room=args[5]~v; from=args[3]~v; count=args[4]~v
        self~notNegative(room,"capacity"); self~notNegative(count,"length"); self~notNegative(from,"startIndex")
        w=""; if args[2]~v\=0 then w=self~unitsOf(args[2])
        if from+count>w~length%2 then self~range("Index and length must refer to a location within the string. (Parameter 'length')")
        t=c~narrow(w~substr(2*from+1,2*count))
      end
      otherwise env~refuse(o)
    end
    self~notNegative(room,"capacity")
    if room=0 then room=16
    heap~set("SB."me~v,t); heap~set("SBC."me~v,max(room,cilUtf16Length(t)))
    return .nil
  end
  t=heap~at("SB."me~v); if t==.nil then t=""
  select
    when member=="Append" & types~pos("AppendInterpolatedStringHandler")=0 then do
      select
        when types=="string" then do; add=""; if args[2]~v\=0 then add=heap~object(args[2]~v)~text; end
        when types=="char" then add=c~narrow(self~unit(args[2]))
        when types=="char,int32" then do
          self~notNegative(args[3]~v,"repeatCount")
          add=c~narrow(copies(self~unit(args[2]),args[3]~v))
        end
        when wordpos(types,"string,int32,int32 char[],int32,int32")>0 then do      /* a part */
          from=args[3]~v; count=args[4]~v; counted="count"; if types~left(4)=="char" then counted="charCount"
          self~notNegative(from,"startIndex"); self~notNegative(count,counted)
          if args[2]~v=0 then do; if from\=0 | count\=0 then self~nullArgument("value"); return me; end
          w=self~unitsOf(args[2])
          if from+count>w~length%2 then do
            if counted=="count" then counted="startIndex"
            self~range(self~OVER||counted"')")
          end
          add=c~narrow(w~substr(2*from+1,2*count))
        end
        when types=="char[]" | types=="class System.Text.StringBuilder" then do; add=""; if args[2]~v\=0 then add=c~narrow(self~unitsOf(args[2])); end
        when types=="class System.Text.StringBuilder,int32,int32" then do
          from=args[3]~v; count=args[4]~v
          if args[2]~v=0 | from<0 | count<0 then env~refuse(o)
          w=self~unitsOf(args[2]); if from+count>w~length%2 then self~range(self~OVER"startIndex')")
          add=c~narrow(w~substr(2*from+1,2*count))
        end
        when types=="object" then add=self~shownElement(o,"object",args[2])
        when args~items=2 then add=env~shown(o,types,args[2])
        otherwise env~refuse(o)
      end
      self~more(me~v,t,add); return me
    end
    when member=="Append" then do; self~put(me~v,c~wide(t)); return me; end      /* $"...": its pieces are in already */
    when member=="AppendLine" & types~pos("AppendInterpolatedStringHandler")>0 then do; self~more(me~v,t,env~newLine); return me; end
    when key=="AppendLine()" then do; self~more(me~v,t,env~newLine); return me; end
    when key=="AppendLine(string)" then do
      if args[2]~v\=0 then do; add=heap~object(args[2]~v)~text; self~more(me~v,t,add); t=t||add; end
      self~more(me~v,t,env~newLine); return me
    end
    when member=="AppendFormat" then do
      rest=.array~new
      do k=2 to args~items; rest~append(args[k]); end
      r=.CilCollections~new(env)~format(o,rest,me~v)
      self~put(me~v,c~wide(t||heap~object(r~v)~text))
      return me
    end
    when key=="ToString()" then return self~string(t)
    when key=="get_Length()" then return .CilValue~new("I4",cilUtf16Length(t))
    when key=="Clear()" then do; self~grown(me~v,t); heap~set("SB."me~v,""); return me; end
    when key=="Equals(class System.Text.StringBuilder)" then do
      if args[2]~v=0 then return self~bool(.false)
      other=heap~at("SB."args[2]~v); if other==.nil then other=""
      return self~bool(other==t)
    end
    when key=="get_MaxCapacity()" then return .CilValue~new("I4",2147483647)
    otherwise nop
  end
  w=c~wide(t); n=w~length%2
  select
    when key=="get_Chars(int32)" | key=="set_Chars(int32,char)" then do
      at=args[2]~v
      if at<0 | at>=n then do
        if member=="set_Chars" then self~range("Index was out of range. Must be non-negative and less than the size of the collection. (Parameter 'index')")
        cpu~throw("System.IndexOutOfRangeException","character" at "of a StringBuilder of" n,"Index was outside the bounds of the array.")
      end
      if member=="get_Chars" then return .CilValue~new("I4",c2d(w~substr(2*at+1,2)))
      heap~set("SB."me~v,c~narrow(w~left(2*at)||self~unit(args[3])||w~substr(2*at+3))); return .nil
    end
    when key=="get_Capacity()" | key=="set_Capacity(int32)" | key=="EnsureCapacity(int32)" then do
      room=heap~at("SBC."me~v)
      if member\=="get_Capacity" then do
        to=args[2]~v
        if member=="set_Capacity" then do
          if to<n then self~range("capacity was less than the current size. (Parameter 'value')")
        end
        else self~notNegative(to,"capacity")
      end
      if room==.nil then call fault "NOT_MODELLED","the Capacity of a StringBuilder that Insert, Replace or Length has made longer"
      if member=="get_Capacity" then return .CilValue~new("I4",room)
      if member=="set_Capacity" then do; heap~set("SBC."me~v,to); return .nil; end
      room=max(room,to); heap~set("SBC."me~v,room)
      return .CilValue~new("I4",room)
    end
    when key=="set_Length(int32)" then do
      to=args[2]~v
      self~notNegative(to,"value")
      self~grown(me~v,t)
      if to<=n then w=w~left(2*to); else w=w||copies("0000"x,to-n)
      self~put(me~v,w); return .nil
    end
    when member=="Insert" & o~paramTypes[1]=="int32" then do      /* a value of any type */
      at=args[2]~v; type=types~substr(7)
      if at<0 | at>n then self~range(self~OVER"index')")
      select
        when type=="string" then do; add=""; if args[3]~v\=0 then add=self~unitsOf(args[3]); end
        when type=="string,int32" then do
          self~notNegative(args[4]~v,"count")
          add=""; if args[3]~v\=0 then add=copies(self~unitsOf(args[3]),args[4]~v)
        end
        when type=="char" then add=self~unit(args[3])
        when type=="char[]" then do; add=""; if args[3]~v\=0 then add=self~unitsOf(args[3]); end
        when type=="char[],int32,int32" then do
          from=args[4]~v; count=args[5]~v
          if args[3]~v=0 | from<0 | count<0 then env~refuse(o)
          part=self~unitsOf(args[3]); if from+count>part~length%2 then self~range(self~OVER"startIndex')")
          add=part~substr(2*from+1,2*count)
        end
        when type=="object" then add=c~wide(self~shownElement(o,"object",args[3]))
        when args~items=3 then add=c~wide(env~shown(o,type,args[3]))
        otherwise env~refuse(o)
      end
      self~put(me~v,w~left(2*at)||add||w~substr(2*at+1)); return me
    end
    when key=="Remove(int32,int32)" then do
      at=args[2]~v; count=args[3]~v
      self~notNegative(count,"length"); self~notNegative(at,"startIndex")
      if at+count>n then self~range(self~OVER"length')")
      self~grown(me~v,t)
      self~put(me~v,w~left(2*at)||w~substr(2*(at+count)+1)); return me
    end
    when key=="ToString(int32,int32)" then do
      at=args[2]~v; count=args[3]~v
      self~notNegative(at,"startIndex")
      if at>n then self~range("startIndex cannot be larger than length of string. (Parameter 'startIndex')")
      self~notNegative(count,"length")
      if at+count>n then self~range("Index and length must refer to a location within the string. (Parameter 'length')")
      return self~string(c~narrow(w~substr(2*at+1,2*count)))
    end
    when key=="CopyTo(int32,char[],int32,int32)" then do
      from=args[2]~v; into=args[4]~v; count=args[5]~v
      if args[3]~v=0 then self~nullArgument("destination")
      self~notNegative(into,"destinationIndex")
      if into+count>heap~object(args[3]~v)~length & count>=0 then cpu~throw("System.ArgumentException","CopyTo past the end of the array","Either offset did not refer to a position in the string, or there is an insufficient length of destination character array.")
      self~notNegative(count,"count")
      if from<0 | from>n then self~range(self~OVER"sourceIndex')")
      if from+count>n then cpu~throw("System.ArgumentException","CopyTo of more than there is","Source string was not long enough. Check sourceIndex and count.")
      do k=0 to count-1; heap~setElement(args[3]~v,into+k,.CilValue~new("I4",c2d(w~substr(2*(from+k)+1,2)))); end
      return .nil
    end
    when member=="Replace" & (types~left(13)=="string,string" | types~left(9)=="char,char") then do
      from=0; count=n
      if args~items=5 then do; from=args[4]~v; count=args[5]~v; end
      else if args~items\=3 then env~refuse(o)
      if from<0 | from>n then self~range(self~OVER"startIndex')")
      if count<0 | from+count>n then self~range(self~OVER"count')")
      if types~left(4)=="char" then do; old=self~unit(args[2]); new=self~unit(args[3]); end
      else do
        old=c~wide(self~needText(args[2],"oldValue"))
        if old=="" then cpu~throw("System.ArgumentException","Replace of an empty text","The value cannot be an empty string. (Parameter 'oldValue')")
        new=""; if args[3]~v\=0 then new=self~unitsOf(args[3])
      end
      self~put(me~v,w~left(2*from)||self~replaced(w~substr(2*from+1,2*count),old,new)||w~substr(2*(from+count)+1)); return me
    end
    otherwise env~refuse(o)
  end
  return .nil
::method more                              /* text goes behind: the room grows by a block as long as the text so far, 16 to 8000 */
  use arg n,t,add
  if add=="" then return
  heap=self~heap
  heap~set("SB."n,t||add)
  room=heap~at("SBC."n); if room==.nil then return
  length=cilUtf16Length(t); more=cilUtf16Length(add)
  if length+more>room then do; heap~set("SBC."n,room+max(length+more-room,min(room,8000))); heap~set("SBG."n,1); end
::method put                               /* the text is another one */
  use arg n,w
  heap=self~heap
  room=heap~at("SBC."n); if room\==.nil then if w~length%2>room then heap~set("SBC."n,.nil)
  heap~set("SB."n,self~class~narrow(w))
::method grown                             /* it gets shorter: the blocks it was made of decide the room, so that is known no more */
  use arg n,t
  heap=self~heap
  if heap~at("SBC."n)\==.nil then if heap~at("SBG."n)==1 then heap~set("SBC."n,.nil)
