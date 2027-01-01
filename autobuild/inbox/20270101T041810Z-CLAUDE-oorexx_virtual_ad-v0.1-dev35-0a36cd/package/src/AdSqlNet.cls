/* AdSqlNet.cls - .NET programs that open a SQL Server of the domain.
   System.Data.SqlClient and Microsoft.Data.SqlClient themselves are in the
   package of the .NET processor (CilSqlClient, lane rexxmas-dotnet: Claude
   (Sonnet 5.6) and Claude (Opus 5.6)). Here is what only a domain has: the
   line to the server over the virtual network, and whose login it is. With
   Integrated Security that is whoever sits at the machine.
   Architecture: Tom Dyer ("an ms SQL server lookalike mode for .net apps").
   Code: Claude (Opus 5.6), 1 Jan 2027. Until 0.1-dev30 this file had classes
   for SqlClient of its own; lane clarify ruled that one set is enough.
     uses      AdSqlNet.cls
     sqlserver SQL1 ...
     HQPC: C:\tools\pay.exe "Server=SQL1;Database=Payroll;Integrated Security=true" ann */
.AdNetLibrary~servers = .AdSqlHosts
::requires "AdDotNet.cls"
::requires "AdSql.cls"
::options digits 45

/* What the processor asks for a way to a server. One for each program */
::class AdSqlHosts public
::constant module_version "0.1-dev35"
::constant module_lastChanged "2027-01-01"
::method init; expose library; use strict arg library
/* spec: server database user password windows encrypt timeout provider */
::method connectionFor
  expose library
  use strict arg spec
  if library~client == .nil then call fault "NOT_MODELLED", "SqlConnection on a machine that is in no domain", "The machines of a domain have it."
  c = .AdSqlWire~new(library~client, spec); library~left~append(c); return c
/* a database without a network there is not */
::method houseFor; use strict arg server; return .nil

/* One connection: answers have ok, database, results, counts and errors; .nil
   means that the line broke */
::class AdSqlWire public
::constant module_version "0.1-dev35"
::constant module_lastChanged "2027-01-01"
::constant NOTHERE "A network-related or instance-specific error occurred while establishing a connection to SQL Server. The server was not found or was not accessible. Verify that the instance name is correct and that SQL Server is configured to allow remote connections."
::method init; expose client spec link; use strict arg client, spec; link = .nil
::method open
  expose client spec link
  self~close; user = spec["user"]; if spec["windows"] then user = ""
  if spec["encrypt"] then return self~refused(20, "The instance of SQL Server you attempted to connect to does not support encryption.")
  if \spec["windows"], user = "" then return self~refused(18456, "Login failed for user ''.", 14, 1)
  l = .AdSqlLink~new(client)
  if l~open(spec["server"], spec["database"], user, spec["password"]) then do; link = l; return .AdSqlAnswer~new(.array~new, l~database); end
  if l~refusals~items > 0 then return .AdSqlAnswer~new(l~refusals)
  e = l~error; m = e[1]
  if e[e~items]~abbrev("Cannot generate") then return self~refused(-2146893022, "The target principal name is incorrect.  Cannot generate SSPI context.")
  select                                            /* the number, and the part of the client that says it */
    when m~pos("Locating") > 0 then return self~refused(-1, self~NOTHERE "(provider: SQL Network Interfaces, error: 26 - Error Locating Server/Instance Specified)")
    when m~pos("Could not open") > 0 then do; n = 53; p = "Named Pipes Provider, error: 40 -"; end
    when m~pos("refused") > 0 then do; n = 10061; p = "TCP Provider, error: 0 -"; end
    otherwise n = 10060; p = "TCP Provider, error: 0 -"
  end
  return self~refused(n, self~NOTHERE "(provider:" p m~substr(m~pos(": ") + 2)~changeStr(" [53]", "")~strip("T", ".")")")
::method refused private
  use strict arg number, message, severity = 20, state = 0
  e = .directory~new; e~number = number; e~message = message; e~severity = severity; e~state = state
  return .AdSqlAnswer~new(.array~of(e))
::method query; use strict arg text; return self~ask("QUERY", text)
::method execute; use strict arg text, parameters; return self~ask("EXECUTE", text, parameters)
::method begin; return self~ask("BEGIN")
::method commit; return self~ask("COMMIT")
::method rollback; return self~ask("ROLLBACK")
::method ask private
  expose link
  if link == .nil then return .nil
  r = link~sendWith("ASK", arg(1, "A")); if r == .nil then link = .nil
  return r
/* the server takes back what was not committed when the line ends */
::method close; expose link; if link \== .nil then link~close; link = .nil

/* the answer to open */
::class AdSqlAnswer public
::constant module_version "0.1-dev35"
::constant module_lastChanged "2027-01-01"
::attribute errors get
::attribute database get
::attribute results get
::attribute counts get
::method init; expose errors database results counts; use strict arg errors, database = ""; results = .array~new; counts = .array~new
::method ok; expose errors; return errors~items = 0
