/* test_session.rex - the SqlClient classes for a host without a program of CIL (dev30).  The same calls as csharp102.cs, whose
 * lines the real client wrote on .NET 8.0.34 against mssqlshim 0.1-dev17 (csharp102.expected).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~passed=0; .local~failed=0; .local~lines=.array~new
here=.context~package~name; here=here~left(here~lastPos("/"))
servers=.Servers~new; s=.DotNetSession~new(servers); .local~session=s
c=s~make("data.sqlclient.sqlconnection","Server=local;Database=Payroll")
call T "closed",c,"get_State"; call T "early",c~call("CreateCommand"),"ExecuteScalar"; c~call("Open"); call T "open",c,"get_State"; call T "db",c,"get_Database"; call T "again",c,"Open"
q=c~call("createcommand"); q~set("commandtext","CREATE TABLE Ps (Id INT, Name NVARCHAR(20), Pay DECIMAL(9,2), Born DATETIME, Ok BIT, Big BIGINT)"); call T "create",q,"ExecuteNonQuery"
q~set("CommandText","INSERT INTO Ps VALUES (@i, @n, @p, @b, @o, @g)"); p=q~get("Parameters")
p~call("AddWithValue","@i",s~value("int32",1)); p~call("AddWithValue","@n","Ann"); p~call("AddWithValue","@p",s~value("decimal","12.50")); p~call("AddWithValue","@b",s~value("datetime","1990-02-03T04:05:06")); p~call("AddWithValue","@o",s~value("bool",.true)); p~call("AddWithValue","@g",s~value("System.Int64",5000000000))
call T "insert",q,"ExecuteNonQuery"; call T "count",p,"get_Count"
p~item("@i")~set("Value",s~value("int",2)); p~item("@n")~set("Value","Bob's"); p~item("@b")~set("Value",s~dbNull); p~item("@o")~set("Value",s~value("bool",.false)); call T "insert",q,"ExecuteNonQuery"
p~call("Clear"); q~set("CommandText","SELECT Id, Name, Pay, Born, Ok, Big FROM Ps ORDER BY Id"); r=q~call("ExecuteReader")
call T "fields",r,"get_FieldCount"; call T "rows",r,"get_HasRows"; call T "before",r,"get_Item","Id"
do while r~call("Read")~truth
  do i=0 to r~get("FieldCount")~value-1; call T r~call("GetName",i),r,"get_Item",i; call T "null",r,"IsDBNull",i; end
end
call T "by name",r,"get_Item","nope"; r~call("Close"); call T "closed",r,"Read"; call T "is closed",r,"get_IsClosed"
q~set("CommandText","SELECT Name FROM Ps WHERE Id = 2"); call T "scalar",q,"ExecuteScalar"; q~set("CommandText","SELECT Name FROM Ps WHERE Id = 9"); call T "none",q,"ExecuteScalar"
q~set("CommandText","SELECT * FROM Nowhere"); call T "208",q,"ExecuteReader"; q~set("CommandText","SELECT 1/0"); call T "8134",q,"ExecuteScalar"
t=c~call("BeginTransaction"); q~set("Transaction",t); q~set("CommandText","DELETE FROM Ps"); call T "delete",q,"ExecuteNonQuery"; t~call("Rollback"); q~set("Transaction",.nil)
q~set("CommandText","SELECT COUNT(*) FROM Ps"); call T "left",q,"ExecuteScalar"
q~set("CommandText","SELECT Id, Name, Born FROM Ps ORDER BY Id"); d=s~make("System.Data.SqlClient.SqlDataAdapter",q); g=s~make("System.Data.DataTable"); call T "fill",d,"Fill",g
call T "columns",g~get("Columns"),"get_Count"; call T "column",g~get("Columns")~item(1),"get_ColumnName"; rows=g~get("Rows"); call T "cell",rows~item(1),"get_Item","Name"; call T "cell null",rows~item(1),"get_Item","Born"; call T "no column",rows~item(0),"get_Item","x"; call T "state",rows~item(0),"get_RowState"
q~set("CommandType","Text"); call T "kind",q,"get_CommandType"; q~set("CommandTimeout",7); call T "timeout",q,"get_CommandTimeout"; call T "bad timeout",q,"set_CommandTimeout",-7; c~call("Close"); call T "end",c,"get_State"
want=fileText(here"assemblies/csharp102.expected")~makearray; same=(want~items=.lines~items)
do k=1 to max(want~items,.lines~items); if want[k]\==.lines[k] then do; same=.false; say "  want" want[k]; say "  got " .lines[k]; end; end
call ok want~items "lines of the real client, with no program of CIL", same
/* what is not there is refused by name, and is no exception of .NET */
e=s~try(c,"OpenAsync")[2]; call ok "a member that is not in the table", e~isA(.AsmFault)
e=s~try(p,"AddWithValue",.array~of("@x",.array~new))[2]; call ok "an argument that is nothing .NET knows", e~isA(.AsmFault)
x=s~make("System.Data.SqlClient.SqlParameter"); x~set("Precision",9); call ok "a byte is 0 to 255", s~try(x,"set_Precision",.array~of(300))[2]~isA(.AsmFault)
call ok "a type that is not there", refused("System.IO.File") & s~try("System.IO.File",".ctor")[2]~isA(.AsmFault)
call ok "try makes an object too", s~try("system.data.datatable",".ctor",.array~of("x"))[1]~get("TableName")~text=="x"
call ok "the same object has the same number", q~get("Connection")~number=c~number
e=.nil; signal on syntax name thrown; c~call("Open"); q~set("CommandText","SELECT x FROM Ps"); q~call("ExecuteReader")
after: signal off syntax; call ok "raised: type, number, and the exception itself", e~isA(.DotNetError) & e~type=="System.Data.SqlClient.SqlException" & e~number=207 & e~object~get("Errors")~item(0)~get("Number")~value=207
m=.DotNetSession~new(servers); x=m~make("Microsoft.Data.SqlClient.SqlConnection","Server=local;Database=Payroll;Encrypt=false"); x~call("Open"); call ok "Microsoft.Data.SqlClient, in a second session", x~get("State")~text=="Open"
n=.DotNetSession~new; call ok "without a server it is refused by name", n~try("System.Data.SqlClient.SqlConnection",".ctor",.array~of("Server=local"))[2]~isA(.AsmFault) & n~try("System.Data.DataTable",".ctor")[2]==.nil
done: say .passed "passed," .failed "failed"; exit .failed>0
thrown: co=condition("O"); e=co~additional[1]; signal after
::routine T
  use arg what,object,member
  r=.session~try(object,member,arg(4,"A"))
  select
    when r[2]~isA(.DotNetError) then do; e=r[2]; t=e~type~substr(e~type~lastPos(".")+1) e~message; if e~number\=="" then t="SqlException" e~number"/"e~class_"/"e~state e~message; end
    when r[2]\==.nil then t="REFUSED" r[2]~string
    when r[1]==.nil then do; t="null"; if member=="Open" then t="0"; end
    when r[1]~isA(.DotNetNull) then t="DBNull"
    when r[1]~isA(.DotNetValue) then do
      v=r[1]; names="string String int32 Int32 int64 Int64 bool Boolean System.Decimal Decimal System.DateTime DateTime"; p=wordpos(v~type,names)
      t=v~text; if v~type=="System.DateTime" then t=v~value
      if p>0 then t=names~word(p+1) t
    end
    otherwise t=r[1]~string
  end
  do l over (what"|"t)~makearray; .lines~append(l); end
::routine refused
  use arg type
  signal on syntax name yes
  .session~make(type); return .false
yes: return condition("O")~additional[1]~isA(.AsmFault)
::routine ok
  use arg what,right
  if right then do; .local~passed=.passed+1; return; end
  .local~failed=.failed+1; say "FAILED" what
::routine fileText
  use arg name
  s=.stream~new(name); if s~open("read")\="READY:" then return ""
  t=s~charin(1,s~chars); s~close
  return t
::class Servers
::method init
  expose house
  root=.File~temporaryPath~absolutePath"/cilses."random(1,999999999)"."time("F"); call sysMkDir root
  house=.TSqlHouse~new(root); db=.TSqlSession~new(house,"sa","master"); db~run("CREATE DATABASE Payroll"); db~close
::method houseFor
  expose house
  return house
::requires "DotNetSession.cls"
::requires "TSqlDialect.cls"
::options digits 45
