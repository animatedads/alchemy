/* DotNetSession.cls - the SqlClient and DataTable classes of this chip for a host that has no program of CIL (dev30).
 *
 * Asked for by lane steel-cage-machines (REQ-00018215): a virtual PowerShell writes New-Object System.Data.SqlClient.SqlConnection
 * and calls members on what it gets.  The classes are the ones a program has (CilSqlClient.cls, CilDataTable.cls): one model.
 *
 *   s=.DotNetSession~new(servers)                 servers: what runProgram takes as sqlServers, also a machine with connectionFor
 *   c=s~make("System.Data.SqlClient.SqlConnection","Server=SQL1;User ID=sa;Password=...;Database=shop")
 *   c~call("Open"); q=c~call("CreateCommand"); q~set("CommandText","SELECT Id, Name FROM T WHERE Id > @low")
 *   q~get("Parameters")~call("AddWithValue","@low",s~value("int32",5))
 *   r=q~call("ExecuteReader")
 *   do while r~call("Read")~truth; say r~item("Name"); end
 *   c~call("Close")
 *
 * What comes back:  .nil for null and for a method that returns nothing;  s~dbNull for DBNull.Value;  a DotNetValue for a
 * value (type and value; as a text what .NET shows);  a DotNetObject for an object;  an array of DotNetValue for an array.
 * What goes in: the same things.  A plain text of Rexx is a string; where the member takes a whole number or a bool, a text
 * that is one will do.  For a parameter that is an object a number must say what it is: s~value("int32",5).
 *
 * What goes wrong: an exception of .NET is raised as SYNTAX 93.900 with a DotNetError as the first item of ADDITIONAL; what
 * is not modelled is an AsmFault there, as everywhere in this package.  s~try(object,member,array of arguments) raises neither: it
 * gives an array (what came back, .nil) or (.nil, the DotNetError or the AsmFault).  With the name of a type in the place of the
 * object it makes one: s~try("System.Data.SqlClient.SqlConnection",".ctor",.array~of("Server=...")).
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "DotNetMachines.cls"
::options digits 45

::class DotNetValue public
::constant module_version "0.1-dev30"
::constant module_lastChanged "2027-01-01"
::attribute type get                       /* string, int32, bool, float64, System.Decimal, System.DateTime ... ; of an enum its name */
::attribute value get                      /* a text, a number, 1 or 0; of a date "2026-12-31T06:45:00.0000000" */
::attribute text get                       /* what ToString() gives */
::method init
  expose type value text
  use arg type,value,text=(value)
::method truth                             /* a bool as .true or .false */
  expose value
  return value==1
::method string
  expose text
  return text

::class DotNetNull public                  /* DBNull.Value */
::constant module_version "0.1-dev30"
::constant module_lastChanged "2027-01-01"
::method string
  return ""

::class DotNetError public
::constant module_version "0.1-dev30"
::constant module_lastChanged "2027-01-01"
::attribute type get                       /* System.Data.SqlClient.SqlException ... */
::attribute message get
::attribute number get                     /* of a SqlException, else "" ; so too the next ones */
::attribute class_ get
::attribute state get
::attribute line get
::attribute object get                     /* the exception itself, for Errors and the like */
::method init
  expose type message number class_ state line object
  use arg type,message,number,class_,state,line,object
::method string
  expose type message
  return type":" message

::class DotNetObject public
::constant module_version "0.1-dev30"
::constant module_lastChanged "2027-01-01"
::attribute session get
::attribute number get                     /* the object of the heap; the same number is the same object */
::attribute type get
::method init
  expose session number type
  use arg session,number,type
::method call
  expose session
  return session~member(self,arg(1),arg(2,"A"))
::method get
  expose session
  use arg name
  return session~member(self,"get_"name,.array~new)
::method set
  expose session
  use arg name,value
  return session~member(self,"set_"name,.array~of(value))
::method item                              /* the indexer */
  expose session
  return session~member(self,"get_Item",arg(1,"A"))
::method setItem                           /* the last argument is the value */
  expose session
  return session~member(self,"set_Item",arg(1,"A"))
::method string
  expose type
  return type

::class DotNetSession public
::constant module_version "0.1-dev30"
::constant module_lastChanged "2027-01-01"
::attribute environment get
::method init
  expose environment cpu heap nothing
  use arg servers=.nil,runtime=.nil
  m=.DotNetMachines~build(.array~of(".method static void Host() cil managed","{",".entrypoint","ret","}"),"",1)
  if runtime\==.nil then m~program~runtime=runtime
  environment=m~environment; cpu=m~cpu; heap=cpu~heap; nothing=.DotNetNull~new
  environment~sqlServers=servers
::method dbNull
  expose nothing
  return nothing
::method value                             /* a value with its type: int32 int64 int16 uint8 bool string float64 decimal datetime guid */
  expose cpu
  use arg type,value
  kinds=.directory~new
  kinds["int"]="int32"; kinds["long"]="int64"; kinds["short"]="int16"; kinds["byte"]="uint8"; kinds["double"]="float64"
  kinds["decimal"]="System.Decimal"; kinds["datetime"]="System.DateTime"; kinds["guid"]="System.Guid"
  known="System.String string System.Int32 int32 System.Int64 int64 System.Int16 int16 System.Byte uint8 System.Boolean bool System.Double float64"
  p=wordpos(type,known); if p//2=1 then type=known~word(p+1)
  if kinds~hasIndex(type~lower) then type=kinds[type~lower]
  if wordpos(type,"string int32 int64 int16 uint8 bool float64 System.Decimal System.DateTime System.Guid")=0 then call fault "NOT_MODELLED","a value of type" type,"A host gives string, int32, int64, int16, uint8, bool, float64, System.Decimal, System.DateTime, System.Guid."
  return .DotNetValue~new(type,value)

/* ---- objects ---- */
::method make
  use arg type
  return self~invoke(type,.nil,".ctor",arg(2,"A"))
::method member
  use arg object,name,args
  return self~invoke(object~type,object,name,args)
::method try
  use arg object,name,args=(.array~new)
  signal on syntax name wrong
  if object~isA(.DotNetObject) then return .array~of(self~member(object,name,args),.nil)
  return .array~of(self~invoke(object,.nil,".ctor",args),.nil)
wrong:
  co=condition("O"); a=co~additional
  if a~isA(.array) then if a~items>0 then if a[1]~isA(.DotNetError) | a[1]~isA(.AsmFault) then return .array~of(.nil,a[1])
  raise propagate

/* Member(types) gives, for each class.  T is the type's own name, N its namespace; what stands here is what a host can call. */
::method members private
  expose table
  use arg type
  if \var("table") then do
    table=.directory~new
    table["SqlConnection"]=.array~of(".ctor() void",".ctor(string) void","Open() void","Close() void","Dispose() void","ChangeDatabase(string) void","CreateCommand() class_N.SqlCommand",,
      "BeginTransaction() class_N.SqlTransaction","get_ConnectionString() string","set_ConnectionString(string) void","get_State() valuetype_System.Data.ConnectionState","get_Database() string","get_DataSource() string","get_ConnectionTimeout() int32","get_ServerVersion() string")
    table["SqlCommand"]=.array~of(".ctor() void",".ctor(string) void",".ctor(string,class_N.SqlConnection) void",".ctor(string,class_N.SqlConnection,class_N.SqlTransaction) void","ExecuteNonQuery() int32","ExecuteScalar() object",,
      "ExecuteReader() class_N.SqlDataReader","Prepare() void","Dispose() void","CreateParameter() class_N.SqlParameter","get_CommandText() string","set_CommandText(string) void","get_Connection() class_N.SqlConnection","set_Connection(class_N.SqlConnection) void",,
      "get_CommandTimeout() int32","set_CommandTimeout(int32) void","get_CommandType() valuetype_System.Data.CommandType","set_CommandType(valuetype_System.Data.CommandType) void","get_Transaction() class_N.SqlTransaction","set_Transaction(class_N.SqlTransaction) void","get_Parameters() class_N.SqlParameterCollection")
    table["SqlParameterCollection"]=.array~of("AddWithValue(string,object) class_N.SqlParameter","Add(string,valuetype_System.Data.SqlDbType,int32) class_N.SqlParameter","Add(string,valuetype_System.Data.SqlDbType) class_N.SqlParameter","Add(class_N.SqlParameter) class_N.SqlParameter",,
      "Clear() void","Contains(string) bool","get_Count() int32","get_Item(int32) class_N.SqlParameter","get_Item(string) class_N.SqlParameter")
    table["SqlParameter"]=.array~of(".ctor() void",".ctor(string,valuetype_System.Data.SqlDbType,int32) void",".ctor(string,valuetype_System.Data.SqlDbType) void",".ctor(string,object) void","get_ParameterName() string","set_ParameterName(string) void","get_Value() object","set_Value(object) void",,
      "get_SqlDbType() valuetype_System.Data.SqlDbType","set_SqlDbType(valuetype_System.Data.SqlDbType) void","set_Size(int32) void","set_Precision(uint8) void","set_Scale(uint8) void","ToString() string")
    table["SqlTransaction"]=.array~of("Commit() void","Rollback() void","Dispose() void","get_Connection() class_N.SqlConnection","get_IsolationLevel() valuetype_System.Data.IsolationLevel")
    table["SqlDataReader"]=.array~of("Read() bool","NextResult() bool","Close() void","Dispose() void","get_FieldCount() int32","get_HasRows() bool","get_IsClosed() bool","get_RecordsAffected() int32","GetName(int32) string","GetOrdinal(string) int32","GetDataTypeName(int32) string","GetSchemaTable() class_System.Data.DataTable",,
      "get_Item(int32) object","get_Item(string) object","GetValue(int32) object","IsDBNull(int32) bool","GetInt16(int32) int16","GetInt32(int32) int32","GetInt64(int32) int64","GetByte(int32) uint8","GetBoolean(int32) bool","GetString(int32) string","GetDecimal(int32) valuetype_System.Decimal","GetDateTime(int32) valuetype_System.DateTime","GetDouble(int32) float64","GetGuid(int32) valuetype_System.Guid")
    table["SqlDataAdapter"]=.array~of(".ctor() void",".ctor(class_N.SqlCommand) void",".ctor(string,class_N.SqlConnection) void",".ctor(string,string) void","get_SelectCommand() class_N.SqlCommand","set_SelectCommand(class_N.SqlCommand) void","Dispose() void","Fill(class_System.Data.DataTable) int32","Fill(class_System.Data.DataSet) int32","Fill(class_System.Data.DataSet,string) int32")
    table["SqlException"]=.array~of("get_Number() int32","get_Class() uint8","get_State() uint8","get_LineNumber() int32","get_Server() string","get_Source() string","get_Procedure() string","get_Errors() class_N.SqlErrorCollection")
    table["SqlErrorCollection"]=.array~of("get_Count() int32","get_Item(int32) class_N.SqlError")
    table["SqlError"]=.array~of("get_Number() int32","get_Class() uint8","get_State() uint8","get_LineNumber() int32","get_Server() string","get_Source() string","get_Procedure() string","get_Message() string","ToString() string")
    table["DataTable"]=.array~of(".ctor() void",".ctor(string) void","get_TableName() string","set_TableName(string) void","get_Columns() class_System.Data.DataColumnCollection","get_Rows() class_System.Data.DataRowCollection","NewRow() class_System.Data.DataRow","Clear() void","AcceptChanges() void","Load(class_System.Data.IDataReader) void","ToString() string")
    table["DataColumnCollection"]=.array~of("get_Count() int32","get_Item(int32) class_System.Data.DataColumn","get_Item(string) class_System.Data.DataColumn","Contains(string) bool","IndexOf(string) int32","Add(string) class_System.Data.DataColumn")
    table["DataColumn"]=.array~of("get_ColumnName() string","set_ColumnName(string) void","get_Ordinal() int32","get_AllowDBNull() bool","ToString() string")
    table["DataRowCollection"]=.array~of("get_Count() int32","get_Item(int32) class_System.Data.DataRow","Add(class_System.Data.DataRow) void","RemoveAt(int32) void","Remove(class_System.Data.DataRow) void","Clear() void")
    table["DataRow"]=.array~of("get_Item(int32) object","get_Item(string) object","set_Item(int32,object) void","set_Item(string,object) void","IsNull(int32) bool","IsNull(string) bool","get_RowState() valuetype_System.Data.DataRowState","get_ItemArray() object[]","Delete() void")
    table["DataSet"]=.array~of(".ctor() void",".ctor(string) void","get_Tables() class_System.Data.DataTableCollection","get_DataSetName() string","set_DataSetName(string) void")
    table["DataTableCollection"]=.array~of("get_Count() int32","get_Item(int32) class_System.Data.DataTable","get_Item(string) class_System.Data.DataTable","Contains(string) bool","Add(class_System.Data.DataTable) void")
  end
  at=type~lastPos("."); short=type~substr(at+1); space=type~left(max(0,at-1))
  sql=(short~left(3)=="Sql")
  if table[short]==.nil | (sql & wordpos(space,"System.Data.SqlClient Microsoft.Data.SqlClient")=0) | (\sql & space\=="System.Data") then
    call fault "NOT_MODELLED","the type" type "for a host","The classes of System.Data.SqlClient, Microsoft.Data.SqlClient, DataTable and DataSet are there."
  return table[short]
/* The spelling of PowerShell: names without regard to case. */
::method spelled
  use arg type
  parse value "" with best
  do t over .array~of("System.Data.SqlClient","Microsoft.Data.SqlClient","System.Data")
    do short over "SqlConnection SqlCommand SqlParameterCollection SqlParameter SqlTransaction SqlDataReader SqlDataAdapter SqlException SqlErrorCollection SqlError DataTable DataColumnCollection DataColumn DataRowCollection DataRow DataSet DataTableCollection"~makearray(" ")
      if (t"."short)~caselessEquals(type) | ("System."t"."short)~caselessEquals("System."type) then return t"."short
      if t~left(7)=="System." then if (t~substr(8)"."short)~caselessEquals(type) then return t"."short      /* New-Object Data.SqlClient.SqlConnection */
    end
  end
  return type

::method invoke private
  expose environment cpu heap
  use arg type,object,name,args
  type=self~spelled(type); list=self~members(type); space=type~left(type~lastPos(".")-1)
  found=.nil; given=.nil; seen=0
  do line over list                            /* the first that the arguments fit, in the order of the table */
    parse var line member "(" kinds ") " gives
    if \member~caselessEquals(name) then iterate
    seen=seen+1; kinds=kinds~changeStr("N.",space".")~changeStr("_"," ")~makearray(",")
    if kinds~items\=args~items then iterate
    given=.array~new
    do k=1 to kinds~items
      v=self~into(args[k],kinds[k]); if v==.nil then leave
      given~append(v)
    end
    if given~items\=kinds~items then iterate
    found=member; gives=gives~changeStr("N.",space".")~changeStr("_"," ")
    leave
  end
  if found==.nil then do
    if seen=0 then call fault "NOT_MODELLED","the member" name "of" type "for a host","See the table in DotNetSession.cls."
    call fault "NOT_MODELLED",type"::"name "with" args~items "argument(s) of these types for a host","A number for a parameter of type object needs its type: session~value(""int32"",5)."
  end
  made=.nil
  if found==".ctor" then do; made=.CilValue~new("O",heap~newObject(type)); given~insert(made,.nil); end
  else given~insert(.CilValue~new("O",object~number),.nil)
  o=.CilOutsideMethod~new(type"::"found,.true,gives,kinds,type"::"found)
  cpu~catching=.true; cpu~caught=.nil
  signal on syntax name thrown
  environment~fresh; r=environment~serve(o,given)
  signal off syntax
  cpu~catching=.false
  if made\==.nil then r=made
  if gives=="void" & made==.nil then return .nil
  if r==.nil then return .nil
  if made\==.nil then gives="class" type
  return self~out(r,gives)
thrown:
  cpu~catching=.false; e=cpu~caught; cpu~caught=.nil
  if e==.nil then raise propagate              /* a refusal */
  raise syntax 93.900 array(self~error(e))
::method error private
  expose environment cpu heap
  use arg e
  type=heap~object(e~v)~type~substr(7); m=cpu~exceptionMessage(e~v); f=.array~of("","","","")
  if type~right(23)=="SqlClient.SqlException" | type~right(22)=="SqlClient.SqlException" then do k=1 to 4
    o=.CilOutsideMethod~new(type"::"word("get_Number get_Class get_State get_LineNumber",k),.true,"int32",.array~new,type)
    f[k]=environment~serve(o,.array~of(e))~v
  end
  return .DotNetError~new(type,m,f[1],f[2],f[3],f[4],.DotNetObject~new(self,e~v,type))

/* ---- values, both ways ---- */
::method into private                      /* -> a CilValue, or .nil when it does not fit */
  expose environment heap nothing
  use arg x,kind
  null=.CilValue~new("O",0)
  if x==.nil then if kind=="string" | kind=="object" | kind~left(6)=="class " then return null; else return .nil
  if x~isA(.DotNetObject) then do
    if kind=="object" then return .CilValue~new("O",x~number)
    if kind~left(6)\=="class " then return .nil
    want=kind~substr(7)
    if want\==x~type then if want\=="System.Data.IDataReader" | x~type~right(13)\=="SqlDataReader" then return .nil
    return .CilValue~new("O",x~number)
  end
  if x~isA(.DotNetNull) then if kind=="object" then return self~nullObject; else return .nil
  if x~isA(.DotNetValue) then do; type=x~type; v=x~value; end
  else if x~isA(.String) then do; type=""; v=x; end
  else return .nil
  if kind~left(17)=="valuetype System." & cilBaseEnum(kind~substr(11))\==.nil then do      /* an enum: its name, or its number */
    names=cilBaseEnum(kind~substr(11))~enumNames
    do pair over names; if pair[1]~caselessEquals(v) then return .CilValue~new("I4",pair[2]); end
    if type\=="string" then do pair over names; if datatype(v,"W") then if pair[2]=v then return .CilValue~new("I4",pair[2]); end
    return .nil
  end
  if kind=="object" then do
    if type=="" | type=="string" then return .CilValue~new("O",heap~newString(v))
    return .CilValue~new("O",heap~newBox(self~boxed(type),self~plain(type,v)))
  end
  if kind=="string" then if type=="" | type=="string" then return .CilValue~new("O",heap~newString(v)); else return .nil
  if wordpos(kind,"int32 uint8 bool")=0 then return .nil
  if type\=="" & type\==kind & \(kind\=="bool" & wordpos(type,"int16 int32 uint8")>0) then return .nil
  if \datatype(v,"W") then return .nil
  if kind=="bool" & v\=0 & v\=1 then return .nil
  if kind=="uint8" & (v<0 | v>255) then return .nil
  if abs(v)>2147483647 then return .nil
  return .CilValue~new("I4",v)
::method nullObject private
  expose environment
  return environment~baseConstant("System.DBNull::Value")
::method boxed private
  use arg type
  if type~left(7)=="System." then return "valuetype" type
  return type
::method plain private                     /* a value of Rexx as the chip has it */
  expose environment cpu
  use arg type,v
  select case type
    when "int64" then if datatype(v,"W") then return .CilValue~new("I8",v)
    when "int32","int16","uint8","bool" then if datatype(v,"W") then return .CilValue~new("I4",v)
    when "float64" then do; r=cilFloatParse(v,8); if r\=="" & r\=="NM" then return .CilValue~new("R8",r); end
    when "System.Decimal" then return self~parsed("System.Decimal","Parse",v)
    when "System.DateTime" then return self~parsed("System.DateTime","Parse",v)
    when "System.Guid" then return self~parsed("System.Guid","Parse",v)
    otherwise nop
  end
  call fault "BAD_OPERAND",'"'v'" is no value of type' type
::method parsed private
  expose environment heap
  use arg type,member,v
  o=.CilOutsideMethod~new(type"::"member,.false,"valuetype" type,.array~of("string"),type"::"member)
  return environment~serve(o,.array~of(.CilValue~new("O",heap~newString(v))))
::method out private                       /* what came back, as the host has it */
  expose environment heap nothing
  use arg v,type
  if v~kind=="O" then do
    if v~v=0 then return .nil
    ob=heap~object(v~v); t=ob~type
    if t=="string" then return .DotNetValue~new("string",ob~text)
    if t~left(4)=="box " then return self~out(heap~boxed(v~v),t~substr(5))
    if t=="class System.DBNull" then return nothing
    if t~right(2)=="[]" then do
      a=.array~new; do k=0 to ob~length-1; a[k+1]=self~out(heap~element(v~v,k),ob~elementType); end
      return a
    end
    return .DotNetObject~new(self,v~v,t~substr(7))
  end
  if type~left(10)=="valuetype " then do
    name=type~substr(11); enum=cilBaseEnum(name)
    if enum\==.nil then do
      text=v~v; do pair over enum~enumNames; if pair[2]=v~v then text=pair[1]; end
      return .DotNetValue~new(name,v~v,text)
    end
    shown=self~shown(name,v,.nil); value=shown
    if name=="System.DateTime" then value=self~shown(name,v,"o")
    return .DotNetValue~new(name,value,shown)
  end
  if type=="bool" then return .DotNetValue~new("bool",v~v,word("False True",1+(v~v=1)))
  if v~isFloat then do; t=environment~shown(.CilOutsideMethod~new("Host::ToString",.true,"string",.array~new,"Host"),type,v); return .DotNetValue~new(type,t); end
  return .DotNetValue~new(type,v~v)
::method shown private
  expose environment heap
  use arg name,v,format
  kinds=.array~new; given=.array~of(v)
  if format\==.nil then do; kinds~append("string"); given~append(.CilValue~new("O",heap~newString(format))); end
  r=environment~serve(.CilOutsideMethod~new(name"::ToString",.true,"string",kinds,name"::ToString"),given)
  return heap~object(r~v)~text
