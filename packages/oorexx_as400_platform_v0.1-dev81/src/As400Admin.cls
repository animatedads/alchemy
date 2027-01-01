/* As400Admin.cls - the web console at port 2001: STRTCPSVR SERVER(*HTTP) HTTPSVR(*ADMIN).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), January 2027.
 * /Navigator shows the system, /HTTPAdmin the HTTP servers.  Who signs on gets a job of his own, and every page is made by commands and SQL services of
 * that job: nobody sees or does here what he could not at a terminal.  The look is ours; the addresses 2001, /Navigator and /HTTPAdmin are IBM's.
 * No script runs in the browser, but for the keys of the terminal /5250 (As400Web5250.cls).  A change is a POST with a secret of the session, so that no other site can make one. */
::requires "As400Core.cls"
::requires "As400Http.cls"
::requires "As400Server.cls"
::requires "As400Services.cls"
::requires "As400Printer.cls"

::class As400AdminSession public
::attribute token get
::attribute secret get
::attribute job get
::attribute last
::attribute said                           /* what the last change answered: shown once */
::method init
  expose token secret job
  use strict arg job
  token = as400Unguessable(32, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"); secret = as400Unguessable(32, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"); self~last = time("F"); self~said = ""

::class As400AdminServer public subclass As400HttpServer
::constant IDLE 1800                       /* seconds until a session ends */
::constant PAGES "jobs|Active_jobs output|Output messages|Messages objects|Libraries users|Users files|Files schedule|Job_schedule network|Network sql|SQL command|Command"
::constant MOSTROWS 500
::method init
  expose sessions failures terminals
  use strict arg web, port
  self~init:super(web, "ADMIN", .nil, port); sessions = .directory~new; failures = .directory~new; terminals = .nil
::method started                           /* its job is that of the subsystem; the pages have jobs of their own */
  return
::method closeAll
  expose sessions terminals
  do t over sessions~allIndexes; self~leave(t); end; if terminals \== .nil then terminals~closeAll; self~closeAll:super
::method tick
  expose sessions terminals
  if terminals \== .nil then terminals~tick
  numeric digits 20; now = time("F"); do t over sessions~allIndexes; if (now - sessions[t]~last) % 1000000 > self~IDLE then self~leave(t); end
::method leave private
  expose sessions
  use strict arg t
  s = sessions~remove(t); if s \== .nil then do; self~web~subsystem~jobs~removeItem(s~job); self~web~over(s~job); end
/* ---- who comes ---- */
::method answerTo
  expose sessions terminals
  use strict arg p, r
  if wordPos(r~method, "GET HEAD POST") = 0 then return .As400HttpAnswer~error(501)
  if r~path == "/style.css" then return .As400HttpAnswer~new(200, "text/css", .resources~style~makeString("L", "0A"x))~add("Cache-Control", "max-age=3600")
  if r~path == "/5250" | r~path~abbrev("/5250.") then do; if terminals == .nil then terminals = .context~package~loadPackage("As400Web5250.cls")~findClass("As400WebTerminals")~new(self); if r~path == "/5250.css" then return terminals~style; return terminals~answer(p, r); end
  s = sessions[r~cookie("ALCHEMY4")]; numeric digits 20; if s \== .nil then if (time("F") - s~last) % 1000000 > self~IDLE then do; self~leave(s~token); s = .nil; end
  if r~path == "/login" & r~method == "POST" then return self~enter(p, r)
  if s == .nil then do; if r~method == "POST" then return self~go("/login"); if r~path == "/login" then return self~door(""); return self~go("/login"); end
  s~last = time("F"); path = r~path~strip("T", "/"); f = r~form
  if r~method == "POST" then do
    if f["SECRET"] \== s~secret then return .As400HttpAnswer~error(403)
    if path == "/logout" then do; self~leave(s~token); return self~go("/login")~add("Set-Cookie", "ALCHEMY4=; Path=/; Max-Age=0; HttpOnly; SameSite=Strict"); end
    return self~change(s, path, f)
  end
  select
    when wordPos(path, " /login /index.html") > 0 | path == "" then return self~go("/Navigator")
    when path == "/Navigator" then return self~page(s, "System", "", self~overview(s))
    when path == "/HTTPAdmin" then return self~page(s, "HTTP servers", "HTTPAdmin", self~servers(s))
    when path == "/HTTPAdmin/edit" then return self~page(s, "Configuration of" f~entry("N"), "HTTPAdmin", self~configuration(s, f))
    when path == "/HTTPAdmin/services" then return self~page(s, "Web services of" f~entry("N"), "HTTPAdmin", self~services(s, f))
    when path~abbrev("/Navigator/") then do
      w = path~substr(12); if w == "paper.svg" then return self~picture(s, f); if w == "download" then return self~download(s, f)
      if wordPos(w, "jobs job output paper messages objects users files schedule network sql command") = 0 then return .As400HttpAnswer~error(404);
      return self~page(s, self~titleOf(w), w, self~send("show_"w, s, f))
    end
    otherwise return .As400HttpAnswer~error(404)
  end
::method titleOf private
  use strict arg w
  if w == "job" then return "Job"; if w == "paper" then return "Spooled file"; do x over self~PAGES~makeArray(" "); parse var x k "|" t; if k == w then return t~translate(" ", "_"); end; return w
::method go private
  use strict arg where
  return .As400HttpAnswer~new(303)~add("Location", where)~add("Cache-Control", "no-store")
::method shut private                      /* five wrong passwords from one address: nobody from there for a minute */
  expose failures
  use strict arg address
  n = failures[address]; if n == .nil then return .false; numeric digits 20; if (time("F") - n[2]) % 1000000 > 60 then do; failures~remove(address); return .false; end; return n[1] >= 5
::method missed private
  expose failures
  use strict arg address
  n = failures[address]; if n == .nil then n = .array~of(0, 0); failures[address] = .array~of(n[1] + 1, time("F")); if failures~items > 1000 then failures~empty
::method admits                            /* for the terminals, by the same count */
  use strict arg address, user, password
  if self~shut(address) then return .false; if self~authenticator~check(user, password) then return .true; self~missed(address); ignore = self~system~network~say(self~NAME": user" user~upper~left(10)~strip~translate(copies("?", 32), xrange("00"x, "1F"x)) "from" address "was not let in at a terminal.", "CPF1107", self~NAME":" as400Stranger(self~system, user) "from" address "was not let in at a terminal."); return .false
::method enter private                     /* name and password */
  expose sessions
  use strict arg p, r
  f = r~form; if self~shut(p~from) then do; a = self~door("Too many attempts. Try again in a minute."); a~status = 429; return a; end
  name = f["USER"]; w = f["PASSWORD"]; if name == .nil then name = ""; if w == .nil then w = ""; u = self~known(p, name~strip, w); p~misses = 0
  if u == .nil then do; self~missed(p~from); return self~door("The user name or the password is not right."); end
  j = self~system~newJob("QPADMIN", u, "BATCH"); s = .As400AdminSession~new(j); sessions[s~token] = s; self~web~subsystem~jobs~append(j)
  return self~go("/Navigator")~add("Set-Cookie", "ALCHEMY4="s~token"; Path=/; HttpOnly; SameSite=Strict")
::method door private
  use strict arg text
  if text \== "" then text = '<p class="bad" role="alert">'as400Html(text)'</p>'
  return self~sheet("Sign on", '<main class="door"><form method="post" action="/login"><h1>'as400Html(self~system~name)'</h1>'text'<label>User name <input name="user" autocomplete="username" autofocus required maxlength="128"></label><label>Password <input name="password" type="password" autocomplete="current-password" required maxlength="128"></label><button>Sign on</button></form></main>')
::method sheet private
  use strict arg title, body
  a = .As400HttpAnswer~new(200, "text/html; charset=utf-8", '<!DOCTYPE html>'"0A"x'<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>'as400Html(title) '-' as400Html(self~system~name)'</title><link rel="stylesheet" href="/style.css"></head><body>'body'</body></html>'"0A"x)
  return a~add("Content-Security-Policy", "default-src 'none'; style-src 'self'; img-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'")~add("X-Content-Type-Options", "nosniff")~add("Referrer-Policy", "same-origin")~add("Cache-Control", "no-store")
::method page private
  use strict arg s, title, here, body
  nav = '<a href="/Navigator"'self~current(here == "")'>System</a>'; do x over self~PAGES~makeArray(" "); parse var x w "|" t; nav = nav'<a href="/Navigator/'w'"'self~current(w == here)'>'t~translate(" ", "_")'</a>'; end
  nav = nav'<a href="/HTTPAdmin"'self~current(here == "HTTPAdmin")'>HTTP servers</a><a href="/5250">5250 terminal</a>'; said = ""; if s~said \== "" then do; said = '<pre class="said" role="status">'as400Html(s~said)'</pre>'; s~said = ""; end
  return self~sheet(title, '<header><strong>'as400Html(self~system~name)'</strong><span>'as400Html(s~job~userName)'</span><form method="post" action="/logout">'self~hidden(s)'<button>Sign off</button></form></header><div class="frame"><nav aria-label="Pages">'nav'</nav><main><h1>'as400Html(title)'</h1>'said || body'</main></div>')
::method current private
  use strict arg yes
  if yes then return ' aria-current="page"'; return ""
::method hidden private
  use strict arg s
  return '<input type="hidden" name="secret" value="'s~secret'">'
/* a change by a button: a form of its own */
::method button private
  use strict arg s, action, text, values, class = ""
  t = '<form method="post" action="'action'" class="inline">'self~hidden(s); do v over values; t = t'<input type="hidden" name="'v[1]'" value="'as400Html(v[2])'">'; end; if class \== "" then class = ' class="'class'"'; return t'<button'class'>'text'</button></form>'
/* ---- what the job gives ---- */
::method rows private                      /* -> As400SqlAnswer; what is refused goes on as a message */
  use strict arg s, sql
  return .As400SqlSession~new(s~job)~execute(sql)
::method table private                     /* heads; rows of cells that are HTML already */
  use strict arg heads, rows, none = "Nothing is there."
  if rows~items = 0 then return '<p class="none">'none'</p>'
  t = .MutableBuffer~new; t~append('<div class="wide"><table><thead><tr>'); do h over heads; t~append('<th scope="col">'h'</th>'); end; t~append('</tr></thead><tbody>'); do r over rows; t~append("<tr>"); do i = 1 to heads~items; c = r[i]; if c == .nil then c = ""; t~append("<td>"c"</td>"); end; t~append("</tr>"); end
  t~append("</tbody></table></div>"); return t~string
::method told private                      /* a command, and its answer */
  use strict arg s, command
  o = s~job~do(command, .false); return .array~of(o~ok, o~text)
::method text private
  use strict arg t
  return '<pre>'as400Html(t)'</pre>'
::method failed private
  use strict arg c
  return '<p class="bad" role="alert">'as400Html(as400Caught(c)~string)'</p>'
/* ---- pages ---- */
::method overview private
  use strict arg s
  system = self~system; a = 0; m = 0; do j over system~jobs; if wordPos(j~status, "ACTIVE MSGW") > 0 then a += 1; if j~inquiry \== .nil then m += 1; end
  c = .array~of(.array~of("Active jobs", a, "/Navigator/jobs"), .array~of("Jobs that wait for an answer", m, "/Navigator/messages"), .array~of("Libraries", system~libraries~items, "/Navigator/objects")); t = '<div class="cards">'
  do card over c; t = t'<a href="'card[3]'"><b>'card[2]'</b>'card[1]'</a>'; end; t = t'</div><h2>Servers</h2>'self~serverTable; return t
::method serverTable private
  net = self~system~network; r = .array~new
  do n over net~servers; if \net~serving(n) then do; if \n~abbrev("*HTTP/") then r~append(.array~of(as400Html(n), "not started", "")); iterate; end; v = net~server(n); a = ""; do x over v~places~allIndexes~sort; a = a x":"v~portAt(x); end; r~append(.array~of(as400Html(n), '<span class="good">active</span>', as400Html(a~strip))); end
  return self~table(.array~of("Server", "Status", "Listens at"), r)
::method show_jobs private
  use strict arg s, f
  signal on syntax name no; a = self~rows(s, "SELECT JOB_NAME, SUBSYSTEM, AUTHORIZATION_NAME, JOB_TYPE, FUNCTION, JOB_STATUS, CPU_TIME FROM TABLE(QSYS2.ACTIVE_JOB_INFO()) ORDER BY ORDINAL_POSITION"); r = .array~new
  do x over a~rows; n = x[1]; end_ = ""; if n \== s~job~string then end_ = self~button(s, "/Navigator/jobs", "End", .array~of(.array~of("job", n)), "risk"); r~append(.array~of('<a href="/Navigator/job?n='as400UrlText(n)'">'as400Html(n)'</a>', as400Html(self~shown(x[2])), as400Html(x[3]), x[4], as400Html(self~shown(x[5])), x[6], self~shown(x[7]), end_)); end
  return self~table(.array~of("Job", "Subsystem", "User", "Type", "Function", "Status", "Steps", ""), r)
no: return self~failed(condition("O"))
::method show_schedule private
  use strict arg s, f
  signal on syntax name no; a = self~rows(s, "SELECT SCHEDULED_JOB_ENTRY_NUMBER, SCHEDULED_JOB_NAME, STATUS, FREQUENCY, SCHEDULED_DATE_VALUE, SCHEDULED_DATE, SCHEDULED_DAYS, SCHEDULED_TIME, NEXT_SUBMISSION_DATE, COMMAND_STRING, USER_PROFILE_FOR_SUBMITTED_JOB, LAST_SUCCESSFUL_SUBMISSION_JOB FROM QSYS2.SCHEDULED_JOB_INFO ORDER BY SCHEDULED_JOB_NAME, SCHEDULED_JOB_ENTRY_NUMBER"); r = .array~new
  do x over a~rows
    day = ""; do k = 5 to 7; if x[k] \== .nil then day = self~shown(x[k]); end; who = .array~of(.array~of("job", self~shown(x[2])), .array~of("nbr", x[1])); held = x[3]~strip == "HELD"; b = ""
    if x[3]~strip \== "SAVED" then b = self~button(s, "/Navigator/schedule", word("Hold Release", 1 + held), who~section(1)~~append(.array~of("do", word("HLD RLS", 1 + held))), word("risk go", 1 + held)) || " "; b = b || self~button(s, "/Navigator/schedule", "Remove", who~section(1)~~append(.array~of("do", "RMV")), "risk")
    r~append(.array~of(as400Html(self~shown(x[2]))"<br><small>number " || x[1]"</small>", self~shown(x[3])~lower, as400Html(self~shown(x[4])~lower~strip("L", "*")), as400Html(day), self~shown(x[8]), self~shown(x[9]), as400Html(self~shown(x[10])), as400Html(self~shown(x[11])), b)); end
  return self~table(.array~of("Job", "Status", "Frequency", "Day", "Time", "Next", "Command", "User", ""), r, "No job is scheduled.")'<h2>Schedule a job</h2><form method="post" action="/Navigator/schedule">'self~hidden(s)'<input type="hidden" name="do" value="ADD"><label>Name <input name="job" required maxlength="10"></label><label>CL command <input name="cmd" required maxlength="512"></label><label>How often <select name="frq"><option value="*ONCE">once</option><option value="*WEEKLY" selected>weekly</option><option value="*MONTHLY">monthly</option></select></label><label>Date, or *MONTHSTR, *MONTHEND <input name="date" maxlength="10"></label><label>or days: *ALL, or some of *MON to *SUN <input name="day" maxlength="40"></label><label>Time, hhmm <input name="time" maxlength="8"></label><button>Schedule</button></form><p>Dates are in the format of the system value QDATFMT. Without a date and days it is today, without a time now.</p>'
no: return self~failed(condition("O"))
::method shown private
  use strict arg v
  if v == .nil then return ""; return v~strip("T")
::method show_job private
  use strict arg s, f
  n = f~entry("N"); if n == .nil then n = ""; if n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789$#@_./", "N") > 0 | n == "" then return '<p class="bad">That is no name of a job.</p>'
  return '<p>'as400Html(n)'</p>'self~text(self~told(s, "DSPJOBLOG JOB("n")")[2])
::method show_output private
  use strict arg s, f
  signal on syntax name no; a = self~rows(s, "SELECT OUTPUT_QUEUE_NAME, OUTPUT_QUEUE_LIBRARY_NAME, SPOOLED_FILE_NAME, JOB_NAME, FILE_NUMBER, USER_NAME, STATUS, TOTAL_PAGES FROM QSYS2.OUTPUT_QUEUE_ENTRIES"); r = .array~new
  do e over a~rows; q = e[2]~strip"/"e[1]~strip; k = .array~of(.array~of("q", q), .array~of("n", e[5]))
    r~append(.array~of(e[5], '<a href="/Navigator/paper?q='as400UrlText(q)'&amp;n='e[5]'">'as400Html(e[3])'</a>', as400Html(q), as400Html(e[4]), as400Html(e[6]), as400Html(e[7]), e[8], self~button(s, "/Navigator/output", "Delete", k, "risk"))); end
  return self~table(.array~of("Number", "File", "Queue", "Job", "User", "Status", "Pages", ""), r, "No spooled file is there that you may see.")
no: return self~failed(condition("O"))
::method paperOf private                   /* -> .Array(queue, As400SpooledFile), or an escape */
  use strict arg s, f
  q = f~entry("Q"); n = f~entry("N"); if q == .nil | n == .nil then call as400Escape "CPF3303", "A spooled file has a queue and a number."; if \n~datatype("W") then call as400Escape "CPF3303", "The number of a spooled file is a number."
  parse upper var q l "/" q; if q == "" then do; q = l; l = "*LIBL"; end; o = s~job~locate(q, "*OUTQ", l, "*USE"); x = o~spooled(n); if x == .nil then call as400Escape "CPF3303", "File" n "is not in" o~qualified"."; own = x~job~makeArray("/"); u = ""; if own~items > 1 then u = own[2]
  if u \== s~job~userName & \s~job~has("*SPLCTL") & \s~job~has("*ALLOBJ") then call as400Escape "CPF3330", "The file belongs to" u"."; return .array~of(o, x)
::method show_paper private
  use strict arg s, f
  signal on syntax name no; x = self~paperOf(s, f); k = "q="as400UrlText(f["Q"])"&amp;n="as400UrlText(f["N"])
  return '<p>'as400Html(x[2]~name "number" x[2]~number "of job" x[2]~job)'</p><p><img class="paper" src="/Navigator/paper.svg?'k'" alt="The first pages of the spooled file, as paper. The text follows."></p><h2>Text</h2>'self~text(x[2]~lines~makeString("L", "0A"x)~changeStr("0C"x, copies("-", 40)"0A"x))
no: return self~failed(condition("O"))
::method picture private
  use strict arg s, f
  signal on syntax name no; x = self~paperOf(s, f); return .As400HttpAnswer~new(200, "image/svg+xml", as400PaperPicture(x[2]))~add("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; img-src data:")~add("Cache-Control", "no-store")
no: return .As400HttpAnswer~error(404)
::method show_messages private
  use strict arg s, f
  signal on syntax name no; q = self~system~operatorQueue; q~require(s~job, "*OBJOPR *READ"); r = .array~new; n = q~messages~items
  do i = n to max(1, n - 199) by -1; m = q~messages[i]; a = as400Html(m~answer); if m~job \== .nil then a = '<form method="post" action="/Navigator/messages" class="inline">'self~hidden(s)'<input type="hidden" name="n" value="'i'"><label class="slim">Reply <input name="reply" size="4" maxlength="100" required></label><button>Send</button></form>'
    r~append(.array~of(i, as400Html(m~at), as400Html(m~from), as400Html(m~id), as400Html(m~text), a)); end
  return '<p>QSYS/QSYSOPR, the newest first.</p>'self~table(.array~of("Number", "Time", "From", "Message", "Text", "Reply"), r, "There are no messages.")
no: return self~failed(condition("O"))
::method show_objects private
  use strict arg s, f
  signal on syntax name no; l = f~entry("LIB"); r = .array~new
  if l == .nil then do; do x over self~system~libraries; if s~job~rightsTo(x)~hasIndex("*EXECUTE") then r~append(.array~of('<a href="/Navigator/objects?lib='as400UrlText(x~name)'">'as400Html(x~name)'</a>', x~objects~items, as400Html(x~text))); end; return self~table(.array~of("Library", "Objects", "Text"), r); end
  a = self~rows(s, "SELECT OBJNAME, OBJTYPE, OBJATTRIBUTE, OBJOWNER, OBJTEXT FROM TABLE(QSYS2.OBJECT_STATISTICS('"as400Name(l, "library name")"', '*ALL')) ORDER BY OBJTYPE, OBJNAME")
  do x over a~rows; r~append(.array~of(as400Html(x[1]), x[2], as400Html(self~shown(x[3])), as400Html(x[4]), as400Html(self~shown(x[5])))); end
  return '<p><a href="/Navigator/objects">All libraries</a> / 'as400Html(l~upper)'</p>'self~table(.array~of("Object", "Type", "Attribute", "Owner", "Text"), r)
no: return self~failed(condition("O"))
::method show_users private
  use strict arg s, f
  signal on syntax name no; a = self~rows(s, "SELECT AUTHORIZATION_NAME, STATUS, USER_CLASS_NAME, SPECIAL_AUTHORITIES, GROUP_PROFILE_NAME, TEXT_DESCRIPTION FROM QSYS2.USER_INFO ORDER BY AUTHORIZATION_NAME"); r = .array~new
  do x over a~rows; l = .array~new; do v over x; l~append(as400Html(self~shown(v))); end; r~append(l); end; return self~table(.array~of("User", "Status", "Class", "Special authorities", "Group", "Text"), r)
no: return self~failed(condition("O"))
::method fileAt private                    /* a path of the IFS that this user may read */
  use strict arg s, path, need = 4
  i = self~system~streams; if path~strip("B", "/") == "" then return .array~of(i~find("/home/..", s~job)[1], .true, "/"); h = i~find(path, s~job); if \h[2] then call as400Escape "CPFA0A9", path "is not there."; if \i~may(h, s~job, need) then call as400Escape "CPFA09C", "You may not read" path"."; return h
::method show_files private
  use strict arg s, f
  signal on syntax name no; p = f~entry("PATH"); if p == .nil then p = "/"; h = self~fileAt(s, p); i = self~system~streams; at = '<a href="/Navigator/files?path=/">/</a>'; sofar = ""; do x over h[3]~makeArray("/"); if x == "" then iterate; sofar = sofar || "/" || x; at = at' <a href="/Navigator/files?path='as400UrlText(sofar)'">'as400Html(x)'</a> /'; end; top = '<p class="path">'at'</p>'
  if \SysIsFileDirectory(h[1]) then do; bytes = i~bytesOf(h); t = top'<p><a href="/Navigator/download?path='as400UrlText(h[3])'">Download</a>, ' || bytes~length || ' bytes</p>'; if bytes~length > 200000 then return t'<p>It is too long to be shown here.</p>'; if bytes~verify(xrange("00"x, "08"x) || xrange("0E"x, "1F"x), "M") > 0 then return t'<p>It is no text.</p>'; return t || self~text(bytes); end
  r = .array~new; do n over i~names(h[1]); q = h[1]"/"n; d = SysIsFileDirectory(q); g = .array~of(q, .true, h[3]~strip("T", "/")"/"n); z = ""; if \d then z = .File~new(q)~length; r~append(.array~of('<a href="/Navigator/files?path='as400UrlText(g[3])'">'as400Html(n)word("/ ", 1 + \d)'</a>', z, as400Html(i~ownerOf(g)), i~modeOf(g))); end
  return top || self~table(.array~of("Name", "Bytes", "Owner", "Mode"), r, "The directory is empty.")
no: return self~failed(condition("O"))
::method download private
  use strict arg s, f
  signal on syntax name no; p = f~entry("PATH"); if p == .nil then return .As400HttpAnswer~error(404); h = self~fileAt(s, p); if SysIsFileDirectory(h[1]) then return .As400HttpAnswer~error(404); n = h[3]~substr(h[3]~lastPos("/") + 1)
  return .As400HttpAnswer~new(200, "application/octet-stream", self~system~streams~bytesOf(h))~add("Content-Disposition", "attachment; filename*=UTF-8''"as400UrlText(n)~changeStr("/", "%2F"))~add("X-Content-Type-Options", "nosniff")~add("Cache-Control", "no-store")
no: return .As400HttpAnswer~error(404)
::method show_network private
  use strict arg s, f
  signal on syntax name no; a = self~rows(s, "SELECT INTERNET_ADDRESS, SUBNET_MASK, LINE_DESCRIPTION, INTERFACE_STATUS, TEXT_DESCRIPTION FROM QSYS2.NETSTAT_INTERFACE_INFO"); r = .array~new
  do x over a~rows; l = .array~new; do v over x; l~append(as400Html(self~shown(v))); end; r~append(l); end; return '<h2>Interfaces</h2>'self~table(.array~of("Address", "Mask", "Line", "Status", "Text"), r)'<h2>Servers</h2>'self~serverTable
no: return self~failed(condition("O"))
::method box private                       /* something to write, and a button */
  use strict arg s, action, label, name, value, rows, button
  return '<form method="post" action="'action'">'self~hidden(s)'<label>'label' <textarea name="'name'" rows="'rows'" spellcheck="false">'"0A"x || as400Html(value)'</textarea></label><button>'button'</button></form>'
::method show_sql private
  use strict arg s, f, statement = "SELECT * FROM QSYS2.SYSTABLES", result = ""
  return self~box(s, "/Navigator/sql", "Statement", "sql", statement, 5, "Run") || result
::method show_command private
  use strict arg s, f, command = "", result = ""
  return self~box(s, "/Navigator/command", "CL command", "cmd", command, 2, "Run") || result
/* ---- the HTTP servers ---- */
::method servers private
  use strict arg s
  signal on syntax name no; net = self~system~network; self~web~subsystem; r = .array~new; may = s~job~has("*IOSYSCFG"); names = self~web~names
  do n over names
    k = .As400Web~keyOf(n); on = net~serving(k); signal off syntax; w = self~whereOf(n); b = ""; if may then b = self~button(s, "/HTTPAdmin", word("Start Stop", 1 + on), .array~of(.array~of("do", word("START STOP", 1 + on)), .array~of("n", n)), word("go risk", 1 + on))
    at = ""; if on then do; v = net~server(k); do x over v~places~allIndexes~sort; at = at x":"v~portAt(x); end; at = at~strip "("v~served "requests)"; end
    r~append(.array~of(as400Html(n), word('stopped <span_class="good">running</span>', 1 + on)~translate(" ", "_"), as400Html(at), as400Html(w), '<a href="/HTTPAdmin/edit?n='as400UrlText(n)'">Configuration</a> <a href="/HTTPAdmin/services?n='as400UrlText(n)'">Web services</a>', b)); end
  t = self~table(.array~of("Server", "Status", "Address", "Server root", "", ""), r)
  if \may then return t'<p>Starting, stopping and changing needs the special authority *IOSYSCFG.</p>'
  return t'<h2>Create a server</h2><form method="post" action="/HTTPAdmin" class="line">'self~hidden(s)'<input type="hidden" name="do" value="CREATE"><label>Name <input name="n" required maxlength="10" size="10"></label><label>Port <input name="port" required inputmode="numeric" maxlength="5" size="5" value="8080"></label><button>Create</button></form>'
no: return self~failed(condition("O"))
::method whereOf private
  use strict arg n
  signal on syntax name no; return self~web~folderOf(n)[1]
no: return as400Caught(condition("O"))~text
::method configuration private
  use strict arg s, f, text = .nil
  signal on syntax name no; n = f~entry("N"); if n == .nil then n = ""; w = self~web~folderOf(as400Name(n, "instance name")); self~fileAt(s, w[2])
  if text == .nil then text = self~system~streams~bytesOf(self~fileAt(s, w[2])); t = '<p><a href="/HTTPAdmin">All servers</a> / 'as400Html(n~upper)'</p><p>'as400Html(w[2])'</p>'; if \s~job~has("*IOSYSCFG") then return t || self~text(text)
  return t'<form method="post" action="/HTTPAdmin/edit">'self~hidden(s)'<input type="hidden" name="n" value="'as400Html(n)'"><label>httpd.conf <textarea name="text" rows="24" spellcheck="false">'"0A"x || as400Html(text)'</textarea></label><button>Check and save</button></form><p>A running server takes it at its next start.</p>'
no: return self~failed(condition("O"))
::method rest private                      /* a class of As400Rest.cls, which only a system with services loads */
  use strict arg name
  return .context~package~loadPackage("As400Rest.cls")~findClass(name)
::method services private                  /* the services of a server, and one of them to change */
  use strict arg s, f, text = .nil
  signal on syntax name no; n = as400Name(f~entry("N")~string, "instance name"); root = self~web~folderOf(n)[1]; base = root"/webservices/services"; i = self~system~streams; r = .array~new; there = i~find(root"/webservices", s~job)[2]; if there then h = i~find(base, s~job); if there then there = h[2]
  if there then do; self~fileAt(s, base); call sysFileTree h[1]"/*.service", "V.", "FO"; do k = 1 to v.0; w = filespec("name", v.k); w = w~left(w~lastPos(".") - 1); t = "<i>not readable</i>"; say = self~operationsOf(s, base"/"w".service", w); r~append(.array~of('<a href="/HTTPAdmin/services?n='as400UrlText(n)'&amp;service='as400UrlText(w)'">'as400Html(w)'</a>', say)); end; end
  t = '<p><a href="/HTTPAdmin">All servers</a> / 'as400Html(n)'</p>'self~table(.array~of("Service", "Operations"), r, "No service.")
  w = f["SERVICE"]; if w == .nil then w = ""; if text == .nil then do; text = "GET /{item}"||"0A"x"  PROGRAM WEB/PRICE"||"0A"x"  INPUT ITEM"||"0A"x; if w \== "" then text = i~bytesOf(self~fileAt(s, base"/"self~serviceName(w)".service")); end; if \s~job~has("*IOSYSCFG") then do; if w == "" then return t; return t || self~text(text); end
  return t'<h2>Deploy a service</h2><form method="post" action="/HTTPAdmin/services">'self~hidden(s)'<input type="hidden" name="n" value="'as400Html(n)'"><label>Name <input name="service" required maxlength="40" value="'as400Html(w)'"></label><label>What it does <textarea name="text" rows="14" spellcheck="false">'"0A"x || as400Html(text)'</textarea></label><button>Check and save</button></form><p>Each operation is a method and a path, then PROGRAM LIBRARY/NAME, SQL or ROW with a statement, and where wanted INPUT, OUTPUT and STATUS. The service is at /web/services/NAME.</p>'
no: return self~failed(condition("O"))
::method operationsOf private
  use strict arg s, path, name
  signal on syntax name no; t = ""; do o over self~rest("As400RestService")~new(name, self~system~streams~bytesOf(self~fileAt(s, path)))~operations; w = o["WHAT"]; if w~isA(.Array) then w = w[1]"/"w[2]; t = t || as400Html(o["METHOD"] "/web/services/"name || o["PATH"]~strip("T", "/") "-" o["KIND"] w)"<br>"; end; return t
no: return as400Html(as400Caught(condition("O"))~text)
::method serviceName private
  use strict arg w
  if w == "" | w~length > 40 | w~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-") > 0 then call as400Escape "ALC0110", "The name of a service has letters, digits, _ and -, at most 40."; return w
/* ---- changes ---- */
::method change private
  use strict arg s, path, f
  select case path
    when "/Navigator/jobs" then do; n = f["JOB"]; if n == .nil then return .As400HttpAnswer~error(400); if n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789$#@_./") > 0 then return .As400HttpAnswer~error(400); s~said = self~told(s, "ENDJOB JOB("n")")[2]; end
    when "/Navigator/output" then do; q = f["Q"]; n = f["N"]; if q == .nil | n == .nil then return .As400HttpAnswer~error(400); if \n~datatype("W") | q~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789$#@_./") > 0 then return .As400HttpAnswer~error(400); s~said = self~told(s, "DLTSPLF SPLNBR("n + 0") OUTQ("q")")[2]; end
    when "/Navigator/messages" then do; n = f["N"]; a = f["REPLY"]; if n == .nil | a == .nil then return .As400HttpAnswer~error(400); if \n~datatype("W") then return .As400HttpAnswer~error(400); s~said = self~told(s, "SNDRPY MSGNBR("n + 0") RPY("as400Quoted(a)") MSGQ(QSYS/QSYSOPR)")[2]; end
    when "/Navigator/schedule" then do
      d = f["DO"]; n = f["JOB"]; if d == .nil | n == .nil then return .As400HttpAnswer~error(400); if n == "" | n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789$#@_.") > 0 then return .As400HttpAnswer~error(400)
      if wordPos(d, "HLD RLS RMV") > 0 then do; k = f["NBR"]; if k == .nil then return .As400HttpAnswer~error(400); if \k~datatype("W") then return .As400HttpAnswer~error(400); s~said = self~told(s, d"JOBSCDE JOB("n") ENTRYNBR("k + 0")")[2]; end
      else if d == "ADD" then do; g = .directory~new; do w over .array~of("CMD", "FRQ", "DATE", "DAY", "TIME"); v = f[w]; if v == .nil then v = ""; v = v~translate("  ", "0D0A"x)~strip; if w \== "CMD" & v~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789*/:. ") > 0 then return .As400HttpAnswer~error(400); g[w] = v; end
        c = "ADDJOBSCDE JOB("n") CMD("g["CMD"]") FRQ("g["FRQ"]")"; if g["DAY"] \== "" then c = c "SCDDAY("g["DAY"]")"; if g["DATE"] \== "" then c = c "SCDDATE('"g["DATE"]"')"; if g["TIME"] \== "" then c = c "SCDTIME('"g["TIME"]"')"; s~said = self~told(s, c)[2]; end
      else return .As400HttpAnswer~error(400)
    end
    when "/Navigator/sql" then do; q = f["SQL"]; if q == .nil then q = ""; q = q~changeStr("0D"x, "")~translate(" ", "0A"x); return self~page(s, "SQL", "sql", self~show_sql(s, f, q, self~result(s, q))); end
    when "/Navigator/command" then do; c = f["CMD"]; if c == .nil then c = ""; c = c~translate("  ", "0D0A"x)~strip; o = s~job~do(c); t = o~text; if o~ok & t == "" then t = "The command is done."; if s~job~run \== .nil then do; s~job~stop; t = "That program waits for a person at a terminal. It was ended."; o = .nil; end
      k = ""; if o \== .nil then if \o~ok then k = ' class="bad"'; return self~page(s, "Command", "command", self~show_command(s, f, c, '<h2>Answer</h2><pre'k'>'as400Html(t)'</pre>')); end
    when "/HTTPAdmin" then return self~serverChange(s, f)
    when "/HTTPAdmin/edit" then return self~save(s, f)
    when "/HTTPAdmin/services" then return self~deploy(s, f)
    otherwise return .As400HttpAnswer~error(404)
  end
  return self~go(path)
::method result private
  use strict arg s, sql
  signal on syntax name no; a = self~rows(s, sql); if \a~isQuery then return '<p role="status">Done. Rows changed: 'max(0, a~updateCount)'.</p>'
  h = .array~new; do c over a~columns; n = c~alias; if n == "" then n = c~name; h~append(as400Html(n)); end; r = .array~new; do x over a~rows; if r~items = self~MOSTROWS then leave; l = .array~new; do i = 1 to h~items; v = x[i]; if v == .nil then l~append('<i>null</i>'); else l~append(as400Html(v)); end; r~append(l); end
  t = '<p role="status">'a~rows~items word("rows row", 1 + (a~rows~items = 1)); if a~rows~items > self~MOSTROWS then t = t', the first 'self~MOSTROWS' are shown'; return t'.</p>'self~table(h, r, "No row.")
no: return self~failed(condition("O"))
::method serverChange private
  use strict arg s, f
  signal on syntax name no; n = as400Name(f~entry("N")~string, "instance name")
  select case f["DO"]
    when "START" then s~said = self~told(s, "STRTCPSVR SERVER(*HTTP) HTTPSVR("n")")[2]
    when "STOP" then s~said = self~told(s, "ENDTCPSVR SERVER(*HTTP) HTTPSVR("n")")[2]
    when "CREATE" then do; if \s~job~has("*IOSYSCFG") then call as400Escape "CPF9802", "*IOSYSCFG is needed."; self~web~create(s~job, n, f["PORT"]); self~system~harden; s~said = "The server" n "is there. Its configuration is /www/"n~lower"/conf/httpd.conf."; end
    otherwise return .As400HttpAnswer~error(400)
  end
  return self~go("/HTTPAdmin")
no: s~said = as400Caught(condition("O"))~string; return self~go("/HTTPAdmin")
::method deploy private                    /* a service that can be read, of programs that are there; the server learns the way to it */
  use strict arg s, f
  text = f["TEXT"]; if text == .nil then text = ""; text = text~changeStr("0D"x, ""); if text~right(1) \== "0A"x then text = text"0A"x; signal on syntax name no; if \s~job~has("*IOSYSCFG") then call as400Escape "CPF9802", "*IOSYSCFG is needed."
  n = as400Name(f~entry("N")~string, "instance name"); v = f["SERVICE"]; if v == .nil then v = ""; v = self~serviceName(v); w = self~web~folderOf(n); i = self~system~streams; call = self~rest("As400RestCall")
  do o over self~rest("As400RestService")~new(v, text)~operations; if o["KIND"] == "PROGRAM" then call~checked(s~job, o); end
  do p over .array~of("/webservices", "/webservices/services"); self~web~directory(s~job, w[1] || p); end; self~web~file(s~job, w[1]"/webservices/services/"v".service", text); s~said = "The service" v "is there."
  c = i~bytesOf(self~fileAt(s, w[2])); config = .As400HttpConfig~new(w[1], c); real = w[1]"/webservices/services/"; known = .false; do x over config~ways; if x[1] == "SCRIPT" & x[3]~strip("T", "/")"/" == real then known = .true; end
  if \known then do; if c~right(1) \== "0A"x then c = c"0A"x; c = c"ScriptAlias /web/services/" real"0A"x"<Directory" real~strip("T", "/")">"||"0A"x"  Require all granted"||"0A"x"</Directory>"||"0A"x; ignore = .As400HttpConfig~new(w[1], c); self~web~file(s~job, w[2], c); s~said = s~said "The configuration has the way /web/services/ now, open to everyone: whoever is to sign on has to be named there. A running server takes it at its next start."; end
  return self~go("/HTTPAdmin/services?n="as400UrlText(n)"&service="as400UrlText(v))
no: s~said = as400Caught(condition("O"))~string "Nothing was saved."; return self~page(s, "Web services", "HTTPAdmin", self~services(s, f, text))
::method save private                      /* only what can be started is kept */
  use strict arg s, f
  text = f["TEXT"]; if text == .nil then text = ""; text = text~changeStr("0D"x, ""); if text~right(1) \== "0A"x then text = text"0A"x; signal on syntax name no; if \s~job~has("*IOSYSCFG") then call as400Escape "CPF9802", "*IOSYSCFG is needed."; n = as400Name(f~entry("N")~string, "instance name"); w = self~web~folderOf(n)
  ignore = .As400HttpConfig~new(w[1], text); self~web~file(s~job, w[2], text); s~said = "Saved."; return self~go("/HTTPAdmin/edit?n="as400UrlText(n))
no: s~said = as400Caught(condition("O"))~string "Nothing was saved."; return self~page(s, "Configuration", "HTTPAdmin", self~configuration(s, f, text))

::resource style
:root{--ink:#1c2530;--soft:#566373;--line:#d5dbe2;--ground:#f5f7f9;--sheet:#fff;--brand:#1f4e79;--good:#1b6e3c;--bad:#a32020}
select{display:block;font:inherit;min-height:2.5rem;padding:.25rem .5rem;color:var(--ink);background:var(--sheet);border:1px solid var(--soft);border-radius:3px}
@media (prefers-color-scheme:dark){:root{--ink:#e6ebf0;--soft:#a3afbd;--line:#36424f;--ground:#151b22;--sheet:#1e262f;--brand:#8fc1ee;--good:#74d19a;--bad:#ff9c9c}}
*{box-sizing:border-box}body{margin:0;font:16px/1.5 system-ui,sans-serif;color:var(--ink);background:var(--ground)}
header{display:flex;gap:1rem;align-items:center;padding:.5rem 1rem;background:var(--sheet);border-bottom:1px solid var(--line)}header span{margin-left:auto;color:var(--soft)}
.frame{display:flex;min-height:calc(100vh - 3.5rem)}nav{flex:0 0 11rem;padding:1rem .5rem;border-right:1px solid var(--line)}nav a{display:block;padding:.4rem .75rem;border-radius:4px;color:var(--ink);text-decoration:none}nav a:hover{text-decoration:underline}nav a[aria-current]{background:var(--sheet);font-weight:600;color:var(--brand)}
main{flex:1;min-width:0;padding:1rem 1.5rem}h1{font-size:1.5rem;margin:0 0 1rem}h2{font-size:1.15rem;margin:1.5rem 0 .5rem}a{color:var(--brand)}
.wide{overflow-x:auto}table{border-collapse:collapse;background:var(--sheet);font-size:.9rem}th,td{text-align:left;padding:.4rem .75rem;border-bottom:1px solid var(--line);vertical-align:top}th{color:var(--soft);font-weight:600;white-space:nowrap}
pre{overflow-x:auto;padding:.75rem;background:var(--sheet);border:1px solid var(--line);font:.85rem/1.45 ui-monospace,monospace}pre.said{white-space:pre-wrap;border-left:4px solid var(--brand)}
label{display:block;margin:0 0 .75rem;font-weight:600}input,textarea{display:block;width:100%;max-width:60rem;margin-top:.25rem;padding:.45rem;font:inherit;color:inherit;background:var(--sheet);border:1px solid var(--soft);border-radius:4px}textarea{font:.9rem/1.45 ui-monospace,monospace}
button{padding:.4rem .9rem;font:inherit;color:var(--brand);background:var(--sheet);border:1px solid var(--brand);border-radius:4px;cursor:pointer}button:hover{text-decoration:underline}button.risk{color:var(--bad);border-color:var(--bad)}button.go{color:var(--good);border-color:var(--good)}:focus-visible{outline:3px solid var(--brand);outline-offset:2px}
.inline{display:inline-flex;gap:.5rem;align-items:center}.inline label,.line label{margin:0;font-weight:400}.inline input,.line input{display:inline-block;width:auto}.line{display:flex;flex-wrap:wrap;gap:1rem;align-items:center}
.cards{display:flex;flex-wrap:wrap;gap:1rem}.cards a{min-width:12rem;padding:1rem;background:var(--sheet);border:1px solid var(--line);border-radius:6px;text-decoration:none;color:var(--ink)}.cards b{display:block;font-size:1.8rem}
.good{color:var(--good)}.bad{color:var(--bad)}.none,.path{color:var(--soft)}img.paper{width:100%;max-width:60rem;background:#fff;border:1px solid var(--line)}
.door{max-width:24rem;margin:10vh auto;padding:1.5rem;background:var(--sheet);border:1px solid var(--line);border-radius:6px}
@media (max-width:700px){.frame{display:block}nav{display:flex;overflow-x:auto;border-right:0;border-bottom:1px solid var(--line);padding:.5rem}nav a{white-space:nowrap}main{padding:1rem}}
::END
