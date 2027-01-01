/* CageMsSql.cls -- a SQL Server lookalike on the card of a machine, and its clients (v0.1-dev32).
 * Architecture: Tom Dyer ("an ms SQL server lookalike mode for .net apps ... for both .clr and emulated windows").
 * Coding: Claude (Fable 5.2), 2026-12-31, lane steel-cage-machines.
 * The server is Ganger, Tom Dyer's name for the lookalike ("as in doppelganger", 31 December 2026). Its package is still
 * called mssqlshim: its TdsServer (lane mssql-front; code Claude (Fable 5.2)) is used unchanged: NoSQLServer behind T-SQL and
 * TDS 7.4. Its serve method (a real socket) is not called: each line that a machine opens over the cage's switch gets a
 * CageSocket, and the server's own client method works on it. The client is mssqlshim's TdsClient with its line put on the card.
 *
 *   front = .MsSqlFront~new(machine, folder)          port 1433; folder is a real folder: the databases are kept there
 *   front~server~logins = aDirectory                   name -> password; without it every name is taken (mssqlshim says so)
 *   front~stop
 *   .SqlCmd~install(machine)                           sqlcmd on a Windows, Linux, Apple or AIX machine
 *   .SqlServerModule~install(machine)                  Invoke-Sqlcmd in the PowerShell of a Windows machine
 * In a drawing:   uses CageMsSqlServer.cls   then a line   mssql NAME ip vlan N port P [words]   (that file is beside this one)
 *
 * Needs on the path of ooRexx: mssqlshim (src), NoSQLServer, alchemy_objects, oorexx_crypto, runtime_reference,
 * oorexx_foreign_runtime (rexx), as mssqlshim's own integration.json names them.
 * No real sqlcmd and no SQL Server was beside this: the words and the widths of sqlcmd are from general knowledge.
 */
::requires "CageMachine.cls"
::requires "CageSql.cls"
::requires "TdsServer.cls"
::requires "TdsClient.cls"

/* ------------------------------------------------------------------ the server on a card */
::class MsSqlFront public
::constant module_version "0.1-dev62"
::constant module_lastChanged "2026-12-31"
::attribute server         /* mssqlshim's TdsServer; server~house is the database house, server~logins the accounts */
::attribute port

::method init
  expose machine sockets
  use strict arg machine, folder, port = 1433
  self~port = port
  sockets = .table~new
  self~server = .TdsServer~new(folder, machine~host~ipAddress, port)
  self~server~quiet = .true
  self~server~name = machine~host~name~upper       /* said in every error: "Server SQL1" (mssqlshim v0.1-dev6) */
  ignore = machine~host~listen(port, self)
  machine~room~addService(self)

::method stop
  expose machine sockets
  ignore = machine~host~unlisten(self~port)
  do s over sockets~allItems; s~peerClosed; end
  machine~room~removeService(self)

/* ---- the listener of the card */
::method onConnect
  expose sockets
  use arg conn
  s = .CageSocket~new
  sockets[conn] = s; s~watchMain
  self~server~start("client", s)                   /* the server's own work for one line, on an activity of its own */
  return "ok"

::method onData
  expose machine sockets
  use arg conn, bytes
  s = sockets~at(conn)
  if s == .nil then return "ok"
  s~feed(bytes)
  /* A client of another package (a machine of a domain, oorexx_virtual_ad) does not pump this room: it lets the time of the wire
     go by and expects the answer. The server works on its own activity and touches no switch, so it is waited for here. When it
     takes longer than that, the pump carries the answer, as it did before v0.1-dev53. */
  do 2500 until s~idle; call SysSleep 0.002; end
  answer = s~takeOut
  if answer \== "" then ignore = machine~host~tcpSendData(conn, answer)
  return "ok"

::method onPeerClose
  expose sockets
  use arg conn
  s = sockets~at(conn)
  if s \== .nil then s~peerClosed
  return "ok"

::method onClose
  expose sockets
  use arg conn
  s = sockets~at(conn)
  if s \== .nil then do; s~peerClosed; sockets~remove(conn); end
  return "ok"

/* what the server wrote goes onto the switch; called by the activity that owns the switch */
::method pump
  expose machine sockets
  do conn over sockets~allIndexes
    s = sockets[conn]
    bytes = s~takeOut
    if bytes \== "" then ignore = machine~host~tcpSendData(conn, bytes)
    if s~serverClosed, conn~state == "ESTABLISHED" then ignore = machine~host~tcpClose(conn)
  end
  ignore = machine~host~advanceTick

/* ------------------------------------------------------------------ the client's line over the card */
/* mssqlshim's TdsClient speaks; this class gives it a line over the card of a machine in place of a real socket.
   c = .CageTdsClient~new(machine); why = c~connect(target, port)   "" | "unknown" | "refused" | "timeout"
   then login, query, execute, begin, commit, rollback and close, as TdsClient has them. */
::class CageTdsClient public subclass TdsClient
::constant module_version "0.1-dev62"
::constant module_lastChanged "2026-12-31"
::method init
  expose machine line
  use strict arg machine
  line = .nil                                      /* the client of mssqlshim is started when the line is open (connect) */

::method connect
  expose machine line
  use strict arg target, port
  host = machine~host
  ip = host~resolveName(target)
  if ip~left(1) == "%" then return "unknown"
  box = .ByteBox~new
  conn = host~connect("", ip, port, , box)
  if conn~isA(.String) then return "timeout"
  do 25 while conn~state == "SYN-SENT"; ignore = host~advanceTick; end
  if conn~state \== "ESTABLISHED" then do
    why = "timeout"; if conn~closeReason == "reset by peer" then why = "refused"
    return why
  end
  line = .CageLine~new(machine, conn, box)
  self~init:super(line)                            /* TdsClient takes a line that is open already (mssqlshim v0.1-dev6) */
  return ""

::method close
  expose line
  if line == .nil then return
  line~close; line = .nil

/* a line over the card of a machine, as mssqlshim's TdsClient wants one: send(data), recv(n), close */
::class CageLine public
::constant module_version "0.1-dev62"
::constant module_lastChanged "2026-12-31"
::method init
  expose machine conn box
  use strict arg machine, conn, box
::method send
  expose machine conn
  use strict arg data
  if conn == .nil then return -1
  ignore = machine~host~tcpSendData(conn, data)
  ignore = machine~host~advanceTick
  return data~length
/* up to n bytes; "" when the other side closed the line. While nothing is there the room is pumped, so that the server,
   which works on an activity of its own, can answer. */
::method recv
  expose machine box
  use strict arg n
  host = machine~host
  do try = 1 to 6000
    if box~data~length > 0 then do
      part = box~data~left(n); box~data = box~data~substr(part~length + 1)
      return part
    end
    if box~closed then return ""
    machine~room~pump
    ignore = host~advanceTick
    if try > 3 then call SysSleep 0.002
  end
  return ""
::method close
  expose machine conn
  if conn == .nil then return
  host = machine~host
  ignore = host~tcpClose(conn)
  do 4; ignore = host~advanceTick; machine~room~pump; end
  conn = .nil

/* ------------------------------------------------------------------ sqlcmd */
/* sqlcmd -S server[,port] -U name [-P password] [-d database] -Q "batch" | -i file[,file] [-v NAME=value ...] [-o file]
          [-h -1] [-W] [-s x] [-b] [-C] [-l n] [-t n]
   One batch (-Q) or the batches of script files (-i, cut at GO), over one line to the server, and out.
   Not modelled, and said: no -Q and no -i (a prompt), -E and no -U (a login by the Windows account: Ganger has none yet),
   -N (TLS: Ganger has none), server\instance, lines of a script that begin with a colon other than :setvar and :on error. */
::class SqlCmd public
::constant module_version "0.1-dev62"
::constant module_lastChanged "2026-12-31"
::method install class
  use strict arg machine
  machine~addTool("sqlcmd", self~new(machine))
::method init
  expose machine
  use strict arg machine

/* a Windows machine: a program of its PowerShell */
::method runNative
  expose machine
  use strict arg shell, words
  r = self~work(words, .SqlCmdFiles~new("windows", shell~pc))
  if r["refused"] \== "" then shell~nm("sqlcmd:" r["refused"])
  shell~exitOf(r["status"])
  t = r["out"]; if t~right(1) == "0a"x then t = t~left(t~length - 1)
  if t == "" then return .array~new
  return t~makeArray("0a"x)

/* a Linux, Apple or AIX machine: a tool of the shell */
::method run
  expose machine
  use strict arg door, exec, argv, io
  words = .array~new
  do i = 2 to argv~items; words~append(argv[i]); end
  r = self~work(words, .SqlCmdFiles~new("unix", exec~world))
  if r["refused"] \== "" then return door~refuse(exec, argv, io)
  io[1]~write(r["out"])
  return r["status"]

/* -> a Directory: refused ("" or what is not modelled), out, status */
::method work
  expose machine
  use strict arg words, files = .nil
  d = .directory~new; d["refused"] = ""; d["out"] = ""; d["status"] = 0
  nl = "0a"x
  server = ""; user = ""; password = ""; database = ""; query = .nil; heads = .true; trim = .false; sep = " "; stopOnError = .false
  inputs = .array~new; outFile = ""; vars = .directory~new; stays = .false
  i = 1
  do while i <= words~items
    a = words[i]; i = i + 1
    k = a~left(2)
    if a~left(1) \== "-" & a~left(1) \== "/" then do; d["refused"] = "the word" a; return d; end
    if a~left(1) == "/" then k = "-" || a~substr(2, 1)
    if wordpos(k, "-W -b -C -E -N -X -I -r -e") > 0 & a~length = 2 then do
      select case k
        when "-W" then trim = .true
        when "-b" then stopOnError = .true
        when "-E" then do; d["refused"] = "-E, a login by the Windows account (Ganger, the lookalike, has no such login yet; give -U)"; return d; end
        when "-N" then do; d["refused"] = "-N, an encrypted line (Ganger, the lookalike, has no TLS)"; return d; end
        otherwise nop                               /* -C trust the certificate, -X, -I, -r, -e: nothing to do here */
      end
      iterate
    end
    if wordpos(k, "-S -U -P -d -Q -q -h -s -l -t -i -o -H -v") = 0 then do; d["refused"] = "the option" a; return d; end
    v = a~substr(3)
    if v == "" then do
      if i > words~items then do
        d["out"] = "Sqlcmd: '" || a || "': Missing argument. Enter '-?' for help." || nl; d["status"] = 1; return d
      end
      v = words[i]; i = i + 1
    end
    select case k
      when "-S" then server = v
      when "-U" then user = v
      when "-P" then password = v
      when "-d" then database = v
      when "-Q" then do
        if stays then do; d["refused"] = "-q and -Q together"; return d; end
        query = v
      end
      when "-h" then do
        if v \== "-1" then do; d["refused"] = "-h" v "(only -h -1, no headers)"; return d; end
        heads = .false
      end
      when "-s" then sep = v
      when "-q" then do
        if query \== .nil, \stays then do; d["refused"] = "-q and -Q together"; return d; end
        query = v; stays = .true                    /* the query, then the prompt */
      end
      when "-i" then do f over v~makeArray(","); inputs~append(f~strip); end
      when "-o" then outFile = v
      when "-v" then do
        /* -v name=value, and more of them as the next words: -v a=1 b=2 */
        i = i - 1
        do while i <= words~items
          pair = words[i]
          if pair~left(1) == "-" | pair~pos("=") = 0 then leave
          parse var pair name "=" value
          vars[name~upper] = value; i = i + 1
        end
      end
      otherwise nop                                 /* -l and -t are times to wait; -H the name of the workstation */
    end
  end
  if query \== .nil, inputs~items > 0 then do
    d["out"] = "Sqlcmd: The -i and the -Q/-q options are mutually exclusive." || nl; d["status"] = 1; return d
  end
  interactive = stays | (query == .nil & inputs~items = 0)
  if interactive then do
    what = "no -Q and no -i"; if stays then what = "-q"
    if \self~somebodyTypes then do; d["refused"] = what "where nobody can type (the prompt of sqlcmd in a pipe, a script or a list of commands)"; return d; end
    if stopOnError then do; d["refused"] = "-b with the prompt of sqlcmd"; return d; end
    if outFile \== "" then do; d["refused"] = "-o with the prompt of sqlcmd"; return d; end
  end
  if (inputs~items > 0 | outFile \== ""), files == .nil then do; d["refused"] = "-i and -o here (no files were handed to sqlcmd)"; return d; end
  /* the batches: -Q is one; a file is cut at each line that says GO */
  script = .SqlCmdScript~new(vars, files)
  if query \== .nil then script~text(query)
  do f over inputs
    data = files~read(f)
    if data == .nil then do
      d["out"] = files~missing(f) || nl
      d["status"] = 1; return d
    end
    script~text(data)
  end
  if script~refused \== "" then do; d["refused"] = script~refused; return d; end
  if user == "" then do; d["refused"] = "no -U, a login by the Windows account (Ganger, the lookalike, has no such login yet)"; return d; end
  if server == "" then do; d["refused"] = "no -S (a SQL Server on this machine itself)"; return d; end
  target = server; port = 1433
  if target~caselessAbbrev("tcp:") then target = target~substr(5)
  if target~pos(",") > 0 then parse var target target "," port
  if target~pos("\") > 0 then do; d["refused"] = "a named instance (" || server || ")"; return d; end
  if \port~datatype("W") then do; d["refused"] = "the port" port; return d; end
  if target~words > 1 then do
    /* -S host,1444 without quotes: PowerShell makes two words of it, and sqlcmd does not know the second */
    d["out"] = "Sqlcmd: '" || target~word(2) || "': Unexpected argument. Enter '-?' for help." || nl; d["status"] = 1; return d
  end
  odbc = "Sqlcmd: Error: Microsoft ODBC Driver 17 for SQL Server : "
  c = .CageTdsClient~new(machine)
  why = c~connect(target, port)
  if why \== "" then do
    first = "TCP Provider: No connection could be made because the target machine actively refused it."
    if why == "unknown" then first = "TCP Provider: No such host is known."
    if why == "timeout" then first = "TCP Provider: A connection attempt failed because the connected party did not properly respond after a period of time, or established connection failed because connected host has failed to respond."
    if machine~kind \== "windows" then do
      first = "TCP Provider: Error code 0x2749"; if why == "unknown" then first = "TCP Provider: Error code 0x2AF9"; if why == "timeout" then first = "TCP Provider: Error code 0x2746"
    end
    d["out"] = odbc || first || nl || "." || nl || odbc || "Login timeout expired." || nl || odbc || "A network-related or instance-specific error has occurred while establishing a connection to SQL Server. Server is not found or not accessible. Check if instance name is correct and if SQL Server is configured to allow remote connections. For more information see SQL Server Books Online.." || nl
    d["status"] = 1; return d
  end
  /* the name of the server in a message is the server's own name, as SQL Server gives it; when the room does not know the
     machine at that address, the name that was typed */
  serverName = target~upper
  there = machine~room~byIp(machine~host~resolveName(target))
  if there \== .nil then serverName = there~host~name~upper
  if script~onErrorExit then stopOnError = .true
  text = ""
  r = self~ask(c, user, password, database, .nil)
  if r \== .nil, \c~loggedIn then do
    do e over r~errors; text = text || odbc || e~message || "." || nl; end
    c~close
    d["out"] = text; d["status"] = 1; return d
  end
  if r \== .nil then do item over script~items
    /* an item is a batch (with how often: GO 3) or a message of sqlcmd itself about the script */
    if item[1] == "say" then do
      text = text || item[2] || nl
      if item[3] then do; d["status"] = 1; leave; end
      iterate
    end
    do item[3]
      r = self~ask(c, user, password, database, item[2])
      if r == .nil then leave item
      text = text || .SqlCmd~show(r, serverName, heads, trim, sep)
      if \r~ok, stopOnError then do; d["status"] = 1; leave item; end
    end
  end
  if r == .nil then do
    text = text || odbc || "TCP Provider: An existing connection was forcibly closed by the remote host." || nl || "." || nl || odbc || "Communication link failure." || nl
    d["status"] = 1
  end
  if interactive & r \== .nil & \script~ended then do
    script~typed = .true
    script~items = .array~new                                                          /* what -q asked has been run */
    machine~talk = .SqlCmdPrompt~new(self, c, script, serverName, heads, trim, sep)     /* the line stays open */
  end
  else c~close
  if outFile \== "" then do
    files~write(outFile, text)                     /* -o: the answer goes to the file, nothing to the screen */
    return d
  end
  d["out"] = text
  return d

/* a prompt needs a person at the keyboard: the line typed is sqlcmd alone, with no pipe, redirection or second command */
::method somebodyTypes
  expose machine
  line = machine~typed
  if line == "" then return .false
  first = line~word(1)~lower
  if first \== "sqlcmd" & first \== "sqlcmd.exe" then return .false
  quote = ""
  do i = 1 to line~length
    ch = line~subChar(i)
    if quote == "" then do
      if ch == '"' | ch == "'" then quote = ch
      else if "|;&<>"~pos(ch) > 0 then return .false
    end
    else if ch == quote then quote = ""
  end
  return .true

/* query .nil: the login -> its reply. Else one batch on the line that is open -> its reply. .nil when the line broke.
   Only the talk with the server is under the trap: a fault in this package's own code must not look like a broken line. */
::method ask
  use strict arg c, user, password, database, query
  signal on syntax name lineLost
  if query == .nil then r = c~login(user, password, database, "SQLCMD")
  else r = c~query(query)
  return r
lineLost:
  if condition("O")~message~pos("TdsClient:") = 0 then raise propagate
  return .nil

/* the answer of a batch as sqlcmd writes it, in the order in which the server sent it (r~events of mssqlshim v0.1-dev6):
   a message, a table (its "(N rows affected)" is the count that follows it), a count alone, an error. */
::method show class
  use strict arg r, serverName, heads, trim, sep
  nl = "0a"x; t = ""
  events = r~events; n = events~items; i = 1
  do while i <= n
    e = events[i]; i = i + 1
    select case e~kind
      when "INFO" then t = t || e~item~message || nl
      when "TABLE" then do
        t = t || self~table(e~item, heads, trim, sep)
        /* the count of the table comes next; after SET NOCOUNT ON there is none, and sqlcmd writes none */
        if i <= n, events[i]~kind == "COUNT" then do
          t = t || nl || "(" || events[i]~item "rows affected)" || nl; i = i + 1
        end
      end
      when "COUNT" then t = t || nl || "(" || e~item "rows affected)" || nl
      when "ERROR" then do
        f = e~item
        name = f~server; if name == "" then name = serverName
        t = t || "Msg" f~number || ", Level" f~severity || ", State" f~state || ", Server" name || ", Line" f~line || nl || f~message || nl
      end
      otherwise nop
    end
  end
  return t

/* how wide sqlcmd makes a column of a type, and whether its values stand right */
::method width class
  use strict arg col
  select case col~type
    when "INT" then w = 11
    when "BIGINT" then w = 20
    when "SMALLINT" then w = 6
    when "TINYINT" then w = 3
    when "BIT" then w = 1
    when "DECIMAL" then w = col~precision + 2
    when "MONEY" then w = 21
    when "FLOAT" then w = 24
    when "DATETIME" then w = 23
    when "DATETIME2" then w = 38
    when "DATETIMEOFFSET" then w = 45
    when "DATE" then w = 16
    when "TIME" then w = 16
    when "UNIQUEIDENTIFIER" then w = 36
    otherwise do
      w = col~length; if w < 1 | w > 256 then w = 256
    end
  end
  return max(w, col~name~length)

::method table class
  use strict arg answer, heads, trim, sep
  nl = "0a"x; cols = answer["columns"]; t = ""
  right = "INT BIGINT SMALLINT TINYINT BIT DECIMAL MONEY FLOAT"
  w = .array~new
  do i = 1 to cols~items; w[i] = self~width(cols[i]); end
  if heads then do
    a = ""; b = ""
    do i = 1 to cols~items
      name = cols[i]~name
      if i > 1 then do; a = a || sep; b = b || sep; end
      if trim then do; a = a || name; b = b || copies("-", max(name~length, 1)); end
      else do; a = a || name~left(w[i]); b = b || copies("-", w[i]); end
    end
    t = a || nl || b || nl
  end
  do row over answer["rows"]
    line = ""
    do i = 1 to cols~items
      v = row[i]; if v == .nil then v = "NULL"
      if i > 1 then line = line || sep
      select
        when trim then line = line || v~strip
        when wordpos(cols[i]~type, right) > 0 then line = line || v~right(max(w[i], v~length))
        otherwise line = line || v~left(max(w[i], v~length))
      end
    end
    t = t || line || nl
  end
  return t

/* the files of the machine that sqlcmd runs on: read(path) -> the text or .nil; write(path, text) */
::class SqlCmdFiles public
::constant module_version "0.1-dev62"
::constant module_lastChanged "2026-12-31"
::attribute kind
::method init
  expose world
  use strict arg kind, world
  self~kind = kind
/* sqlcmd's words for a file that is not there */
::method missing
  use strict arg path
  why = "The system cannot find the file specified"
  if self~kind == "unix" then why = "No such file or directory"
  return "Sqlcmd: Error: Error occurred while opening or operating on file" path "(Reason:" why || ")."
::method read
  expose world
  use strict arg path
  if self~kind == "windows" then n = world~node(world~norm(path)); else n = world~node(world~abs(path))
  if n == .nil then return .nil
  if n["type"] == "d" then return .nil
  return n["data"]
::method write
  expose world
  use strict arg path, text
  if self~kind == "windows" then world~file(world~norm(path), text~changeStr("0a"x, "0d0a"x))
  else world~file(world~abs(path), text)

/* The lines of sqlcmd, from a script or from its prompt, cut into batches. A line that says GO (or GO 3) ends a batch.
   $(NAME) is replaced by the value of -v NAME=value or of a line ":setvar NAME value". Lines of sqlcmd itself: :setvar,
   :r FILE, :on error exit, :on error ignore, reset; quit and exit end it. Other lines that begin with a colon are not
   modelled: in a script nothing is sent; at the prompt the line is left out.
   items: ("batch", text, times) and ("say", text, stops): a message of sqlcmd about the script at that place. */
::class SqlCmdScript public
::constant module_version "0.1-dev62"
::constant module_lastChanged "2026-12-31"
::attribute items
::attribute refused
::attribute onErrorExit
::attribute typed           /* the lines come from the prompt: a mistake does not end anything */
::method init
  expose vars done batch files deep
  use strict arg vars, files = .nil
  self~items = .array~new; self~refused = ""; self~onErrorExit = .false; self~typed = .false
  done = .false; batch = .array~new; deep = 0

::method held       /* lines of the batch that is not yet sent */
  expose batch
  return batch~items

::method ended
  expose done
  return done

/* a whole script: its lines, then what no GO has ended */
::method text
  use strict arg data
  self~lines(data)
  self~flush(1)

::method lines
  expose done
  use strict arg data
  data = data~changeStr("0d0a"x, "0a"x)
  if data~left(3) == "EFBBBF"x then data = data~substr(4)
  do l over data~makeArray("0a"x)
    if done | self~refused \== "" then return
    self~line(l)
  end

::method line
  expose vars done batch files deep
  use strict arg line
  w = line~strip; low = w~lower
  select
    when low == "go" | (low~word(1) == "go" & low~words = 2 & low~word(2)~datatype("W")) then do
      times = 1; if low~words = 2 then times = low~word(2)
      self~flush(times)
    end
    when wordpos(low, "quit exit :quit :exit") > 0 then do
      if \self~typed then self~flush(1)
      done = .true
    end
    when low == "reset" | low == ":reset" then batch = .array~new
    when low~abbrev(":setvar ") then do
      parse var w . name value
      vars[name~upper] = self~unquote(value~strip)
    end
    when low~space(1) == ":on error exit" then do
      if self~typed then self~refused = "the line :on error exit at the prompt"
      else self~onErrorExit = .true
    end
    when low~space(1) == ":on error ignore" then self~onErrorExit = .false
    when low~word(1) == ":r" & w~words >= 2 then do
      name = self~unquote(w~subWord(2)~strip)
      data = .nil; if files \== .nil then data = files~read(name)
      if data == .nil then do
        if files == .nil then do; self~refused = "the line :r (no files were handed to sqlcmd)"; return; end
        self~items~append(.array~of("say", files~missing(name), \self~typed))
        if \self~typed then done = .true
        return
      end
      if deep >= 8 then do; self~refused = "more than 8 files read one inside another by :r"; return; end
      deep = deep + 1
      self~lines(data)
      deep = deep - 1
    end
    when w~left(1) == ":" then self~refused = "the line" w~word(1) "of a script"
    otherwise do
      /* $(NAME) */
      do forever
        a = line~pos("$("); if a = 0 then leave
        b = line~pos(")", a); if b = 0 then leave
        name = line~substr(a + 2, b - a - 2)
        if \vars~hasIndex(name~upper) then do
          if \self~typed then do; self~flush(1); done = .true; end
          self~items~append(.array~of("say", "'" || name || "' scripting variable not defined.", \self~typed))
          return
        end
        line = line~left(a - 1) || vars[name~upper] || line~substr(b + 1)
      end
      batch~append(line)
    end
  end

::method unquote
  use strict arg value
  if value~left(1) == '"', value~right(1) == '"', value~length >= 2 then return value~substr(2, value~length - 2)
  return value

::method flush
  expose batch
  use strict arg times
  t = batch~makeString("L", "0a"x)
  batch = .array~new
  if t~strip == "" | t~translate(" ", "0a"x)~strip == "" then return
  self~items~append(.array~of("batch", t, times))

/* ------------------------------------------------------------------ the prompt of sqlcmd */
/* sqlcmd with no -Q and no -i (or with -q): it holds the keyboard. The session of the machine gives it each line that is
   typed, and shows its prompt: the number of the line in the batch. The line to the server stays open until quit. */
::class SqlCmdPrompt public
::constant module_version "0.1-dev62"
::constant module_lastChanged "2026-12-31"
::attribute done get
::attribute status get
::method init
  expose sqlcmd client script serverName heads trim sep done status
  use strict arg sqlcmd, client, script, serverName, heads, trim, sep
  done = .false; status = 0

::method prompt
  expose script
  return (script~held + 1) || "> "

::method line
  expose sqlcmd client script serverName heads trim sep done status
  use strict arg line
  nl = "0a"x
  w = line~strip; low = w~lower
  if wordpos(low, "quit exit :quit :exit") > 0 then do; self~drop; return ""; end
  if low~abbrev("exit(") | low~abbrev(":exit(") then return "virtual sqlcmd: exit(query) is not modelled" || nl
  if w~left(2) == "!!" | low == "ed" | low == ":ed" then return "virtual sqlcmd: the command" w~word(1) "is not modelled" || nl
  script~line(line)
  text = ""
  if script~refused \== "" then do
    what = script~refused~changeStr(" of a script", "")
    text = "virtual sqlcmd:" what "is not modelled" || nl
    script~refused = ""
  end
  items = script~items
  script~items = .array~new
  do item over items
    if item[1] == "say" then do; text = text || item[2] || nl; iterate; end
    do item[3]
      r = sqlcmd~ask(client, "", "", "", item[2])
      if r == .nil then do
        odbc = "Sqlcmd: Error: Microsoft ODBC Driver 17 for SQL Server : "
        text = text || odbc || "TCP Provider: An existing connection was forcibly closed by the remote host." || nl || "." || nl || odbc || "Communication link failure." || nl
        self~drop; status = 1
        return text
      end
      text = text || .SqlCmd~show(r, serverName, heads, trim, sep)
    end
  end
  if script~ended then self~drop                    /* quit or exit in a file that :r read */
  return text

::method drop
  expose client done
  if done then return
  done = .true
  client~close

/* ------------------------------------------------------------------ Invoke-Sqlcmd */
/* The cmdlet of the PowerShell module SqlServer, on a Windows machine:
     Invoke-Sqlcmd -ServerInstance SRV[,port] -Username u [-Password p] [-Database d] -Query "batch"
   Each row is an object with the columns as properties. An error of SQL Server ends the command as PowerShell's error.
   Not modelled, and said: no -Username (a login by the Windows account), -Credential, -InputFile, -ConnectionString,
   -Variable, -OutputAs, -Encrypt. */
::class SqlServerModule public
::constant module_version "0.1-dev62"
::constant module_lastChanged "2026-12-31"
::method install class
  use strict arg machine
  if machine~kind \== "windows" then raise syntax 93.900 array("SqlServerModule: Invoke-Sqlcmd is put on a Windows machine (its PowerShell)")
  machine~powershell~addModule(self~new(machine))
::method init
  expose machine
  use strict arg machine
::method cmdlets
  expose table
  if var("TABLE") then return table
  table = .directory~new
  table["invoke-sqlcmd"] = "query serverinstance database username password credential inputfile connectionstring variable outputas encrypt trustservercertificate! querytimeout connectiontimeout hostname"
  return table

::method run
  expose machine
  use strict arg shell, name, b
  do k over .array~of("credential", "inputfile", "connectionstring", "variable", "outputas", "encrypt")
    if b["named"]~hasIndex(k) then shell~nm("Invoke-Sqlcmd -" || k)
  end
  q = shell~p(b, "query", 1)
  if q == .nil then shell~nm("Invoke-Sqlcmd without -Query")
  s = b["named"]~at("serverinstance")
  if s == .nil then shell~nm("Invoke-Sqlcmd without -ServerInstance (a SQL Server on this machine itself)")
  u = b["named"]~at("username")
  if u == .nil then shell~nm("Invoke-Sqlcmd without -Username, a login by the Windows account (Ganger, the lookalike, has no such login yet)")
  target = shell~str(s); port = 1433; password = ""; database = ""
  if target~pos(",") > 0 then parse var target target "," port
  if target~pos("\") > 0 then shell~nm("a named instance (" || shell~str(s) || ")")
  v = b["named"]~at("password"); if v \== .nil then password = shell~str(v)
  v = b["named"]~at("database"); if v \== .nil then database = shell~str(v)
  c = .CageTdsClient~new(machine)
  why = c~connect(target, port)
  if why \== "" then shell~perr("Invoke-Sqlcmd: A network-related or instance-specific error occurred while establishing a connection to SQL Server. The server was not found or was not accessible. Verify that the instance name is correct and that SQL Server is configured to allow remote connections. (provider: TCP Provider, error: 0 - No connection could be made because the target machine actively refused it.)")
  r = self~ask(shell, c, shell~str(u), password, database, shell~str(q))
  if \r~ok then do
    e = r~errors[1]
    shell~perr("Invoke-Sqlcmd:" e~message || "0a"x || " Msg" e~number || ", Level" e~severity || ", State" e~state || ", Procedure" e~procedure || ", Line" e~line || ".")
  end
  out = .array~new
  numbers = "INT BIGINT SMALLINT TINYINT DECIMAL MONEY FLOAT"
  do answer over r~results
    cols = answer["columns"]
    do row over answer["rows"]
      o = .PsObj~new("custom")
      do i = 1 to cols~items
        v = row[i]; name = cols[i]~name; if name == "" then name = "Column" || i
        select
          when v == .nil then o~set(name, .PsNull)
          when cols[i]~type == "BIT" then do; if v = 1 then o~set(name, .PsTrue); else o~set(name, .PsFalse); end
          when wordpos(cols[i]~type, numbers) > 0 & v~datatype("N") then o~set(name, .PsN~new(v))
          otherwise o~set(name, v)
        end
      end
      out~append(o)
    end
  end
  return out

/* login and one batch; a line that breaks is PowerShell's error */
::method ask
  use strict arg shell, c, user, password, database, query
  signal on syntax name lost
  r = c~login(user, password, database, "SQLPS")
  if r~ok then r = c~query(query)
  c~close
  return r
lost:
  if condition("O")~message~pos("TdsClient:") = 0 then raise propagate
  shell~perr("Invoke-Sqlcmd: A transport-level error has occurred when receiving results from the server. (provider: TCP Provider, error: 0 - An existing connection was forcibly closed by the remote host.)")
