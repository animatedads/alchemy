/* CageDotNetSql.cls -- for a drawing of a cage:   uses CageDotNetSql.cls   (v0.1-dev52)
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
 * On REXX_PATH: src of oorexx_asm_machine_dotnet (dev19 or later), of oorexx_asm_machine and of mssqlshim.
 */
.CageLinuxPC~installers~append(.CageDotNetTools)
::requires "CageMachines.cls"
::requires "CageMsSql.cls"
::requires "SteelCageDotNet.cls"

::class CageDotNetTools public
::constant module_version "0.1-dev56"
::constant module_lastChanged "2026-12-31"
::method install class
  use strict arg machine
  if machine~kind == "windows" then machine~world~programs = .CageDotNetDoor~new(machine)

::class CageDotNetDoor public subclass WinDotNetDoor
::constant module_version "0.1-dev56"
::constant module_lastChanged "2026-12-31"
::method init
  use strict arg machine
  self~init:super
  self~sqlServers = .CageSqlServers~new(machine)
::method run
  use strict arg shell, full, node, words
  other = .WinProgramDoor~standard
  if other \== .WinProgramDoor, self~class~inDomain(shell) then return other~new~run(shell, full, node, words)
  return self~run:super(shell, full, node, words)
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
::constant module_version "0.1-dev56"
::constant module_lastChanged "2026-12-31"
::method init
  expose machine
  use strict arg machine
::method connectionFor
  expose machine
  use strict arg spec
  if spec["windows"] == .true then call fault "NOT_MODELLED", "a login by the Windows account (Integrated Security)", "Ganger, the lookalike, has no such login. Give User ID."
  if spec["server"]~pos("\") > 0 then call fault "NOT_MODELLED", "a named instance (" || spec["server"] || ")", "Give the machine's name, or name,port."
  return .CageSqlConnection~new(machine, spec)
::method houseFor                        /* there is no database in the process of the program */
  use strict arg server
  return .nil

/* one connection: open, query, execute, begin, commit, rollback, close. Each gives the reply of TdsClient; .nil: the line broke. */
::class CageSqlConnection public
::constant module_version "0.1-dev56"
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
  return r
lineLost:
  if condition("O")~message~pos("TdsClient:") = 0 then raise propagate
  client~close; client = .nil
  return .nil

/* an answer that holds one error and nothing else */
::class CageSqlRefusal public
::constant module_version "0.1-dev56"
::constant module_lastChanged "2026-12-31"
::attribute number get
::attribute severity get
::attribute state get
::attribute message get
::method init
  expose number severity state message
  use strict arg number, severity, state, message
::method ok; return .false
::method database; return ""
::method results; return .array~new
::method counts; return .array~new
::method errors; return .array~of(self)
