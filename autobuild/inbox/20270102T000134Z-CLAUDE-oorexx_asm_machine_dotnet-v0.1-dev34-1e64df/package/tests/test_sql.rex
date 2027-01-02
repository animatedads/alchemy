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

/* dev20.  The yardstick is what the real client printed over a Ganger with the same payroll: csharp32 and csharp33 are
   this lane's; vad_probe, vad_sql, vad_pay and vad_raise are the programs of lane virtual-ad (virtual_ad v0.1-dev26). */
cs="Server=127.0.0.1,14530;Connect Timeout=10;User Id=sa;Password=local-test-only;Database=Payroll"
do as over .array~of(8,9,10,11)
  want=slurp("csharp33.expected"); if as=11 then want=slurp("csharp33.net11")
  r=ran("csharp33.dll",.array~of(cs),payroll(.Servers~new),as)
  call ok "csharp33.dll as .NET" as": connection strings without the password, the conversions of 9 SqlDbTypes, errors between tables: the" want~countStr("0A"x) "lines", r["output"]==want
end
want=slurp("csharp32.expected")
r=ran("csharp32.dll",.array~of(cs),payroll(.Servers~new))
call ok "csharp32.dll: commands, parameters by name, closed readers, RecordsAffected, CommandBehavior, Errors, transactions: the" want~countStr("0A"x) "lines", r["output"]==want
want=slurp("csharp32m.expected")
r=ran("csharp32m.dll",.array~of("Encrypt=false;"cs),payroll(.Servers~new))
call ok "csharp32m.dll: the same with Microsoft.Data.SqlClient, whose texts differ in two places", r["output"]==want
/* two lines of the probe are SQL Server's error 8178, which Ganger 0.1-dev11 does not give */
e8178=" SqlException 8178/16/1 The parameterized query '(@a nvarchar(4000))SELECT @a' expects the parameter '@a', which was not supplied."
want=slurp("vad_probe.expected")~changeStr("0A"x"13 ?","0A"x"13"e8178)~changeStr("0A"x"41 ?","0A"x"41"e8178)
lines=slurp("vad_batches.expected")~makeArray
do way over .array~of("in the same process","over a connection of the machine")
  wire=(way\=="in the same process")
  if wire then host=payroll(.Machine~new); else host=payroll(.Servers~new)
  r=ran("vad_probe.dll",.array~of(cs),host)
  call ok "probe.exe of lane virtual-ad" way": 44 answers", r["output"]==want
  if r["output"]\==want then do k=1 to want~makeArray~items; if want~makeArray[k]\==r["output"]~makeArray[k] then do; say "    want" want~makeArray[k]; say "    got " r["output"]~makeArray[k] r["fault"]; leave; end; end
  if wire then host=payroll(.Machine~new); else host=payroll(.Servers~new)
  wrong=""; k=1; n=0
  do while k<=lines~items
    batch=lines[k]~substr(4); expected=""; k=k+1; n=n+1
    do while k<=lines~items
      if lines[k]~left(3)==">> " then leave
      expected=expected||lines[k]||"0A"x; k=k+1
    end
    r=ran("vad_sql.dll",.array~of(cs,batch),host)
    if r["output"]\==expected then wrong=wrong n
  end
  call ok "sql.exe of lane virtual-ad" way":" n "batches" wrong, wrong==""
  a=ran("vad_raise.dll",.array~of("Encrypt=false;"cs,"Finance","10"),host)
  b=ran("vad_raise.dll",.array~of("Encrypt=false;"cs,"Finance","10","99"),host)
  c=ran("vad_pay.dll",.array~of(cs,"ann"),host)
  call ok "raise.exe commits, then rolls back; pay.exe sees the first only," way, a["output"]=="2 changed"||"0A"x||"committed"||"0A"x & b["output"]=="2 changed"||"0A"x||"rolled back: nobody has the number 99"||"0A"x & c["output"]~pos("1 ann 2310.00 11/30/2026 12:00:00")>0
end
r=ran("csharp34.dll",.array~of(cs),payroll(.Servers~new))
call ok "csharp34.dll: RecordsAffected in the middle of an answer is 3 and at its end 4, as the real client says", r["output"]=="3"||"0A"x||"4"||"0A"x
r=ran("csharp34.dll",.array~of(cs),payroll(.Machine~new)); e=ran("csharp34.dll",.array~of(cs,"end"),payroll(.Machine~new))
call ok "over a connection it is refused by name in the middle, and 4 at the end", r["status"]=="REFUSED" & r["fault"]~string~pos("tells RecordsAffected only at the end")>0 & e["output"]=="4"||"0A"x
/* dev21: DataTable and DataSet, SqlDataAdapter, Load, GetSchemaTable, Prepare, stored procedures */
do pair over .array~of("csharp66 MONEY and SMALLMONEY (dev25):","csharp55 30 parameters come back as the types they were declared with (dev24):","csharp35 tables made by hand, filled, loaded and the description of a result:","csharp37 the description of a column of every type Ganger has:","csharp38 Prepare, CommandType, Environment.Version:")
  parse var pair name what; want=slurp(name".expected"); wrong=""
  do as over .array~of(8,9,10,11)
    r=ran(name".dll",.array~of(cs),payroll(.Servers~new),as)
    if r["output"]\==want then wrong=wrong as
  end
  call ok name".dll:" what "the" want~countStr("0A"x) "lines of .NET 8, 9, 10 and 11" wrong, wrong==""
end
r=ran("csharp37.dll",.array~of(cs),payroll(.Machine~new))
call ok "over a connection of the machine the sizes of the columns are refused by name", r["fault"]~string~pos("does not tell the sizes")>0
/* dev22: Task, async and await.  The r at the end of a name: compiled with -optimize+, where a state machine is a struct */
do row over .array~of("csharp36 36 3","csharp36r 36 3","csharp39 39 .","csharp39r 39 .","csharp40 40 5","csharp40r 40 5","csharp41 41 0","csharp42 42 0")
  parse var row name n code; want=slurp("csharp"n".expected")
  r=ran(name".dll",.array~of(cs),payroll(.Servers~new))
  good=(r["output"]==want)
  if code=="." then good=(good & r["stderr"]=="Unhandled exception. System.InvalidOperationException: zero")
  else if code\==0 then good=(good & r["exitCode"]=code)
  call ok name".dll: async methods, the" want~countStr("0A"x) "lines and the end", good
end
/* a method that stands still is state on the tape: 41 steps back and on again, over and over */
host=payroll(.Servers~new)
m=.DotNetMachines~image(slurp("csharp40r.dll"),"",1000,"csharp40r.dll",.array~of(cs)); m~environment~sqlServers=host; turns=0
do forever
  s=m~sprint(97); turns=turns+1
  if wordpos(s,"RETURNED REFUSED EXITED")>0 | turns>2000 then leave
  do 41; m~back; end
end
call ok "csharp40r.dll with 41 steps taken back after every 97 prints the same", s=="RETURNED" & m~environment~output==slurp("csharp40.expected")
r=ran("csharp40.dll",.array~of(cs),payroll(.Machine~new))
call ok "csharp40.dll over a connection of the machine prints the same", r["output"]==slurp("csharp40.expected")
/* the trial of lane mssql-front (Claude (Fable 5.2), Claude (Sonnet 5.6)), unchanged: its 39 steps */
r=ran("msf_trial.dll",.array~of(14361,"User Id=trial;Password=trial;"),.Servers~new); want=slurp("msf_trial.expected")
call ok "the trial of lane mssql-front: 39 steps, line for line", r["output"]==want

m=.DotNetMachines~load(dir"vad_sql.dll","",50,.array~of(cs,"SELECT * FROM Nope")); m~environment~sqlServers=payroll(.Machine~new); m~run(1000000); h=m~cpu~heap; n=0
do k=1 to h~count; if h~object(k)~type=="class System.Data.SqlClient.SqlException" then n=h~field(k,"System.Exception::_hresult","int32")~v; end
call ok "the HResult of a SqlException is 0x80131904, as the field _hresult (asked for by lane virtual-ad)" n, n=-2146232060

do how over .array~of("LINE","line")            /* the line of an error that a connection of the machine tells (REQ-00018819) */
  e=.directory~new; e~number=208; e~severity=16; e~state=1; e~message="no"; e[how]=3
  a=.CilSqlClient~new(m~environment)~told(.array~of(e))
  call ok "the line of an error in a Directory, under" how, a[1][5]==3 & a[1][1]=208
end
e~remove("line"); a=.CilSqlClient~new(m~environment)~told(.array~of(e))
call ok "an error without a line has none", a[1][5]==.nil

say "test_sql:" .passed "pass," .failed "fail"
exit (.failed>0)

count: procedure
  use arg servers
  s=.TSqlSession~new(servers~houseFor("local"),"sa","Slice")
  a=s~run("SELECT COUNT(*) FROM O")
  s~close
  return a[1]~rows[1][1]
slurp: procedure expose dir
  use arg name
  s=.stream~new(dir||name); t=s~charin(1,s~chars); s~close
  return t
ran: procedure expose dir
  use arg name,args,host,as=.nil
  return .DotNetMachines~runProgram(slurp(name),args,"",9000000,name,as,.nil,host)
payroll: procedure                         /* the payroll of lane virtual-ad's model, without its Windows logins */
  use arg host
  s=.TSqlSession~new(host~house,"sa","master")
  do q over .array~of("CREATE DATABASE Payroll","USE Payroll",-
    "CREATE TABLE Staff (Id INT NOT NULL PRIMARY KEY, Name NVARCHAR(30) NOT NULL, Department NVARCHAR(20) NOT NULL)",-
    "CREATE TABLE Pay (Id INT NOT NULL PRIMARY KEY, Amount DECIMAL(9,2) NOT NULL, Paid DATETIME)",-
    "INSERT INTO Staff (Id, Name, Department) VALUES (1, 'ann', 'Finance'), (2, 'ben', 'Sales'), (3, 'priya', 'Finance')",-
    "INSERT INTO Pay (Id, Amount, Paid) VALUES (1, 2100.00, '2026-11-30 12:00:00'), (2, 1850.50, '2026-11-30 12:00:00'), (3, 2400.00, NULL)")
    s~run(q)
  end
  s~close
  return host
ok: procedure
  use arg what,condition
  if condition then do; .local~passed=.passed+1; say "  pass " what; end
  else do; .local~failed=.failed+1; say "  FAIL " what; end
  return

::requires "DotNetMachines.cls"
::requires "TSqlDialect.cls"
::requires "CilSqlClient.cls"
::class Servers
::attribute house get
::method init
  expose house
  root=.File~temporaryPath~absolutePath"/cilsql."random(1,999999999)"."time("F")
  call sysMkDir root
  house=.TSqlHouse~new(root)
::method houseFor
  expose house
  return house
::class Machine
::attribute house get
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
  session=.TSqlSession~new(house,"sa",word(spec["database"] "master",1))
  database=spec["database"]; if database=="" then database="master"
  return .Reply~new(.array~new,.array~new,.array~new,database)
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
