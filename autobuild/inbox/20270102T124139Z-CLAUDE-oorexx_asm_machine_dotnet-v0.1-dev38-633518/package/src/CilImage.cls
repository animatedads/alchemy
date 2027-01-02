/* CilImage.cls - a compiled assembly (.dll, .exe) -> a CilProgram.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 * The second way into the CIL chip.  CilAssembler reads source; this reads what a compiler or ilasm wrote.  Both give
 * the same CilProgram, so the chip, the heap and the surroundings do not know which it was.
 *
 * Source: ECMA-335, 6th edition, Partition II:
 *   25.2    the PE file: the MS-DOS header, the PE signature, the COFF header, the optional header, the sections
 *   25.3.3  the CLI header: where the metadata is, the token of the entry point
 *   24.2    the metadata root, the streams #~ #Strings #US #Blob #GUID, the tables and how wide an index is
 *   22      what the columns of each table are
 *   23.2    signatures: of a method, of local variables, of a field; the types in them; compressed numbers
 *   25.4    a method body: the tiny header and the fat header
 *
 * The bytes of a method are put in memory at their relative virtual address (RVA), so an address in a refusal is the
 * place in the file's own terms.  A method has a segment of its own.
 *
 * Read and kept: the methods with their bodies and their exception clauses (dev5), the classes and their fields (dev4),
 * the methods and fields of other assemblies that are named, the strings, the types.
 * Read and not used yet: generic parameters, custom attributes.
 * A file that is no PE file with a CLI header, or has a table this reader does not know, is refused by name.
 */
::requires "CilCore.cls"
::requires "CilGenerics.cls"
::options digits 45

/* One table of the metadata: its rows are read when they are asked for. */
::class CilTable public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute number get
::attribute name get
::attribute rows                           /* how many */
::attribute columns get                    /* array of (name, kind) */
::attribute widths                         /* bytes of each column */
::attribute rowBytes
::attribute start                          /* offset of the first row in the file, from 1 */
::method init
  expose number name rows columns widths rowBytes start
  use arg number,name,text
  rows=0; widths=.array~new; rowBytes=0; start=0
  columns=.array~new
  do w over text~makearray(" ")
    parse var w column ":" kind
    columns~append(.array~of(column,kind))
  end

::class CilImage public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute path get
::attribute tables get                     /* number -> CilTable */
::attribute shift get                      /* what its tokens have more: 0, or that of the second assembly */
::attribute runtimeVersion get             /* the version text of the metadata root */
::method init
  expose bytes path tables sections heaps wide runtimeVersion shift memo places
  use arg bytes,path="(bytes)",shift=0
  memo=.directory~new; places=.directory~new; tables=.directory~new; sections=.array~new; heaps=.directory~new; wide=.directory~new; runtimeVersion=""
  self~enumsByName=.false
/* ---------- numbers in the file: little-endian, offsets from 0 as the standard counts ---------- */
::method u1
  expose bytes
  use arg at
  return c2d(bytes~substr(at+1,1))
::method u2
  expose bytes
  use arg at
  return c2d(bytes~substr(at+1,2)~reverse)
::method u4
  expose bytes
  use arg at
  return c2d(bytes~substr(at+1,4)~reverse)
::method need                              /* the file has these bytes, or it is cut short */
  expose bytes path
  use arg at,count,what
  if at<0 | at+count>bytes~length then call fault "BAD_IMAGE",path "is cut short:" what "needs" count "byte(s) at offset" at", and the file has" bytes~length
::method offsetOf                          /* a relative virtual address -> an offset in the file */
  expose sections path
  use arg rva,what
  do s over sections
    if rva>=s[1] then if rva<s[1]+max(s[2],s[3]) then do
      if rva-s[1]>=s[3] then call fault "BAD_IMAGE",what "at RVA 0x"d2x(rva) "lies in the part of a section that the file does not hold"
      return rva-s[1]+s[4]
    end
  end
  call fault "BAD_IMAGE",path":" what "at RVA 0x"d2x(rva) "lies in no section"

/* ---------- the file ---------- */
::method read                              /* -> CilProgram */
  expose bytes path sections
  use arg into=.nil
  if bytes~left(2)\=="MZ" then call fault "NOT_AN_IMAGE",path "does not begin with MZ: it is no PE file","A source of ilasm is text; an assembly is a .dll or .exe that a compiler wrote."
  self~need(0,64,"the MS-DOS header")
  pe=self~u4(60)
  self~need(pe,24,"the PE signature and the COFF header")
  if bytes~substr(pe+1,4)\=="PE"||"0000"x then call fault "NOT_AN_IMAGE",path "has no PE signature where its MS-DOS header points"
  count=self~u2(pe+6); optionalBytes=self~u2(pe+20)
  optional=pe+24
  self~need(optional,optionalBytes,"the optional header")
  magic=self~u2(optional)
  select
    when magic=267 then directories=optional+96          /* PE32 */
    when magic=523 then directories=optional+112         /* PE32+ */
    otherwise call fault "NOT_AN_IMAGE",path "has an optional header of an unknown kind (magic 0x"d2x(magic)")"
  end
  if directories+15*8>optional+optionalBytes then call fault "NOT_MANAGED",path "has no CLI header: it is no .NET assembly"
  cliRva=self~u4(directories+14*8); cliSize=self~u4(directories+14*8+4)
  if cliRva=0 then call fault "NOT_MANAGED",path "has no CLI header: it is a PE file, and no .NET assembly","A native program is run by oorexx_asm_machine itself (x86-64), not by its .NET flavour."
  at=optional+optionalBytes
  self~need(at,count*40,"the section headers")
  do k=1 to count
    /* virtual address, virtual size, bytes in the file, offset in the file */
    sections~append(.array~of(self~u4(at+12),self~u4(at+8),self~u4(at+16),self~u4(at+20)))
    at=at+40
  end
  cli=self~offsetOf(cliRva,"the CLI header")
  self~need(cli,72,"the CLI header")
  metadataRva=self~u4(cli+8); flags=self~u4(cli+16); entryToken=self~u4(cli+20)
  self~readMetadata(self~offsetOf(metadataRva,"the metadata"))
  return self~program(entryToken,flags,into)

/* ---------- II.24.2: the metadata root and its streams ---------- */
::method readMetadata
  expose bytes path heaps runtimeVersion
  use arg root
  self~need(root,20,"the metadata root")
  if self~u4(root)\=1112167234 then call fault "BAD_IMAGE",path": the metadata does not begin with its signature BSJB"
  length=self~u4(root+12)
  runtimeVersion=bytes~substr(root+17,length)~strip("T","00"x)
  at=root+16+length
  streams=self~u2(at+2); at=at+4
  do streams
    offset=self~u4(at); size=self~u4(at+4)
    parse value bytes~substr(at+9,32) with name "00"x .
    at=at+8+(name~length+4)%4*4
    heaps[name]=.array~of(root+offset,size)
  end
  if heaps["#-"]\==.nil then call fault "NOT_MODELLED",path "has tables that are not optimised (the stream #-)","The stream #~ that compilers and ilasm write is read."
  if heaps["#~"]==.nil then call fault "BAD_IMAGE",path": the metadata has no stream #~ with its tables"
  self~readTables(heaps["#~"][1])
::method schema                            /* II.22: number name columns; a column is name:kind */
  /* kinds: 2 4 a number; S #Strings; G #GUID; B #Blob; a table by its number in hexadecimal; a coded index by its name */
  a=.array~new
  a~append("00 Module Generation:2 Name:S Mvid:G EncId:G EncBaseId:G")
  a~append("01 TypeRef ResolutionScope:ResolutionScope Name:S Namespace:S")
  a~append("02 TypeDef Flags:4 Name:S Namespace:S Extends:TypeDefOrRef FieldList:04 MethodList:06")
  a~append("04 Field Flags:2 Name:S Signature:B")
  a~append("06 MethodDef RVA:4 ImplFlags:2 Flags:2 Name:S Signature:B ParamList:08")
  a~append("08 Param Flags:2 Sequence:2 Name:S")
  a~append("09 InterfaceImpl Class:02 Interface:TypeDefOrRef")
  a~append("0A MemberRef Class:MemberRefParent Name:S Signature:B")
  a~append("0B Constant Type:2 Parent:HasConstant Value:B")
  a~append("0C CustomAttribute Parent:HasCustomAttribute Type:CustomAttributeType Value:B")
  a~append("0D FieldMarshal Parent:HasFieldMarshal NativeType:B")
  a~append("0E DeclSecurity Action:2 Parent:HasDeclSecurity PermissionSet:B")
  a~append("0F ClassLayout PackingSize:2 ClassSize:4 Parent:02")
  a~append("10 FieldLayout Offset:4 Field:04")
  a~append("11 StandAloneSig Signature:B")
  a~append("12 EventMap Parent:02 EventList:14")
  a~append("14 Event EventFlags:2 Name:S EventType:TypeDefOrRef")
  a~append("15 PropertyMap Parent:02 PropertyList:17")
  a~append("17 Property Flags:2 Name:S Type:B")
  a~append("18 MethodSemantics Semantics:2 Method:06 Association:HasSemantics")
  a~append("19 MethodImpl Class:02 MethodBody:MethodDefOrRef MethodDeclaration:MethodDefOrRef")
  a~append("1A ModuleRef Name:S")
  a~append("1B TypeSpec Signature:B")
  a~append("1C ImplMap MappingFlags:2 MemberForwarded:MemberForwarded ImportName:S ImportScope:1A")
  a~append("1D FieldRVA RVA:4 Field:04")
  a~append("20 Assembly HashAlgId:4 MajorVersion:2 MinorVersion:2 BuildNumber:2 RevisionNumber:2 Flags:4 PublicKey:B Name:S Culture:S")
  a~append("21 AssemblyProcessor Processor:4")
  a~append("22 AssemblyOS OSPlatformID:4 OSMajorVersion:4 OSMinorVersion:4")
  a~append("23 AssemblyRef MajorVersion:2 MinorVersion:2 BuildNumber:2 RevisionNumber:2 Flags:4 PublicKeyOrToken:B Name:S Culture:S HashValue:B")
  a~append("24 AssemblyRefProcessor Processor:4 AssemblyRef:23")
  a~append("25 AssemblyRefOS OSPlatformID:4 OSMajorVersion:4 OSMinorVersion:4 AssemblyRef:23")
  a~append("26 File Flags:4 Name:S HashValue:B")
  a~append("27 ExportedType Flags:4 TypeDefId:4 TypeName:S TypeNamespace:S Implementation:Implementation")
  a~append("28 ManifestResource Offset:4 Flags:4 Name:S Implementation:Implementation")
  a~append("29 NestedClass NestedClass:02 EnclosingClass:02")
  a~append("2A GenericParam Number:2 Flags:2 Owner:TypeOrMethodDef Name:S")
  a~append("2B MethodSpec Method:MethodDefOrRef Instantiation:B")
  a~append("2C GenericParamConstraint Owner:2A Constraint:TypeDefOrRef")
  return a
::method coded                             /* II.24.2.6: the tables a coded index chooses from, in the order of its tag; -- is a tag that is not used */
  use arg name
  select
    when name=="TypeDefOrRef" then return "02 01 1B"
    when name=="HasConstant" then return "04 08 17"
    when name=="HasCustomAttribute" then return "06 04 01 02 08 09 0A 00 0E 17 14 11 1A 1B 20 23 26 27 28 2A 2C 2B"
    when name=="HasFieldMarshal" then return "04 08"
    when name=="HasDeclSecurity" then return "02 06 20"
    when name=="MemberRefParent" then return "02 01 1A 06 1B"
    when name=="HasSemantics" then return "14 17"
    when name=="MethodDefOrRef" then return "06 0A"
    when name=="MemberForwarded" then return "04 06"
    when name=="Implementation" then return "26 23 27"
    when name=="CustomAttributeType" then return "-- -- 06 0A --"
    when name=="ResolutionScope" then return "00 1A 23 01"
    when name=="TypeOrMethodDef" then return "02 06"
    otherwise return ""
  end
::method tagBits
  use arg list
  n=list~words; bits=0
  do while 2**bits<n; bits=bits+1; end
  return bits
::method readTables
  expose path tables heaps wide
  use arg at
  self~need(at,24,"the header of the tables")
  sizes=self~u1(at+6)
  wide["S"]=(sizes//2=1); wide["G"]=(sizes%2//2=1); wide["B"]=(sizes%4//2=1)
  valid=self~u4(at+8)+self~u4(at+12)*4294967296
  do line over self~schema
    parse var line number name columns
    tables[number]=.CilTable~new(number,name,columns)
  end
  at=at+24
  do k=0 to 63
    if valid%(2**k)//2=0 then iterate
    number=d2x(k,2)
    if tables[number]==.nil then call fault "NOT_MODELLED",path "has the metadata table" number", which this reader does not know","The tables of ECMA-335 II.22 are read."
    self~need(at,4,"the number of rows of table" number)
    tables[number]~rows=self~u4(at); at=at+4
  end
  do number over tables~allIndexes~sort
    t=tables[number]
    if t~rows=0 then iterate
    size=0
    do c over t~columns
      w=self~widthOf(c[2]); t~widths~append(w); size=size+w
    end
    t~rowBytes=size; t~start=at
    self~need(at,size*t~rows,"the table" t~name)
    at=at+size*t~rows
  end
::method widthOf
  expose tables wide
  use arg kind
  select
    when kind=="2" then return 2
    when kind=="4" then return 4
    when kind=="S" | kind=="G" | kind=="B" then if wide[kind] then return 4; else return 2
    when kind~length=2 then if tables[kind]~rows<65536 then return 2; else return 4
    otherwise
      list=self~coded(kind); most=0
      do n over list~makearray(" ")
        if n\=="--" then most=max(most,tables[n]~rows)
      end
      if most<2**(16-self~tagBits(list)) then return 2
      return 4
  end
::method rows
  expose tables
  use arg number
  return tables[number]~rows
/* One column of one row.  A coded index comes back as "table row" (table in hexadecimal), row 0 when it is empty. */
::method cell
  expose tables places bytes
  use arg number,row,column
  e=places[number||column]
  if e==.nil then do                           /* where the column lies and what it refers to is the same for every row (dev24) */
    t=tables[number]; at=0
    do k=1 to t~columns~items until t~columns[k][1]==column; at=at+t~widths[k]; end
    if k>t~columns~items then call fault "INTERNAL_ERROR","the table" t~name "has no column" column
    at=at-t~widths[k]
    list=self~coded(t~columns[k][2]); bits=0; if list\=="" then bits=self~tagBits(list)
    e=.array~of(t,t~start+at+1,t~widths[k],list,2**bits,t~columns[k][2])
    places[number||column]=e
  end
  t=e[1]
  if row<1 | row>t~rows then call fault "BAD_IMAGE","row" row "of the table" t~name "is asked for, and it has" t~rows
  v=c2d(bytes~substr(e[2]+(row-1)*t~rowBytes,e[3])~reverse)
  if e[4]=="" then return v
  tag=v//e[5]
  if tag>=e[4]~words then call fault "BAD_IMAGE","a coded index" e[6] "in the table" t~name "has the tag" tag
  return e[4]~word(tag+1) v%e[5]
::method text                              /* #Strings: UTF-8 up to the next 00 */
  expose bytes heaps
  use arg index
  h=heaps["#Strings"]
  if index>=h[2] then call fault "BAD_IMAGE","a name at" index "lies behind the end of #Strings"
  z=bytes~pos("00"x,h[1]+index+1)
  if z=0 | z>h[1]+h[2] then z=h[1]+h[2]+1
  return bytes~substr(h[1]+index+1,z-h[1]-index-1)
::method blob                              /* #Blob: a compressed length and so many bytes */
  expose bytes heaps
  use arg index
  h=heaps["#Blob"]
  if h==.nil | index>=h[2] then call fault "BAD_IMAGE","a signature at" index "lies behind the end of #Blob"
  n=self~compressed(bytes,h[1]+index+1)
  return bytes~substr(n[2],n[1])
::method compressed                        /* II.23.2: a compressed unsigned number at a place (from 1) -> (value, the place behind it) */
  use arg data,at
  b=c2d(data~substr(at,1))
  if b<128 then return .array~of(b,at+1)
  if b<192 then return .array~of((b-128)*256+c2d(data~substr(at+1,1)),at+2)
  return .array~of((b-192)*16777216+c2d(data~substr(at+1,3)),at+4)

/* ---------- names ---------- */
::method typeDefName                       /* Namespace.Name, with the classes it is nested in before a / */
  expose memo
  use arg row
  if memo["02" row]\==.nil then return memo["02" row]
  name=self~text(self~cell("02",row,"Name")); space=self~text(self~cell("02",row,"Namespace"))
  if space\=="" then name=space"."name
  if memo["29"]==.nil then do
    memo["29"]=.true
    do n=1 to self~rows("29"); memo["29" self~cell("29",n,"NestedClass")]=self~cell("29",n,"EnclosingClass"); end
  end
  if memo["29" row]\==.nil then name=self~typeDefName(memo["29" row])"/"name
  memo["02" row]=name
  return name
::method typeRefName
  expose memo
  use arg row
  if memo["01" row]\==.nil then return memo["01" row]
  name=self~text(self~cell("01",row,"Name")); space=self~text(self~cell("01",row,"Namespace"))
  if space\=="" then name=space"."name
  parse value self~cell("01",row,"ResolutionScope") with table outer
  if table=="01" then if outer>0 then name=self~typeRefName(outer)"/"name
  memo["01" row]=name
  return name
::method typeName                          /* "table row" of a TypeDefOrRef -> the name this flavour has for the type */
  use arg table,row
  select
    when table=="02" then do
      if self~rowKind(row)=="class" then return "class" self~typeDefName(row)
      return "valuetype" self~typeDefName(row)      /* a struct or an enum of the program (dev6) */
    end
    when table=="01" then do
      full=self~typeRefName(row)
      known="System.SByte int8 System.Byte uint8 System.Int16 int16 System.UInt16 uint16 System.Char char System.Boolean bool System.Int32 int32 System.UInt32 uint32 System.Int64 int64 System.UInt64 uint64 System.String string System.Object object System.IntPtr native_int System.UIntPtr native_uint System.Single float32 System.Double float64"
      p=wordpos(full,known)
      if p>0 then return known~word(p+1)~translate(" ","_")
      if cilBaseStruct(full) | cilGuestStruct(full) then return "valuetype" full          /* a struct of the base library that the surroundings keep (dev10) */
      if cilBaseEnum(full)\==.nil then return "valuetype" full     /* an enum of the base library whose names are known (dev11) */
      return "class" full
    end
    otherwise
      s=self~blob(self~cell("1B",row,"Signature"))
      return self~typeAt(s,1)[1]
  end
::attribute baseEnumsByName
::attribute enumsByName                    /* a type argument of a generic keeps the name of an enum: its texts are its names */
/* The names of an enum and their values: its literal fields, each with a row in the Constant table (II.22.9) (dev7) */
::method enumMembers
  use arg t
  from=self~cell("02",t,"FieldList"); upTo=self~rows("04")+1
  if t<self~rows("02") then upTo=self~cell("02",t+1,"FieldList")
  a=.array~new
  do r=1 to self~rows("0B")
    parse value self~cell("0B",r,"Parent") with table f
    if table\=="04" | f<from | f>=upTo then iterate
    kind=self~cell("0B",r,"Type")//256
    b=self~blob(self~cell("0B",r,"Value"))
    v=b~reverse~c2x~x2d
    if wordpos(kind,"4 6 8 10")>0 then if v>=2**(8*b~length-1) then v=v-2**(8*b~length)      /* I1 I2 I4 I8 have a sign */
    a~append(.array~of(f,self~text(self~cell("04",f,"Name")),v))
  end
  /* in the order of the fields, which is the order of the program */
  sorted=.array~new
  do f=from to upTo-1
    do one over a
      if one[1]=f then sorted~append(.array~of(one[2],one[3]))
    end
  end
  return sorted
/* ---- what JsonSerializer asks (dev37, CilShape.cls) ---- */
::method rowOfType                         /* the row of TypeDef with this name, or 0 */
  expose memo
  use arg name
  if memo["types"]==.nil then do
    d=.directory~new; do t=2 to self~rows("02"); d[self~typeDefName(t)]=t; end
    memo["types"]=d
  end
  t=memo["types"][name]; if t==.nil then return 0
  return t
::method attributes                        /* "table row" -> the attributes that stand there: array(name without its namespace, its bytes) (II.23.3) */
  expose memo
  use arg at
  if memo["marks"]==.nil then do
    d=.directory~new; names=.directory~new
    do n=1 to self~rows("0C")
      parse value self~cell("0C",n,"Type") with table m
      if table\=="0A" then iterate
      if names[m]==.nil then do
        parse value self~cell("0A",m,"Class") with t c; name=""
        if t=="01" then name=self~typeRefName(c)
        if name~left(31)\=="System.Text.Json.Serialization." & wordpos(name,"System.Runtime.CompilerServices.RequiredMemberAttribute System.Runtime.CompilerServices.DecimalConstantAttribute")=0 then name=""
        names[m]=name~substr(name~lastPos(".")+1)
      end
      if names[m]=="" then iterate
      k=self~cell("0C",n,"Parent"); if d[k]==.nil then d[k]=.array~new
      d[k]~append(.array~of(names[m],self~blob(self~cell("0C",n,"Value")),self~blob(self~cell("0A",m,"Signature"))))
    end
    memo["marks"]=d
  end
  if memo["marks"][at]==.nil then return .array~new
  return memo["marks"][at]
::method properties                        /* of a TypeDef, without those that take an index: array(name, get, set, type, static, row) */
  expose memo
  use arg t
  if memo["semantics"]==.nil then do
    d=.directory~new
    do n=1 to self~rows("18"); d[self~cell("18",n,"Association") self~cell("18",n,"Semantics")]=self~cell("18",n,"Method"); end
    memo["semantics"]=d
  end
  out=.array~new; d=memo["semantics"]
  do n=1 to self~rows("15")
    if self~cell("15",n,"Parent")\=t then iterate
    from=self~cell("15",n,"PropertyList"); upTo=self~rows("17")+1
    if n<self~rows("15") then upTo=self~cell("15",n+1,"PropertyList")
    do q=from to upTo-1
      get=d["17" q 2]; if get==.nil then get=0
      set=d["17" q 1]; if set==.nil then set=0
      sig=self~blob(self~cell("17",q,"Type")); first=c2d(sig~left(1)); k=self~compressed(sig,2)
      if k[1]>0 then iterate
      out~append(.array~of(self~text(self~cell("17",q,"Name")),get,set,self~namedType(sig,k[2]),first%32//2=0,q))
    end
  end
  return out
::method namedType private                 /* a type in which an enum has its name */
  use arg s,at
  before=self~enumsByName; beforeBase=self~baseEnumsByName; self~enumsByName=.true; self~baseEnumsByName=.true
  r=self~shownType(self~typeAt(s,at)[1])
  self~enumsByName=before; self~baseEnumsByName=beforeBase
  return r
::method access                            /* 6: public (II.23.1.10) */
  use arg m
  return self~cell("06",m,"Flags")//8
::method fieldsOf                          /* of a TypeDef: array(name, row, type, flags) */
  use arg t
  out=.array~new; from=self~cell("02",t,"FieldList"); upTo=self~rows("04")+1
  if t<self~rows("02") then upTo=self~cell("02",t+1,"FieldList")
  do f=from to upTo-1
    out~append(.array~of(self~text(self~cell("04",f,"Name")),f,self~namedType(self~blob(self~cell("04",f,"Signature")),2),self~cell("04",f,"Flags")))
  end
  return out
::method constructors                      /* of a TypeDef: array(row, public, array of (name, type, row of Param)) */
  use arg t
  out=.array~new; from=self~cell("02",t,"MethodList"); upTo=self~rows("06")+1
  if t<self~rows("02") then upTo=self~cell("02",t+1,"MethodList")
  do m=from to upTo-1
    if self~text(self~cell("06",m,"Name"))\==".ctor" then iterate
    before=self~enumsByName; beforeBase=self~baseEnumsByName; self~enumsByName=.true; self~baseEnumsByName=.true
    types=self~methodSignature(self~blob(self~cell("06",m,"Signature")))[3]
    self~enumsByName=before; self~baseEnumsByName=beforeBase
    l=.array~new; do x over types; l~append(.array~of("",self~shownType(x),0)); end
    a=self~cell("06",m,"ParamList"); b=self~rows("08")+1; if m<self~rows("06") then b=self~cell("06",m+1,"ParamList")
    do k=a to b-1; n=self~cell("08",k,"Sequence"); if n>0 & n<=l~items then do; l[n][1]=self~text(self~cell("08",k,"Name")); l[n][3]=k; end; end
    out~append(.array~of(m,self~access(m)=6,l))
  end
  return out
::method constant                          /* the default of a parameter -> "I number", "F bits", "S text", "N" (null or the zero of a struct), or .nil */
  use arg at
  do n=1 to self~rows("0B")
    if self~cell("0B",n,"Parent")\==at then iterate
    kind=self~cell("0B",n,"Type")//256; b=self~blob(self~cell("0B",n,"Value"))
    select
      when kind=14 then return "S" self~utf8(b)
      when kind=18 then return "N"
      when kind=12 | kind=13 then return "F" b~reverse~c2x
      otherwise
        v=b~reverse~c2x~x2d
        if wordpos(kind,"4 6 8 10")>0 then if v>=2**(8*b~length-1) then v=v-2**(8*b~length)
        return "I" v
    end
  end
  return .nil
::method hasFlags                          /* a CustomAttribute of the type whose constructor is of System.FlagsAttribute (II.22.10) */
  use arg t
  do r=1 to self~rows("0C")
    parse value self~cell("0C",r,"Parent") with table row
    if table\=="02" | row\=t then iterate
    parse value self~cell("0C",r,"Type") with kind m
    if kind\=="0A" then iterate
    parse value self~cell("0A",m,"Class") with ctable crow
    if ctable=="01" then if self~typeRefName(crow)=="System.FlagsAttribute" then return .true
  end
  return .false
::method threadFields private              /* the rows of the fields with [ThreadStatic] (dev28) */
  expose ofThreads
  if var("ofThreads") then return ofThreads
  ofThreads=.directory~new
  do r=1 to self~rows("0C")
    parse value self~cell("0C",r,"Parent") with table row
    if table\=="04" then iterate
    parse value self~cell("0C",r,"Type") with kind m
    if kind\=="0A" then iterate
    parse value self~cell("0A",m,"Class") with ctable crow
    if ctable=="01" then if self~typeRefName(crow)=="System.ThreadStaticAttribute" then ofThreads[row]=1
  end
  return ofThreads
::method rowKind                           /* a TypeDef: class, struct or enum, by what it extends (dev6) */
  use arg row
  parse value self~cell("02",row,"Extends") with table parent
  if table\=="01" | parent=0 then return "class"
  name=self~typeRefName(parent)
  if name=="System.ValueType" then return "struct"
  if name=="System.Enum" then return "enum"
  return "class"
::method enumType                          /* the integer type of an enum: the type of its one field that is not static */
  use arg row
  from=self~cell("02",row,"FieldList"); upTo=self~rows("04")+1
  if row<self~rows("02") then upTo=self~cell("02",row+1,"FieldList")
  do f=from to upTo-1
    if self~cell("04",f,"Flags")%16//2=1 then iterate
    s=self~blob(self~cell("04",f,"Signature"))
    return self~typeAt(s,2)[1]
  end
  return "int32"
/* II.23.2.12: a type in a signature at a place (from 1) -> (its name here, the place behind it).
   A type this flavour has no name for begins with "?", and is refused when a program uses it. */
::method typeAt
  use arg s,at
  e=c2d(s~substr(at,1)); at=at+1
  simple="void bool char int8 uint8 int16 uint16 int32 uint32 int64 uint64 float32 float64 string"
  select
    when e>=1 & e<=14 then return .array~of(simple~word(e),at)
    when e=24 then return .array~of("native int",at)
    when e=25 then return .array~of("native uint",at)
    when e=28 then return .array~of("object",at)
    when e=29 then do                            /* a vector: one dimension, from 0 */
      r=self~typeAt(s,at)
      return .array~of(r[1]"[]",r[2])
    end
    when e=16 then do                            /* a managed pointer */
      r=self~typeAt(s,at)
      return .array~of(r[1]"&",r[2])
    end
    when e=17 | e=18 then do                     /* valuetype, class: a TypeDefOrRef in a compressed number */
      n=self~compressed(s,at)
      table="02 01 1B"~word(n[1]//4+1); row=n[1]%4
      name=self~typeName(table,row)
      if e=17 then do
        /* an enum of the program is, where a value is kept, the integer it is made of (II.14.3) */
        if table=="02" then if self~rowKind(row)=="enum" then if \self~enumsByName then return .array~of(self~enumType(row),n[2])
        if table=="01" then if cilBaseEnum(name~substr(11))\==.nil then if \self~enumsByName & self~baseEnumsByName\==.true then return .array~of("int32",n[2])      /* and so is a known enum of the base library (dev11) */
        if name~left(10)=="valuetype " then return .array~of(name,n[2])
        if name~left(6)\=="class " then return .array~of(name,n[2])        /* System.Int32 written as a value type */
        return .array~of("valuetype" name~substr(7),n[2])                   /* a value type of another assembly */
      end
      return .array~of(name,n[2])
    end
    when e=31 | e=32 then do                     /* a custom modifier: read over */
      n=self~compressed(s,at)
      return self~typeAt(s,n[2])
    end
    when e=69 then do                            /* pinned */
      r=self~typeAt(s,at)
      return .array~of("?pinned" r[1],r[2])
    end
    when e=15 then do
      r=self~typeAt(s,at)
      return .array~of("?"r[1]"*",r[2])
    end
    when e=19 | e=30 then do                     /* a generic parameter of a type (!0), of a method (!!0) */
      n=self~compressed(s,at)
      if e=19 then return .array~of("!"n[1],n[2])
      return .array~of("!!"n[1],n[2])
    end
    when e=21 then do                            /* a generic instance: class or valuetype, its type, how many arguments, the arguments (dev6) */
      value=(c2d(s~substr(at,1))=17)
      n=self~compressed(s,at+1)
      name=self~typeName("02 01 1B"~word(n[1]//4+1),n[1]%4)
      if name~left(6)=="class " then name=name~substr(7)
      if name~left(10)=="valuetype " then name=name~substr(11)        /* a struct of the program (dev23) */
      n=self~compressed(s,n[2]); at=n[2]
      list=""; before=self~enumsByName; beforeBase=self~baseEnumsByName
      self~enumsByName=.true; self~baseEnumsByName=.true
      do n[1]
        r=self~typeAt(s,at); at=r[2]
        list=list","self~shownType(r[1])
      end
      self~enumsByName=before; self~baseEnumsByName=beforeBase
      name=name"<"list~substr(2)">"
      if value then return .array~of("valuetype" name,at)
      return .array~of("class" name,at)
    end
    when e=22 then return .array~of("?typedref",at)
    when e=20 then do                            /* an array with dimensions: type, rank, sizes, lower bounds */
      before=self~enumsByName; beforeBase=self~baseEnumsByName; self~enumsByName=.true; self~baseEnumsByName=.true      /* as in a generic instance */
      r=self~typeAt(s,at); self~enumsByName=before; self~baseEnumsByName=beforeBase
      n=self~compressed(s,r[2]); at=n[2]; rank=n[1]
      n=self~compressed(s,at); at=n[2]
      do n[1]; at=self~compressed(s,at)[2]; end
      n=self~compressed(s,at); at=n[2]
      do n[1]; at=self~compressed(s,at)[2]; end
      if r[1]~left(1)\=="?" & rank>1 & rank<5 then return .array~of("class Alchemy.Grid"rank"`1<"r[1]">",at)      /* guest/Grids.cs (dev32) */
      return .array~of("?array" r[1],at)
    end
    otherwise call fault "NOT_MODELLED","a signature with the element type 0x"d2x(e,2),"The types of ECMA-335 II.23.1.16 are read, a pointer to a function is not."
  end
/* II.23.2.1 to 23.2.3: the signature of a method -> (has this, return type, array of parameter types) */
::method methodSignature
  use arg s
  first=c2d(s~left(1)); at=2
  hasThis=(first%32//2=1)
  if first%16//2=1 then at=self~compressed(s,at)[2]        /* generic: the number of its type parameters */
  n=self~compressed(s,at); at=n[2]
  r=self~typeAt(s,at); at=r[2]
  types=.array~new
  do n[1]
    if c2d(s~substr(at,1))=65 then at=at+1                 /* the sentinel of a call with more arguments */
    p=self~typeAt(s,at); at=p[2]
    types~append(p[1])
  end
  return .array~of(hasThis,r[1],types)

/* ---------- one row at a time (dev30) ---------- */
/* One row of MethodDef -> a CilMethod, in the program and in its class. */
::method oneMethod
  expose bytes shift
  use arg p,m,owner,its=(p~classes[owner])      /* its: the class; Dictionary of the second assembly stands under another name */
  params=self~rows("08"); methods=self~rows("06")
  name=self~text(self~cell("06",m,"Name"))
  full=name; if owner\=="" then full=owner"::"name
  method=.CilMethod~new(full)
  method~shift=shift; method~token=100663296+shift+m; method~generic=self~genericCount("06",m)
  sig=self~methodSignature(self~blob(self~cell("06",m,"Signature")))
  method~hasThis=sig[1]; method~returnType=sig[2]
  if sig[1] then do                                        /* the object: for a value type a pointer to the value (I.8.6.1.5) */
    if its~isValueType then method~argTypes~append("valuetype" owner"&")
    else method~argTypes~append("class" owner)
    method~argNames~append("this")
  end
  shown=.array~new
  do t over sig[3]; method~argTypes~append(t); method~argNames~append(""); shown~append(self~shownType(t)); end
  method~signature=full"("shown~toString("L",",")")"
  /* II.23.1.10: the flags of a method */
  flags=self~cell("06",m,"Flags")
  method~owner=owner; method~shortSignature=name"("shown~toString("L",",")")"
  method~static=(flags%16//2=1); method~virtual=(flags%64//2=1); method~newSlot=(flags%256//2=1); method~abstract=(flags%1024//2=1); method~open=(flags//8=6)
  if its\==.nil then its~methods~append(method)
  from=self~cell("06",m,"ParamList"); upTo=params+1
  if m<methods then upTo=self~cell("06",m+1,"ParamList")
  do k=from to upTo-1                                      /* the names of the parameters; sequence 0 is the return value */
    n=self~cell("08",k,"Sequence")
    if n>0 then do
      if sig[1] then n=n+1
      if n<=method~argNames~items then method~argNames[n]=self~text(self~cell("08",k,"Name"))
    end
  end
  rva=self~cell("06",m,"RVA")
  if rva>0 then self~body(p,method,rva)
  p~methods[method~token]=method; p~methodList~append(method)
  if method~codeSize>0 then do; p~symbols[full]=method~address; p~spaces[full]=""; end
/* One row of MemberRef: a method or a field of another assembly, or of a class with types. */
::method oneMember
  expose shift
  use arg p,m
  token=167772160+shift+m
  parse value self~cell("0A",m,"Class") with table row
  name=self~text(self~cell("0A",m,"Name"))
  select
    when table=="01" then type=self~typeRefName(row)
    when table=="02" then type=self~typeDefName(row)
    when table=="1B" then type=self~shownType(self~typeName("1B",row))
    otherwise type="?"
  end
  if type~left(6)=="class " then type=type~substr(7)       /* a generic class: System.Collections.Generic.List`1<int32> */
  if type~left(10)=="valuetype " then type=type~substr(11)
  s=self~blob(self~cell("0A",m,"Signature"))
  if c2d(s~left(1))//16=6 then do                          /* a field */
    p~fields[token]=type"::"name
    return
  end
  self~baseEnumsByName=.true                 /* a method of the base library keeps the names of its enums: they tell its overloads apart (dev11) */
  sig=self~methodSignature(s)
  self~baseEnumsByName=.false
  shown=.array~new
  do t over sig[3]; shown~append(self~shownType(t)); end
  p~outsideMethods[token]=.CilOutsideMethod~new(type"::"name,sig[1],sig[2],shown,type"::"name)
/* II.22.29: one row of MethodSpec. */
::method oneSpec
  expose shift
  use arg p,m,specs
  parse value self~cell("2B",m,"Method") with table row
  o=.nil; if table=="0A" then o=p~outsideMethods[167772160+shift+row]
  if table=="0A" & o==.nil then return
  s=self~blob(self~cell("2B",m,"Instantiation"))
  n=self~compressed(s,2); at=n[2]
  if o==.nil then do                                        /* a generic method of the program (dev23) */
    list=.array~new; self~enumsByName=.true; self~baseEnumsByName=.true
    do n[1]; r=self~typeAt(s,at); at=r[2]; list~append(self~shownType(r[1])); end
    self~enumsByName=.false; self~baseEnumsByName=.false
    specs[721420288+shift+m]=.array~of(100663296+shift+row,list)
    return
  end
  spec=.CilOutsideMethod~new(o~name,o~instance,o~returnType,o~paramTypes,o~text)
  self~enumsByName=.true
  do n[1]
    r=self~typeAt(s,at); at=r[2]
    spec~methodTypes~append(self~shownType(r[1]))
  end
  self~enumsByName=.false
  p~outsideMethods[721420288+shift+m]=spec
  specs[721420288+shift+m]=.array~of(167772160+shift+row,spec~methodTypes)
/* One row of TypeSpec. */
::method oneType
  expose shift
  use arg p,t
  p~types[452984832+shift+t]=self~typeName("1B",t)
  self~enumsByName=.true; self~baseEnumsByName=.true            /* typeof(Colour[]) is an array of Colour, not of int32 (dev13) */
  p~declaredTypes[452984832+shift+t]=self~typeName("1B",t)
  self~enumsByName=.false; self~baseEnumsByName=.false

/* ---------- the program ---------- */
/* The methods of a class of the second assembly (dev30). */
::method methodsOf
  use arg p,c,from,upTo
  do m=from to upTo-1; self~oneMethod(p,m,c~name,c); end
  if c~generic=0 then p~generics~arrived(c)
/* The class whose method has this row. */
::method classOfRow
  use arg row
  do r over self~ownerRows~allItems; if row>=r[1] then if row<r[2] then return r[3]; end
  return .nil
::attribute ownerRows
::method program
  expose bytes path shift
  use arg entryToken,flags,p=.nil
  second=(p\==.nil)                            /* the assembly of this package beside the program (dev24) */
  if \second then do; p=.CilProgram~new; p~image=self; end
  do name over .array~of("System.DayOfWeek","System.DateTimeKind","System.Data.ConnectionState","System.Data.CommandType","System.Data.CommandBehavior","System.Data.SqlDbType","System.Data.IsolationLevel","System.Data.DataRowState","System.Threading.Tasks.TaskStatus")     /* enums of the base library whose names are known (dev11) */
    if \second then p~classes[name]=cilBaseEnum(name)
  end
  if \second then p~source=.array~new
  /* the runtime it was made for: the version of the base library it refers to (II.22.5 AssemblyRef).  An assembly of
     ilasm with ".assembly extern mscorlib {}" says 0, and the .NET Framework says 4: those are run as .NET 8. */
  do r=1 to self~rows("23")
    if wordpos(self~text(self~cell("23",r,"Name")),"System.Runtime System.Private.CoreLib")=0 then iterate
    major=self~cell("23",r,"MajorVersion")
    if major>=5 then if \second then p~runtime=major
  end
  /* which type a method belongs to: MethodList of a TypeDef is where its methods begin */
  owner=.directory~new; self~ownerRows=.array~new
  types=self~rows("02"); methods=self~rows("06")
  do t=1 to types
    from=self~cell("02",t,"MethodList")
    upTo=methods+1
    if t<types then upTo=self~cell("02",t+1,"MethodList")
    name=""
    if t>1 then name=self~typeDefName(t)                    /* row 1 is <Module>: the methods that belong to no class */
    do m=from to upTo-1; owner[m]=name; end
    if t>1 then self~class(p,t,name)
    if second & t>1 then do; c=p~classes[name]; c~later=.array~of(self,p,from,upTo); self~ownerRows[t]=.array~of(from,upTo,c); end
  end
  /* Of the second assembly a method, a member of another assembly, a method with types and a type are read when something
     names them: see CilGenerics (dev30). */
  if \second then do
    do m=1 to methods; self~oneMethod(p,m,owner[m]); end
    do m=1 to self~rows("0A"); self~oneMember(p,m); end
  end

  /* II.22.18: a field that begins with bytes of the file.  A compiler keeps the first values of an array so. */
  do r=1 to self~rows("1D")
    f=self~cell("1D",r,"Field")
    size=self~fieldBytes(f)
    if size=0 then iterate
    at=self~offsetOf(self~cell("1D",r,"RVA"),"the data of the field" p~fields[67108864+shift+f])
    self~need(at,size,"the data of the field" p~fields[67108864+shift+f])
    p~fieldData[67108864+shift+f]=bytes~substr(at+1,size)
  end
  /* II.22.29: a generic method used with types: the method, and the types (dev6) */
  specs=.directory~new
  if \second then do m=1 to self~rows("2B"); self~oneSpec(p,m,specs); end
  /* the types an instruction can name */
  do t=1 to self~rows("01"); p~types[16777216+shift+t]=self~typeName("01",t); end
  do t=1 to self~rows("02"); p~types[33554432+shift+t]=self~typeName("02",t); end
  if \second then do t=1 to self~rows("1B"); self~oneType(p,t); end
  impls=.directory~new                         /* II.22.27: class -> (body, what it implements) (dev23) */
  do n=1 to self~rows("19")
    name=self~typeDefName(self~cell("19",n,"Class"))
    parse value self~cell("19",n,"MethodBody") with t1 r1
    parse value self~cell("19",n,"MethodDeclaration") with t2 r2
    if impls[name]==.nil then impls[name]=.array~new
    impls[name]~append(.array~of(t1~x2d*16777216+shift+r1,t2~x2d*16777216+shift+r2))
  end
  do n=1 to self~rows("2A")                    /* II.23.1.7: the parameters of an interface that vary (dev23) */
    parse value self~cell("2A",n,"Owner") with t1 r1
    if t1\=="02" then iterate
    name=self~typeDefName(r1); had=p~variance[name]; if had==.nil then had=""
    p~variance[name]=had||word(". + - .",self~cell("2A",n,"Flags")//4+1)
  end
  self~userStrings(p)
  if second then return .array~of(specs,impls,self)
  p~generics=.CilGenerics~new(p,specs,impls,.CilImage)
  p~generics~run
  if entryToken%16777216=6 then p~entryMethod=p~methods[entryToken]
  if p~entryMethod==.nil then call fault "NO_ENTRY_POINT",path "names no method to begin with: it is a library","An .exe, or a .dll that was built as a program, has an entry point."
  if p~entryMethod~codeSize=0 then call fault "NO_ENTRY_POINT",path "begins with" p~entryMethod~name", which has no body"
  p~entry=p~entryMethod~address; p~entryName=p~entryMethod~name
  return p
/* II.22.37, II.22.15, II.22.23: a class of the program: what it extends and implements, and its fields (dev4). */
::method genericCount                      /* II.22.20 GenericParam: how many types a class or a method takes (dev23) */
  expose takes
  use arg table,row
  if \var("TAKES") then do
    takes=.directory~new
    do n=1 to self~rows("2A")
      owner=self~cell("2A",n,"Owner"); had=takes[owner]; if had==.nil then had=0
      takes[owner]=had+1
    end
  end
  n=takes[table row]
  if n==.nil then return 0
  return n
::method class
  expose shift memo
  use arg p,t,name
  c=.CilClass~new(name); c~generic=self~genericCount("02",t)
  flags=self~cell("02",t,"Flags")
  c~isInterface=(flags%32//2=1); c~abstract=(flags%128//2=1); c~beforeFieldInit=(flags%1048576//2=1)
  c~hidden=(shift>0 & flags//8\=1 & flags//8\=2)      /* a class of the second assembly that .NET calls something else */
  parse value self~cell("02",t,"Extends") with table row
  if row>0 then c~parent=self~shownType(self~typeName(table,row))
  if c~parent~left(6)=="class " then c~parent=c~parent~substr(7)
  if c~parent=="object" then c~parent="System.Object"
  c~isValueType=(self~rowKind(t)\=="class")
  c~laidOut=(flags%8//4=2)                       /* II.23.1.15: explicit layout; or a ClassLayout (dev31) */
  if c~isValueType then if \c~laidOut then do r=1 to self~rows("0F")
    if self~cell("0F",r,"Parent")=t then if self~cell("0F",r,"PackingSize")+self~cell("0F",r,"ClassSize")>0 then c~laidOut=.true
  end
  if self~rowKind(t)=="enum" then do
    c~enumType=self~enumType(t); c~enumNames=self~enumMembers(t); c~enumFlags=self~hasFlags(t)
  end
  if memo["09"]==.nil then do
    memo["09"]=.true
    do n=1 to self~rows("09")
      k="09" self~cell("09",n,"Class"); if memo[k]==.nil then memo[k]=.array~new
      memo[k]~append(n)
    end
  end
  if memo["09" t]\==.nil then do n over memo["09" t]
    parse value self~cell("09",n,"Interface") with table row
    i=self~shownType(self~typeName(table,row))
    if i~left(6)=="class " then i=i~substr(7)
    c~interfaces~append(i)
  end
  from=self~cell("02",t,"FieldList"); upTo=self~rows("04")+1
  if t<self~rows("02") then upTo=self~cell("02",t+1,"FieldList")
  do f=from to upTo-1
    fname=self~text(self~cell("04",f,"Name")); fflags=self~cell("04",f,"Flags")
    p~fields[67108864+shift+f]=name"::"fname
    if fflags%64//2=1 then iterate                  /* a literal: a constant of the compiler, no place when the program runs */
    s=self~blob(self~cell("04",f,"Signature"))
    if c2d(s~left(1))\=6 then iterate
    at=2
    do while c2d(s~substr(at,1))=31 | c2d(s~substr(at,1))=32      /* custom modifiers (volatile and such): read over */
      at=self~compressed(s,at+1)[2]
    end
    field=.CilField~new(name,fname,self~typeAt(s,at)[1],fflags%16//2=1,67108864+shift+f)
    if field~static then field~ofThread=self~threadFields~hasIndex(f)      /* dev28 */
    c~fields~append(field); p~fieldInfo[field~token]=field
  end
  p~classes[name]=c
::method fieldBytes                        /* how many bytes a field has: of its primitive type, or of the layout of its value type; 0 when it is not known */
  use arg f
  s=self~blob(self~cell("04",f,"Signature"))
  if c2d(s~left(1))\=6 then return 0
  e=c2d(s~substr(2,1))
  if e=17 then do                              /* a value type: ClassLayout says its size */
    n=self~compressed(s,3)
    if n[1]//4\=0 then return 0
    do r=1 to self~rows("0F")
      if self~cell("0F",r,"Parent")=n[1]%4 then return self~cell("0F",r,"ClassSize")
    end
    return 0
  end
  return cilTypeBytes(self~typeAt(s,2)[1])
::method shownType
  use arg t
  if t~left(1)=="?" then return t~substr(2)
  return t
/* II.25.4: a method body.  The tiny header is one byte; the fat header has 12 and names the local variables. */
::method body
  expose bytes shift
  use arg p,method,rva
  at=self~offsetOf(rva,"the body of" method~name)
  self~need(at,1,"the header of" method~name)
  first=self~u1(at)
  if first//4=2 then do
    size=first%4; head=1
    method~maxStack=8
  end
  else if first//4=3 then do
    self~need(at,12,"the fat header of" method~name)
    flags=self~u2(at)
    head=flags%4096*4
    method~maxStack=self~u2(at+2); size=self~u4(at+4)
    method~initLocals=(flags%16//2=1)
    localsToken=self~u4(at+8)
    if localsToken>0 then do
      if localsToken%16777216\=17 then call fault "BAD_IMAGE",method~name "names its local variables with the token 0x"d2x(localsToken,8)", which is no StandAloneSig"
      s=self~blob(self~cell("11",localsToken//16777216,"Signature"))
      if c2d(s~left(1))\=7 then call fault "BAD_IMAGE","the signature of the local variables of" method~name "does not begin with 07"
      n=self~compressed(s,2); place=n[2]
      do n[1]
        r=self~typeAt(s,place); place=r[2]
        method~localTypes~append(r[1]); method~localNames~append("")
      end
    end
  end
  else call fault "BAD_IMAGE","the body of" method~name "begins with 0x"d2x(first,2)", which is neither a tiny nor a fat header"
  self~need(at+head,size,"the instructions of" method~name)
  method~address=rva+head; method~codeSize=size
  if shift>0 then do                           /* its bytes are not in the memory; its tokens are moved when it is entered */
    method~address=rva+head+134217728
    method~code=bytes~substr(at+head+1,size); method~job=.array~of(.nil,.nil)
  end
  if first//4=3 then if flags%8//2=1 then self~clauses(method,at+head+size)
  if shift>0 then return
  /* A compiler writes one body for methods that are the same (two empty constructors): they share their place. */
  do s over p~segments
    if s~base=rva+head then return
  end
  if size>0 then p~segments~append(.AsmSegment~new(rva+head,size,"rx",method~name,bytes~substr(at+head+1,size),copies("1",size)))
/* II.25.4.5, II.25.4.6: the sections behind the instructions of a method: its exception clauses (dev5). */
::method clauses
  use arg method,at
  more=.true
  do while more
    at=at+(4-at//4)//4
    self~need(at,4,"an exception section of" method~name)
    kind=self~u1(at); more=(kind%128//2=1)
    if kind//2\=1 then call fault "NOT_MODELLED","a section of kind 0x"d2x(kind,2) "behind the instructions of" method~name,"Exception clauses are read."
    fat=(kind%64//2=1)
    if fat then do; size=self~u4(at)%256; each=24; end
    else do; size=self~u1(at+1); each=12; end
    self~need(at,size,"the exception clauses of" method~name)
    do k=0 to (size-4)%each-1
      c=at+4+k*each
      if fat then do
        flags=self~u4(c); tryStart=self~u4(c+4); tryLength=self~u4(c+8); handlerStart=self~u4(c+12); handlerLength=self~u4(c+16); last=self~u4(c+20)
      end
      else do
        flags=self~u2(c); tryStart=self~u2(c+2); tryLength=self~u1(c+4); handlerStart=self~u2(c+5); handlerLength=self~u1(c+7); last=self~u4(c+8)
      end
      base=method~address
      select
        when flags=0 then do
          table=d2x(last%16777216,2)
          if wordpos(table,"01 02 1B")=0 then call fault "BAD_IMAGE","a catch clause of" method~name "names the token 0x"d2x(last,8)", which is no type"
          clause=.CilClause~new("catch",base+tryStart,base+tryStart+tryLength,base+handlerStart,base+handlerStart+handlerLength,self~typeName(table,last//16777216))
        end
        when flags=1 then clause=.CilClause~new("filter",base+tryStart,base+tryStart+tryLength,base+handlerStart,base+handlerStart+handlerLength,"",base+last)
        when flags=2 then clause=.CilClause~new("finally",base+tryStart,base+tryStart+tryLength,base+handlerStart,base+handlerStart+handlerLength)
        when flags=4 then clause=.CilClause~new("fault",base+tryStart,base+tryStart+tryLength,base+handlerStart,base+handlerStart+handlerLength)
        otherwise call fault "BAD_IMAGE","an exception clause of" method~name "has the flags" flags
      end
      method~clauses~append(clause)
    end
    at=at+size
  end
/* #US: every text a program can load.  A text is a compressed length, UTF-16 with the low byte first, and one more byte. */
::method userStrings
  expose bytes heaps shift
  use arg p
  h=heaps["#US"]
  if h==.nil then return
  data=bytes~substr(h[1]+1,h[2]); at=2
  do while at<=data~length
    n=self~compressed(data,at)
    if n[1]>0 then do
      if n[2]+n[1]-1>data~length then leave
      p~strings[1879048192+shift+at-1]=self~utf8(data~substr(n[2],n[1]-1))
    end
    else p~strings[1879048192+shift+at-1]=""
    at=n[2]+n[1]
  end
::method utf8                              /* UTF-16, low byte first -> UTF-8 */
  use arg wideText
  out=""; k=1
  do while k<wideText~length
    c=c2d(wideText~substr(k,2)~reverse); k=k+2
    if c>=55296 & c<56320 & k<wideText~length then do      /* a pair of surrogates */
      low=c2d(wideText~substr(k,2)~reverse)
      if low>=56320 & low<57344 then do; c=65536+(c-55296)*1024+(low-56320); k=k+2; end
    end
    select
      when c<128 then out=out||d2c(c)
      when c<2048 then out=out||d2c(192+c%64)||d2c(128+c//64)
      when c<65536 then out=out||d2c(224+c%4096)||d2c(128+c%64//64)||d2c(128+c//64)
      otherwise out=out||d2c(240+c%262144)||d2c(128+c%4096//64)||d2c(128+c%64//64)||d2c(128+c//64)
    end
  end
  return out
