/* CilSqlClient.cls - oorexx_asm_machine_dotnet v0.1-dev19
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
::requires "CilTypes.cls"
::requires "TSqlDialect.cls"
::options digits 45

::class CilSqlClient public
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-31"
::method init
  expose env sessions journal opened
  use arg env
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
  select
    when short=="SqlConnection" then return self~connection(o,member,key,args,hosts)
    when short=="SqlCommand" then return self~command(o,member,key,args,ms)
    when short=="SqlParameterCollection" then return self~parameters(o,member,key,args,space)
    when short=="SqlParameter" then return self~parameter(o,member,key,args)
    when short=="SqlTransaction" then return self~transaction(o,member,key,args)
    when short=="SqlDataReader" | short=="DbDataReader" then return self~reader(o,member,key,args)
    when short=="SqlException" then return self~fault(o,member,args)
    when short=="DbConnection" | short=="DbCommand" then self~no(o)
    otherwise self~no(o)
  end

::method argument
  expose env
  use arg text
  env~cpu~throw("System.ArgumentException",text,text)
::method no
  use arg o,why=""
  if why=="" then why="Modelled: SqlConnection (new with a connection string, Open, Close, Dispose, State, Database, ChangeDatabase), SqlCommand (CommandText, Connection, Parameters.AddWithValue and Add with a SqlDbType, Transaction, ExecuteNonQuery, ExecuteScalar, ExecuteReader), SqlDataReader (Read, FieldCount, HasRows, IsClosed, GetName, GetOrdinal, the indexer, GetValue, IsDBNull, GetInt16, GetInt32, GetInt64, GetByte, GetBoolean, GetString, GetDecimal, GetDateTime, GetDouble, GetGuid, GetFieldType, GetDataTypeName, NextResult, Close), SqlTransaction (BeginTransaction(), Commit, Rollback, Dispose), SqlException (Number, Class, State, Message).  Not: isolation levels, save points, async, DataSet, SqlBulkCopy, Entity Framework, stored procedures by CommandType."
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
    when key=="BeginTransaction()" then do
      if open\=1 then self~invalid("BeginTransaction requires an open and available Connection. The connection's current state is closed.")
      self~busy(t,"Command")
      if self~got(t,"transaction",0)\=0 then self~invalid("SqlConnection does not support parallel transactions.")
      self~raiseFirst(self~ask(t,"BEGIN TRANSACTION",.nil,"begin"))
      tx=self~new(self~heap~at("SQL.NAMESPACE")".SqlTransaction")
      self~put(tx,"connection",t~v)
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

/* The parts of a connection string.  The rules and the texts of the exceptions were measured on System.Data.SqlClient;
   the list of keywords is that of lane virtual-ad's AdSqlNet (dev19). */
::method parseString
  use arg o,cs
  d=.directory~new
  d["server"]=""; d["database"]=""; d["user"]=""; d["password"]=""; d["windows"]=.false; d["timeout"]=15; d["encrypt"]=.nil
  known=.directory~new
  do pair over self~keywords~makeArray(",")
    parse var pair key "=" to
    known[key]=to
  end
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
    if to==.nil then do
      do other over self~otherKeywords~makeArray(",")        /* the client takes these: we do not */
        if other==key then self~no(o,'The connection string keyword "'key'" is not read.')
      end
      self~argument("Keyword not supported: '"key"'.")
    end
    select
      when to=="windows" | to=="encrypt" | to=="mars" then do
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
  return d
::method keywords private
  return "server=server,data source=server,address=server,addr=server,network address=server,database=database,initial catalog=database,integrated security=windows,trusted_connection=windows,user id=user,uid=user,user=user,password=password,pwd=password,connect timeout=timeout,connection timeout=timeout,timeout=timeout,encrypt=encrypt,trustservercertificate=trust,trust server certificate=trust,application name=app,app=app,pooling=pooling,multipleactiveresultsets=mars,multiple active result sets=mars,persist security info=persist,persistsecurityinfo=persist,workstation id=wsid,wsid=wsid,current language=language,packet size=packet,min pool size=min,max pool size=max"
::method otherKeywords private
  return "applicationintent,application intent,asynchronous processing,async,attachdbfilename,extended properties,initial file name,authentication,column encryption setting,connect retry count,connectretrycount,connect retry interval,connectretryinterval,connection lifetime,load balance timeout,connection reset,context connection,current language,enlist,failover partner,multisubnetfailover,multi subnet failover,net,network,network library,replication,transaction binding,transparentnetworkipresolution,type system version,user instance,enclave attestation url,attestation protocol,poolblockingperiod,pool blocking period"
::method badFormat private
  use arg index
  self~argument("Format of the initialization string does not conform to specification starting at index" index".")

::method open
  expose env sessions opened
  use arg o,t,cs
  hosts=self~got(t,"hosts")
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
      if reply==.nil then self~lost
      if \reply~ok then self~refusals(reply~errors)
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
    m='Cannot open database "'wanted'" requested by the login. The login failed.'||"0A"x||"Login failed for user '"user"'."
    self~sqlError(.array~of(4060,11,1,m))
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

::method refusals                          /* the errors of an answer -> one SqlException */
  use arg errors
  message=""
  do e over errors
    if message\=="" then message=message||"0A"x
    message=message||e~message
  end
  e=errors[1]
  self~sqlError(.array~of(e~number,e~severity,e~state,message))

::method lost                              /* the line to the server broke; number, class and state as AdSqlNet gives them */
  self~sqlError(.array~of(10054,20,0,"A transport-level error has occurred when receiving results from the server. (provider: TCP Provider, error: 0 - An existing connection was forcibly closed by the remote host.)"))

::method close
  expose sessions
  use arg t
  if self~got(t,"open",0)\=1 then return
  reader=self~got(t,"reader",0)
  if reader\=0 then self~put(.CilValue~new("O",reader),"closed",1)
  self~put(t,"reader",0)
  self~put(t,"open",0)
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
    if reply==.nil then self~lost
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
    self~lost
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
  do e over reply~errors
    list~append(.array~of("ERROR",e~number,e~severity,e~state,e~message))
  end
  r["answers"]=list
  journal[n]=r
  self~put(t,"database",database)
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
    when member=="set_CommandTimeout" then nop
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
      errors=.false; sets=.array~new; first=""
      do a over r["answers"]
        if first=="" then if a[1]=="ROWS" | a[1]=="ERROR" then first=a[1]
        if a[1]=="ERROR" then errors=.true
        if a[1]=="ROWS" then sets~append(a)
      end
      if errors then do
        if first=="ERROR" then self~raiseFirst(r)
        self~no(o,"An error after the first result of a reader is not modelled.")
      end
      reader=self~new(o~returnType~word(o~returnType~words))
      self~put(reader,"sets",sets)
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

/* The checks of the Execute methods, and the request. */
::method execute
  expose env
  use arg o,t,what,ms
  c=self~got(t,"connection",0)
  if c=0 then self~invalid(what": Connection property has not been initialized.")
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
  if list\=0 then do
    items=self~got(.CilValue~new("O",list),"items")
    if items~items>0 then do
      if self~got(c,"wire",0)=1 then do
        parameters=.array~new
        do p over items; parameters~append(self~wired(o,p)); end
      end
      else do
        parameters=.directory~new
        do p over items
          parameters[self~got(p,"name")]=self~bound(o,p)
        end
      end
    end
  end
  return self~ask(c,sql,parameters)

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
    when 12, 22 then type="NVARCHAR"
    when 5, 6 then type="DECIMAL"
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
  if key=="get_Item(string)" then do
    name=self~text(o,args[2])
    if name~left(1)\=="@" then name="@"name
    do p over self~got(t,"items")
      if self~got(p,"name")~caselessEquals(name) then return p
    end
    self~no(o,"A parameter that is not there is not modelled.")
  end
  if key~left(4)=="Add(" & key~pos(".SqlParameter)")>0 then do      /* a parameter made with new (dev18) */
    p=args[2]
    if p~kind\=="O" then self~no(o)
    if p~v=0 then self~no(o,"Adding a null parameter is not modelled.")
    if self~got(p,"owned",0)=1 then self~argument("The SqlParameter is already contained by another SqlParameterCollection.")
    self~store(o,t,p,self~got(p,"name",""))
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

::method store                             /* a parameter goes into a collection under its name, with an @ */
  use arg o,t,p,name
  if name=="" then self~no(o,"A parameter without a name is not modelled.")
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
      if n<2 | n>3 then self~no(o)
      self~put(t,"name",self~text(o,args[2]))
      if n=2 & o~paramTypes[2]=="object" then self~put(t,"value",args[3])
      else do
        if o~paramTypes[2]\=="valuetype System.Data.SqlDbType" then self~no(o)
        self~put(t,"type",args[3]~v)
        if n=3 then self~put(t,"size",args[4]~v)
      end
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

/* The value of a parameter as it goes to the server.  Without a SqlDbType (AddWithValue) its own type says; with one, the
   value must be of that type, and nothing is converted that was not measured. */
::method bound
  expose env
  use arg o,p
  v=self~got(p,"value")
  if v==.nil then self~no(o,"A parameter whose Value was never set is not modelled.")
  dbType=self~got(p,"type")
  if dbType==.nil then return self~typed(o,v)
  if v~kind\=="O" then self~no(o)
  if v~v=0 then self~no(o,"A parameter that is C# null is not sent by the client: use DBNull.Value.")
  ob=self~heap~object(v~v); type=ob~type
  if type=="class System.DBNull" then return .TSqlTyped~new(.nil,.true)
  select case dbType
    when 0 then want="box int64"
    when 2 then want="box bool"
    when 14 then want="box valuetype System.Guid"
    when 4, 31, 33 then want="box valuetype System.DateTime"
    when 5 then want="box valuetype System.Decimal"
    when 6 then want="box float64"
    when 8 then want="box int32"
    when 12, 22 then want="string"
    when 16 then want="box int16"
    when 20 then want="box uint8"
    otherwise self~no(o,"The SqlDbType number" dbType "is not modelled.")
  end
  if type\==want then self~no(o,"A value that the client would have to convert to the parameter's SqlDbType is not modelled.")
  if dbType=12 | dbType=22 then do
    text=ob~text; size=self~got(p,"size",0)
    ascii=(verify(text,xrange("00"x,"7F"x))=0)
    if dbType=22 then if \ascii then self~no(o,"A VarChar parameter with characters beyond ASCII is not modelled.")
    if size>0 then if text~length>size then do
      if \ascii then self~no(o,"A text with characters beyond ASCII that is longer than the parameter's Size is not modelled.")
      text=text~left(size)
    end
    return .TSqlTyped~new(text,.true)
  end
  if dbType=5 then do
    d=.CilDecimals~new(env)~decimalOf(o,self~heap~boxed(v~v))
    scale=self~got(p,"scale",0); precision=self~got(p,"precision",0)
    if scale>0 then if d[3]>scale then self~no(o,"A decimal with more places than the parameter's Scale is not modelled.")
    if precision>0 then if d[2]~length-d[3]>precision-scale then self~no(o,"A decimal too large for the parameter's Precision is not modelled.")
    return .TSqlTyped~new(.CilDecimal~text(d),.false)
  end
  if dbType=31 | dbType=33 then do
    ticks=.CilDates~new(env)~ticksOf(o,self~heap~boxed(v~v))
    q=.CilDate~parts(ticks)
    day=q[1]~right(4,0)"-"q[2]~right(2,0)"-"q[3]~right(2,0)
    if dbType=31 then return .TSqlTyped~new(day,.true)
    return .TSqlTyped~new(day q[4]~right(2,0)":"q[5]~right(2,0)":"q[6]~right(2,0)"."q[7]~right(7,0),.true)
  end
  return self~typed(o,v)

/* ---- SqlTransaction ---- */
::method transaction
  use arg o,member,key,args
  t=self~this(o,args)
  done=self~got(t,"done",0)
  if key=="Dispose()" then do
    if done=0 then self~finish(o,t,"ROLLBACK TRANSACTION","rollback")
    return .nil
  end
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
    when key=="NextResult()" then do
      if closed=1 then self~no(o,"NextResult of a closed reader is not modelled.")
      sets=self~got(t,"sets"); n=self~got(t,"set")
      if n<=sets~items then n=n+1
      self~resultSet(t,n)
      return self~int(n<=sets~items)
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
    when key=="GetDataTypeName(int32)" then return self~str(columns[self~ordinal(o,args[2],columns)][2]~lower)      /* dev18 */
    when key=="GetFieldType(int32)" then do
      sqlType=columns[self~ordinal(o,args[2],columns)][2]
      return .CilTypes~new(env)~typeObject(self~fieldType(o,sqlType))
    end
    otherwise nop
  end
  wanted="GetValue(int32) get_Item(int32) get_Item(string) IsDBNull(int32) GetInt16(int32) GetInt32(int32) GetInt64(int32) GetByte(int32) GetBoolean(int32) GetString(int32) GetDecimal(int32) GetDateTime(int32) GetDouble(int32) GetGuid(int32)"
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
