/* AdSqlNet.cls - .NET programs that open a SQL Server: System.Data.SqlClient
   and Microsoft.Data.SqlClient for programs of the C# compiler on the machines
   of a cage. Integrated Security signs on as whoever sits at the machine.
   Architecture: Tom Dyer ("an ms SQL server lookalike mode for .net apps").
   Code: Claude (Opus 5.6), 31 Dec 2026. Used unchanged: the .NET processor and
   Ganger (Claude (Fable 5.2)).
     uses      AdSqlNet.cls
     sqlserver SQL1 ...
     HQPC: C:\tools\pay.exe "Server=SQL1;Database=Payroll;Integrated Security=true" ann
   What is not here is refused by its name. The words of the exceptions are
   Microsoft's as far as they are known here; no real client was beside this. */
.AdNetLibrary~teach(.AdNetSql)
::requires "AdDotNet.cls"
::requires "AdSql.cls"
::options digits 45

/* What the library asks of an extension: is this class yours, what is it made
   of, what do its exceptions know */
::class AdNetSql public
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-31"
::constant SPACES "System.Data.SqlClient. Microsoft.Data.SqlClient."
::constant KINDS "SqlConnection SqlCommand SqlParameter"
::method spaceOf class; use strict arg type; do s over self~SPACES~makeArray(" "); if type~abbrev(s) then return s; end; return ""
::method owns class; use strict arg type; return self~spaceOf(type) \== "" | type~abbrev("System.Data.") | type = "System.DBNull"
/* a new object for newobj, or .nil */
::method made class
  use strict arg type
  s = self~spaceOf(type); if s == "" then return .nil
  k = wordpos(type~substr(s~length + 1), self~KINDS); if k = 0 then return .nil
  return .array~of(.AdNetConnection, .AdNetCommand, .AdNetParameter)[k]~new(s)
::method chains class
  t = "System.DBNull;System.Decimal System.ValueType;System.DateTime System.ValueType;System.Guid System.ValueType;"; d = " System.Data.Common.Db"; c = " System.ComponentModel.Component System.MarshalByRefObject"
  do s over self~SPACES~makeArray(" ")
    t = t || s"SqlConnection"d"Connection"c";"s"SqlCommand"d"Command"c";"s"SqlParameter"d"Parameter;"s"SqlParameterCollection"d"ParameterCollection;"s"SqlDataReader"d"DataReader;"s"SqlTransaction"d"Transaction;"s"SqlErrorCollection;"s"SqlError;"
  end
  return t
::method enums class
  return "System.Data.ConnectionState Closed 0 Open 1 Connecting 2 Executing 4 Fetching 8 Broken 16;System.Data.CommandType Text 1 StoredProcedure 4 TableDirect 512;System.Data.CommandBehavior Default 0 SingleResult 1 SchemaOnly 2 KeyInfo 4 SingleRow 8 SequentialAccess 16 CloseConnection 32;" || -
    "System.Data.SqlDbType BigInt 0 Binary 1 Bit 2 Char 3 DateTime 4 Decimal 5 Float 6 Image 7 Int 8 Money 9 NChar 10 NText 11 NVarChar 12 Real 13 UniqueIdentifier 14 SmallDateTime 15 SmallInt 16 SmallMoney 17 Text 18 Timestamp 19 TinyInt 20 VarBinary 21 VarChar 22"
/* each exception and what it comes from */
::method exceptions class
  t = "System.Data.Common.DbException System.Runtime.InteropServices.ExternalException System.Data.SqlTypes.SqlTypeException System.SystemException System.Data.SqlTypes.SqlNullValueException System.Data.SqlTypes.SqlTypeException"
  do s over self~SPACES~makeArray(" "); t = t s"SqlException System.Data.Common.DbException"; end
  return t
/* the members of a SqlException; .nil: none of ours */
::method ofException class
  use strict arg lib, n, member
  f = lib~facts[n]; if f == .nil then return .nil; one = f["errors"][1]
  select
    when member = "get_Number" then return one~number
    when member = "get_Class" then return .AdNetBox~new(one~severity, "uint8")
    when member = "get_State" then return .AdNetBox~new(one~state, "uint8")
    when member = "get_LineNumber" then return 1
    when member = "get_Server" then return f["server"]
    when member = "get_Errors" then do; a = .array~new; do e over f["errors"]; a~append(.AdNetSqlError~new(f["space"], e)); end; return .AdNetSqlList~new(f["space"]"SqlErrorCollection", a); end
    otherwise return .nil
  end
/* throw a SqlException. errors: objects with number, severity, state, message */
::method throw class
  use strict arg lib, space, server, errors
  f = .directory~new; f["space"] = space; f["server"] = server; f["errors"] = errors
  t = ""; do e over errors; t = t || "0a"x || e~message; end
  lib~throw(space"SqlException (0x80131904)", t~substr(2), f)
::method one class
  use strict arg number, message, severity = 20, state = 0
  e = .directory~new; e~number = number; e~message = message; e~severity = severity; e~state = state; return .array~of(e)

/* a list that a program walks through, or asks for a number */
::class AdNetSqlList public subclass AdNetThing
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-31"
::attribute list get
::method init; expose list; use strict arg type, list; self~init:super(type)
::method n_get_Count; expose list; use strict arg lib, v, o; return list~items
::method n_getEnumerator; expose list; use strict arg lib, v, o; return .AdNetWalk~new(list)
::method n_get_Item; expose list; use strict arg lib, v, o; if v[1] < 0 | v[1] >= list~items then lib~throw("System.ArgumentOutOfRangeException", "index"); return list[v[1] + 1]
::class AdNetSqlError public subclass AdNetThing
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-31"
::method init; expose e; use strict arg space, e; self~init:super(space"SqlError")
::method n_get_Number; expose e; use strict arg lib, v, o; return e~number
::method n_get_Message; expose e; use strict arg lib, v, o; return e~message
::method n_get_Class; expose e; use strict arg lib, v, o; return .AdNetBox~new(e~severity, "uint8")
::method n_get_State; expose e; use strict arg lib, v, o; return .AdNetBox~new(e~state, "uint8")
::method n_toString; expose e; use strict arg lib, v, o; return e~message

/* ------------------------------------------------------------ SqlConnection */
::class AdNetConnection public subclass AdNetThing
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-31"
::attribute space get
::attribute link get
::attribute reader
::attribute work
::method init; expose space link text o; use strict arg space; self~init:super(space"SqlConnection System.Data.Common.DbConnection"); link = .nil; self~reader = .nil; self~work = .nil; text = ""; o = self~read("")
::method n_new; use strict arg lib, v, sig; if v~items > 1 then lib~refuse(sig); if v~items = 1 then return self~n_set_ConnectionString(lib, v, sig); return .nil
::method n_get_ConnectionString; expose text; use strict arg lib, v, sig; return text
::method n_set_ConnectionString
  expose text o link
  use strict arg lib, v, sig
  if link \== .nil then lib~throw("System.InvalidOperationException", "Not allowed to change the 'ConnectionString' property. The connection's current state is open.")
  text = v[1]; if text == .nil then text = ""
  d = self~read(text)
  if d~isA(.String) then lib~throw("System.ArgumentException", d)
  o = d; return .nil
::method keys private; return "server=server,data source=server,address=server,addr=server,network address=server,database=database,initial catalog=database,integrated security=windows,trusted_connection=windows,user id=user,uid=user,user=user,password=password,pwd=password," || -
  "connect timeout=timeout,connection timeout=timeout,timeout=timeout,encrypt=encrypt,trustservercertificate=trust,trust server certificate=trust,application name=app,app=app,pooling=pooling,multipleactiveresultsets=mars,multiple active result sets=mars,persist security info=persist,persistsecurityinfo=persist,workstation id=wsid,wsid=wsid,current language=language,packet size=packet,min pool size=min,max pool size=max"
/* the parts of a connection string, or a text that says what is wrong */
::method read
  expose space
  use strict arg text
  if \var("space") then space = ""
  d = .directory~new; do k over .array~of("server", "database", "user", "password"); d[k] = ""; end; d["windows"] = .false; d["mars"] = .false; d["timeout"] = 15; d["encrypt"] = space = "Microsoft.Data.SqlClient."
  known = .directory~new; do p over self~KEYS~makeArray(","); parse var p k "=" to; known[k] = to; end
  at = 1; rest = text
  do while rest~strip~strip("L", ";") <> ""
    rest = rest~strip~strip("L", ";"); e = rest~pos("="); if e = 0 then return "Format of the initialization string does not conform to specification starting at index" text~length - rest~length || "."
    key = rest~left(e - 1)~strip; rest = rest~substr(e + 1)~strip("L"); q = rest~left(1)
    if q = "'" | q = '"' then do
      p = rest~pos(q, 2); do while p > 0 & rest~substr(p + 1, 1) = q; rest = rest~left(p) || rest~substr(p + 2); p = rest~pos(q, p + 1); end
      if p = 0 then return "Format of the initialization string does not conform to specification starting at index" text~length - rest~length || "."
      value = rest~substr(2, p - 2); rest = rest~substr(p + 1)~strip("L"); if rest <> "", rest~left(1) <> ";" then return "Format of the initialization string does not conform to specification starting at index" text~length - rest~length || "."
    end
    else do; p = rest~pos(";"); if p = 0 then p = rest~length + 1; value = rest~left(p - 1)~strip; rest = rest~substr(p); end
    to = known~at(key~lower); if to == .nil then return "Keyword not supported: '"key~lower"'."
    if wordpos(to, "windows mars encrypt") > 0 then do
      yes = wordpos(value~lower, "true yes sspi mandatory strict") > 0; if \yes, wordpos(value~lower, "false no optional") = 0 then return "Invalid value for key '"key~lower"'."
      value = yes
    end
    if to = "timeout" then if \value~datatype("W") | value < 0 then return "Invalid value for key '"key~lower"'."
    d[to] = value
  end
  return d
::method n_get_Database; expose o link; use strict arg lib, v, sig; if link \== .nil then return link~database; return o["database"]
::method n_get_DataSource; expose o; use strict arg lib, v, sig; return o["server"]
::method n_get_ConnectionTimeout; expose o; use strict arg lib, v, sig; return o["timeout"]
::method n_get_State; expose link; use strict arg lib, v, sig; return link \== .nil
::method n_get_ServerVersion; use strict arg lib, v, sig; self~needed(lib, "ServerVersion"); return "15.00.2000"
::method server; expose o; return o["server"]
::method n_open
  expose o link space
  use strict arg lib, v, sig
  if link \== .nil then lib~throw("System.InvalidOperationException", "The connection was not closed. The connection's current state is open.")
  if o["server"] = "", o["user"] = "", \o["windows"] then lib~throw("System.InvalidOperationException", "The ConnectionString property has not been initialized.")
  if o["mars"] then call fault "NOT_MODELLED", "MultipleActiveResultSets=True", "One open reader on a connection is modelled."
  if lib~client == .nil then call fault "NOT_MODELLED", "SqlConnection on a machine that is in no domain", "The machines of a domain have it."
  if o["encrypt"] then .AdNetSql~throw(lib, space, o["server"], .AdNetSql~one(20, "The instance of SQL Server you attempted to connect to does not support encryption."))
  l = .AdSqlLink~new(lib~client); user = o["user"]; if o["windows"] then user = ""
  if \o["windows"], user = "" then do; l = .nil; .AdNetSql~throw(lib, space, o["server"], .AdNetSql~one(18456, "Login failed for user ''.", 14, 1)); end
  if \l~open(o["server"], o["database"], user, o["password"]) then do
    a = l~refusals; if a~items > 0 then .AdNetSql~throw(lib, space, o["server"], a)
    e = l~error; m = e[1]
    if e[e~items]~abbrev("Cannot generate") then .AdNetSql~throw(lib, space, o["server"], .AdNetSql~one(-2146893022, "The target principal name is incorrect.  Cannot generate SSPI context."))
    n = 10060; if m~pos("refused") > 0 then n = 10061; if m~pos("Locating") > 0 then n = -1; if m~pos("Could not open") > 0 then n = 53
    p = "TCP Provider, error: 0 -"; if n = 53 then p = "Named Pipes Provider, error: 40 -"; if n = -1 then p = "SQL Network Interfaces, error: 26 -"
    if n = -1 then m = "Error Locating Server/Instance Specified"; else m = m~substr(m~pos(": ") + 2)~changeStr(" [53]", "")
    .AdNetSql~throw(lib, space, o["server"], .AdNetSql~one(n, "A network-related or instance-specific error occurred while establishing a connection to SQL Server. The server was not found or was not accessible. Verify that the instance name is correct and that SQL Server is configured to allow remote connections. (provider:" p m~strip("T", ".")")"))
  end
  link = l; lib~left~append(l); return .nil
::method n_close
  expose link
  use strict arg lib, v, sig
  if link \== .nil then link~close; link = .nil; if self~reader \== .nil then self~reader~shut; self~reader = .nil; self~work = .nil; return .nil
::method n_dispose; use strict arg lib, v, sig; return self~n_close(lib, v, sig)
::method needed
  expose link
  use strict arg lib, what
  if link == .nil then lib~throw("System.InvalidOperationException", what "requires an open and available Connection. The connection's current state is closed.")
::method n_createCommand; expose space; use strict arg lib, v, sig; c = .AdNetCommand~new(space); c~connection = self; return c
::method n_changeDatabase; use strict arg lib, v, sig; self~needed(lib, "ChangeDatabase"); if v[1]~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_") > 0 then lib~throw("System.ArgumentException", "Database cannot be null, the empty string, or string of only whitespace."); ignore = self~talk(lib, "QUERY", "USE" v[1]); return .nil
::method n_beginTransaction
  expose space
  use strict arg lib, v, sig
  if v~items > 0 then if wordpos(v[1], "-1 4096 65536 1048576") = 0 | \sig~paramTypes[1]~caselessPos("IsolationLevel") > 0 then lib~refuse(sig)
  self~needed(lib, "BeginTransaction"); if self~work \== .nil then lib~throw("System.InvalidOperationException", "SqlConnection does not support parallel transactions.")
  ignore = self~talk(lib, "BEGIN"); self~work = .AdNetTransaction~new(space, self); return self~work
/* one request and its answer; errors are thrown when nothing came before them */
::method talk
  expose link space
  use strict arg lib, what, text = "", more = .nil
  if self~reader \== .nil then lib~throw("System.InvalidOperationException", "There is already an open DataReader associated with this" word("Command Connection", 1 + (space = "Microsoft.Data.SqlClient.")) "which must be closed first.")
  select
    when what = "QUERY" then r = link~ask("QUERY", text)
    when what = "EXECUTE" then r = link~ask("EXECUTE", text, more)
    otherwise r = link~ask(what)
  end
  if r == .nil then do
    link = .nil; self~work = .nil
    .AdNetSql~throw(lib, space, self~server, .AdNetSql~one(10054, "A transport-level error has occurred when receiving results from the server. (provider: TCP Provider, error: 0 - An existing connection was forcibly closed by the remote host.)"))
  end
  if r~database <> "" then link~database = r~database
  if \r~ok, r~results~items = 0 then .AdNetSql~throw(lib, space, self~server, r~errors)
  return r

::class AdNetTransaction public subclass AdNetThing
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-31"
::method init; expose connection; use strict arg space, connection; self~init:super(space"SqlTransaction System.Data.Common.DbTransaction")
::method n_get_Connection; expose connection; use strict arg lib, v, sig; if self~done then return .nil; return connection
::method done; expose connection; return connection~work \== self
::method finish private
  expose connection
  use strict arg lib, what
  if self~done then lib~throw("System.InvalidOperationException", "This SqlTransaction has completed; it is no longer usable.")
  ignore = connection~talk(lib, what); connection~work = .nil; return .nil
::method n_commit; use strict arg lib, v, sig; return self~finish(lib, "COMMIT")
::method n_rollback; use strict arg lib, v, sig; if v~items > 0 then lib~refuse(sig); return self~finish(lib, "ROLLBACK")
::method n_dispose
  expose connection
  use strict arg lib, v, sig
  if \self~done then do; if connection~reader \== .nil then do; connection~reader~shut; connection~reader = .nil; end; return self~finish(lib, "ROLLBACK"); end; return .nil

/* ------------------------------------------------------------ SqlCommand and its parameters */
::class AdNetCommand public subclass AdNetThing
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-31"
::attribute connection
::method init; expose space text parameters work; use strict arg space; self~init:super(space"SqlCommand System.Data.Common.DbCommand"); text = ""; parameters = .AdNetParameters~new(space); work = .nil; self~connection = .nil
::method n_new
  expose text work
  use strict arg lib, v, sig
  if v~items > 3 then lib~refuse(sig); if v~items > 0 then if v[1] \== .nil then text = v[1]; if v~items > 1 then self~connection = v[2]; if v~items > 2 then work = v[3]; return .nil
::method n_get_CommandText; expose text; use strict arg lib, v, sig; return text
::method n_set_CommandText; expose text; use strict arg lib, v, sig; text = v[1]; if text == .nil then text = ""; return .nil
::method n_get_Connection; use strict arg lib, v, sig; return self~connection
::method n_set_Connection; use strict arg lib, v, sig; self~connection = v[1]; return .nil
::method n_get_Transaction; expose work; use strict arg lib, v, sig; if work \== .nil then if work~done then return .nil; return work
::method n_set_Transaction; expose work; use strict arg lib, v, sig; work = v[1]; return .nil
::method n_get_Parameters; expose parameters; use strict arg lib, v, sig; return parameters
::method n_createParameter; expose space; use strict arg lib, v, sig; return .AdNetParameter~new(space)
::method n_get_CommandTimeout; expose timeout; use strict arg lib, v, sig; if \var("timeout") then timeout = 30; return timeout
::method n_set_CommandTimeout; expose timeout; use strict arg lib, v, sig; timeout = v[1]; return .nil
::method n_set_CommandType; use strict arg lib, v, sig; if v[1] <> 1 then call fault "NOT_MODELLED", "CommandType.StoredProcedure and TableDirect", "The server has no stored procedures; CommandType.Text is modelled."; return .nil
::method go private
  expose text parameters work space
  use strict arg lib, what
  c = self~connection; if c == .nil then lib~throw("System.InvalidOperationException", what": Connection property has not been initialized.")
  c~needed(lib, what)
  if c~work \== .nil then do
    if work \== .nil then if work~done then work = .nil
    if work == .nil then lib~throw("System.InvalidOperationException", what "requires the command to have a transaction when the connection assigned to the command is in a pending local transaction.  The Transaction property of the command has not been initialized.")
  end
  if text~strip = "" then lib~throw("System.InvalidOperationException", what": CommandText property has not been initialized")
  if parameters~list~items = 0 then return c~talk(lib, "QUERY", text)
  a = .array~new; do p over parameters~list; a~append(p~wired(lib, text, parameters~list)); end
  return c~talk(lib, "EXECUTE", text, a)
/* how many rows were changed; the rows of a SELECT do not count */
::method n_executeNonQuery
  use strict arg lib, v, sig
  r = self~go(lib, "ExecuteNonQuery"); n = r~counts~copy
  if \r~ok then .AdNetSql~throw(lib, self~connection~space, self~connection~server, r~errors)
  return .AdNetReader~changed(r)
::method n_executeScalar
  use strict arg lib, v, sig
  r = self~go(lib, "ExecuteScalar")
  if r~results~items = 0 then return .nil
  if r~results[1]["rows"]~items = 0 then do; if \r~ok then .AdNetSql~throw(lib, self~connection~space, self~connection~server, r~errors); return .nil; end
  return .AdNetReader~valueOf(r~results[1]["columns"][1], r~results[1]["rows"][1][1])
::method n_executeReader
  expose space
  use strict arg lib, v, sig
  how = 0; if v~items > 0 then how = v[1]; if wordpos(how, "0 1 8 16 32 33 40 24") = 0 then call fault "NOT_MODELLED", "ExecuteReader with CommandBehavior" how, "Default, SingleResult, SingleRow, SequentialAccess and CloseConnection are modelled."
  r = self~go(lib, "ExecuteReader"); d = .AdNetReader~new(space, self~connection, r, how >= 32); self~connection~reader = d; return d

::class AdNetParameters public subclass AdNetThing
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-31"
::attribute list get
::method init; expose space list; use strict arg space; self~init:super(space"SqlParameterCollection System.Data.Common.DbParameterCollection"); list = .array~new
::method n_addWithValue; expose space list; use strict arg lib, v, sig; p = .AdNetParameter~new(space); p~name = v[1]; p~value = v[2]; list~append(p); return p
::method n_add
  expose space list
  use strict arg lib, v, sig
  if v~items = 1 then do; p = v[1]; if \p~isA(.AdNetParameter) then lib~refuse(sig); list~append(p); if sig~returnType = "int32" then return list~items - 1; return p; end
  if v~items > 3 then lib~refuse(sig)
  p = .AdNetParameter~new(space); p~name = v[1]; p~kind(lib, v[2]); list~append(p); return p
::method n_clear; expose list; use strict arg lib, v, sig; list~empty; return .nil
::method n_get_Count; expose list; use strict arg lib, v, sig; return list~items
::method n_get_Item
  expose list space
  use strict arg lib, v, sig
  if v[1]~datatype("W") then do; if v[1] < 0 | v[1] >= list~items then lib~throw("System.IndexOutOfRangeException", "Invalid index" v[1] "for this SqlParameterCollection with Count="list~items"."); return list[v[1] + 1]; end
  do p over list; if p~name~caselessEquals(v[1]) then return p; end
  lib~throw("System.IndexOutOfRangeException", "An SqlParameter with ParameterName '"v[1]"' is not contained by this SqlParameterCollection.")

/* SqlDbType: what the client of Ganger can send */
::class AdNetParameter public subclass AdNetThing
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-31"
::attribute name
::attribute value
::method init; expose type; use strict arg space; self~init:super(space"SqlParameter System.Data.Common.DbParameter"); self~name = ""; self~value = .nil; type = ""
::method n_new
  use strict arg lib, v, sig
  if v~items = 0 then return .nil; if v~items > 3 then lib~refuse(sig); self~name = v[1]
  if v~items > 1 then if sig~paramTypes[2]~pos("SqlDbType") > 0 then self~kind(lib, v[2]); else self~value = v[2]; return .nil
::constant DBTYPES "0 BIGINT 2 BIT 3 NVARCHAR 5 DECIMAL 6 DECIMAL 8 INT 9 DECIMAL 10 NVARCHAR 11 NVARCHAR 12 NVARCHAR 16 INT 17 DECIMAL 18 NVARCHAR 20 INT 22 NVARCHAR"
::method kind; expose type; use strict arg lib, n; k = 0; do i = 1 to self~DBTYPES~words by 2; if self~DBTYPES~word(i) = n then k = i + 1; end; if k = 0 then call fault "NOT_MODELLED", "the SqlDbType" n, "BigInt, Bit, Char, Decimal, Float, Int, Money, NChar, NText, NVarChar, SmallInt, SmallMoney, Text, TinyInt and VarChar are modelled."; type = self~DBTYPES~word(k)
::method n_get_ParameterName; use strict arg lib, v, sig; return self~name
::method n_set_ParameterName; use strict arg lib, v, sig; self~name = v[1]; return .nil
::method n_get_Value; use strict arg lib, v, sig; return self~value
::method n_set_Value; use strict arg lib, v, sig; self~value = v[1]; return .nil
::method n_set_SqlDbType; use strict arg lib, v, sig; self~kind(lib, v[1]); return .nil
::method n_set_Size; use strict arg lib, v, sig; return .nil
::method n_set_Direction; use strict arg lib, v, sig; if v[1] <> 1 then call fault "NOT_MODELLED", "a parameter that is not ParameterDirection.Input", "Input is modelled."; return .nil
/* name, type and value for the wire. A value of null (not DBNull) is not sent:
   the server says that the parameter is missing */
::method wired
  expose type
  use strict arg lib, text, all
  n = self~name; if n~left(1) <> "@" then n = "@"n
  x = self~value; t = type
  if x == .nil then do
    l = .array~new; do p over all; k = p~name; if k~left(1) <> "@" then k = "@"k; l~append(k p~declared); end
    said = "("l~makeString("L", ",")")" || text; said = said~left(min(65, said~length))
    .AdNetSql~throw(lib, self~netType~left(self~netType~lastPos(".")), "", .AdNetSql~one(8178, "The parameterized query '"said"' expects the parameter '"n"', which was not supplied.", 16, 1))
  end
  if x~isA(.AdNetValue) then do; if x~netType = "System.DBNull" then do; if t = "" then t = "NVARCHAR"; return .array~of(n, t, .nil); end; k = "NVARCHAR"; if x~netType = "System.Decimal" then k = "DECIMAL"; x = x~text; end
  else if x~isA(.AdNetBox) then do
    w = wordpos(x~type, "bool int32 int16 uint8 int8 int64 uint32 float64 float32"); if w = 0 then call fault "NOT_MODELLED", "a parameter of type" x~type, "Texts, whole numbers, double and truth values are modelled."
    k = word("BIT INT INT INT INT BIGINT BIGINT DECIMAL DECIMAL", w); x = x~value
  end
  else if x~isA(.String) then k = "NVARCHAR"
  else call fault "NOT_MODELLED", "a parameter with an object of" x~class~id, "Texts, whole numbers, double and truth values are modelled."
  if t <> "", t <> "NVARCHAR", k = "NVARCHAR" then do
    ok = x~datatype("N"); if t = "INT" | t = "BIGINT" then ok = x~datatype("W"); if t = "BIT" then do; ok = wordpos(x~lower, "true false") > 0; x = x~lower = "true"; end
    if \ok then lib~throw("System.FormatException", "Failed to convert parameter value from a String to a" word("Int32 Int64 Decimal Boolean", wordpos(t, "INT BIGINT DECIMAL BIT"))".")
  end
  if t = "" then t = k; return .array~of(n, t, x)
::method declared; expose type; x = self~value; if type = "" then do; if x~isA(.AdNetBox) then return word("int bigint bit", max(1, wordpos(x~type, "int32 int64 bool"))); return "nvarchar(4000)"; end; return type~lower

/* ------------------------------------------------------------ SqlDataReader */
::class AdNetReader public subclass AdNetThing
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-31"
::method init; expose space connection r k at ends open; use strict arg space, connection, r, ends; self~init:super(space"SqlDataReader System.Data.Common.DbDataReader"); k = 1; at = 0; open = .true
::method shut; expose open; open = .false
::method lives private; expose open; use strict arg lib, what; if \open then lib~throw("System.InvalidOperationException", "Invalid attempt to call" what "when reader is closed.")
::method table private; expose r k; if k > r~results~items then return .nil; return r~results[k]
::method late private; expose r connection space; use strict arg lib; if \r~ok then do; e = r~errors~copy; r~errors~empty; .AdNetSql~throw(lib, space, connection~server, e); end
::method n_read
  expose r k at
  use strict arg lib, v, sig
  self~lives(lib, "Read"); t = self~table; if t == .nil then return 0
  if at <= t["rows"]~items then at = at + 1; if at <= t["rows"]~items then return 1
  return 0                                         /* an error behind this table comes with NextResult, as in Microsoft's client */
::method n_nextResult; expose r k at; use strict arg lib, v, sig; self~lives(lib, "NextResult"); k = k + 1; at = 0; if k <= r~results~items then return 1; self~late(lib); return 0
::method n_close; expose connection open ends; use strict arg lib, v, sig; if \open then return .nil; open = .false; connection~reader = .nil; if ends then connection~n_close(lib, v, sig); return .nil
::method n_dispose; use strict arg lib, v, sig; return self~n_close(lib, v, sig)
::method n_get_IsClosed; expose open; use strict arg lib, v, sig; return \open
::method n_get_HasRows; use strict arg lib, v, sig; self~lives(lib, "HasRows"); t = self~table; if t == .nil then return 0; return t["rows"]~items > 0
::method n_get_FieldCount; use strict arg lib, v, sig; self~lives(lib, "FieldCount"); t = self~table; if t == .nil then return 0; return t["columns"]~items
::method n_get_RecordsAffected; expose r; use strict arg lib, v, sig; return self~class~changed(r)
::method changed class
  use strict arg r
  a = r~counts~copy; do t over r~results; i = a~index(t["rows"]~items); if i \== .nil then a~delete(i); end
  if a~items = 0 then return -1; n = 0; do x over a; n = n + x; end; return n
::method column private; use strict arg lib, n; t = self~table; if t == .nil then lib~throw("System.InvalidOperationException", "Invalid attempt to read when no data is present."); if n < 0 | n >= t["columns"]~items then lib~throw("System.IndexOutOfRangeException", "Index was outside the bounds of the array."); return t["columns"][n + 1]
::method n_getName; use strict arg lib, v, sig; return self~column(lib, v[1])~name
::method n_getDataTypeName; use strict arg lib, v, sig; return self~column(lib, v[1])~type~lower
::method n_getOrdinal; use strict arg lib, v, sig; t = self~table; if t \== .nil then do; do i = 1 to t["columns"]~items; if t["columns"][i]~name == v[1] then return i - 1; end; do i = 1 to t["columns"]~items; if t["columns"][i]~name~caselessEquals(v[1]) then return i - 1; end; end; lib~throw("System.IndexOutOfRangeException", v[1])
::method cell private
  expose at
  use strict arg lib, n
  self~lives(lib, "MetaData"); c = self~column(lib, n); t = self~table
  if at < 1 | at > t["rows"]~items then lib~throw("System.InvalidOperationException", "Invalid attempt to read when no data is present.")
  return self~class~valueOf(c, t["rows"][at][n + 1])
::method n_get_Item; use strict arg lib, v, sig; n = v[1]; if sig~paramTypes[1] = "string" then n = self~n_getOrdinal(lib, v, sig); return self~cell(lib, n)
::method n_getValue; use strict arg lib, v, sig; return self~cell(lib, v[1])
::method n_isDBNull; use strict arg lib, v, sig; x = self~cell(lib, v[1]); if x~isA(.AdNetValue) then return x~netType = "System.DBNull"; return 0
/* GetInt32 and its like: the type must be that of the column. No conversion */
::method typed private
  use strict arg lib, n, type, shown
  x = self~cell(lib, n); is = "System.String"
  if x~isA(.AdNetValue) then is = x~netType; else if x~isA(.AdNetBox) then is = cilRuntimeName(x~type)
  if is = "System.DBNull" then lib~throw("System.Data.SqlTypes.SqlNullValueException", "Data is Null. This method or property cannot be called on Null values.")
  if is <> shown then lib~throw("System.InvalidCastException", "Unable to cast object of type '"is"' to type '"shown"'.")
  if x~isA(.AdNetBox) then return x~value; return x
::method n_getString; use strict arg lib, v, sig; return self~typed(lib, v[1], "string", "System.String")
::method n_getInt32; use strict arg lib, v, sig; return self~typed(lib, v[1], "int32", "System.Int32")
::method n_getInt64; use strict arg lib, v, sig; return self~typed(lib, v[1], "int64", "System.Int64")
::method n_getInt16; use strict arg lib, v, sig; return self~typed(lib, v[1], "int16", "System.Int16")
::method n_getByte; use strict arg lib, v, sig; return self~typed(lib, v[1], "uint8", "System.Byte")
::method n_getBoolean; use strict arg lib, v, sig; return self~typed(lib, v[1], "bool", "System.Boolean")
::method n_getDouble; use strict arg lib, v, sig; return self~typed(lib, v[1], "float64", "System.Double")
/* a value of the server as an object of .NET */
::method valueOf class
  use strict arg c, x
  if x == .nil then return .AdNetValue~new("System.DBNull", "")
  t = c~type
  select
    when wordpos(t, "INT SMALLINT TINYINT BIGINT BIT FLOAT") > 0 then return .AdNetBox~new(x, word("int32 int16 uint8 int64 bool float64", wordpos(t, "INT SMALLINT TINYINT BIGINT BIT FLOAT")))
    when t = "DECIMAL" | t = "MONEY" then return .AdNetValue~new("System.Decimal", x)
    when t = "UNIQUEIDENTIFIER" then return .AdNetValue~new("System.Guid", x~lower)
    when wordpos(t, "DATETIME DATETIME2 DATE") > 0 then do; parse var x y "-" m "-" d time "."; if time = "" then time = "00:00:00"; return .AdNetValue~new("System.DateTime", d"/"m"/"y time); end
    when t = "TIME" then call fault "NOT_MODELLED", "a value of TIME (a TimeSpan)", "Cast it to a text in the SELECT."
    otherwise return x~string
  end
