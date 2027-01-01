/* CilGuid.cls -- System.Guid for the CIL chip.  oorexx_asm_machine_dotnet v0.1-dev18
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).
 * A Guid is a struct of the base library; it is kept as 32 small hexadecimal digits in the order they are written.
 * A struct with nothing in it is Guid.Empty.  What was not measured on .NET is refused by name. */
::requires "CilCore.cls"

::class CilGuids public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-31"
::method init
  expose env made
  use arg env
  made=.directory~new                      /* number of a NewGuid -> what it gave.  Not state: a step back gets it again. */

::method value                             /* 32 digits -> the value of the chip */
  use arg hex
  f=.directory~new; f["hex"]=hex
  return .CilValue~new("S",.CilStruct~new("System.Guid",f))

::method hexOf                             /* the digits of a Guid as a value, behind a pointer, or in a box */
  expose env
  use arg o,v
  if v~kind=="&" then do
    s=v~v~get
    if s==.nil then return copies("0",32)
    v=s
  end
  if v~kind=="O" then do
    if v~v=0 then env~cpu~throw("System.NullReferenceException","a Guid is asked of null")
    v=env~cpu~heap~at("V."v~v)
    if v==.nil then return copies("0",32)
  end
  if v~kind\=="S" then env~refuse(o)
  h=v~v~field("hex")
  if h==.nil then return copies("0",32)
  return h

::method shown                             /* -> the text, in the form D, N, B or P */
  use arg o,v,format=""
  h=self~hexOf(o,v)
  d=h~substr(1,8)"-"h~substr(9,4)"-"h~substr(13,4)"-"h~substr(17,4)"-"h~substr(21,12)
  select case format~upper
    when "", "D" then return d
    when "N" then return h
    when "B" then return "{"d"}"
    when "P" then return "("d")"
    otherwise call fault "NOT_MODELLED",'the format "'format'" of a Guid ('o~signature')',"Modelled: D, N, B and P."
  end

/* text -> the 32 digits; "FORMAT": not the shape of a Guid; "HEX": the shape D with another character in it.
   The runtime also takes 0x and + inside the parts, and the form X: those are refused by name. */
::method read
  use arg o,text
  t=text~strip("B"," "||"09"x||"0D0A"x)
  lower=t~lower
  if lower~pos("x")>0 | t~pos("+")>0 then call fault "NOT_MODELLED","a Guid text with x or + in it ("o~signature")"
  if t~length=38 then if (t~left(1)=="{" & t~right(1)=="}") | (t~left(1)=="(" & t~right(1)==")") then do
    lower=lower~substr(2,36)
    if lower~substr(9,1)\=="-" then return "FORMAT"
  end
  if lower~length=36 then do
    if lower~substr(9,1)\=="-" | lower~substr(14,1)\=="-" | lower~substr(19,1)\=="-" | lower~substr(24,1)\=="-" then return "FORMAT"
    lower=lower~left(8)||lower~substr(10,4)||lower~substr(15,4)||lower~substr(20,4)||lower~substr(25)
    if verify(lower,"0123456789abcdef")>0 then return "HEX"
    return lower
  end
  if lower~length\=32 then return "FORMAT"
  if verify(lower,"0123456789abcdef")>0 then return "HEX"
  return lower

::method parsed                            /* the constructor and Parse: the digits, or the exception */
  expose env
  use arg o,ref,name
  cpu=env~cpu
  if ref~v=0 then cpu~throw("System.ArgumentNullException","a Guid of null","Value cannot be null. (Parameter '"name"')")
  text=cpu~heap~object(ref~v)~text
  h=self~read(o,text)
  if h=="FORMAT" then do
    if text~length<>4 then call fault "NOT_MODELLED","what the runtime says of this text that is no Guid ("o~signature")"
    cpu~throw("System.FormatException","not a Guid","Unrecognized Guid format.")
  end
  if h=="HEX" then do
    if text~length\=36 then call fault "NOT_MODELLED","what the runtime says of this text that is no Guid ("o~signature")"
    cpu~throw("System.FormatException","not a Guid","Guid string should only contain hexadecimal characters.")
  end
  return h

::method bool
  use arg b
  if b then return .CilValue~new("I4",1)
  return .CilValue~new("I4",0)

::method newGuid
  expose env made
  heap=env~cpu~heap
  n=heap~at("GUID.MADE"); if n==.nil then n=0
  n=n+1
  heap~set("GUID.MADE",n)
  if made[n]==.nil then do
    h=""
    do k=1 to 32; h=h||random(0,15)~d2x~lower; end
    made[n]=h~left(12)"4"h~substr(14,3)||substr("89ab",random(1,4),1)||h~substr(18)
  end
  return self~value(made[n])

::method serve
  expose env
  use arg o,args
  heap=env~cpu~heap
  parse value o~name with "::" member
  types=o~paramTypes~toString("L",",")~changeStr("valuetype System.Guid","Guid")
  key=member"("types")"
  if member==".ctor" then do
    place=.nil; first=1
    if args~items>o~paramTypes~items then do; place=args[1]; first=2; end
    select
      when types=="string" then r=self~value(self~parsed(o,args[first],"g"))
      when types=="" then r=self~value(copies("0",32))
      otherwise env~refuse(o)
    end
    if place==.nil then return r
    if place~kind\=="&" then env~refuse(o)
    place~v~put(r)
    return .nil
  end
  select
    when key=="Parse(string)" then return self~value(self~parsed(o,args[1],"input"))
    when key=="NewGuid()" then return self~newGuid
    when key=="TryParse(string,Guid&)" then do
      h="FORMAT"
      if args[1]~v\=0 then h=self~read(o,heap~object(args[1]~v)~text)
      good=(h\=="FORMAT" & h\=="HEX")
      if \good then h=copies("0",32)
      args[2]~v~put(self~value(h))
      return self~bool(good)
    end
    when key=="op_Equality(Guid,Guid)" then return self~bool(self~hexOf(o,args[1])==self~hexOf(o,args[2]))
    when key=="op_Inequality(Guid,Guid)" then return self~bool(self~hexOf(o,args[1])\==self~hexOf(o,args[2]))
    when key=="Equals(Guid)" then return self~bool(self~hexOf(o,args[1])==self~hexOf(o,args[2]))
    when key=="CompareTo(Guid)" then do
      a=self~hexOf(o,args[1]); b=self~hexOf(o,args[2])
      c=0
      if a>>b then c=1
      if a<<b then c=-1
      return .CilValue~new("I4",c)
    end
    when key=="ToString()" then return .CilValue~new("O",heap~newString(self~shown(o,args[1])))
    when key=="ToString(string)" then do
      format=""
      if args[2]~v\=0 then format=heap~object(args[2]~v)~text
      return .CilValue~new("O",heap~newString(self~shown(o,args[1],format)))
    end
    otherwise env~refuse(o)
  end
