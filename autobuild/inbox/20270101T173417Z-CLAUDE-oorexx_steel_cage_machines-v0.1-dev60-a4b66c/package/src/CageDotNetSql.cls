/* CageDotNetSql.cls -- for a drawing of a cage:   uses CageDotNetSql.cls   (v0.1-dev52; objects in PowerShell: v0.1-dev57)
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-31, lane steel-cage-machines.
 * A compiled program for .NET on a virtual Windows opens a SqlConnection to a SQL Server lookalike on another machine of the
 * cage. The classes that the program sees (SqlConnection, SqlCommand, SqlDataReader ...) are those of lane rexxmas-dotnet
 * (CilSqlClient, oorexx_asm_machine_dotnet v0.1-dev19), unchanged. The way to the server is the one that sqlcmd of this package
 * takes: CageTdsClient, over the card of the machine, the switch and the router. A cut cable cuts it.
 * The join is the method connectionFor(spec) of dev19 (ruling REQ-00018099 of lane clarify).
 *
 * Put the line after "uses CageMsSqlServer.cls". Every "windows" and "mssql" machine that is drawn after it gets the door below.
 * The machines of lane virtual-ad (adpc, dc) are not touched: they keep the door that AdDotNet.cls makes the standard, in
 * whatever order the two "uses" lines stand. A machine of this package that joins a domain uses that standard door from then
 * on, and this one again when it has left (asked by lane clarify, REQ-00018251). The door asks at every start of a program.
 * On REXX_PATH: src of oorexx_asm_machine_dotnet (v0.1-dev30 or later), of oorexx_asm_machine and of mssqlshim.
 */
.CageLinuxPC~installers~append(.CageDotNetTools)
::requires "CageMachines.cls"
::requires "CageMsSql.cls"
::requires "SteelCageDotNet.cls"
::requires "DotNetSession.cls"

::class CageDotNetTools public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-31"
::method install class
  use strict arg machine
  if machine~kind \== "windows" then return
  machine~world~programs = .CageDotNetDoor~new(machine)
  machine~world~objects = .CageNetObjects~new(.CageSqlServers~new(machine))

::class CageDotNetDoor public subclass WinDotNetDoor
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-31"
::method init
  use strict arg machine
  self~init:super
  self~sqlServers = .CageSqlServers~new(machine)
::method run
  use strict arg shell, full, node, words
  other = .WinProgramDoor~standard
  if other \== .WinProgramDoor, self~class~inDomain(shell) then return other~new~run(shell, full, node, words)
  lines = self~run:super(shell, full, node, words)
  self~sqlServers~endAll                                  /* a program that has ended holds no connection */
  return lines
/* a machine that has joined a domain of oorexx_virtual_ad holds the key of its computer account */
::method inDomain class
  use strict arg shell
  module = shell~moduleFor("get-aduser")
  if module == .nil then return .false
  if \module~hasMethod("client") then return .false
  client = module~client
  if client == .nil then return .false
  if \client~hasMethod("machineKey") then return .false
  return client~machineKey \== ""

/* the servers that a program on this machine can reach: whatever answers on the network */
::class CageSqlServers public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-31"
::method init
  expose machine given
  use strict arg machine
  given = .array~new
::method endAll
  expose given
  do c over given; c~close; end
  given = .array~new
::method connectionFor
  expose machine given
  use strict arg spec
  if spec["windows"] == .true then call fault "NOT_MODELLED", "a login by the Windows account (Integrated Security)", "Ganger, the lookalike, has no such login. Give User ID."
  if spec["server"]~pos("\") > 0 then call fault "NOT_MODELLED", "a named instance (" || spec["server"] || ")", "Give the machine's name, or name,port."
  c = .CageSqlConnection~new(machine, spec); given~append(c)
  return c
::method houseFor                        /* there is no database in the process of the program */
  use strict arg server
  return .nil

/* one connection: open, query, execute, begin, commit, rollback, close. Each gives the reply of TdsClient; .nil: the line broke. */
::class CageSqlConnection public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-31"
::method init
  expose machine spec client
  use strict arg machine, spec
  client = .nil

::method open
  expose machine spec client
  target = spec["server"]; port = 1433; tcp = target~pos(",") > 0 | target~caselessAbbrev("tcp:")
  if target~caselessAbbrev("tcp:") then target = target~substr(5)
  if target~pos(",") > 0 then parse var target target "," port
  target = target~strip; port = port~strip
  if target == "." | target~caselessEquals("(local)") then target = "localhost"
  if \port~datatype("W") then call fault "NOT_MODELLED", "the port" port, "Give a number."
  client = .CageTdsClient~new(machine)
  why = client~connect(target, port)
  if why \== "" then do
    client = .nil
    select case why
      when "refused" then do; n = 10061; m = "No connection could be made because the target machine actively refused it."; end
      when "timeout" then do; n = 10060; m = "A connection attempt failed because the connected party did not properly respond after a period of time, or established connection failed because connected host has failed to respond."; end
      otherwise do; n = 11001; m = "No such host is known."; end
    end
    p = "TCP Provider, error: 0 -"
    /* without a port the client of Windows tries named pipes last, and tells of that. From general knowledge, not measured. */
    if \tcp then do; n = 53; p = "Named Pipes Provider, error: 40 -"; m = "Could not open a connection to SQL Server"; end
    return .CageSqlRefusal~new(n, 20, 0, "A network-related or instance-specific error occurred while establishing a connection to SQL Server. The server was not found or was not accessible. Verify that the instance name is correct and that SQL Server is configured to allow remote connections. (provider:" p m || ")")
  end
  /* the server says in its first answer that it has no encryption; a client that insists goes away again */
  if spec["encrypt"] == .true then do
    client~close; client = .nil
    return .CageSqlRefusal~new(20, 20, 0, "The instance of SQL Server you attempted to connect to does not support encryption.")
  end
  password = spec["password"]; if password == .nil then password = ""      /* handed on to the lookalike; written nowhere */
  database = spec["database"]; if database == .nil then database = ""
  r = self~talk("login", .array~of(spec["user"], password, database, ".Net SqlClient Data Provider"))
  if r \== .nil then if \r~ok then do; client~close; client = .nil; end
  return r

::method query
  use strict arg text
  return self~talk("query", .array~of(text))
::method execute
  use strict arg text, parameters
  return self~talk("execute", .array~of(text, parameters))
::method begin
  return self~talk("begin", .array~new)
::method commit
  return self~talk("commit", .array~new)
::method rollback
  return self~talk("rollback", .array~new)

::method close
  expose client
  if client \== .nil then client~close
  client = .nil

/* Only what TdsClient says about its line counts as a broken line. Any other fault is a fault and is passed on. */
::method talk
  expose client
  use strict arg what, arguments
  if client == .nil then return .nil
  signal on syntax name lineLost
  r = client~sendWith(what, arguments)
  /* CilSqlClient asks a Directory for "line", and TdsClient wrote it as LINE (told to lane rexxmas-dotnet) */
  do e over r~errors; if e~isA(.Directory) then e["line"] = e~line; end
  return r
lineLost:
  if condition("O")~message~pos("TdsClient:") = 0 then raise propagate
  client~close; client = .nil
  return .nil

/* an answer that holds one error and nothing else */
::class CageSqlRefusal public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-31"
::attribute number get
::attribute severity get
::attribute state get
::attribute message get
::attribute line get          /* 0: no line of a text is to blame */
::method init
  expose number severity state message line
  use strict arg number, severity, state, message; line = 0
::method ok; return .false
::method database; return ""
::method results; return .array~new
::method counts; return .array~new
::method errors; return .array~of(self)

/* New-Object System.Data.SqlClient.SqlConnection in the virtual PowerShell (since v0.1-dev57). The objects are those of
 * DotNetSession (oorexx_asm_machine_dotnet, lane rexxmas-dotnet), one session for one machine; this class only hands values from
 * one side to the other. What PowerShell makes of them was compared with PowerShell 7.4.6 and the real System.Data.SqlClient
 * against mssqlshim v0.1-dev17 (tests/cage/files/dotnetsql/session.ps1). */
::class CageNetObjects public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::method init
  expose servers session tables
  use strict arg servers
  session = .nil; tables = .directory~new       /* the number of a Rows collection -> its DataTable */
::method session private
  expose servers session
  if session == .nil then session = .DotNetSession~new(servers)
  return session

::method knows
  use strict arg typeName
  t = typeName~strip~lower; if t~left(7) == "system." then t = t~substr(8)
  do space over .array~of("data.sqlclient.", "microsoft.data.sqlclient.")
    if t~abbrev(space) then return wordpos(t~substr(space~length + 1), "sqlconnection sqlcommand sqlparameter sqldataadapter") > 0
  end
  return wordpos(t, "data.datatable data.dataset") > 0

::method make
  use strict arg shell, typeName, args
  given = self~allOut(shell, args)
  pair = self~session~try(typeName~strip, ".ctor", given)
  if pair[2] \== .nil then self~wrong(shell, pair[2], ".ctor", args~items)
  return self~in(shell, pair[1])

/* [DBNull]::Value and the kinds of a parameter; .nil: not one of these */
::method fixed
  use strict arg shell, type, name, args
  if args \== .nil then return .nil
  t = type~lower; if t~left(7) == "system." then t = t~substr(8)
  if t == "dbnull", name~lower == "value" then return .PsForeign~new(self, self~session~dbNull, "dbnull")
  if t == "data.sqldbtype" then do
    all = "BigInt Binary Bit Char DateTime Decimal Float Image Int Money NChar NText NVarChar Real UniqueIdentifier SmallDateTime SmallInt SmallMoney Text Timestamp TinyInt VarBinary VarChar Variant Xml Udt Structured Date Time DateTime2 DateTimeOffset"
    k = all~caselessWordPos(name); if k > 0 then return all~word(k)
  end
  return .nil

::method get
  expose tables
  use strict arg shell, o, name
  thing = o~thing
  if thing~isA(.DotNetNull) then shell~nm("the property" name "of DBNull")
  if thing~isA(.DotNetError) then do
    if name~caselessEquals("Message") then return thing~message
    thing = thing~object
  end
  if thing~type == "System.Data.DataRow", \self~ofRow(name) then do      /* PowerShell shows the columns of a row as its properties */
    pair = self~session~try(thing, "get_Item", .array~of(name))
    if pair[2] == .nil then return self~in(shell, pair[1])
    if pair[2]~isA(.DotNetError) then return .PsNull
    self~refuse(shell, pair[2])
  end
  pair = self~session~try(thing, "get_" || name)
  if pair[2] \== .nil then do
    if pair[2]~isA(.DotNetError) then shell~nm("the property" name "of" thing~type "when reading it fails")
    self~refuse(shell, pair[2])
  end
  if name~caselessEquals("Rows"), thing~type == "System.Data.DataTable" then tables[pair[1]~number] = thing
  return self~in(shell, pair[1])
::method ofRow private
  use strict arg name
  return "RowState ItemArray Table HasErrors RowError"~caselessWordPos(name) > 0

::method put
  use strict arg shell, o, name, value
  thing = o~thing
  if \thing~isA(.DotNetObject) then shell~perr("The property '" || name || "' cannot be found on this object. Verify that the property exists and can be set.")
  short = thing~type~substr(thing~type~lastPos(".") + 1)
  fixed = .directory~of(.array~of("SqlConnection", "State Database DataSource ServerVersion ConnectionTimeout"), .array~of("SqlCommand", "Parameters"), -
                        .array~of("SqlDataReader", "FieldCount HasRows IsClosed RecordsAffected"), .array~of("DataTable", "Rows Columns"))
  list = fixed~at(short); if list == .nil then list = ""
  k = list~caselessWordPos(name)
  if k > 0 then shell~perr("'" || list~word(k) || "' is a ReadOnly property.")
  if short == "DataRow", \self~ofRow(name) then pair = self~session~try(thing, "set_Item", .array~of(name, self~out(shell, value)))
  else pair = self~session~try(thing, "set_" || name, .array~of(self~out(shell, value)))
  if pair[2] \== .nil then do
    if \pair[2]~isA(.DotNetError) then self~refuse(shell, pair[2])
    shell~foreignError('Exception setting "' || name || '": "' || pair[2]~message || '"', .PsForeign~new(self, pair[2], "exception"))
  end

::method call
  use strict arg shell, o, name, args
  if \o~thing~isA(.DotNetObject) then shell~nm("the method" name "of" self~text(shell, o))
  pair = self~session~try(o~thing, name, self~allOut(shell, args))
  if pair[2] \== .nil then self~wrong(shell, pair[2], name, args~items)
  return self~in(shell, pair[1])

::method item
  expose tables
  use strict arg shell, o, index
  if \o~thing~isA(.DotNetObject) then shell~perr("Unable to index into an object of type" self~text(shell, o) || ".")
  pair = self~session~try(o~thing, "get_Item", .array~of(self~out(shell, index)))
  if pair[2] \== .nil then do
    if pair[2]~isA(.DotNetError) then shell~nm("the index" shell~str(index) "of" o~thing~type "when nothing is there")
    self~refuse(shell, pair[2])
  end
  return self~in(shell, pair[1], tables~at(o~thing~number))
::method putItem
  use strict arg shell, o, index, value
  if \o~thing~isA(.DotNetObject) then shell~perr("Unable to index into an object of type" self~text(shell, o) || ".")
  pair = self~session~try(o~thing, "set_Item", .array~of(self~out(shell, index), self~out(shell, value)))
  if pair[2] \== .nil then self~wrong(shell, pair[2], "set_Item", 2)

/* a collection, and a DataTable with its rows, goes into a pipe and into foreach in its parts */
::method each
  expose tables
  use strict arg shell, o
  thing = o~thing; if \thing~isA(.DotNetObject) then return .nil
  short = thing~type~substr(thing~type~lastPos(".") + 1)
  if short == "SqlDataReader" then shell~nm("a SqlDataReader in a pipe or in foreach")
  table = tables~at(thing~number)
  if short == "DataTable" then do; table = thing; thing = self~session~try(thing, "get_Rows")[1]; end
  else if wordpos(short, "DataRowCollection DataColumnCollection DataTableCollection SqlErrorCollection SqlParameterCollection") = 0 then return .nil
  list = .array~new; n = thing~get("Count")~value
  do k = 0 to n - 1; list~append(self~in(shell, thing~item(k), table)); end
  return list

::method text
  use strict arg shell, o
  thing = o~thing
  if thing~isA(.DotNetNull) then return ""
  if thing~isA(.DotNetError) then return thing~message
  short = thing~type~substr(thing~type~lastPos(".") + 1)
  if wordpos(short, "DataTable SqlParameter DataColumn SqlError") > 0 then return thing~call("ToString")~text
  return thing~type
::method same
  use strict arg a, b
  if a~thing~isA(.DotNetNull) | b~thing~isA(.DotNetNull) then return a~thing~isA(.DotNetNull) & b~thing~isA(.DotNetNull)
  if a~thing~isA(.DotNetObject) & b~thing~isA(.DotNetObject) then return a~thing~number = b~thing~number
  return a~thing == b~thing
/* is the error of this type? by its full name, with System. or without */
::method isNamed
  use strict arg o, typeName
  t = o~thing~type~lower; w = typeName~lower
  return t == w | t == "system." || w

/* --- what goes wrong */
::method wrong private
  use strict arg shell, error, name, n
  if \error~isA(.DotNetError) then self~refuse(shell, error)
  shell~foreignError('Exception calling "' || name || '" with "' || n || '" argument(s): "' || error~message || '"', .PsForeign~new(self, error, "exception"))
::method refuse private                /* an AsmFault: the words of the other package, said as a refusal of this shell */
  use strict arg shell, fault
  raise syntax 93.900 array("virtual PowerShell: .NET:" fault~string "(not modelled)")

/* --- values: from PowerShell to .NET */
::method allOut private
  use strict arg shell, args
  list = .array~new
  do k = 1 to args~items; list[k] = self~out(shell, args[k]); end
  return list
::method out private
  use strict arg shell, v
  s = self~session
  select case psKind(v)
    when "str" then return s~value("string", v)
    when "null" then return .nil
    when "bool" then return s~value("bool", v == .PsTrue)
    when "num" then do
      numeric digits 30
      if v~shown \== "" then return s~value("decimal", v~shown)
      if v~dbl then return s~value("double", v~v)
      if v~v >= -2147483648 & v~v <= 2147483647 then return s~value("int", v~v)
      return s~value("long", v~v)
    end
    when "obj" then do
      if v~isA(.PsForeign) then if v~door == self then return v~thing
      if v~isA(.PsDate) then do
        part = ((v~exact - v~seconds) * 10000000)~trunc; t = v~format("yyyy-MM-ddTHH:mm:ss"~changeStr("T", "'T'"))
        if part > 0 then t = t || "." || part~right(7, "0")
        return s~value("datetime", t)
      end
    end
    otherwise nop
  end
  shell~nm("a value of the kind" psKind(v) "for a .NET object")

/* --- and from .NET to PowerShell */
::method in private
  use strict arg shell, x, table = .nil
  select
    when x == .nil then return .PsNull
    when x~isA(.DotNetNull) then return .PsForeign~new(self, x, "dbnull")
    when x~isA(.Array) then do
      list = .array~new; do y over x; list~append(self~in(shell, y)); end
      return list
    end
    when x~isA(.DotNetObject) then do
      if x~type \== "System.Data.DataRow" then return .PsForeign~new(self, x, x~type)
      /* a row shows its columns: for the table on the console, and for cmdlets that go over the properties. Of a row whose
         table is not known here the names are not known either; such a row has no display. */
      if table == .nil then return .PsForeign~new(self, x, x~type)
      row = .PsForeign~new(self, x, "custom"); columns = table~get("Columns"); n = columns~get("Count")~value
      do k = 0 to n - 1; row~set(columns~item(k)~get("ColumnName")~value, self~in(shell, x~item(k))); end
      return row
    end
    otherwise nop
  end
  type = x~type
  select case type
    when "string" then return x~value
    when "int32", "int64", "int16", "uint8" then return .PsN~new(x~value)
    when "bool" then return psB(x~truth)
    when "float64" then return .PsN~new(x~value, .true)
    when "System.Decimal" then return .PsN~new(x~value, .false, x~text)
    when "System.DateTime" then do
      parse value x~value with y "-" m "-" d "T" h ":" mi ":" sec "." part
      date = .PsDate~of(y, m, d, h, mi, sec)
      part = part~left(7, "0")
      if part~datatype("W") then if part > 0 then date = .PsDate~new(date~seconds + part / 10000000)
      return date
    end
    when "System.Data.ConnectionState", "System.Data.SqlDbType", "System.Data.CommandType", "System.Data.IsolationLevel", "System.Data.DataRowState" then return x~text
    otherwise shell~nm("a .NET value of the type" type)
  end
