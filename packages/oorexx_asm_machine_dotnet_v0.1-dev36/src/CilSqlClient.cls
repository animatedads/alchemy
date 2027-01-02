/* CilSqlClient.cls - oorexx_asm_machine_dotnet v0.1-dev22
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
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6) to dev19, Claude (Opus 5.6) from dev20.
 */
::requires "CilCore.cls"
::requires "CilFloat.cls"
::requires "CilDecimal.cls"
::requires "CilDateTime.cls"
::requires "CilTypes.cls"
::requires "CilSqlConvert.cls"
::requires "CilCollections.cls"
::requires "CilDataTable.cls"
::requires "TSqlDialect.cls"
::options digits 45

::class CilSqlClient public
::constant module_version "0.1-dev32"
::constant module_lastChanged "2027-01-01"
::method init
  expose env sessions journal opened called
  use arg env
  called=""                                /* the name an Async method gives to its checks */
  opened=.directory~new                    /* number of a connection of the machine -> array(answer of open, connection).  Not state. */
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
  if member~right(5)=="Async" then return self~later(o,args,hosts,member,short,ms,space)
  select
    when short=="SqlConnection" then return self~connection(o,member,key,args,hosts)
    when short=="SqlCommand" then return self~command(o,member,key,args,ms,space)
    when short=="SqlParameterCollection" then return self~parameters(o,member,key,args,space)
    when short=="SqlParameter" then return self~parameter(o,member,key,args)
    when short=="SqlTransaction" then return self~transaction(o,member,key,args)
    when short=="SqlDataReader" | short=="DbDataReader" then return self~reader(o,member,key,args)
    when short=="SqlException" then return self~fault(o,member,args,space)
    when short=="SqlDataAdapter" then return self~adapter(o,member,key,args,space,hosts)
    when short=="SqlErrorCollection" then return self~faults(o,key,args)
    when short=="SqlError" then return self~oneFault(o,member,args,space)
    when short=="DbConnection" | short=="DbCommand" then self~no(o)
    otherwise self~no(o)
  end

::method argument
  expose env
  use arg text
  env~cpu~throw("System.ArgumentException",text,text)
/* The Async methods (dev22).  The work is done now; what came of it, a value or an exception, the task tells: at once when
   the client asks no server for it, else when the program waits (guest/Tasks.cs). */
::method later
  expose env called
  use arg o,args,hosts,member,short,ms,space
  t=self~this(o,args)
  what=member~left(member~length-5)
  kinds=o~paramTypes~copy; given=args~copy
  if kinds~items>0 then if kinds~lastItem=="valuetype System.Threading.CancellationToken" then do; kinds~delete(kinds~last); given~delete(given~last); end
  key=what"("kinds~toString("L",",")")"
  parse value o~returnType with "Task`1<" type
  if type\=="" then type=type~left(type~length-1)
  atOnce=(short~right(6)=="Reader")
  if type=="!!0" then type=o~methodTypes[1]
  called=member
  if short=="SqlCommand" | short=="DbCommand" then do
    called="BeginExecuteReader"; if what=="ExecuteNonQuery" then called="BeginExecuteNonQuery"
    if self~got(t,"connection",0)=0 & what\=="ExecuteScalar" then atOnce=.true
  end
  if key=="Open()" then do
    atOnce=(self~got(t,"open",0)=1 | self~got(t,"cs")==.nil)
    if \atOnce then atOnce=(self~idle(t)>0)      /* a connection that waits in the pool is there at once: as measured */
  end
  cpu=env~cpu
  yield=.nil; caught=.nil
  cpu~catching=.true; cpu~caught=.nil
  signal on syntax name failed
  select
    when key=="Open()" & short=="SqlConnection" then yield=self~connection(o,what,key,given,hosts)
    when short=="SqlCommand" & wordpos(what,"ExecuteNonQuery ExecuteScalar ExecuteReader")>0 then yield=self~command(o,what,key,given,ms,space)
    when atOnce & wordpos(what,"Read NextResult IsDBNull GetFieldValue")>0 then yield=self~reader(o,what,key,given)
    otherwise self~no(o)
  end
  signal off syntax
  cpu~catching=.false; called=""
told:
  if type\=="" & yield==.nil then yield=cilZero(type)
  if caught==.nil then caught=.CilValue~new("O",0)
  return .CilLater~new(type,yield,caught,atOnce)
failed:
  cpu~catching=.false; called=""
  caught=cpu~caught
  if caught==.nil then raise propagate          /* a refusal, or a fault of this program */
  signal told

::method no
  use arg o,why=""
  if why=="" then why="Modelled: SqlConnection (new, ConnectionString, Open, Close, Dispose, State, Database, DataSource, ConnectionTimeout, ServerVersion, ChangeDatabase, CreateCommand, BeginTransaction), SqlCommand (new, CommandText, CommandType.Text, CommandTimeout, Connection, Transaction, Parameters, CreateParameter, ExecuteNonQuery, ExecuteScalar, ExecuteReader with a CommandBehavior), SqlParameter and its collection (Add, AddWithValue, Clear, Contains, Count, the indexers), SqlDataReader (Read, NextResult, Close, FieldCount, HasRows, IsClosed, RecordsAffected, GetName, GetOrdinal, GetFieldType, GetDataTypeName, the indexers, GetValue, GetValues, IsDBNull and the Get of each type), SqlTransaction (Commit, Rollback, Dispose, Connection, IsolationLevel), SqlDataAdapter (new, SelectCommand, Fill of a DataTable or DataSet), SqlException (Errors, Number, Class, State, LineNumber, Server, Source, Procedure, Message).  The Async methods of Open, Execute... and of the reader.  Not: save points, the Update of an adapter, SqlBulkCopy, Entity Framework."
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
    self~put(t,"hosts",hosts)
    if key==".ctor()" then return .nil
    if key\==".ctor(string)" then self~no(o)
    self~connectionText(o,t,self~text(o,args[2]))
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
      if key=="Dispose()" then self~connectionText(o,t,"")      /* it forgets where it went */
      return .nil
    end
    when key=="set_ConnectionString(string)" then do
      if open=1 then self~invalid("Not allowed to change the 'ConnectionString' property. The connection's current state is open.")
      self~connectionText(o,t,self~text(o,args[2]))
      return .nil
    end
    when key=="get_ConnectionString()" then return self~str(self~got(t,"raw",""))
    when key=="CreateCommand()" then do
      c=self~new(self~heap~at("SQL.NAMESPACE")".SqlCommand")
      self~put(c,"connection",t~v)
      return c
    end
    when key=="get_State()" then return .CilValue~new("I4",open)
    when key=="get_Database()" then do
      if open=1 then return self~str(self~got(t,"database"))
      if cs==.nil then return self~str("")
      return self~str(cs["database"])
    end
    when key=="get_ConnectionTimeout()" then do
      if cs==.nil then return self~int(15)
      return self~int(cs["timeout"])
    end
    when key=="get_DataSource()" then do
      if cs==.nil then return self~str("")
      return self~str(cs["server"])
    end
    when key=="get_ServerVersion()" then do
      if open\=1 then self~no(o,"ServerVersion of a closed connection is not modelled.")
      return self~str("15.00.2000")        /* what mssqlshim says in its login answer */
    end
    when key=="BeginTransaction()" | key=="BeginTransaction(valuetype System.Data.IsolationLevel)" then do
      level=4096
      if args~items=2 then level=args[2]~v
      if level=-1 then level=4096
      if wordpos(level,"4096 65536 1048576")=0 then self~no(o,"The isolation levels ReadUncommitted, Chaos and Snapshot are not modelled.")
      if open\=1 then self~invalid("BeginTransaction requires an open and available Connection. The connection's current state is closed.")
      self~busy(t,"Command")
      if self~got(t,"transaction",0)\=0 then self~invalid("SqlConnection does not support parallel transactions.")
      self~raiseFirst(self~ask(t,"BEGIN TRANSACTION",.nil,"begin"))
      tx=self~new(self~heap~at("SQL.NAMESPACE")".SqlTransaction")
      self~put(tx,"connection",t~v)
      self~put(tx,"level",level)
      self~put(t,"transaction",tx~v)
      return tx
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

/* A connection string is given: its text, its parts, and the text without the password, which is what ConnectionString
   says after the first Open unless Persist Security Info=true (dev20). */
::method connectionText
  use arg o,t,text
  self~put(t,"raw",text)
  if text=="" then do; self~put(t,"cs",.nil); return; end
  self~put(t,"cs",self~parseString(o,text))

/* The parts of a connection string.  The rules and the texts of the exceptions were measured on System.Data.SqlClient;
   the list of keywords is that of lane virtual-ad's AdSqlNet (dev19). */
::method parseString
  use arg o,given
  cs=given~strip("T")                          /* blanks at the end are not part of anything */
  d=.directory~new
  d["server"]=""; d["database"]=""; d["user"]=""; d["password"]=""; d["windows"]=.false; d["timeout"]=15; d["encrypt"]=.nil
  known=.directory~new
  do pair over self~keywords~makeArray(",")
    parse var pair key "=" to
    known[key]=to
  end
  d["persist"]=.false; d["pooling"]="true"; hidden=""; secret=.false; from=1
  rest=cs
  do while rest~strip~strip("L",";")\==""
    rest=rest~strip~strip("L",";")~strip
    start=cs~length-rest~length
    e=rest~pos("=")
    if e=0 then self~badFormat(start)
    key=rest~left(e-1)~strip~lower
    if key~pos(";")>0 then self~badFormat(start)
    if key=="" then self~badFormat(start)
    rest=rest~substr(e+1)~strip("L")
    q=rest~left(1)
    if q=="'" | q=='"' then do
      p=rest~pos(q,2)
      do while p>0 & rest~substr(p+1,1)==q
        rest=rest~left(p)||rest~substr(p+2)
        p=rest~pos(q,p+1)
      end
      if p=0 then self~badFormat(start)
      value=rest~substr(2,p-2)
      rest=rest~substr(p+1)~strip("L")
      if rest\=="" then if rest~left(1)\==";" then self~badFormat(start)
    end
    else do
      p=rest~pos(";"); if p=0 then p=rest~length+1
      value=rest~left(p-1)~strip
      rest=rest~substr(p)
    end
    to=known~at(key)
    upto=cs~length-rest~length                 /* this part, with the ; behind it */
    if rest~left(1)==";" then upto=upto+1
    if to=="password" then secret=.true
    else hidden=hidden||cs~substr(from,upto-from+1)
    from=upto+1
    if to==.nil then do
      do other over self~otherKeywords~makeArray(",")        /* the client takes these: we do not */
        if other==key then self~no(o,'The connection string keyword "'key'" is not read.')
      end
      self~argument("Keyword not supported: '"key"'.")
    end
    select
      when to=="windows" | to=="encrypt" | to=="mars" | to=="persist" then do
        yes=wordpos(value~lower,"true yes sspi mandatory strict")>0
        if \yes then if wordpos(value~lower,"false no optional")=0 then self~argument("Invalid value for key '"key"'.")
        if to=="mars" then do; if yes then self~no(o,"MultipleActiveResultSets is not modelled."); end
        else d[to]=yes
      end
      when to=="timeout" then do
        if \value~datatype("W") then self~argument("Invalid value for key '"key"'.")
        if value<0 then self~argument("Invalid value for key '"key"'.")
        d[to]=value
      end
      otherwise d[to]=value
    end
  end
  d["shown"]=given; d["given"]=given
  if secret & \d["persist"] then d["shown"]=hidden
  return d
::method keywords private
  return "server=server,data source=server,address=server,addr=server,network address=server,database=database,initial catalog=database,integrated security=windows,trusted_connection=windows,user id=user,uid=user,user=user,password=password,pwd=password,connect timeout=timeout,connection timeout=timeout,timeout=timeout,encrypt=encrypt,trustservercertificate=trust,trust server certificate=trust,application name=app,app=app,pooling=pooling,multipleactiveresultsets=mars,multiple active result sets=mars,persist security info=persist,persistsecurityinfo=persist,workstation id=wsid,wsid=wsid,current language=language,packet size=packet,min pool size=min,max pool size=max"
::method otherKeywords private
  return "applicationintent,application intent,asynchronous processing,async,attachdbfilename,extended properties,initial file name,authentication,column encryption setting,connect retry count,connectretrycount,connect retry interval,connectretryinterval,connection lifetime,load balance timeout,connection reset,context connection,current language,enlist,failover partner,multisubnetfailover,multi subnet failover,net,network,network library,replication,transaction binding,transparentnetworkipresolution,type system version,user instance,enclave attestation url,attestation protocol,poolblockingperiod,pool blocking period"
::method badFormat private
  use arg index
  self~argument("Format of the initialization string does not conform to specification starting at index" index".")

/* The pool, as far as a program can see it: how many connections with this text were closed and wait (dev22). */
::method poolKey private
  use arg t
  cs=self~got(t,"cs")
  if cs==.nil then return ""
  if wordpos(cs["pooling"]~lower,"false no")>0 then return ""
  return "SQL.IDLE."c2x(cs["given"])
::method idle
  use arg t
  k=self~poolKey(t)
  if k=="" then return 0
  n=self~heap~at(k); if n==.nil then n=0
  return n
::method pool private
  use arg t,change
  k=self~poolKey(t)
  if k\=="" then self~heap~set(k,max(0,self~idle(t)+change))

::method open
  expose env sessions opened
  use arg o,t,cs
  self~openIt(o,t,cs)
  self~pool(t,-1)
::method openIt private
  expose env sessions opened
  use arg o,t,cs
  hosts=self~got(t,"hosts")
  self~put(t,"raw",cs["shown"])
  wanted=cs["database"]; if wanted=="" then wanted="master"
  generation=self~got(t,"generation",0)+1
  if hosts~hasMethod("connectionFor") then do
    id=t~v"."generation
    answer=opened[id]                          /* a step back does not ask the server to open again */
    if answer==.nil then do
      w=hosts~connectionFor(self~spec(cs))
      if w\==.nil then do
        answer=w~open
        opened[id]=.array~of(answer,w)
        answer=opened[id]
        sessions[id]=w
      end
    end
    if answer\==.nil then do
      reply=answer[1]
      if reply==.nil then self~lost(cs["server"])
      if \reply~ok then self~throwErrors(self~told(reply~errors),cs["server"])
      self~put(t,"generation",generation)
      self~put(t,"wire",1)
      self~put(t,"open",1)
      self~put(t,"reader",0)
      if reply~database\=="" then wanted=reply~database
      self~put(t,"database",wanted)
      return
    end
  end
  house=hosts~houseFor(cs["server"])
  if house==.nil then call fault "NOT_MODELLED",'opening a connection to "'cs["server"]'"',"The host has no database house for that server name."
  user=cs["user"]; if user=="" then user="sa"
  if \house~exists(wanted) then do
    self~throwErrors(.array~of(.array~of(4060,11,1,'Cannot open database "'wanted'" requested by the login. The login failed.',65536),-
      .array~of(18456,14,1,"Login failed for user '"user"'.",65536)),cs["server"])
  end
  self~put(t,"generation",generation)
  self~put(t,"wire",0)
  self~put(t,"user",user)
  self~put(t,"house",house)
  self~put(t,"open",1)
  self~put(t,"reader",0)
  self~put(t,"database",house~nameOf(wanted))

::method spec                              /* what a machine's own connection is made from */
  use arg cs
  d=.directory~new
  do k over .array~of("server","database","user","password","windows","timeout")
    d[k]=cs[k]
  end
  provider="System"
  if self~heap~at("SQL.NAMESPACE")~left(10)=="Microsoft." then provider="Microsoft"
  d["provider"]=provider
  encrypt=cs["encrypt"]; if encrypt==.nil then encrypt=(provider=="Microsoft")
  d["encrypt"]=encrypt
  return d

::method told                              /* the errors of an answer of the machine's connection -> array(number, class, state, text, line or .nil) */
  use arg errors
  list=.array~new
  do e over errors
    line=.nil
    if e~isA(.Directory) then do               /* e~line = 3 puts it under LINE, e["line"] = 3 under line (dev32; seen by lane steel-cage-machines) */
      line=e["LINE"]; if line==.nil then line=e["line"]
    end
    else if e~hasMethod("line") then line=e~line
    list~append(.array~of(e~number,e~severity,e~state,e~message,line))
  end
  return list

::method lost                              /* the line to the server broke; number, class and state as AdSqlNet gives them */
  use arg server
  self~throwErrors(.array~of(.array~of(10054,20,0,"A transport-level error has occurred when receiving results from the server. (provider: TCP Provider, error: 0 - An existing connection was forcibly closed by the remote host.)",.nil)),server)

::method close
  expose sessions
  use arg t
  if self~got(t,"open",0)\=1 then return
  reader=self~got(t,"reader",0)
  if reader\=0 then self~put(.CilValue~new("O",reader),"closed",1)
  self~put(t,"reader",0)
  self~put(t,"open",0)
  self~pool(t,1)
  tx=self~got(t,"transaction",0)                /* an open transaction is gone with the connection */
  if tx\=0 then self~put(.CilValue~new("O",tx),"done",1)
  self~put(t,"transaction",0)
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
  expose env journal sessions opened
  use arg t,sql,parameters,op="query"
  n=self~heap~at("SQL.ASKED"); if n==.nil then n=0
  n=n+1
  self~heap~set("SQL.ASKED",n)
  signature=t~v"."self~got(t,"generation")"|"op"|"sql
  if self~got(t,"wire",0)=1 then do
    if parameters\==.nil then do p over parameters
      v=p[3]; if v==.nil then v="NULL"; else v="="v
      signature=signature"|"p[1] p[2] v
    end
    kept=journal[n]
    if kept\==.nil then if kept["signature"]==signature then do
      self~put(t,"database",kept["database"])
      return kept
    end
    return self~over(t,sql,parameters,op,n,signature)
  end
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
        do c over a~columns
          type=c~type~upper; if type=="MONEY" then if c~precision=10 then type="SMALLMONEY"       /* MONEY and SMALLMONEY too, from mssqlshim 0.1-dev16 (dev25) */
          columns~append(.array~of(c~name,type,c~length,c~precision,c~scale,c~nullable,c~identity))
        end
        rows=.array~new
        do row over a~rows; rows~append(row~copy); end
        list~append(.array~of("ROWS",columns,rows))
      end
      when a~kind=="DONE" then list~append(.array~of("DONE",a~word,a~count))
      when a~kind=="ERROR" then list~append(.array~of("ERROR",a~fault~number,a~fault~class,a~fault~state,a~fault~message,a~fault~line))
      otherwise nop                        /* an information message: it goes to InfoMessage, which is not modelled */
    end
  end
  r["answers"]=list
  r["unordered"]=.false
  r["server"]=self~got(t,"cs")["server"]
  journal[n]=r
  self~put(t,"database",r["database"])
  return r

/* The same over a connection of the machine.  The answer is put in the form of ask: the tables, then the counts that
   are not those of a table, then the errors. */
::method over
  expose sessions opened journal
  use arg t,sql,parameters,op,n,signature
  id=t~v"."self~got(t,"generation")
  w=sessions[id]
  if w==.nil then do                           /* closed, then stepped back before the close: a new line */
    w=opened[id][2]
    reply=w~open
    if reply==.nil then self~lost(self~got(t,"cs")["server"])
    sessions[id]=w
  end
  select
    when op=="begin" then reply=w~begin
    when op=="commit" then reply=w~commit
    when op=="rollback" then reply=w~rollback
    when parameters==.nil then reply=w~query(sql)
    otherwise reply=w~execute(sql,parameters)
  end
  if reply==.nil then do
    self~close(t)
    self~pool(t,-1)                            /* a broken connection does not go back */
    self~lost(self~got(t,"cs")["server"])
  end
  r=.directory~new
  r["signature"]=signature
  database=reply~database; if database=="" then database=self~got(t,"database")
  r["database"]=database
  list=.array~new
  counts=reply~counts~copy
  do table over reply~results
    columns=.array~new
    do c over table["columns"]; columns~append(.array~of(c~name,c~type~upper)); end
    rows=.array~new
    do row over table["rows"]; rows~append(row~copy); end
    list~append(.array~of("ROWS",columns,rows))
    at=counts~index(table["rows"]~items); if at\==.nil then counts~delete(at)
  end
  do count over counts
    list~append(.array~of("DONE","UPDATE",count))
  end
  do e over self~told(reply~errors)
    list~append(.array~of("ERROR",e[1],e[2],e[3],e[4],e[5]))
  end
  r["unordered"]=.true                         /* where a count or an error stood between the tables is not told */
  r["server"]=self~got(t,"cs")["server"]
  r["answers"]=list
  journal[n]=r
  self~put(t,"database",database)
  return r

/* SqlException: its Number, Class, State and LineNumber are those of the first error, its Message is a line for each. */
::method raiseFirst
  use arg r
  list=.array~new
  do a over r["answers"]
    if a[1]=="ERROR" then list~append(a~section(2))
  end
  if list~items>0 then self~throwErrors(list,r["server"])
::method throwErrors                       /* list: arrays of number, class, state, text, line (or .nil) */
  expose env
  use arg list,server
  type=self~heap~at("SQL.NAMESPACE"); if type==.nil then type="System.Data.SqlClient"
  message=""
  do e over list
    if message\=="" then message=message||"0A"x
    message=message||e[4]
  end
  n=self~new(type".SqlException")
  self~heap~setField(n~v,"System.Exception::_message",self~str(message))
  self~heap~setField(n~v,"System.Exception::_hresult",.CilValue~new("I4",-2146232060))       /* 0x80131904 (dev24) */
  self~put(n,"errors",list)
  self~put(n,"server",server)
  env~cpu~raise(n,message)

::method fault
  use arg o,member,args,space
  t=self~this(o,args)
  list=self~got(t,"errors")
  if list==.nil then self~no(o,"A SqlException that no server gave is not modelled.")
  if member=="get_Errors" then do
    n=self~got(t,"collection",0)
    if n=0 then do
      c=self~new(space".SqlErrorCollection")
      a=self~heap~newArray("class" space".SqlError",list~items)
      do k=1 to list~items
        e=self~new(space".SqlError")
        self~put(e,"error",list[k]); self~put(e,"server",self~got(t,"server"))
        self~heap~setElement(a,k-1,e)
      end
      self~put(c,"array",a); self~put(c,"count",list~items)
      n=c~v; self~put(t,"collection",n)
    end
    return .CilValue~new("O",n)
  end
  return self~ofError(o,member,list[1],self~got(t,"server"),space)
::method ofError
  use arg o,member,e,server,space
  select case member
    when "get_Number" then return self~int(e[1])
    when "get_Class" then return self~int(e[2])
    when "get_State" then return self~int(e[3])
    when "get_Message" then return self~str(e[4])
    when "get_LineNumber" then do
      if e[5]==.nil then self~no(o,"The connection of this machine does not tell the line of an error.")
      return self~int(e[5])
    end
    when "get_Server" then return self~str(server)
    when "get_Procedure" then return self~str("")
    when "get_Source" then do
      if space~left(10)=="Microsoft." then return self~str("Core Microsoft SqlClient Data Provider")
      return self~str("Core .Net SqlClient Data Provider")
    end
    otherwise self~no(o)
  end
::method oneFault
  use arg o,member,args,space
  t=self~this(o,args)
  if member=="ToString" then return self~str(self~shown(t))
  return self~ofError(o,member,self~got(t,"error"),self~got(t,"server"),space)
::method faults                            /* SqlErrorCollection */
  expose env
  use arg o,key,args
  t=self~this(o,args)
  count=self~got(t,"count"); a=self~got(t,"array")
  select case key
    when "get_Count()" then return self~int(count)
    when "get_Item(int32)" then do
      if args[2]~v<0 | args[2]~v>=count then do
        m="Index was out of range. Must be non-negative and less than the size of the collection. (Parameter 'index')"
        env~cpu~throw("System.ArgumentOutOfRangeException",m,m)
      end
      return self~heap~element(a,args[2]~v)
    end
    when "GetEnumerator()" then return .CilCollections~new(env)~arrayEnumerate(o,.array~of(.CilValue~new("O",a)))
    otherwise self~no(o)
  end
::method shown                             /* the text of an object of SqlClient that has a ToString of its own, or .nil */
  use arg t
  type=self~heap~object(t~v)~type~substr(7)
  if type~right(9)==".SqlError" then return type":" self~got(t,"error")[4]
  if type~right(13)==".SqlParameter" then return self~got(t,"given","")
  return .nil

/* A reader that is open holds its connection. */
::method busy
  use arg t,word
  if self~got(t,"reader",0)\=0 then self~invalid("There is already an open DataReader associated with this" word "which must be closed first.")

/* ---- SqlCommand ---- */
::method command
  expose env
  use arg o,member,key,args,ms,space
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
        if n>3 then self~no(o)
        self~put(t,"connection",args[3]~v)
        if n=3 then self~put(t,"transaction",args[4]~v)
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
    when member=="set_CommandTimeout" then do
      if args[2]~v<0 then self~argument("Invalid CommandTimeout value" args[2]~v"; the value must be >= 0. (Parameter 'CommandTimeout')")
      self~put(t,"timeout",args[2]~v)
    end
    when member=="get_CommandTimeout" then return self~int(self~got(t,"timeout",30))
    when member=="set_CommandType" then do
      n=args[2]~v
      if n=512 then do
        m="The CommandType enumeration value, 512, is not supported by the .NET Framework SqlClient Data Provider. (Parameter 'CommandType')"
        if ms then self~no(o,"CommandType.TableDirect was measured on System.Data.SqlClient only.")
        env~cpu~throw("System.ArgumentOutOfRangeException",m,m)
      end
      if n\=1 & n\=4 then self~no(o)
      self~put(t,"kind",n)
    end
    when member=="get_CommandType" then return self~int(self~got(t,"kind",1))
    when key=="Prepare()" then self~prepare(o,t)
    when member=="CreateParameter" then return self~new(space".SqlParameter")
    when member=="get_Transaction" then do
      tx=self~got(t,"transaction",0)
      if tx\=0 then if self~got(.CilValue~new("O",tx),"done",0)=1 then tx=0
      return .CilValue~new("O",tx)
    end
    when member=="set_Transaction" then do
      if args[2]~kind\=="O" then self~no(o)
      self~put(t,"transaction",args[2]~v)
    end
    when member=="get_Parameters" then do
      p=self~got(t,"parameters",0)
      if p=0 then do
        list=self~new(self~heap~at("SQL.NAMESPACE")".SqlParameterCollection")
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
      return self~int(self~changed(o,r["answers"]))
    end
    when key=="ExecuteScalar()" then do
      r=self~execute(o,t,"ExecuteScalar",ms)
      if \self~upToTable(r) then return null     /* an error behind the first table is not told: as measured */
      do a over r["answers"]
        if a[1]\=="ROWS" then iterate
        if a[3]~items=0 then return null
        return self~object(o,a[2][1][2],a[3][1][1])
      end
    end
    when key=="ExecuteReader()" | key=="ExecuteReader(valuetype System.Data.CommandBehavior)" then do
      how=0; if args~items=2 then how=args[2]~v
      if wordpos(how,"0 1 8 16 32")=0 then self~no(o,"CommandBehavior is modelled for Default, SingleResult, SingleRow, SequentialAccess and CloseConnection, one at a time.")
      r=self~execute(o,t,"ExecuteReader",ms)
      ignore=self~upToTable(r)
      answers=r["answers"]
      sets=.array~new; late=.array~new; counts=.array~new; before=.array~new
      do a over answers
        if a[1]=="ERROR" then late[sets~items]~append(a~section(2))
        else if a[1]=="DONE" then before~append(a)
        else do
          sets~append(a)
          late~append(.array~new)              /* the errors between this table and the next */
          counts~append(self~changed(o,before))
        end
      end
      if how=1 | how=8 then do
        any=.false
        do one over late; if one~items>0 then any=.true; end
        if any then self~no(o,"An error behind the first result with CommandBehavior.SingleResult or SingleRow is not modelled.")
        if sets~items>1 then sets=sets~section(1,1)
        if how=8 & sets~items=1 then if sets[1][3]~items>1 then sets[1]=.array~of("ROWS",sets[1][2],sets[1][3]~section(1,1))
      end
      reader=self~new(space".SqlDataReader")
      counts~append(self~changed(o,before))
      self~put(reader,"sets",sets)
      self~put(reader,"late",late)
      self~put(reader,"server",r["server"])
      self~put(reader,"counts",counts)
      self~put(reader,"unordered",r["unordered"])
      self~put(reader,"how",how)
      self~resultSet(reader,1)
      self~put(reader,"closed",0)
      c=.CilValue~new("O",self~got(t,"connection"))
      self~put(reader,"connection",c~v)
      self~put(c,"reader",reader~v)
      return reader
    end
    otherwise self~no(o)
  end
  return .nil

/* The errors in front of the first table are thrown; what stands behind it waits until the program reads on.
   -> is there a table? */
::method upToTable
  use arg r
  list=.array~new; table=.false
  do a over r["answers"] until table
    if a[1]=="ERROR" then list~append(a~section(2))
    if a[1]=="ROWS" then table=.true
  end
  if list~items>0 then self~throwErrors(list,r["server"])
  return table
/* The rows that INSERT, UPDATE and DELETE changed, together; -1 when none of them told a number. */
::method changed
  use arg o,answers
  total=-1
  do a over answers
    if a[1]\=="DONE" then iterate
    if a[2]=="MERGE" then self~no(o,"The count of MERGE is not modelled.")
    if wordpos(a[2],"INSERT UPDATE DELETE")=0 then iterate
    if a[3]==.nil then iterate
    if total<0 then total=0
    total=total+a[3]
  end
  return total

/* Prepare tells what is missing of the parameters, in the client's order; a prepared command answers as any other. */
::method prepare
  use arg o,t
  list=self~got(t,"parameters",0)
  if list=0 then return
  items=self~got(.CilValue~new("O",list),"items")
  if items~items=0 then return
  c=self~got(t,"connection",0)
  if c=0 then self~no(o,"Prepare without a connection is not modelled.")
  if self~got(.CilValue~new("O",c),"open",0)\=1 then self~no(o,"Prepare on a closed connection is not modelled.")
  do p over items
    if self~got(p,"type")==.nil then self~invalid("SqlCommand.Prepare method requires all parameters to have an explicitly set type.")
    n=self~got(p,"type")
    if wordpos(n,"3 10 12 22")>0 then if self~got(p,"size",0)=0 then self~invalid("SqlCommand.Prepare method requires all variable length parameters to have an explicitly set non-zero Size.")
    if n=5 then if self~got(p,"precision",0)=0 & self~got(p,"scale",0)=0 then self~invalid("SqlCommand.Prepare method requires parameters of type 'Decimal' have an explicitly set Precision and Scale.")
  end

/* The checks of the Execute methods, and the request. */
::method execute
  expose env called
  use arg o,t,what,ms
  if called\=="" then what=called
  c=self~got(t,"connection",0)
  if c=0 then do
    if called\=="" then self~invalid("Invalid operation. The connection is closed.")
    self~invalid(what": Connection property has not been initialized.")
  end
  c=.CilValue~new("O",c)
  if self~got(c,"open",0)\=1 then self~invalid(what "requires an open and available Connection. The connection's current state is closed.")
  if ms then self~busy(c,"Connection"); else self~busy(c,"Command")
  pending=self~got(c,"transaction",0)
  mine=self~got(t,"transaction",0)
  if mine\=0 then if self~got(.CilValue~new("O",mine),"done",0)=1 then mine=0      /* a finished one is no transaction */
  if mine\=pending then do
    if mine\=0 then self~no(o,"A command with the transaction of another connection is not modelled.")
    self~invalid(what "requires the command to have a transaction when the connection assigned to the command is in a pending local transaction.  The Transaction property of the command has not been initialized.")
  end
  sql=self~got(t,"text","")
  if sql=="" then self~invalid(what": CommandText property has not been initialized")
  list=self~got(t,"parameters",0)
  parameters=.nil
  if self~got(t,"kind",1)=4 then do              /* CommandType.StoredProcedure (dev21): EXEC of the name with each parameter by its name */
    if verify(sql,xrange("A","Z")xrange("a","z")"0123456789_.[]#")>0 then self~no(o,"This name of a stored procedure is not modelled.")
    sql="EXEC" sql; between=" "
    if list\=0 then do p over self~got(.CilValue~new("O",list),"items")
      sql=sql||between||self~got(p,"name")"="self~got(p,"name"); between=", "
    end
  end
  if list\=0 then do
    items=self~got(.CilValue~new("O",list),"items")
    if items~items>0 then do
      self~supplied(o,c,sql,items)
      if self~got(c,"wire",0)=1 then do
        parameters=.array~new
        do p over items; parameters~append(self~wired(o,p)); end
      end
      else do
        parameters=.directory~new
        do p over items
          typed=self~bound(o,p)
          if typed~hasMethod("declare") then typed~declare(self~declaredType(o,p,typed))      /* mssqlshim 0.1-dev15 and later (dev24) */
          parameters[self~got(p,"name")]=typed
        end
      end
    end
  end
  return self~ask(c,sql,parameters)

/* A parameter whose value is null is declared and not sent; SQL Server then says 8178.  Ganger 0.1-dev11 takes it as NULL,
   so this text is not measured: it is SQL Server's, and lane virtual-ad's client says the same. */
::method supplied
  use arg o,c,sql,items
  bad=.nil
  do p over items
    v=self~got(p,"value")
    if v==.nil then gone=.true; else gone=(v~kind=="O" & v~v=0)
    if gone & bad==.nil then bad=p
  end
  if bad==.nil then return
  t=""
  do p over items
    if t\=="" then t=t","
    t=t||self~got(p,"name") self~declared(o,p)
  end
  said="("t")"sql
  if said~length>60 then self~no(o,"A parameter without a value in a text this long: where SQL Server cuts it in its message was not measured.")
  self~throwErrors(.array~of(.array~of(8178,16,1,"The parameterized query '"said"' expects the parameter '"self~got(bad,"name")"', which was not supplied.",1)),self~got(c,"cs")["server"])
/* the type that the client declares for a parameter, for a call in the same process (dev24) */
::method declaredType
  use arg o,p,typed
  numbers="0 bigint 2 bit 3 nvarchar(4000) 4 datetime 6 float 8 int 9 money 10 nvarchar(4000) 11 ntext 12 nvarchar(4000) 13 float 14 uniqueidentifier 15 smalldatetime 16 smallint 17 smallmoney 18 text 20 tinyint 22 varchar(8000) 31 date 33 datetime2"
  n=self~got(p,"type"); kind=""
  if n==.nil then do
    v=self~got(p,"value"); kind=self~heap~object(v~v)~type
    w=wordpos(kind~translate("_"," "),"string class_System.DBNull box_int64 box_int32 box_int16 box_uint8 box_bool box_float64 box_valuetype_System.DateTime box_valuetype_System.Guid")
    if w>0 then return word("nvarchar(4000) nvarchar(4000) bigint int smallint tinyint bit float datetime uniqueidentifier",w)
  end
  else do
    w=wordpos(n,numbers); if w>0 then return numbers~word(w+1)
  end
  text=typed~value                             /* a decimal: as many digits as it has */
  if text==.nil then return "decimal(18,0)"
  parse value text~changeStr("-","") with whole "." fraction
  digits=whole~strip("L","0")~length+fraction~length
  return "decimal("max(1,digits)","fraction~length")"
::method declared
  use arg o,p
  n=self~got(p,"type")
  if n\==.nil then select case n
    when 0 then return "bigint"
    when 2 then return "bit"
    when 8 then return "int"
    when 16 then return "smallint"
    when 20 then return "tinyint"
    when 6 then return "float"
    when 4 then return "datetime"
    otherwise nop
  end
  v=self~got(p,"value")
  if v==.nil then return "nvarchar(4000)"
  if v~v=0 then return "nvarchar(4000)"
  type=self~heap~object(v~v)~type
  select case type
    when "box int32" then return "int"
    when "box int64" then return "bigint"
    when "box int16" then return "smallint"
    when "box uint8" then return "tinyint"
    when "box bool" then return "bit"
    when "box float64" then return "float"
    when "string" then do
      n=self~heap~object(v~v)~length
      if n=0 then n=4000
      return "nvarchar("n")"
    end
    otherwise self~no(o,"How this parameter is declared beside one without a value is not modelled.")
  end

/* ---- parameters ---- */
/* A parameter as a connection of the machine takes it: array(name, type, text or .nil).  Only the types that lane
   virtual-ad's client sends (its answer REQ-00018129). */
::method wired
  expose env
  use arg o,p
  typed=self~bound(o,p)
  dbType=self~got(p,"type")
  if dbType\==.nil then select case dbType
    when 0 then type="BIGINT"
    when 2 then type="BIT"
    when 8, 16, 20 then type="INT"
    when 3, 10, 11, 12, 18, 22 then type="NVARCHAR"
    when 5, 6, 9, 13, 17 then type="DECIMAL"
    otherwise self~no(o,"A date or a uniqueidentifier parameter over a network connection is not modelled.")
  end
  else do
    v=self~got(p,"value")
    kind=self~heap~object(v~v)~type
    select
      when kind=="string" | kind=="class System.DBNull" then type="NVARCHAR"
      when kind=="box int32" | kind=="box int16" | kind=="box uint8" then type="INT"
      when kind=="box int64" then type="BIGINT"
      when kind=="box bool" then type="BIT"
      when kind=="box float64" | kind=="box valuetype System.Decimal" then type="DECIMAL"
      otherwise self~no(o,"A date or a uniqueidentifier parameter over a network connection is not modelled.")
    end
  end
  return .array~of(self~got(p,"name"),type,typed~value)

::method resultSet                         /* the reader stands before the first row of result set n; past the last there is none */
  use arg reader,n
  sets=self~got(reader,"sets")
  self~put(reader,"set",n)
  self~put(reader,"at",0)
  if n<=sets~items then do; self~put(reader,"columns",sets[n][2]); self~put(reader,"rows",sets[n][3]); end
  else do; self~put(reader,"columns",.array~new); self~put(reader,"rows",.array~new); end

::method parameters
  use arg o,member,key,args,space
  t=self~this(o,args)
  if key=="get_Count()" then return self~int(self~got(t,"items")~items)
  if key=="Clear()" then do
    do p over self~got(t,"items"); self~put(p,"owned",0); end
    self~put(t,"items",.array~new)
    return .nil
  end
  if key=="get_Item(int32)" then do
    items=self~got(t,"items"); k=args[2]~v
    if k<0 | k>=items~items then self~outside("Invalid index" k "for this SqlParameterCollection with Count="items~items".")
    return items[k+1]
  end
  if key=="get_Item(string)" | key=="Contains(string)" then do      /* by the name as it was given: "i" and "@i" are two names */
    name=self~text(o,args[2]); found=.nil
    do p over self~got(t,"items")
      if found==.nil then if self~got(p,"given")==name then found=p
    end
    do p over self~got(t,"items")
      if found==.nil then if self~got(p,"given")~caselessEquals(name) then found=p
    end
    if member=="Contains" then return self~int(found\==.nil)
    article="An"; if space~left(10)=="Microsoft." then article="A"
    if found==.nil then self~outside(article "SqlParameter with ParameterName '"name"' is not contained by this SqlParameterCollection.")
    return found
  end
  if key~left(4)=="Add(" & key~pos(".SqlParameter)")>0 then do      /* a parameter made with new (dev18) */
    p=args[2]
    if p~kind\=="O" then self~no(o)
    if p~v=0 then self~no(o,"Adding a null parameter is not modelled.")
    if self~got(p,"owned",0)=1 then self~argument("The SqlParameter is already contained by another SqlParameterCollection.")
    self~store(o,t,p,self~got(p,"given",""))
    return p
  end
  adding="Add(string,valuetype System.Data.SqlDbType)"
  if key\=="AddWithValue(string,object)" & key\==adding & key\=="Add(string,valuetype System.Data.SqlDbType,int32)" then self~no(o)
  name=self~text(o,args[2])
  p=self~new(space".SqlParameter")
  if member=="AddWithValue" then self~put(p,"value",args[3])
  else do
    self~put(p,"type",args[3]~v)
    if args~items=4 then self~put(p,"size",args[4]~v)
  end
  self~store(o,t,p,name)
  return p

::method outside
  expose env
  use arg m
  env~cpu~throw("System.IndexOutOfRangeException",m,m)
::method store                             /* a parameter goes into a collection under its name, with an @ */
  use arg o,t,p,name
  if name=="" then self~no(o,"A parameter without a name is not modelled.")
  self~put(p,"given",name)
  if name~left(1)\=="@" then name="@"name
  items=self~got(t,"items")~copy
  do other over items
    if self~got(other,"name")~caselessEquals(name) then self~no(o,"Two parameters of one name are not modelled.")
  end
  self~put(p,"name",name)
  self~put(p,"owned",1)
  items~append(p)
  self~put(t,"items",items)

::method parameter
  use arg o,member,key,args
  t=self~this(o,args)
  select
    when member==".ctor" then do                /* new SqlParameter(name, value) and (name, SqlDbType [, size]) (dev18) */
      n=o~paramTypes~items
      if n=0 then return .nil
      if n<2 | n>3 then self~no(o)
      self~put(t,"given",self~text(o,args[2]))
      if n=2 & o~paramTypes[2]=="object" then self~put(t,"value",args[3])
      else do
        if o~paramTypes[2]\=="valuetype System.Data.SqlDbType" then self~no(o)
        self~put(t,"type",args[3]~v)
        if n=3 then self~put(t,"size",args[4]~v)
      end
    end
    when member=="ToString" | member=="get_ParameterName" then return self~str(self~got(t,"given",""))
    when member=="set_ParameterName" then do
      if self~got(t,"owned",0)=1 then self~no(o,"A new name for a parameter that is in a collection is not modelled.")
      self~put(t,"given",self~text(o,args[2]))
    end
    when member=="set_SqlDbType" then self~put(t,"type",args[2]~v)
    when member=="get_SqlDbType" then do
      n=self~got(t,"type")
      if n==.nil then self~no(o,"The SqlDbType of a parameter that was given none is not modelled.")
      return self~int(n)
    end
    when member=="get_Value" then do
      v=self~got(t,"value")
      if v==.nil then self~no(o,"The Value of a parameter that was never set is not modelled.")
      return v
    end
    when member=="set_Value" then self~put(t,"value",args[2])
    when member=="set_Size" then self~put(t,"size",args[2]~v)
    when member=="set_Precision" then self~put(t,"precision",wrap(args[2]~v,1))
    when member=="set_Scale" then self~put(t,"scale",wrap(args[2]~v,1))
    otherwise self~no(o)
  end
  return .nil

/* The value of a parameter as it goes to the server.  Without a SqlDbType (AddWithValue) its own type says; with one the
   client converts it (CilSqlConvert.cls). */
::method bound
  expose env
  use arg o,p
  v=self~got(p,"value")
  dbType=self~got(p,"type")
  if dbType==.nil then return self~typed(o,v)
  if v~kind\=="O" then self~no(o)
  if self~heap~object(v~v)~type=="class System.DBNull" then return .TSqlTyped~new(.nil,.true)
  typed=.CilSqlConverter~new(env,self)~sent(o,dbType,v)
  text=typed~value
  if wordpos(dbType,"3 10 11 12 18 22")>0 then do
    size=self~got(p,"size",0)
    ascii=(verify(text,xrange("00"x,"7F"x))=0)
    if dbType=22 | dbType=3 | dbType=18 then if \ascii then self~no(o,"A VarChar or Char parameter with characters beyond ASCII is not modelled.")
    if size>0 then if text~length>size then do
      if \ascii then self~no(o,"A text with characters beyond ASCII that is longer than the parameter's Size is not modelled.")
      text=text~left(size)
    end
    return .TSqlTyped~new(text,.true)
  end
  if dbType=5 then do
    parse var text whole "." fraction
    scale=self~got(p,"scale",0); precision=self~got(p,"precision",0)
    if scale>0 then if fraction~length>scale then self~no(o,"A decimal with more places than the parameter's Scale is not modelled.")
    if precision>0 then if whole~changeStr("-","")~strip("L","0")~length>precision-scale then self~no(o,"A decimal too large for the parameter's Precision is not modelled.")
  end
  return typed

/* ---- SqlDataAdapter, DataTable.Load, GetSchemaTable (dev21) ---- */
::method adapter
  expose env
  use arg o,member,key,args,space,hosts
  t=self~this(o,args)
  select
    when member==".ctor" then do
      kinds=o~paramTypes~toString("L",",")
      select
        when kinds=="" then nop
        when o~paramTypes~items=1 & o~paramTypes[1]==("class" space".SqlCommand") then self~put(t,"command",args[2]~v)
        when kinds==("string,class" space".SqlConnection") then do
          c=self~new(space".SqlCommand")
          self~put(c,"text",self~text(o,args[2])); self~put(c,"connection",args[3]~v)
          self~put(t,"command",c~v)
        end
        when kinds=="string,string" then do
          k=self~new(space".SqlConnection")
          self~put(k,"hosts",hosts)
          self~connectionText(o,k,self~text(o,args[3]))
          c=self~new(space".SqlCommand")
          self~put(c,"text",self~text(o,args[2])); self~put(c,"connection",k~v)
          self~put(t,"command",c~v)
        end
        otherwise self~no(o)
      end
    end
    when member=="set_SelectCommand" then self~put(t,"command",args[2]~v)
    when member=="get_SelectCommand" then return .CilValue~new("O",self~got(t,"command",0))
    when key=="Dispose()" then nop
    when key=="Fill(class System.Data.DataTable)" | key=="Fill(class System.Data.DataSet)" | key=="Fill(class System.Data.DataSet,string)" then do
      if args[2]~v=0 then self~no(o,"Fill of null is not modelled.")
      name="Table"; if args~items=3 then name=self~text(o,args[3])
      if name=="" then self~no(o,"Fill with a table without a name is not modelled.")
      return self~int(self~fill(o,t,args[2],name,space))
    end
    otherwise self~no(o)
  end
  return .nil
/* The rows of the first result go into a DataTable; each result into a table of its own of a DataSet.  A closed
   connection is opened for it and closed again.  -> the rows of the first result */
::method fill
  expose env
  use arg o,t,target,name,space
  c=self~got(t,"command",0)
  if c=0 then self~invalid("The SelectCommand property has not been initialized before calling 'Fill'.")
  c=.CilValue~new("O",c)
  k=self~got(c,"connection",0)
  if k=0 then self~invalid("ADP_ConnectionRequired_Fill")       /* so the client says it: its text is missing in the package */
  k=.CilValue~new("O",k)
  opened=(self~got(k,"open",0)\=1)
  if opened then do
    if self~got(k,"cs")==.nil then self~invalid("The ConnectionString property has not been initialized.")
    self~open(o,k,self~got(k,"cs"))
  end
  if opened & self~got(c,"text","")=="" then self~close(k)
  if self~got(c,"text","")=="" then self~invalid("ExecuteReader: CommandText property has not been initialized")
  r=self~execute(o,c,"ExecuteReader",(space~left(10)=="Microsoft."))
  list=.array~new; sets=.array~new
  do a over r["answers"]
    if a[1]=="ERROR" then list~append(a~section(2))
    if a[1]=="ROWS" then do
      if list~items>0 & sets~items>0 then self~no(o,"Fill of a result behind an error is not modelled.")
      sets~append(a)
    end
  end
  if list~items>0 then do
    if sets~items>0 then self~no(o,"Fill when an error stands beside a result is not modelled.")
    if opened then self~close(k)
    self~throwErrors(list,r["server"])
  end
  if opened then self~close(k)
  if sets~items=0 then return 0
  data=.CilDataTables~new(env)
  isSet=(self~heap~object(target~v)~type=="class System.Data.DataSet")
  do n=1 to sets~items
    table=target
    if isSet then do
      tables=data~got(target,"tables"); wanted=name; if n>1 then wanted=name||(n-1)
      p=data~find(o,tables,wanted,.true)
      if p>0 then table=tables[p]
      else do
        table=data~new("DataTable"); data~startTable(table,wanted); data~intoSet(target,table)
      end
    end
    ignore=self~intoTable(o,data,table,sets[n][2],sets[n][3])
    if \isSet then leave
  end
  return sets[1][3]~items
::method intoTable
  use arg o,data,table,columns,rows
  given=.array~new; types=.array~new
  do c over columns
    given~append(c[1]); types~append(self~fieldType(o,c[2]))
  end
  places=data~columnsFor(o,table,data~namesOf(given),types)
  do row over rows
    values=.array~new(columns~items)
    do n=1 to columns~items
      if row[n]\==.nil then values[n]=self~object(o,columns[n][2],row[n])
    end
    data~addRow(o,table,places,values)
  end
  return places
/* DataTable.Load: the rows the reader has left, then the reader goes on to the next result, or closes. */
::method load
  expose env
  use arg o,reader,table,data
  if self~got(reader,"closed")=1 then self~no(o,"Load of a closed reader is not modelled.")
  if data~got(table,"columns")~items>0 then self~no(o,"Load into a table that has columns is not modelled.")
  sets=self~got(reader,"sets"); n=self~got(reader,"set")
  if n>sets~items then self~no(o,"Load of a reader without a result is not modelled.")
  columns=self~got(reader,"columns"); rows=self~got(reader,"rows"); at=self~got(reader,"at")
  if columns[1]~items<7 then self~no(o,"The connection of this machine does not tell which columns take null.")
  if self~got(reader,"late")[n]~items>0 then self~no(o,"Load in front of an error is not modelled.")
  places=self~intoTable(o,data,table,columns,rows~section(at+1))
  do k=1 to columns~items
    f=self~form(o,columns[k],rows,k)
    data~put(places[k],"nullable",f["null"])
    if columns[k][7] then data~put(places[k],"identity",.true)
    if f["text"] then data~put(places[k],"length",f["size"])
  end
  self~resultSet(reader,n+1)
  if n+1>sets~items then do
    self~put(reader,"closed",1)
    c=.CilValue~new("O",self~got(reader,"connection"))
    self~put(c,"reader",0)
    if self~got(reader,"how",0)=32 then self~close(c)
  end
/* A column as the client describes it (csharp37.cs) -> a Directory: size precision scale type sqltype null text long */
::method form
  use arg o,c,rows,k
  f=.directory~new; type=c[2]; f["precision"]=255; f["scale"]=255; f["text"]=.false; f["long"]=.false
  null=c[6]
  if \null then do row over rows until null; null=(row[k]==.nil); end      /* the outer side of a join */
  f["null"]=null
  fixed="INT 4 10 8 BIGINT 8 19 0 SMALLINT 2 5 16 TINYINT 1 3 20 BIT 1 255 2 FLOAT 8 15 6 DATETIME 8 23 4 DATETIME2 8 255 33 DATE 3 255 31 UNIQUEIDENTIFIER 16 255 14 MONEY 8 19 9 SMALLMONEY 4 10 17"
  names="SqlInt32 SqlInt64 SqlInt16 SqlByte SqlBoolean SqlDouble SqlDateTime - - SqlGuid SqlMoney SqlMoney"
  p=wordpos(type,fixed)
  select
    when p>0 then do
      f["size"]=word(fixed,p+1); f["precision"]=word(fixed,p+2); f["type"]=word(fixed,p+3)
      if type=="DATETIME" then f["scale"]=3
      if type=="DATETIME2" then f["scale"]=7
      f["special"]=word(names,p%4+1)
    end
    when type=="DECIMAL" then do
      n=c[4]; if n<1 | n>38 then n=38
      f["precision"]=n; f["scale"]=c[5]; f["type"]=5; f["special"]="SqlDecimal"
      f["size"]=5+4*((n>9)+(n>19)+(n>28))
    end
    when wordpos(type,"NVARCHAR VARCHAR NCHAR CHAR")>0 then do
      wide=(type~left(1)=="N"); most=8000-4000*wide
      n=c[3]; if n==-1 | n>most then do; n=2147483647; f["long"]=.true; end
      else if n<1 then n=most
      f["size"]=n; f["text"]=.true; f["special"]="SqlString"
      f["type"]=word("12 22 10 3",wordpos(type,"NVARCHAR VARCHAR NCHAR CHAR"))
    end
    otherwise self~no(o,"The description of a column of the type" type "is not modelled.")
  end
  return f
::method schema
  expose env
  use arg o,columns,rows
  data=.CilDataTables~new(env); types=.CilTypes~new(env)
  table=data~new("DataTable"); data~startTable(table,"SchemaTable")
  names="ColumnName s ColumnOrdinal i ColumnSize i NumericPrecision h NumericScale h IsUnique b IsKey b BaseServerName s BaseCatalogName s BaseColumnName s BaseSchemaName s BaseTableName s DataType t AllowDBNull b ProviderType i IsAliased b IsExpression b IsIdentity b IsAutoIncrement b IsRowVersion b IsHidden b IsLong b IsReadOnly b ProviderSpecificDataType t DataTypeName s XmlSchemaCollectionDatabase s XmlSchemaCollectionOwningSchema s XmlSchemaCollectionName s UdtAssemblyQualifiedName s NonVersionedProviderType i IsColumnSet b"
  places=.directory~new
  do n=1 to names~words by 2
    kind=word("string int32 int16 bool class_System.Type",pos(names~word(n+1),"sihbt"))~translate(" ","_")
    places[names~word(n)]=data~addColumn(o,table,names~word(n),kind)
  end
  do k=1 to columns~items
    c=columns[k]; f=self~form(o,c,rows,k)
    r=.directory~new
    r["ColumnName"]=self~str(c[1]); if c[1]\=="" then r["BaseColumnName"]=self~str(c[1])
    r["DataTypeName"]=self~str(c[2]~lower)
    special="System.Data.SqlTypes."f["special"]; if f["special"]=="-" then special="System.DateTime"
    r["DataType"]=types~typeObject(self~fieldType(o,c[2])); r["ProviderSpecificDataType"]=types~typeObject("valuetype" special)
    ints="ColumnOrdinal" k-1 "ColumnSize" f["size"] "ProviderType" f["type"] "NonVersionedProviderType" f["type"]
    do n=1 to 8 by 2; r[ints~word(n)]=self~boxOf("int32",ints~word(n+1)); end
    r["NumericPrecision"]=self~boxOf("int16",f["precision"]); r["NumericScale"]=self~boxOf("int16",f["scale"])
    same="IsUnique 0 AllowDBNull" f["null"] "IsIdentity" c[7] "IsAutoIncrement" c[7] "IsRowVersion 0 IsLong" f["long"] "IsReadOnly 0 IsColumnSet 0"
    do n=1 to 16 by 2; r[same~word(n)]=self~boxOf("bool",same~word(n+1)); end
    row=data~new("DataRow"); data~put(row,"table",table); data~put(row,"state",1)
    do name over r~allIndexes~sort; data~setCell(row,places[name],r[name]); end
    data~enter(table,row,4)
  end
  return table
::method boxOf
  use arg type,n
  return .CilValue~new("O",self~heap~newBox(type,.CilValue~new("I4",n)))

/* ---- SqlTransaction ---- */
::method transaction
  use arg o,member,key,args
  t=self~this(o,args)
  done=self~got(t,"done",0)
  if key=="Dispose()" then do
    if done=0 then self~finish(o,t,"ROLLBACK TRANSACTION","rollback")
    return .nil
  end
  if key=="get_Connection()" then do
    if done=1 then return .CilValue~new("O",0)
    return .CilValue~new("O",self~got(t,"connection"))
  end
  if key=="get_IsolationLevel()" & done=0 then return self~int(self~got(t,"level"))
  if key\=="Commit()" & key\=="Rollback()" then self~no(o)
  if done=1 then self~invalid("This SqlTransaction has completed; it is no longer usable.")
  if member=="Commit" then self~finish(o,t,"COMMIT TRANSACTION","commit")
  else self~finish(o,t,"ROLLBACK TRANSACTION","rollback")
  return .nil
::method finish
  use arg o,t,sql,op
  c=.CilValue~new("O",self~got(t,"connection"))
  if self~got(c,"reader",0)\=0 then self~no(o,"The end of a transaction while a reader is open is not modelled.")
  self~raiseFirst(self~ask(c,sql,.nil,op))
  self~put(t,"done",1)
  self~put(c,"transaction",0)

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
    when type=="box valuetype System.Guid" then return .TSqlTyped~new(env~guids~shown(o,heap~boxed(v~v)),.true)
    when type=="box valuetype System.DateTime" then return .TSqlTyped~new(self~dateTimeText(o,.CilDates~new(env)~ticksOf(o,heap~boxed(v~v))),.true)
    otherwise self~no(o,"A parameter of this type is not modelled.")
  end
::method dateTimeText                      /* a DATETIME: the time of day in steps of 1/300 of a second */
  use arg o,ticks
  perDay=.CilDate~perDay
  day=ticks%perDay
  units=((ticks//perDay)*3+50000)%100000
  if units>=25920000 then do; day=day+1; units=0; end
  p=.CilDate~parts(day*perDay+(units%300)*10000000)
  if p[1]<1753 then self~no(o,"A date before 1753 does not fit the DATETIME the client sends.")
  ms=((units//300)*10+1)%3
  return p[1]~right(4,0)"-"p[2]~right(2,0)"-"p[3]~right(2,0) p[4]~right(2,0)":"p[5]~right(2,0)":"p[6]~right(2,0)"."ms~right(3,0)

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
    when sqlType=="UNIQUEIDENTIFIER" then return .array~of("valuetype System.Guid",env~guids~value(text~lower~changeStr("-","")))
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
        c=.CilValue~new("O",self~got(t,"connection"))
        self~put(c,"reader",0)
        if self~got(t,"how",0)=32 then self~close(c)      /* CommandBehavior.CloseConnection */
      end
      return .nil
    end
    when key=="get_IsClosed()" then return self~int(closed)
    when key=="Read()" then do
      if closed=1 then self~shut("Read")
      if at<=rows~items then at=at+1
      self~put(t,"at",at)
      return self~int(at<=rows~items)
    end
    when key=="NextResult()" then do
      if closed=1 then self~shut("NextResult")
      sets=self~got(t,"sets"); n=self~got(t,"set")
      if n<=sets~items then do
        late=self~got(t,"late")
        if late[n]~items>0 then do               /* the errors behind this table; asked again, the reader goes on */
          told=late[n]; late=late~copy; late[n]=.array~new
          self~put(t,"late",late)
          self~throwErrors(told,self~got(t,"server"))
        end
        n=n+1
      end
      self~resultSet(t,n)
      return self~int(n<=sets~items)
    end
    when key=="GetSchemaTable()" then do
      if closed=1 then self~no(o,"GetSchemaTable of a closed reader is not modelled.")
      if self~got(t,"set")>self~got(t,"sets")~items then return .CilValue~new("O",0)
      if columns[1]~items<7 then self~no(o,"The connection of this machine does not tell the sizes of its columns.")
      n=self~got(t,"schema"||self~got(t,"set"))
      if n==.nil then do
        n=self~schema(o,columns,rows)
        self~put(t,"schema"||self~got(t,"set"),n)
      end
      return n
    end
    when key=="get_RecordsAffected()" then do
      counts=self~got(t,"counts"); n=self~got(t,"set"); all=counts[counts~items]
      if closed=1 | n>=counts~items | all<0 then return self~int(all)
      if self~got(t,"how",0)=1 | self~got(t,"how",0)=8 then self~no(o,"RecordsAffected before the end with SingleResult or SingleRow is not modelled.")
      if self~got(t,"unordered") then self~no(o,"The connection of this machine tells RecordsAffected only at the end.")
      if at>rows~items then n=n+1              /* behind the last row the client has read on to the next table */
      return self~int(counts[n])
    end
    when key=="get_FieldCount()" then do
      if closed=1 then self~shut("FieldCount")
      return self~int(columns~items)
    end
    when key=="get_HasRows()" then do
      if closed=1 then self~shut("HasRows")
      return self~int(rows~items>0)
    end
    when closed=1 then do
      if wordpos(key,"GetName(int32) GetOrdinal(string) GetFieldType(int32) GetDataTypeName(int32) get_Item(string)")>0 then self~shut("MetaData")
      if key=="IsDBNull(int32)" then self~shut("IsDBNull")
      if key=="GetValues(object[])" then self~shut("MetaData")
      if member~left(3)=="Get" & o~paramTypes~toString("L",",")=="int32" | key=="get_Item(int32)" then self~shut("CheckDataIsReady")
      self~no(o)
    end
    when self~got(t,"set")>self~got(t,"sets")~items & wordpos(member,"GetName GetOrdinal GetDataTypeName GetFieldType")>0 then self~invalid("Invalid attempt to read when no data is present.")
    when key=="GetValues(object[])" then do
      if args[2]~v=0 then self~no(o)
      if at<1 | at>rows~items then self~invalid("Invalid attempt to read when no data is present.")
      n=min(columns~items,self~heap~object(args[2]~v)~length)
      do k=1 to n; self~heap~setElement(args[2]~v,k-1,self~object(o,columns[k][2],rows[at][k])); end
      return self~int(n)
    end
    when key=="GetName(int32)" then return self~str(columns[self~ordinal(o,args[2],columns)][1])
    when key=="GetOrdinal(string)" then return self~int(self~find(o,self~text(o,args[2]),columns)-1)
    when key=="GetDataTypeName(int32)" then return self~str(columns[self~ordinal(o,args[2],columns)][2]~lower)      /* dev18 */
    when key=="GetFieldType(int32)" then do
      sqlType=columns[self~ordinal(o,args[2],columns)][2]
      return .CilTypes~new(env)~typeObject(self~fieldType(o,sqlType))
    end
    otherwise nop
  end
  wanted="GetValue(int32) get_Item(int32) get_Item(string) IsDBNull(int32) GetInt16(int32) GetInt32(int32) GetInt64(int32) GetByte(int32) GetBoolean(int32) GetString(int32) GetDecimal(int32) GetDateTime(int32) GetDouble(int32) GetGuid(int32)"
  if key=="GetFieldValue(int32)" then do         /* GetFieldValue<T>: the Get of that type (dev22) */
    p=wordpos(o~methodTypes[1]~changeStr("valuetype ",""),"int16 int32 int64 uint8 bool string System.Decimal System.DateTime System.Guid float64 object")
    if p=0 then self~no(o)
    member=word("GetInt16 GetInt32 GetInt64 GetByte GetBoolean GetString GetDecimal GetDateTime GetGuid GetDouble GetValue",p)
    key=member"(int32)"
  end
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
    when "GetGuid" then want="valuetype System.Guid"
    otherwise want="float64"
  end
  if text==.nil then self~sqlNull
  v=self~value(o,sqlType,text)
  if v[1]\==want then do
    m="Unable to cast object of type '"cilRuntimeName(self~boxName(v[1]))"' to type '"cilRuntimeName(self~boxName(want))"'."
    env~cpu~throw("System.InvalidCastException",m,m)
  end
  return v[2]
::method shut
  expose called
  use arg what
  if called\=="" then what=called
  self~invalid("Invalid attempt to call" what "when reader is closed.")
::method fieldType                         /* the .NET type of a column of this SQL type, as a type object is named */
  use arg o,sqlType
  select
    when wordpos(sqlType,"NVARCHAR VARCHAR NCHAR CHAR TEXT NTEXT SYSNAME XML")>0 then return "string"
    when sqlType=="INT" then return "int32"
    when sqlType=="BIGINT" then return "int64"
    when sqlType=="SMALLINT" then return "int16"
    when sqlType=="TINYINT" then return "uint8"
    when sqlType=="BIT" then return "bool"
    when sqlType=="FLOAT" then return "float64"
    when wordpos(sqlType,"DECIMAL NUMERIC MONEY SMALLMONEY")>0 then return "valuetype System.Decimal"
    when wordpos(sqlType,"DATETIME DATETIME2 SMALLDATETIME DATE")>0 then return "valuetype System.DateTime"
    when sqlType=="UNIQUEIDENTIFIER" then return "valuetype System.Guid"
    otherwise self~no(o,"A column of type" sqlType "is not modelled.")
  end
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
