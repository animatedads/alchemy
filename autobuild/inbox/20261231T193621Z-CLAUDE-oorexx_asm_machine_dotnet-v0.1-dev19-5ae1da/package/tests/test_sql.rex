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
call ok "a keyword no client has is the client's ArgumentException", (r["output"]||r["stderr"])~pos("Keyword not supported: 'flavour'.")>0
r=.DotNetMachines~runProgram(bytes,.array~of("Server=local;Failover Partner=x"),"",5000000,"csharp25.dll",.nil,.nil,servers)
call ok "a keyword the client has and we do not read is refused by name", r["status"]=="REFUSED" & r["fault"]~string~pos('keyword "failover partner"')>0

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
do pair over .array~of(.array~of("csharp28","Guid, the assembly of the provider and the column types"),.array~of("csharp29","parameters made with new, added to a command"), .array~of("csharp30","16 connection strings, taken and refused"))
  s=.stream~new(dir||pair[1]".dll"); bytes=s~charin(1,s~chars); s~close
  s=.stream~new(dir||pair[1]".expected"); want=s~charin(1,s~chars); s~close
  r=.DotNetMachines~runProgram(bytes,.array~of("Server=local;Database=master;"),"",5000000,pair[1]".dll",.nil,.nil,.Servers~new)
  call ok pair[1]".dll:" pair[2]" print the real client's lines", r["output"]==want & r["status"]=="RETURNED"
end

/* dev19: the same programs over a connection of the machine's own (the seam agreed with lane virtual-ad).  The
   connection here puts a session of mssqlshim in the shape of an answer of AdSqlLink~ask. */
do name over .array~of("csharp26","csharp29","csharp31")
  s=.stream~new(dir||name".dll"); bytes=s~charin(1,s~chars); s~close
  s=.stream~new(dir||name".expected"); want=s~charin(1,s~chars); s~close
  machine=.Machine~new
  r=.DotNetMachines~runProgram(bytes,.array~of("Server=local;Database=master;"),"",5000000,name".dll",.nil,.nil,machine)
  call ok name".dll over a connection of the machine prints the same lines", r["output"]==want & machine~asked>0
end
call ok "the types sent over a connection for a long, a short, a bool and a decimal", machine~types="BIGINT INT BIT DECIMAL"
machine=.Machine~new
s=.stream~new(dir"csharp27.dll"); bytes=s~charin(1,s~chars); s~close
r=.DotNetMachines~runProgram(bytes,.array~of("Server=local;Database=master;"),"",5000000,"csharp27.dll",.nil,.nil,machine)
call ok "over a connection, a date parameter is refused by name", r["status"]=="REFUSED" & r["fault"]~string~pos("over a network connection")>0
s=.stream~new(dir"csharp26.dll"); bytes=s~charin(1,s~chars); s~close
machine=.Machine~new; machine~broken=.true
r=.DotNetMachines~runProgram(bytes,.array~of("Server=local;Database=master;"),"",5000000,"csharp26.dll",.nil,.nil,machine)
call ok "a line that breaks is SqlException 10054 in the program", (r["output"]||r["stderr"])~pos("transport-level error")>0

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
::class Machine
::attribute asked
::attribute broken
::attribute types
::method init
  expose house
  self~asked=0; self~broken=.false; self~types=""
  root=.File~temporaryPath~absolutePath"/cilwire."random(1,999999999)"."time("F")
  call sysMkDir root
  house=.TSqlHouse~new(root)
::method houseFor
  return .nil
::method connectionFor
  expose house
  use arg spec
  return .Wire~new(self,house,spec)
::class Wire
::method init
  expose machine house spec session
  use arg machine,house,spec
::method open
  expose machine house spec session
  session=.TSqlSession~new(house,"sa",spec["database"])
  return .Reply~new(.array~new,.array~new,.array~new,spec["database"])
::method query
  use arg text
  return self~said(text,.nil)
::method execute
  expose machine
  use arg text,list
  if list~items=4 then do; t=""; do p over list; t=t p[2]; end; machine~types=t~strip; end
  parameters=.directory~new
  do p over list
    parameters[p[1]]=.TSqlTyped~new(p[3],p[2]=="NVARCHAR" | p[3]==.nil)
  end
  return self~said(text,parameters)
::method begin
  return self~said("BEGIN TRANSACTION",.nil)
::method commit
  return self~said("COMMIT TRANSACTION",.nil)
::method rollback
  return self~said("ROLLBACK TRANSACTION",.nil)
::method close
  expose session
  session~close
::method said private
  expose machine session
  use arg text,parameters
  machine~asked=machine~asked+1
  if machine~broken then return .nil
  if parameters==.nil then answers=session~run(text)
  else answers=session~run(text,parameters)
  tables=.array~new; counts=.array~new; errors=.array~new
  do a over answers
    select
      when a~kind=="ROWS" then do
        t=.directory~new; t["columns"]=a~columns; t["rows"]=a~rows
        tables~append(t); counts~append(a~rows~items)
      end
      when a~kind=="DONE" then if wordpos(a~word,"INSERT UPDATE DELETE")>0 then counts~append(a~count)
      when a~kind=="ERROR" then errors~append(.Said~new(a~fault~number,a~fault~class,a~fault~state,a~fault~message))
      otherwise nop
    end
  end
  return .Reply~new(tables,counts,errors,session~database)
::class Reply
::attribute results get
::attribute counts get
::attribute errors get
::attribute database get
::method init
  expose results counts errors database
  use arg results,counts,errors,database
::method ok
  expose errors
  return errors~items=0
::class Said
::attribute number get
::attribute severity get
::attribute state get
::attribute message get
::method init
  expose number severity state message
  use arg number,severity,state,message
::class NoServers
::method houseFor
  return .nil
