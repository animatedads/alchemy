/* CilSqlClient.cls - oorexx_asm_machine_dotnet v0.1-dev16
 *
 * The first slice of System.Data.SqlClient and Microsoft.Data.SqlClient: SqlConnection, SqlCommand, its parameters,
 * SqlDataReader and SqlException, served by Ganger (oorexx_mssqlshim) in the same process.  No socket is opened.
 *
 * CilEnvironment loads this file only when a program names one of the two assemblies and the host gave a place to ask for
 * a database house.  The package works without mssqlshim on REXX_PATH.
 *
 * The host.  It gives an object with the method houseFor(serverName) -> a .TSqlHouse, or .nil.  serverName is the text
 * of Server= or Data Source= as the program wrote it.  No password is checked: there is no login in the same process.
 *
 * The tape.  A database is not state of the chip, so a step back does not undo what was written to it.  What each request
 * answered is kept beside the tape, numbered by a counter that is state: after a step back the same request gets the
 * same answer and is not run a second time.
 *
 * Every text and rule here was read from System.Data.SqlClient 4.6.1.6 on .NET 8.0.34 against mssqlshim 0.1-dev11 over
 * TDS (tests/assemblies/csharp25.cs).  Microsoft.Data.SqlClient wrote the same, but for one word of one message.
 *
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).
 */
::requires "CilCore.cls"
::requires "CilFloat.cls"
::requires "CilDecimal.cls"
::requires "CilDateTime.cls"
::requires "TSqlDialect.cls"
::options digits 45

::class CilSqlClient public
::constant module_version "0.1-dev16"
::constant module_lastChanged "2026-12-31"
::method init
  expose env sessions journal
  use arg env
  sessions=.directory~new                  /* number of the connection object -> TSqlSession.  Not state. */
  journal=.directory~new                   /* number of a request -> what was asked and what came back.  Not state. */

/* -> the CilValue, or .nil for a method that returns nothing. */
::method serve
  expose env
  use arg o,args,hosts,objectType=""
  parse value o~name with type "::" member
  if objectType\=="" then type=objectType        /* Dispose of an interface or a base class: by the object */
  ms=(type~left(10)=="Microsoft.")
  short=type~substr(type~lastPos(".")+1)
  key=member"("o~paramTypes~toString("L",",")")"
  space=type~left(type~lastPos(".")-1)
  if self~heap~at("SQL.NAMESPACE")\==space then self~heap~set("SQL.NAMESPACE",space)
  select
    when short=="SqlConnection" then return self~connection(o,member,key,args,hosts)
    when short=="SqlCommand" then return self~command(o,member,key,args,ms)
    when short=="SqlParameterCollection" then return self~parameters(o,member,key,args)
    when short=="SqlDataReader" | short=="DbDataReader" then return self~reader(o,member,key,args)
    when short=="SqlException" then return self~fault(o,member,args)
    when short=="DbConnection" | short=="DbCommand" then self~no(o)
    otherwise self~no(o)
  end

::method no
  use arg o,why=""
  if why=="" then why="Modelled: SqlConnection (new with a connection string, Open, Close, Dispose, State, Database, ChangeDatabase), SqlCommand (CommandText, Connection, Parameters.AddWithValue, ExecuteNonQuery, ExecuteScalar, ExecuteReader), SqlDataReader (Read, FieldCount, HasRows, IsClosed, GetName, GetOrdinal, the indexer, GetValue, IsDBNull, GetInt16, GetInt32, GetInt64, GetByte, GetBoolean, GetString, GetDecimal, GetDateTime, GetDouble, Close), SqlException (Number, Class, State, Message).  Not: transactions, async, DataSet, SqlBulkCopy, Entity Framework, stored procedures by CommandType."
  if why~left(8)\=="Modelled" then call fault "NOT_MODELLED",o~signature "of SqlClient:" why,"Nothing was guessed."
  call fault "NOT_MODELLED","the method" o~signature "of SqlClient",why

/* ---- objects and values ---- */
::method heap
  expose env
  return env~cpu~heap
::method new
  use arg className
  return .CilValue~new("O",self~heap~newObject(className))
::method put
  use arg this,name,value
  self~heap~setField(this~v,"SQL::"name,value)
::method got                               /* a Rexx value kept in an object, or default */
  use arg this,name,default=.nil
  v=self~heap~at("F."this~v".SQL::"name)
  if v==.nil then return default
  return v
::method this
  expose env
  use arg o,args
  t=args[1]
  if t~kind\=="O" then self~no(o)
  if t~v=0 then env~cpu~throw("System.NullReferenceException","the object of" o~signature "is null")
  return t
::method text                              /* a string reference -> the text, or "" for null */
  expose env
  use arg o,v
  if v~kind\=="O" then self~no(o)
  return env~textOf(v)
::method str
  use arg text
  return .CilValue~new("O",self~heap~newString(text))
::method int
  use arg n
  return .CilValue~new("I4",n)
::method invalid
  expose env
  use arg message
  env~cpu~throw("System.InvalidOperationException",message,message)

/* ---- SqlConnection ---- */
::method connection
  expose env sessions
  use arg o,member,key,args,hosts
  t=self~this(o,args)
  if member==".ctor" then do
    if key==".ctor()" then return .nil
    if key\==".ctor(string)" then self~no(o)
    self~put(t,"cs",self~parseString(o,self~text(o,args[2])))
    self~put(t,"hosts",hosts)
    return .nil
  end
  cs=self~got(t,"cs")
  open=self~got(t,"open",0)
  select
    when key=="Open()" then do
      if open=1 then self~invalid("The connection was not closed. The connection's current state is open.")
      if cs==.nil then self~invalid("The ConnectionString property has not been initialized.")
      self~open(o,t,cs)
      return .nil
    end
    when key=="Close()" | key=="Dispose()" then do
      self~close(t)
      return .nil
    end
    when key=="get_State()" then return .CilValue~new("I4",open)
    when key=="get_Database()" then do
      if open=1 then return self~str(self~got(t,"database"))
      if cs==.nil then return self~str("")
      return self~str(cs["database"])
    end
    when key=="get_DataSource()" then do
      if cs==.nil then return self~str("")
      return self~str(cs["server"])
    end
    when key=="get_ServerVersion()" then do
      if open\=1 then self~no(o,"ServerVersion of a closed connection is not modelled.")
      return self~str("15.00.2000")        /* what mssqlshim says in its login answer */
    end
    when key=="ChangeDatabase(string)" then do
      if open\=1 then self~invalid("ChangeDatabase requires an open and available Connection. The connection's current state is closed.")
      self~busy(t,"Command")
      name=self~text(o,args[2])
      r=self~ask(t,"USE ["name~changeStr("]","]]")"]",.nil)
      self~raiseFirst(r)
      return .nil
    end
    otherwise self~no(o)
  end

::method parseString
  use arg o,cs
  d=.directory~new; d["server"]=""; d["database"]=""; d["user"]=""
  rest=cs
  do while rest\==""
    parse var rest part ";" rest
    if part~strip=="" then iterate
    if part~pos('"')>0 | part~pos("'")>0 | part~pos("{")>0 then self~no(o,"A connection string with quotes is not read.")
    if part~pos("=")=0 then self~no(o,"A part of the connection string has no = sign.")
    parse var part name "=" value
    name=name~strip~lower~space(1); value=value~strip
    select
      when wordpos(name,"server address addr")>0 | name=="data source" | name=="network address" then d["server"]=value
      when name=="database" | name=="initial catalog" then d["database"]=value
      when name=="user id" | name=="uid" | name=="user" then d["user"]=value
      when name=="password" | name=="pwd" | name=="connect timeout" | name=="connection timeout" | name=="encrypt" | name=="trustservercertificate" | name=="trust server certificate" | name=="pooling" | name=="integrated security" | name=="trusted_connection" | name=="application name" | name=="persist security info" then nop
      when name=="multipleactiveresultsets" | name=="multiple active result sets" then if value~lower\=="false" then self~no(o,"MultipleActiveResultSets is not modelled.")
      otherwise self~no(o,'The connection string keyword "'name'" is not read.')
    end
  end
  if d["database"]=="" then d["database"]="master"
  return d

::method open
  expose env sessions
  use arg o,t,cs
  hosts=self~got(t,"hosts")
  house=hosts~houseFor(cs["server"])
  if house==.nil then call fault "NOT_MODELLED",'opening a connection to "'cs["server"]'"',"The host has no database house for that server name."
  user=cs["user"]; if user=="" then user="sa"
  if \house~exists(cs["database"]) then do
    m='Cannot open database "'cs["database"]'" requested by the login. The login failed.'||"0A"x||"Login failed for user '"user"'."
    self~sqlError(.array~of(4060,11,1,m))
  end
  generation=self~got(t,"generation",0)+1
  self~put(t,"generation",generation)
  self~put(t,"user",user)
  self~put(t,"house",house)
  self~put(t,"open",1)
  self~put(t,"reader",0)
  self~put(t,"database",house~nameOf(cs["database"]))

::method close
  expose sessions
  use arg t
  if self~got(t,"open",0)\=1 then return
  reader=self~got(t,"reader",0)
  if reader\=0 then self~put(.CilValue~new("O",reader),"closed",1)
  self~put(t,"reader",0)
  self~put(t,"open",0)
  id=t~v"."self~got(t,"generation")
  s=sessions[id]
  if s\==.nil then do
    s~close
    sessions~remove(id)
  end

/* The session of an open connection.  It is made when the first request needs it. */
::method session
  expose sessions
  use arg t
  id=t~v"."self~got(t,"generation")
  s=sessions[id]
  if s==.nil then do
    s=.TSqlSession~new(self~got(t,"house"),self~got(t,"user"),self~got(t,"database"))
    sessions[id]=s
  end
  return s

/* Run SQL on the connection, once.  -> a Directory: answers (an array of Arrays: see plain), database. */
::method ask
  expose env journal
  use arg t,sql,parameters
  n=self~heap~at("SQL.ASKED"); if n==.nil then n=0
  n=n+1
  self~heap~set("SQL.ASKED",n)
  signature=t~v"."self~got(t,"generation")"|"sql
  if parameters\==.nil then do name over parameters~allIndexes~sort
    v=parameters[name]~value
    if v==.nil then signature=signature"|"name"=NULL"; else signature=signature"|"name"="v
  end
  kept=journal[n]
  if kept\==.nil then if kept["signature"]==signature then do
    self~put(t,"database",kept["database"])
    return kept
  end
  s=self~session(t)
  if parameters==.nil then answers=s~run(sql)
  else answers=s~run(sql,parameters)
  r=.directory~new
  r["signature"]=signature
  r["database"]=s~database
  list=.array~new
  do a over answers
    select
      when a~kind=="ROWS" then do
        columns=.array~new
        do c over a~columns; columns~append(.array~of(c~name,c~type~upper)); end
        rows=.array~new
        do row over a~rows; rows~append(row~copy); end
        list~append(.array~of("ROWS",columns,rows))
      end
      when a~kind=="DONE" then list~append(.array~of("DONE",a~word,a~count))
      when a~kind=="ERROR" then list~append(.array~of("ERROR",a~fault~number,a~fault~class,a~fault~state,a~fault~message))
      otherwise nop                        /* an information message: it goes to InfoMessage, which is not modelled */
    end
  end
  r["answers"]=list
  journal[n]=r
  self~put(t,"database",r["database"])
  return r

/* SqlException: the number, class and state of the first error, the messages of all of them a line each. */
::method raiseFirst
  use arg r
  first=.nil; message=""
  do a over r["answers"]
    if a[1]\=="ERROR" then iterate
    if first==.nil then do; first=a; message=a[5]; end
    else message=message||"0A"x||a[5]
  end
  if first\==.nil then self~sqlError(.array~of(first[2],first[3],first[4],message))
::method sqlError
  expose env
  use arg e
  type=self~heap~at("SQL.NAMESPACE"); if type==.nil then type="System.Data.SqlClient"
  n=self~new(type".SqlException")
  self~heap~setField(n~v,"System.Exception::_message",self~str(e[4]))
  self~put(n,"number",e[1]); self~put(n,"class",e[2]); self~put(n,"state",e[3])
  env~cpu~raise(n,e[4])

::method fault
  use arg o,member,args
  t=self~this(o,args)
  select
    when member=="get_Number" then return self~int(self~got(t,"number"))
    when member=="get_Class" then return self~int(self~got(t,"class"))
    when member=="get_State" then return self~int(self~got(t,"state"))
    otherwise self~no(o)
  end

/* A reader that is open holds its connection. */
::method busy
  use arg t,word
  if self~got(t,"reader",0)\=0 then self~invalid("There is already an open DataReader associated with this" word "which must be closed first.")

/* ---- SqlCommand ---- */
::method command
  expose env
  use arg o,member,key,args,ms
  t=self~this(o,args)
  null=.CilValue~new("O",0)
  select
    when member==".ctor" then do
      n=o~paramTypes~items
      if n>0 then do
        if o~paramTypes[1]\=="string" then self~no(o)
        self~put(t,"text",self~text(o,args[2]))
      end
      if n>1 then do
        if n>2 then self~no(o)
        self~put(t,"connection",args[3]~v)
      end
      return .nil
    end
    when member=="set_CommandText" then self~put(t,"text",self~text(o,args[2]))
    when member=="get_CommandText" then return self~str(self~got(t,"text",""))
    when member=="set_Connection" then do
      if args[2]~kind\=="O" then self~no(o)
      self~put(t,"connection",args[2]~v)
    end
    when member=="get_Connection" then return .CilValue~new("O",self~got(t,"connection",0))
    when member=="set_CommandTimeout" then nop
    when member=="get_Parameters" then do
      p=self~got(t,"parameters",0)
      if p=0 then do
        list=self~new(o~returnType~word(o~returnType~words))
        self~put(list,"items",.array~new)
        p=list~v
        self~put(t,"parameters",p)
      end
      return .CilValue~new("O",p)
    end
    when key=="Dispose()" then nop
    when key=="ExecuteNonQuery()" then do
      r=self~execute(o,t,"ExecuteNonQuery",ms)
      self~raiseFirst(r)
      total=-1
      do a over r["answers"]
        if a[1]\=="DONE" then iterate
        if wordpos(a[2],"INSERT UPDATE DELETE")=0 then do
          if a[2]=="MERGE" then self~no(o,"The count of MERGE is not modelled.")
          iterate
        end
        if a[3]==.nil then iterate
        if total<0 then total=0
        total=total+a[3]
      end
      return self~int(total)
    end
    when key=="ExecuteScalar()" then do
      r=self~execute(o,t,"ExecuteScalar",ms)
      self~raiseFirst(r)
      do a over r["answers"]
        if a[1]\=="ROWS" then iterate
        if a[3]~items=0 then return null
        return self~object(o,a[2][1][2],a[3][1][1])
      end
      return null
    end
    when key=="ExecuteReader()" then do
      r=self~execute(o,t,"ExecuteReader",ms)
      errors=.false; sets=0; first=""
      do a over r["answers"]
        if first=="" then if a[1]=="ROWS" | a[1]=="ERROR" then first=a[1]
        if a[1]=="ERROR" then errors=.true
        if a[1]=="ROWS" then do; if sets=0 then set=a; sets=sets+1; end
      end
      if errors then do
        if first=="ERROR" then self~raiseFirst(r)
        self~no(o,"An error after the first result of a reader is not modelled.")
      end
      reader=self~new(o~returnType~word(o~returnType~words))
      if sets=0 then do; self~put(reader,"columns",.array~new); self~put(reader,"rows",.array~new); end
      else do; self~put(reader,"columns",set[2]); self~put(reader,"rows",set[3]); end
      self~put(reader,"at",0); self~put(reader,"closed",0)
      c=.CilValue~new("O",self~got(t,"connection"))
      self~put(reader,"connection",c~v)
      self~put(c,"reader",reader~v)
      return reader
    end
    otherwise self~no(o)
  end
  return .nil

/* The checks of the Execute methods, and the request. */
::method execute
  expose env
  use arg o,t,what,ms
  c=self~got(t,"connection",0)
  if c=0 then self~invalid(what": Connection property has not been initialized.")
  c=.CilValue~new("O",c)
  if self~got(c,"open",0)\=1 then self~invalid(what "requires an open and available Connection. The connection's current state is closed.")
  if ms then self~busy(c,"Connection"); else self~busy(c,"Command")
  sql=self~got(t,"text","")
  if sql=="" then self~invalid(what": CommandText property has not been initialized")
  list=self~got(t,"parameters",0)
  parameters=.nil
  if list\=0 then do
    items=self~got(.CilValue~new("O",list),"items")
    if items~items>0 then do
      parameters=.directory~new
      do p over items
        parameters[p[1]]=self~typed(o,p[2])
      end
    end
  end
  return self~ask(c,sql,parameters)

/* ---- parameters ---- */
::method parameters
  use arg o,member,key,args
  t=self~this(o,args)
  if key\=="AddWithValue(string,object)" then self~no(o)
  name=self~text(o,args[2])
  if name=="" then self~no(o,"A parameter without a name is not modelled.")
  if name~left(1)\=="@" then name="@"name
  items=self~got(t,"items")~copy
  do p over items
    if p[1]~caselessEquals(name) then self~no(o,"Two parameters of one name are not modelled.")
  end
  items~append(.array~of(name,args[3]))
  self~put(t,"items",items)
  return self~new(o~returnType~word(o~returnType~words))

/* A parameter as the server's RPC gives it: the text of the value, and whether it is text. */
::method typed
  expose env
  use arg o,v
  if v~kind\=="O" then self~no(o)
  if v~v=0 then self~no(o,"A parameter that is C# null is not sent by the client: use DBNull.Value.")
  heap=self~heap; ob=heap~object(v~v); type=ob~type
  select
    when type=="string" then return .TSqlTyped~new(ob~text,.true)
    when type=="class System.DBNull" then return .TSqlTyped~new(.nil,.true)
    when type=="box int32" | type=="box int64" | type=="box int16" then return .TSqlTyped~new(heap~boxed(v~v)~v,.false)
    when type=="box uint8" then return .TSqlTyped~new(wrap(heap~boxed(v~v)~v,1),.false)
    when type=="box bool" then return .TSqlTyped~new(heap~boxed(v~v)~v<>0,.false)
    when type=="box float64" then do
      text=cilFloatText(heap~boxed(v~v)~v,8)
      if \datatype(text,"N") then self~no(o,"A parameter that is no number ("text") is not sent.")
      return .TSqlTyped~new(text,.false)
    end
    when type=="box valuetype System.Decimal" then return .TSqlTyped~new(.CilDecimal~text(.CilDecimals~new(env)~decimalOf(o,heap~boxed(v~v))),.false)
    when type=="box valuetype System.DateTime" then do
      /* AddWithValue makes a DATETIME: the time of day in steps of 1/300 of a second */
      ticks=.CilDates~new(env)~ticksOf(o,heap~boxed(v~v))
      perDay=.CilDate~perDay
      day=ticks%perDay
      units=((ticks//perDay)*3+50000)%100000
      if units>=25920000 then do; day=day+1; units=0; end
      p=.CilDate~parts(day*perDay+(units%300)*10000000)
      if p[1]<1753 then self~no(o,"A date before 1753 does not fit the DATETIME the client sends.")
      ms=((units//300)*10+1)%3
      return .TSqlTyped~new(p[1]~right(4,0)"-"p[2]~right(2,0)"-"p[3]~right(2,0) p[4]~right(2,0)":"p[5]~right(2,0)":"p[6]~right(2,0)"."ms~right(3,0),.true)
    end
    otherwise self~no(o,"A parameter of this type is not modelled.")
  end

/* ---- values that come back ---- */
::method dbNull                            /* DBNull.Value: one object for the whole run */
  n=self~heap~at("SQL.DBNULL")
  if n==.nil then do
    n=self~heap~newObject("System.DBNull")
    self~heap~set("SQL.DBNULL",n)
  end
  return .CilValue~new("O",n)

/* The CLR type and the value of the chip for a column of a SQL type and a text.  -> array(type, CilValue) */
::method value
  expose env
  use arg o,sqlType,text
  select
    when wordpos(sqlType,"NVARCHAR VARCHAR NCHAR CHAR TEXT NTEXT SYSNAME XML")>0 then return .array~of("string",self~str(text))
    when sqlType=="INT" then return .array~of("int32",self~int(text))
    when sqlType=="BIGINT" then return .array~of("int64",.CilValue~new("I8",text))
    when sqlType=="SMALLINT" then return .array~of("int16",self~int(text))
    when sqlType=="TINYINT" then return .array~of("uint8",self~int(text))
    when sqlType=="BIT" then return .array~of("bool",self~int(text))
    when wordpos(sqlType,"DECIMAL NUMERIC MONEY SMALLMONEY")>0 then do
      t=text; neg=.false
      if t~left(1)=="-" then do; neg=.true; t=t~substr(2); end
      parse var t whole "." fraction
      coefficient=(whole||fraction)~strip("L","0"); if coefficient=="" then coefficient=0
      return .array~of("valuetype System.Decimal",.CilDecimals~new(env)~value(.array~of(neg,coefficient,fraction~length)))
    end
    when sqlType=="FLOAT" then do
      r=cilFloatParse(text,8)
      if r=="" | r=="NM" then self~no(o,'The FLOAT "'text'" is not read.')
      return .array~of("float64",.CilValue~new("R8",r))
    end
    when wordpos(sqlType,"DATETIME DATETIME2 SMALLDATETIME DATE")>0 then do
      parse var text y "-" m "-" d " " h ":" mi ":" s "." fraction
      if h=="" then do; h=0; mi=0; s=0; end
      ticks=.CilDate~ticks(y~abs,m~abs,d~abs,h~abs,mi~abs,s~abs)+fraction~left(7,"0")
      return .array~of("valuetype System.DateTime",.CilDates~new(env)~date(ticks))
    end
    otherwise self~no(o,"A column of type" sqlType "is not modelled.")
  end

/* A column as an object: a string, a box, or DBNull.Value. */
::method object
  use arg o,sqlType,text
  if text==.nil then return self~dbNull
  v=self~value(o,sqlType,text)
  if v[1]=="string" then return v[2]
  return .CilValue~new("O",self~heap~newBox(v[1],v[2]))

/* ---- SqlDataReader ---- */
::method reader
  expose env
  use arg o,member,key,args
  t=self~this(o,args)
  columns=self~got(t,"columns")
  rows=self~got(t,"rows")
  at=self~got(t,"at")
  closed=self~got(t,"closed")
  select
    when key=="Close()" | key=="Dispose()" then do
      if closed=0 then do
        self~put(t,"closed",1)
        self~put(.CilValue~new("O",self~got(t,"connection")),"reader",0)
      end
      return .nil
    end
    when key=="get_IsClosed()" then return self~int(closed)
    when key=="Read()" then do
      if closed=1 then self~invalid("Invalid attempt to call Read when reader is closed.")
      if at<=rows~items then at=at+1
      self~put(t,"at",at)
      return self~int(at<=rows~items)
    end
    when key=="get_FieldCount()" then do
      if closed=1 then self~no(o,"FieldCount of a closed reader is not modelled.")
      return self~int(columns~items)
    end
    when key=="get_HasRows()" then do
      if closed=1 then self~no(o,"HasRows of a closed reader is not modelled.")
      return self~int(rows~items>0)
    end
    when closed=1 then self~no(o,"A closed reader is only asked IsClosed, Read, Close and Dispose here.")
    when key=="GetName(int32)" then return self~str(columns[self~ordinal(o,args[2],columns)][1])
    when key=="GetOrdinal(string)" then return self~int(self~find(o,self~text(o,args[2]),columns)-1)
    otherwise nop
  end
  wanted="GetValue(int32) get_Item(int32) get_Item(string) IsDBNull(int32) GetInt16(int32) GetInt32(int32) GetInt64(int32) GetByte(int32) GetBoolean(int32) GetString(int32) GetDecimal(int32) GetDateTime(int32) GetDouble(int32)"
  if wordpos(key,wanted)=0 then self~no(o)
  if key=="get_Item(string)" then k=self~find(o,self~text(o,args[2]),columns)
  if at<1 | at>rows~items then self~invalid("Invalid attempt to read when no data is present.")
  if key\=="get_Item(string)" then k=self~ordinal(o,args[2],columns)
  text=rows[at][k]; sqlType=columns[k][2]
  if key=="IsDBNull(int32)" then return self~int(text==.nil)
  if key=="GetValue(int32)" | member=="get_Item" then return self~object(o,sqlType,text)
  select case member
    when "GetInt16" then want="int16"
    when "GetInt32" then want="int32"
    when "GetInt64" then want="int64"
    when "GetByte" then want="uint8"
    when "GetBoolean" then want="bool"
    when "GetString" then want="string"
    when "GetDecimal" then want="valuetype System.Decimal"
    when "GetDateTime" then want="valuetype System.DateTime"
    otherwise want="float64"
  end
  if text==.nil then self~sqlNull
  v=self~value(o,sqlType,text)
  if v[1]\==want then do
    m="Unable to cast object of type '"cilRuntimeName(self~boxName(v[1]))"' to type '"cilRuntimeName(self~boxName(want))"'."
    env~cpu~throw("System.InvalidCastException",m,m)
  end
  return v[2]
::method boxName
  use arg type
  if type=="string" then return type
  return "box" type
::method sqlNull
  expose env
  m="Data is Null. This method or property cannot be called on Null values."
  env~cpu~throw("System.Data.SqlTypes.SqlNullValueException",m,m)
::method ordinal                           /* a column number of the program -> 1 and up */
  expose env
  use arg o,v,columns
  if v~kind\=="I4" then self~no(o)
  if v~v<0 | v~v>=columns~items then do
    m="Index was outside the bounds of the array."
    env~cpu~throw("System.IndexOutOfRangeException",m,m)
  end
  return v~v+1
::method find                              /* a column name -> 1 and up: as written first, then without case */
  expose env
  use arg o,name,columns
  do k=1 to columns~items
    if columns[k][1]==name then return k
  end
  do k=1 to columns~items
    if columns[k][1]~caselessEquals(name) then return k
  end
  env~cpu~throw("System.IndexOutOfRangeException",name,name)
