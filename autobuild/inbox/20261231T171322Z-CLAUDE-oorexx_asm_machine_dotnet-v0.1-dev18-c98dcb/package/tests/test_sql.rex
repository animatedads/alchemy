/* test_sql.rex - SqlClient on the chip (dev16), against oorexx_mssqlshim in the same process.
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).
 * csharp25.dll was compiled by the C# compiler against System.Data.SqlClient 4.6.1.6; csharp25.expected is what it
 * printed on .NET 8.0.34 against mssqlshim 0.1-dev11 over TDS.  Needs mssqlshim and what it needs on REXX_PATH. */
.local~passed=0; .local~failed=0
here=.context~package~name; here=here~left(here~lastPos("/"))
dir=here"assemblies/"
s=.stream~new(dir"csharp25.dll"); bytes=s~charin(1,s~chars); s~close
s=.stream~new(dir"csharp25.expected"); want=s~charin(1,s~chars); s~close
login="Server=local;Database=master;User Id=sa;"
args=.array~of(login)
last="Unhandled exception. System.InvalidOperationException: ExecuteNonQuery requires an open and available Connection. The connection's current state is closed."

servers=.Servers~new
r=.DotNetMachines~runProgram(bytes,args,"",5000000,"csharp25.dll",.nil,.nil,servers)
call ok "csharp25.dll: the real client's lines, one for one", r["output"]==want
call ok "and it ends as the real one did: the exception of the last statement", r["stderr"]==last

r=.DotNetMachines~runProgram(bytes,args,"",5000000,"csharp25.dll")
call ok "without a database house it is refused by name", r["status"]=="REFUSED" & r["fault"]~code=="NOT_MODELLED" & r["fault"]~string~pos("there is no database server here")>0
r=.DotNetMachines~runProgram(bytes,args,"",5000000,"csharp25.dll",.nil,.nil,.NoServers~new)
call ok "a server name the host has no house for is refused by name", r["status"]=="REFUSED" & r["fault"]~string~pos('opening a connection to "local"')>0
r=.DotNetMachines~runProgram(bytes,.array~of("Server=local;Flavour=odd"),"",5000000,"csharp25.dll",.nil,.nil,servers)
call ok "a keyword of the connection string that is not read is refused by name", r["status"]=="REFUSED" & r["fault"]~string~pos('keyword "flavour"')>0

/* A step back does not run the same SQL twice.  Run to the end, back over everything, run again. */
servers=.Servers~new
m=.DotNetMachines~image(bytes,"",100000,"csharp25.dll",args)
m~environment~sqlServers=servers
atStart=m~cpu~heap~count                     /* the arguments of Main are there before the first step */
m~run(100000)
first=m~environment~output; steps=m~steps
counted=count(servers)
do while m~steps>0; if \m~back then leave; end
call ok steps "steps back: nothing printed, the heap as at the start", m~steps=0 & m~environment~output=="" & m~cpu~heap~count=atStart
m~run(100000)
call ok "run again: the same lines", m~environment~output==first & first==want
call ok "and the table has the rows it had, none twice", counted=4 & count(servers)=4

/* csharp26: a reader left open over Close, two column names that differ only in case */
s=.stream~new(dir"csharp26.dll"); bytes=s~charin(1,s~chars); s~close
s=.stream~new(dir"csharp26.expected"); want=s~charin(1,s~chars); s~close
r=.DotNetMachines~runProgram(bytes,.array~of("Server=local;Database=master;"),"",5000000,"csharp26.dll",.nil,.nil,.Servers~new)
call ok "csharp26.dll: the real client's lines", r["output"]==want & r["status"]=="RETURNED"

/* csharp27 (dev17): Add with a SqlDbType, NextResult, client transactions */
s=.stream~new(dir"csharp27.dll"); bytes=s~charin(1,s~chars); s~close
s=.stream~new(dir"csharp27.expected"); want=s~charin(1,s~chars); s~close
r=.DotNetMachines~runProgram(bytes,.array~of("Server=local;Database=master;"),"",5000000,"csharp27.dll",.nil,.nil,.Servers~new)
call ok "csharp27.dll: parameters with a type, NextResult and transactions print the real client's lines", r["output"]==want & r["status"]=="RETURNED"

/* csharp28 and csharp29 (dev18): Guid, the provider's assembly, column types, parameters made with new */
do pair over .array~of(.array~of("csharp28","Guid, the assembly of the provider and the column types"),.array~of("csharp29","parameters made with new, added to a command"))
  s=.stream~new(dir||pair[1]".dll"); bytes=s~charin(1,s~chars); s~close
  s=.stream~new(dir||pair[1]".expected"); want=s~charin(1,s~chars); s~close
  r=.DotNetMachines~runProgram(bytes,.array~of("Server=local;Database=master;"),"",5000000,pair[1]".dll",.nil,.nil,.Servers~new)
  call ok pair[1]".dll:" pair[2]" print the real client's lines", r["output"]==want & r["status"]=="RETURNED"
end

say "test_sql:" .passed "pass," .failed "fail"
exit (.failed>0)

count: procedure
  use arg servers
  s=.TSqlSession~new(servers~houseFor("local"),"sa","Slice")
  a=s~run("SELECT COUNT(*) FROM O")
  s~close
  return a[1]~rows[1][1]
ok: procedure
  use arg what,condition
  if condition then do; .local~passed=.passed+1; say "  pass " what; end
  else do; .local~failed=.failed+1; say "  FAIL " what; end
  return

::requires "DotNetMachines.cls"
::requires "TSqlDialect.cls"
::class Servers
::method init
  expose house
  root=.File~temporaryPath~absolutePath"/cilsql."random(1,999999999)"."time("F")
  call sysMkDir root
  house=.TSqlHouse~new(root)
::method houseFor
  expose house
  return house
::class NoServers
::method houseFor
  return .nil
