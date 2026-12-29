/* remind.rex -- fetches the ripe reminders of cases, hands each to your command, and says that it arrived. CA24, CA28, CA29. For Linux; it needs curl.
 *     rexx bin/remind.rex ROLE[,ROLE...] COMMAND
 *  Start it from cron, once an hour for example. The command runs once for each reminder:
 *     standard input   one sentence, such as: Case K-1 (COMPLAINT, state NEW): the deadline TAKEN-UP is due at 2026-12-31T23:59:59Z.
 *     environment      REMIND_TO (the role), REMIND_CASE, REMIND_ITEM, REMIND_SORT, REMIND_DUE, REMIND_OVERDUE (1 or 0), REMIND_ID
 *  Only when the command ends with 0 the reminder is acknowledged. Otherwise it comes again at the next start. A crash between the two sends one twice, and never loses one.
 *  Settings in the environment: CORNERMAN_KEY, or CORNERMAN_KEY_FILE with a file that only you can read; CORNERMAN_URL; CORNERMAN_CACERT;
 *  REMIND_SECONDS for one command (60); REMIND_LOG, a file for the progress (standard error when absent).
 *  It ends with 0; 1 when a command failed; 2 when it could not work.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
parse arg roles command
exit .RemindSender~new~run(roles, command)

::requires "CasesLog.cls"
::requires "json.cls"
::class RemindSender public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-29"
::method env private
  use strict arg name, default = ""
  v = value(name, , "ENVIRONMENT"); if v == "" then return default; return v
::method run
  expose log key site lock
  use strict arg roles, command
  log = .CasesLogging~new(self~env("REMIND_LOG"))~loggerFor(self, "RUN"); lock = ""
  if roles == "" | command~strip == "" then do; log~log(.Log~ERROR, "usage: rexx bin/remind.rex ROLE[,ROLE...] COMMAND"); return 2; end
  if roles~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.-,") > 0 then do; log~log(.Log~ERROR, "a role is a code of letters, digits, _ . and -"); return 2; end
  site = self~env("CORNERMAN_URL", "https://cornerman.rasenfalcon.com")~strip("T", "/"); if site~left(8) \== "https://" | site~verify('"\' || xrange("00"x, "20"x), "M") > 0 then do; log~log(.Log~ERROR, "CORNERMAN_URL must begin with https://"); return 2; end
  if \self~keyRead then return 2; if \self~locked then return 2
  signal on halt name stopped; signal on syntax name stopped
  sent = 0; failed = 0; code = 0; log~log(.Log~INFO, "start for" roles)
  do role over roles~makeArray(","); if role \== "" then do; r = self~forRole(role, command); if r == .nil then do; code = 2; leave; end; sent = sent + r[1]; failed = failed + r[2]; end; end
  log~log(.Log~INFO, "end:" sent "arrived," failed "failed and will come again"); self~unlock; if code = 0 & failed > 0 then code = 1; return code
stopped:
  c = condition("O"); log~log(.Log~ERROR, "stopped by" c~condition c~code "at line" c~position || ". What was not acknowledged comes again"); self~unlock; return 2
::method keyRead private
  expose key log
  key = self~env("CORNERMAN_KEY"); file = self~env("CORNERMAN_KEY_FILE")
  if key == "" & file \== "" then do
    a = .array~new; address system "stat -L -c %a" "'"file~changeStr("'", "'\''")"'" with output using (a) error using (.array~new); if a~items = 0 then do; log~log(.Log~ERROR, "CORNERMAN_KEY_FILE cannot be read"); return .false; end
    if a[1]~strip~right(2) \== "00" then do; log~log(.Log~ERROR, "CORNERMAN_KEY_FILE can be read by others: chmod 600"); return .false; end
    s = .stream~new(file); if s~open("read") \== "READY:" then do; log~log(.Log~ERROR, "CORNERMAN_KEY_FILE cannot be read"); return .false; end; key = s~charIn(1, s~chars); s~close; end
  key = key~changeStr("0D"x, "")~changeStr("0A"x, "")~strip
  if key == "" then do; log~log(.Log~ERROR, "there is no key: make one on the page /programs, and set CORNERMAN_KEY_FILE"); return .false; end
  if key~verify(xrange("21"x, "7E"x)) > 0 then do; log~log(.Log~ERROR, "the key holds a character that no key has"); return .false; end; return .true
/* one at a time for each user. The folder of one that died is taken over */
::method locked private
  expose lock log
  home = self~env("HOME"); if home == "" then do; log~log(.Log~ERROR, "HOME is not set"); return .false; end
  lock = home"/.cornerman_remind.lock"; me = SysQueryProcess("PID")
  do 2
    if SysMkDir(lock) = 0 then do; call lineout lock"/pid", me; call stream lock"/pid", "C", "CLOSE"; return .true; end
    pid = ""; if SysFileExists(lock"/pid") then do; pid = linein(lock"/pid", 1); call stream lock"/pid", "C", "CLOSE"; end
    if pid == "" then call SysSleep 1; if pid == "" & SysFileExists(lock"/pid") then iterate
    if pid \== "" then if SysFileExists("/proc/"pid) then leave
    call SysFileDelete lock"/pid"; call SysRmDir lock
  end
  lock = ""; log~log(.Log~ERROR, "another one is at work"); return .false
::method unlock private
  expose lock
  if lock \== "" then do; call SysFileDelete lock"/pid"; call SysRmDir lock; lock = ""; end; return .true
/* (arrived, failed), or .nil when the site does not answer as it should */
::method forRole private
  expose log
  use strict arg role, command
  from = ""; sent = 0; failed = 0
  do 1000
    d = .directory~new; d["role"] = role; d["limit"] = 50; if from \== "" then d["from"] = from; a = self~call("/api/cases/reminders", d); if a == .nil then return .nil; good = .array~new
    do r over a["reminders"]
      if self~hand(r, command) then do; q = .directory~new; q["case"] = r["case"]; q["id"] = r["id"]; good~append(q); end; else do; failed = failed + 1; log~log(.Log~WARN, "the command failed for" r["case"] r["sort"] r["item"]); end
      /* ten at a time, so that a stop in the middle sends few of them twice */
      if good~items = 10 then do; if self~arrived(role, good) == .nil then return .nil; sent = sent + 10; good = .array~new; end
    end
    if good~items > 0 then do; if self~arrived(role, good) == .nil then return .nil; sent = sent + good~items; end
    if a["next"] == .nil then leave; from = a["next"]
  end
  log~log(.Log~INFO, role":" sent "arrived," failed "failed"); return .array~of(sent, failed)
::method arrived private
  use strict arg role, list
  d = .directory~new; d["by"] = "REMINDER-SENDER"; d["role"] = role; d["reminders"] = list; return self~call("/api/casework/reminded", d)
::method hand private
  use strict arg r, command
  do t over .array~of("TO to", "CASE case", "ITEM item", "SORT sort", "DUE due", "ID id"); x = value("REMIND_"t~word(1), r[t~word(2)]~string, "ENVIRONMENT"); end; x = value("REMIND_OVERDUE", r["overdue"]~string, "ENVIRONMENT")
  n = self~env("REMIND_SECONDS", 60); if \n~datatype("W") then n = 60; in_ = .array~of(r["inWords"]~string); keep = self~env("CORNERMAN_KEY"); x = value("CORNERMAN_KEY", "", "ENVIRONMENT")
  address system "timeout" n "sh -c" "'"command~changeStr("'", "'\''")"'" with input using (in_); code = rc; x = value("CORNERMAN_KEY", keep, "ENVIRONMENT"); return code = 0
/* the key goes to curl on standard input: it stands in no process list */
::method call private
  expose site key log
  use strict arg path, d
  body = .json~new~toJson(d)~changeStr("0D"x, "")~changeStr("0A"x, " "); q = '"'
  in_ = .array~of("silent", "show-error", "max-time = 60", "url =" q || site || path || q, "header =" q"content-type: application/json"q, "header =" q"authorization: Bearer" key~changeStr("\", "\\")~changeStr(q, "\"q) || q, "data-binary =" q || body~changeStr("\", "\\")~changeStr(q, "\"q) || q, "write-out =" q"\n%{http_code}"q)
  ca = self~env("CORNERMAN_CACERT"); if ca \== "" then in_~append("cacert =" q || ca~changeStr("\", "\\")~changeStr(q, "\"q) || q)
  out = .array~new; address system "curl --config -" with input using (in_) output using (out) error using (.array~new); if rc \= 0 | out~items = 0 then do; log~log(.Log~ERROR, "no answer from" site": curl ended with" rc); return .nil; end
  http = out[out~items]~strip; a = self~read(out~section(1, out~items - 1)~makeString("L", "0A"x)); if http == 200 & a \== .nil then return a
  t = "HTTP" http; if http == 401 then t = t || ": the key is not valid"; if a \== .nil then do; if a["error"] \== .nil then t = t || ":" a["error"]; if a["detail"] \== .nil then t = t a["detail"]; end; log~log(.Log~ERROR, path "answered" t); return .nil
::method read private
  use strict arg t
  signal on syntax name no; a = .json~new~fromJson(t); if a~isA(.Directory) then return a
no:
  return .nil
