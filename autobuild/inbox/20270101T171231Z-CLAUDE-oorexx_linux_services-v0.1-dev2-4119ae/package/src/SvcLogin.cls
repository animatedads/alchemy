/* SvcLogin.cls -- logging on to a virtual Linux: PAM, the name service, LDAP, ssh and sudo.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 1 January 2027.
 *
 * PAM is not looked at by rules of thumb: PamStack reads /etc/pam.d as libpam does (include, substack, @include, [value=action]
 * controls) and runs the stack for a person and a service. Each module answers from the state of the machine. The line that
 * decides is the line to blame.
 */
.Subsystem~store(.SubPam); .Subsystem~store(.SubLdap); .Subsystem~store(.SubSsh); .Subsystem~store(.SubSudo)
::requires "LinuxServer.cls"

/* ------------------------------------------------------------------ the name service: who is there */
::class NameService public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
/* Directory: source (files, ldap, sss or ""), uid, tried (words), line, sources (Array) */
::method passwd class
  use strict arg server, user
  r = .directory~new; r["source"] = ""; r["uid"] = ""; r["tried"] = .array~new; r["line"] = 0
  list = .array~of("files"); l = server~linesOf("/etc/nsswitch.conf")
  if l \== .nil then do i = 1 to l~items
    parse value l[i]~translate(" ", "09"x) with k ":" v
    if k~strip == "passwd" then do; r["line"] = i; list = v~makeArray("#"); if list~items = 0 then list = .array~of(""); list = list[1]~space(1)~makeArray(" "); end
  end
  names = .array~new; do x over list; if x \== "" then names~append(x); end; r["sources"] = names
  do i = 1 to names~items
    src = names[i]; if src~left(1) == "[" then iterate
    state = "NOTFOUND"
    select
      when src == "files" | src == "compat" then do
        u = server~userLine(user)
        if u \== "" then do; parse var u . ":" . ":" uid ":" .; r["source"] = "files"; r["uid"] = uid; return r; end
      end
      when src == "ldap" | src == "sss" then do
        a = .LdapClient~ask(server, src, user); r["tried"]~append(src || ":" a["text"])
        if a["state"] == "FOUND" then do; r["source"] = src; r["uid"] = a["uid"]; return r; end
        if a["state"] \== "NOTFOUND" then state = "UNAVAIL"
      end
      when src == "systemd" then nop
      otherwise do; state = "UNAVAIL"; r["tried"]~append(src || ": no such source on this machine (libnss_" || src || ".so.2)"); end
    end
    if i < names~items then do
      n = names[i + 1]
      if n~left(1) == "[" then if n~upper~pos(state || "=RETURN") > 0 then leave
    end
  end
  return r

/* ------------------------------------------------------------------ asking an LDAP server */
::class LdapClient public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method confOf class
  use strict arg server, how
  if how == "sss" then return .array~of("/etc/sssd/sssd.conf", "sssd.service", "ldap_uri", "ldap_search_base")
  return .array~of("/etc/nslcd.conf", "nslcd.service", "uri", "base")
/* Directory: state FOUND NOTFOUND UNAVAIL, text, uid, path, line; with a password also passwordOk */
::method ask class
  use strict arg server, how, user, password = .nil
  r = .directory~new; r["uid"] = ""; r["passwordOk"] = .false; r["line"] = 0
  c = self~confOf(server, how); r["path"] = c[1]; r["state"] = "UNAVAIL"
  lib = "libnss_ldap"; if how == "sss" then lib = "libnss_sss"
  there = .false; do h over server~holds~allIndexes; if h~pos("/" || lib) > 0 | (how == "sss" & h~pos("pam_sss.so") > 0) then there = .true; end
  if \there then do; r["text"] = "the library" lib || ".so.2 is not installed"; r["path"] = "/etc/nsswitch.conf"; return r; end
  lines = server~linesOf(c[1])
  if lines == .nil then do; r["text"] = c[1] "is not there"; return r; end
  uris = ""; base = ""; baseLine = 0
  do i = 1 to lines~items
    t = lines[i]~strip; if t~left(1) == "#" then iterate
    if how == "sss" then do; if t~left(1) == ";" then iterate; parse var t k "=" v; end; else parse value t~translate(" ", "09"x) with k v
    if k~strip == c[3] then do; uris = uris v~translate(" ", ","); r["line"] = i; end
    if k~strip == c[4], baseLine = 0, v~words = 1 then do; base = v~strip; baseLine = i; end
  end
  if \server~unitRunning(c[2]) then do; r["text"] = c[2] "is not running"; r["path"] = c[2]; r["line"] = 0; return r; end
  if uris~strip == "" then do; r["text"] = "no" c[3] "in" c[1]; return r; end
  why = ""
  do u over uris~space(1)~makeArray(" ")
    parse var u scheme "://" rest; parse var rest hp "/" .; parse var hp host ":" port
    if scheme == "ldapi" then host = "localhost"
    if wordPos(host, "localhost 127.0.0.1 ::1") > 0 then do
      host = "localhost"
      if \server~unitRunning("slapd.service") then do; why = "Can't contact LDAP server" u "(nothing listens there: slapd is not running on this machine)"; iterate; end
    end
    d = server~directories~at(host)
    if d == .nil then do; why = "Can't contact LDAP server" u "(no such server answers)"; iterate; end
    if d~hasIndex("base") then if d["base"]~caselessCompareTo(base) \= 0 then do
      why = "No such object: the server" host "holds" d["base"] || ", and" c[1] "asks for" base; r["line"] = baseLine; iterate
    end
    r["line"] = 0; r["path"] = c[1]
    if \d["users"]~hasIndex(user) then do; r["state"] = "NOTFOUND"; r["text"] = host "does not know" user; return r; end
    r["state"] = "FOUND"; r["text"] = host "knows" user; r["uid"] = 10000 + d["users"]~allIndexes~index(user)
    if password \== .nil then r["passwordOk"] = (d["users"][user] == password & password \== "")
    return r
  end
  r["text"] = why
  return r

/* ------------------------------------------------------------------ PAM */
::class PamStack public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute abort       /* Array of (text, path, line) when the files of the service cannot be read, else .nil */
::attribute badLines    /* Array of (text, path, line) */
::method init
  expose server service entries abort badLines
  use strict arg server, service
  entries = .array~new; abort = .nil; badLines = .array~new
  if server~textOf("/etc/pam.d/" || service) == .nil then do
    if server~textOf("/etc/pam.d/other") == .nil then do; abort = .array~of("no PAM configuration for" service "and no /etc/pam.d/other", "/etc/pam.d/" || service, 0); return; end
    self~load("other", "", 0, "", 0)
  end
  else self~load(service, "", 0, "", 0)

/* read one file; only: "" or the one type that an include asked for */
::method load
  expose server entries abort badLines
  use strict arg name, only, depth, from, fromLine, level = 0
  path = name; if name~left(1) \== "/" then path = "/etc/pam.d/" || name
  lines = server~linesOf(path)
  if lines == .nil then do
    if abort == .nil then abort = .array~of("_pam_load_conf_file: unable to open config for" path, from, fromLine); return
  end
  if depth > 15 then do; if abort == .nil then abort = .array~of("_pam_load_conf_file: nested include too deep in" path, from, fromLine); return; end
  i = 0
  do while i < lines~items
    i = i + 1; l = lines[i]; at = i
    do while l~strip("T")~right(1) == "\" & i < lines~items; i = i + 1; l = l~strip("T")~left(l~strip("T")~length - 1) lines[i]; end
    if l~pos("#") > 0 then l = l~left(l~pos("#") - 1)
    l = l~translate(" ", "09"x || "0d"x)~strip; if l == "" then iterate
    if l~word(1) == "@include" then do; self~load(l~word(2), only, depth + 1, path, at, level); iterate; end
    parse var l type rest; quiet = .false; rest = rest~strip
    if type~left(1) == "-" then do; quiet = .true; type = type~substr(2); end
    type = type~lower
    if wordPos(type, "auth account password session") = 0 then do; badLines~append(.array~of("PAM illegal module type:" type, path, at)); iterate; end
    if only \== "", type \== only then iterate
    if rest~left(1) == "[" then parse var rest "[" control "]" module args
    else parse var rest control module args
    bracket = (rest~left(1) == "[")
    if \bracket, control == "include" then do; self~load(module, type, depth + 1, path, at, level); iterate; end
    if \bracket, control == "substack" then do
      /* the line itself stands in the list, for the jumps: a jump counts a substack as one */
      e = .directory~new; e["type"] = type; e["level"] = level; e["sub"] = .true; e["path"] = path; e["line"] = at; entries~append(e)
      self~load(module, type, depth + 1, path, at, level + 1); iterate
    end
    e = .directory~new; e["type"] = type; e["module"] = .ShellPath~baseOf(module); e["full"] = module; e["args"] = args~strip; e["path"] = path; e["line"] = at; e["quiet"] = quiet; e["level"] = level; e["sub"] = .false
    e["table"] = self~table(control, bracket)
    if e["table"] == .nil then do; badLines~append(.array~of("PAM bad control word '" || control || "'", path, at)); e["table"] = self~table("required", .false); e["bad"] = .true; end
    if module == "" then do; badLines~append(.array~of("PAM no module name supplied", path, at)); e["bad"] = .true; end
    entries~append(e)
  end

::method table
  use strict arg control, bracket
  d = .directory~new
  if \bracket then do
    select
      when control == "required" then parse value "ok ok ignore bad" with d1 d2 d3 d4
      when control == "requisite" then parse value "ok ok ignore die" with d1 d2 d3 d4
      when control == "sufficient" then parse value "done done ignore ignore" with d1 d2 d3 d4
      when control == "optional" then parse value "ok ok ignore ignore" with d1 d2 d3 d4
      otherwise return .nil
    end
    d["success"] = d1; d["new_authtok_reqd"] = d2; d["ignore"] = d3; d["default"] = d4
    return d
  end
  d["default"] = "bad"
  do w over control~space(1)~makeArray(" ")
    parse var w k "=" v; k = k~lower; v = v~lower
    if v == "" then return .nil
    if wordPos(v, "ok done bad die ignore reset") = 0, \v~datatype("W") then return .nil
    d[k] = v
  end
  return d

::method modulePath class
  use strict arg server, name
  if name~left(1) == "/" then return name
  do h over server~holds~allIndexes; if h~pos("/security/") > 0, .ShellPath~baseOf(h) == name then return h; end
  do d over .array~of("/usr/lib64/security/", "/usr/lib/x86_64-linux-gnu/security/", "/usr/lib/security/", "/lib64/security/"); if server~world~exists(d || name) then return d || name; end
  return ""

/* one phase for one person. Directory: ok, code, entry (the line that decided), trace */
::method phase
  expose server entries
  use strict arg type, who
  r = .directory~new; r["trace"] = .array~new; r["entry"] = .nil; r["missing"] = .array~new
  list = .array~new; do e over entries; if e["type"] == type then list~append(e); end
  real = 0; do e over list; if \e["sub"] then real = real + 1; end
  /* as _pam_dispatch_aux of libpam does it; compared with the real one on 400 random stacks (tests/real/pam_stacks.txt) */
  impression = "undef"; status = "must_fail"; i = 1; before = 0; kept. = ""; kept.0.1 = impression; kept.0.2 = status
  do while i <= list~items
    e = list[i]; lev = e["level"]
    if lev > before then do; kept.lev.1 = impression; kept.lev.2 = status; end
    before = lev
    if e["sub"] then do; i = i + 1; iterate; end
    if e~at("bad") == .true then code = "module_unknown"
    else if self~class~modulePath(server, e["full"]) == "" then do
      if e["quiet"] then do; i = i + 1; iterate; end
      code = "module_unknown"; r["missing"]~append(e)
    end
    else code = self~module(e, type, who)
    act = e["table"]~at(code); if act == .nil then act = e["table"]["default"]
    r["trace"]~append(e["path"] "line" e["line"] || ":" e["module"] "says" code || "," act)
    decided = .false
    select
      when act == "ignore" then nop
      when act == "ok" | act == "done" then do
        if impression == "undef" | (impression == "positive" & status == "success") then do; impression = "positive"; status = code; r["entry"] = e; end
        if act == "done", impression == "positive" then decided = .true
      end
      when act == "bad" | act == "die" then do
        if impression \== "negative" then do; impression = "negative"; status = code; if code == "ignore" then status = "must_fail"; r["entry"] = e; end
        if act == "die" then decided = .true
      end
      when act == "reset" then do; impression = kept.lev.1; status = kept.lev.2; end
      otherwise do
        if code == "success" then r["via"] = e
        n = act
        do while n > 0 & i < list~items
          if list[i + 1]["level"] < lev then leave
          i = i + 1; do while i < list~items; if list[i + 1]["level"] <= lev then leave; i = i + 1; end
          n = n - 1
        end
        /* more lines to jump over than there are: libpam takes that for a failure */
        if n > 0 then do; impression = "negative"; status = "must_fail"; r["entry"] = e; end
      end
    end
    /* done and die end the substack in which they stand, and the whole stack at its lowest level */
    if decided then do while i < list~items; if list[i + 1]["level"] < lev then leave; i = i + 1; end
    i = i + 1
  end
  if status == "success", impression \== "positive" then status = "must_fail"
  if status == "must_fail" then status = "perm_denied"
  r["ok"] = (status == "success" & impression == "positive"); r["code"] = status
  if r["entry"] == .nil then do k = list~items to 1 by -1; if \list[k]["sub"] then do; r["entry"] = list[k]; leave; end; end
  if real = 0 then do; r["ok"] = .false; r["code"] = "no" type "lines"; end
  return r

/* what a module answers on this machine */
::method module
  expose server service
  use strict arg e, type, who
  m = e["module"]; a = " " || e["args"] || " "
  select
    when m == "pam_deny.so" then do; if type == "account" then return "acct_expired"; return "auth_err"; end
    when m == "pam_permit.so" then return "success"
    when m == "pam_unix.so" | m == "pam_unix2.so" then do
      if who["nss"]["source"] == "" then return "user_unknown"
      if type == "session" then return "success"
      if type == "account" then do; if who["nss"]["source"] == "sss" then return "ignore"; return "success"; end
      have = server~passwords~at(who["user"]); if server~userLine(who["user"]) == "" then have = .nil
      if server~textOf("/etc/shadow") == .nil, .false then return "authinfo_unavail"
      if have == .nil then return "auth_err"
      if have == "" then do; if a~pos(" nullok") > 0 then return "success"; return "auth_err"; end
      if have == who["password"] then return "success"
      return "auth_err"
    end
    when m == "pam_ldap.so" | m == "pam_sss.so" then do
      how = "ldap"; if m == "pam_sss.so" then how = "sss"
      min = 0; if a~pos(" minimum_uid=") > 0 then do; parse var a "minimum_uid=" min .; end
      if who["nss"]["uid"] \== "", min \== 0 then if who["nss"]["uid"] < min then return "ignore"
      if type == "auth" then q = .LdapClient~ask(server, how, who["user"], who["password"]); else q = .LdapClient~ask(server, how, who["user"])
      if q["state"] == "UNAVAIL" then do; if who["nss"]["uid"] == "" then return "authinfo_unavail"; return "authinfo_unavail"; end
      if q["state"] == "NOTFOUND" then return "user_unknown"
      if type == "auth", \q["passwordOk"] then return "auth_err"
      return "success"
    end
    when m == "pam_localuser.so" then do; if server~userLine(who["user"]) \== "" then return "success"; return "perm_denied"; end
    when m == "pam_nologin.so" then do
      if server~world~exists("/etc/nologin") | server~world~exists("/var/run/nologin") then do; if who["nss"]["uid"] == 0 then return "success"; return "auth_err"; end
      return "ignore"
    end
    when m == "pam_rootok.so" then do; if who["asker"] == "root" then return "success"; return "auth_err"; end
    when m == "pam_wheel.so" then do; if wordPos("wheel", server~groupsOf(who["asker"])) > 0 then return "success"; if who["asker"] == "root" then return "success"; return "perm_denied"; end
    when m == "pam_faillock.so" then do
      if a~pos(" authfail ") > 0 then return "auth_err"
      if a~pos(" authsucc ") > 0 | type == "account" then return "success"
      return "ignore"
    end
    when m == "pam_tally2.so" | m == "pam_tally.so" then return "success"
    when m == "pam_succeed_if.so" then return self~succeedIf(a, who)
    when m == "pam_securetty.so" then return "success"
    when m == "pam_debug.so" then do       /* says what its line tells it to say */
      k = type; if type == "account" then k = "acct"; if type == "session" then k = "open_session"; v = ""; mark = " " || k || "="
      if a~pos(mark) > 0 then do; parse value a with (mark) v .; return v; end
      return "success"
    end
    when m == "pam_usertype.so" then do
      uid = who["nss"]["uid"]; if uid == "" then return "user_unknown"
      regular = (uid >= 1000 & uid < 60001); if a~pos(" issystem ") > 0 then regular = \regular
      if regular then return "success"
      return "perm_denied"
    end
    when m == "pam_sepermit.so" | m == "pam_namespace.so" then return "success"
    when wordPos(m, "pam_env.so pam_limits.so pam_umask.so pam_loginuid.so pam_keyinit.so pam_motd.so pam_mail.so pam_lastlog.so pam_systemd.so pam_faildelay.so pam_group.so pam_selinux.so pam_access.so pam_time.so pam_mkhomedir.so pam_warn.so pam_xauth.so pam_cracklib.so pam_pwquality.so pam_pwhistory.so pam_gnome_keyring.so pam_cap.so pam_echo.so pam_ck_connector.so pam_oddjob_mkhomedir.so") > 0 then do
      if m == "pam_lastlog.so", a~pos(" nowtmp ") > 0 | a~pos(" noupdate ") > 0 then return "success"
      if type == "session" | m == "pam_env.so" | m == "pam_access.so" then return "success"
      return "ignore"
    end
    otherwise return "ignore"
  end

/* the conditions of pam_succeed_if: all must hold. What this model does not know of them: the line is passed over */
::method succeedIf
  expose server service
  use strict arg a, who
  w = a~space(1); ok = .true
  do while w~strip \== ""
    k = w~word(1); if wordPos(k, "quiet quiet_success quiet_fail use_uid debug audit") > 0 then do; w = w~subWord(2); iterate; end
    op = w~word(2); v = w~word(3); w = w~subWord(4)
    select
      when k == "uid" then x = who["nss"]["uid"]; when k == "user" then x = who["user"]; when k == "service" then x = service
      when k == "user" & (op == "ingroup" | op == "notingroup") then nop
      otherwise return "ignore"
    end
    if k == "uid", x == "" then return "user_unknown"
    select
      when wordPos(op, "= eq") > 0 then yes = (x = v); when wordPos(op, "!= ne") > 0 then yes = (x \= v)
      when wordPos(op, ">= ge") > 0 then yes = (x >= v); when wordPos(op, "<= le") > 0 then yes = (x <= v)
      when wordPos(op, "> gt") > 0 then yes = (x > v); when wordPos(op, "< lt") > 0 then yes = (x < v)
      when op == "=~" then yes = .ShellPath~match(v, x); when op == "!~" then yes = \.ShellPath~match(v, x)
      when op == "in" then yes = (wordPos(x, v~translate(" ", ":")) > 0); when op == "notin" then yes = (wordPos(x, v~translate(" ", ":")) = 0)
      when op == "ingroup" then yes = (wordPos(v, server~groupsOf(x)) > 0); when op == "notingroup" then yes = (wordPos(v, server~groupsOf(x)) = 0)
      otherwise return "ignore"
    end
    if \yes then ok = .false
  end
  if ok then return "success"
  return "auth_err"

/* somebody logs on. Directory: ok, code, stage, entry, trace, text */
::class PamLogin public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method try class
  use strict arg server, service, user, password, asker = "", key = .false
  who = .directory~new; who["user"] = user; who["password"] = password; who["asker"] = asker; who["nss"] = .NameService~passwd(server, user)
  s = .PamStack~new(server, service); r = .directory~new; r["trace"] = .array~new; r["stage"] = "start"; r["nss"] = who["nss"]; r["entry"] = .nil; r["missing"] = .array~new; r["badLines"] = s~badLines
  if s~abort \== .nil then do; r["ok"] = .false; r["code"] = "abort"; r["text"] = s~abort[1]; r["abort"] = s~abort; return r; end
  do stage over .array~of("auth", "account", "session")
    if stage == "auth", key then iterate
    p = s~phase(stage, who); r["stage"] = stage; r["ok"] = p["ok"]; r["code"] = p["code"]; r["entry"] = p["entry"]
    do t over p["trace"]; r["trace"]~append(stage || ":" t); end
    do e over p["missing"]; r["missing"]~append(e); end
    if stage == "auth" then r["via"] = p~at("via")
    if \p["ok"] then leave
  end
  if r["ok"], who["nss"]["source"] == "" then do; r["ok"] = .false; r["code"] = "the name service does not know" user; end
  r["text"] = r["stage"] r["code"]
  return r

/* ------------------------------------------------------------------ the subsystem pam */
::class SubPam subclass Subsystem public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant name "pam"
::constant about "logging on: /etc/pam.d, /etc/nsswitch.conf"
::method reads; return .array~of("/etc/pam.d", "/etc/nsswitch.conf", "/etc/security", "/etc/nologin")
::method commands
  c = .directory~new
  select
    when self~server~family == "suse" then c["pam-config"] = .CmdPamConfig
    when self~server~family == "redhat" then c["authselect"] = .CmdAuthselect
    otherwise c["pam-auth-update"] = .CmdPamAuthUpdate
  end
  return c
/* the file with the line that asks for the local password */
::method passwordFile; if self~server~family == "redhat" then return "/etc/authselect/system-auth"; return "/etc/pam.d/common-auth"
::method services
  s = self~server; out = .array~new
  do p over .array~of("sshd", "login", "sudo", "su", "crond", "cron"); if s~textOf("/etc/pam.d/" || p) \== .nil then out~append(p); end
  return out

::method check
  s = self~server; out = .array~new; seen = .set~new
  people = .array~of(.array~of("root", s~passwords~at("root")), .array~of("tom", s~passwords~at("tom")))
  do svc over self~services
    if svc == "sudo" | svc == "cron" | svc == "crond" then iterate     /* sudo is asked by its own subsystem, cron by cron */
    do p over people
      if svc == "su", p[1] == "tom" then iterate
      if p[2] == .nil then iterate
      r = .PamLogin~try(s, svc, p[1], p[2], "tom")
      if \r["ok"] then self~refused(out, seen, r, svc, p[1])
      else do
        /* the same with a wrong password: a stack that lets everybody in looks fine until somebody tries */
        w = .PamLogin~try(s, svc, p[1], p[2] || "x", "tom")
        if w["ok"] then do
          e = w["entry"]; if w~at("via") \== .nil then e = w["via"]
          k = "any" e["path"] e["line"]
          if \seen~hasIndex(k) then do; seen~put(k); out~append(.Finding~new("pam.any-password", "hole", "any password is accepted for" p[1] "(" || svc || ")", "Anybody who can reach" svc "gets in with any password.", e["path"], e["line"])); end
        end
      end
    end
  end
  /* an account with an empty password and nullok */
  do who over s~passwords~allIndexes; if s~passwords[who] == "" then do
    r = .PamLogin~try(s, "login", who, "")
    if r["ok"] then out~append(.Finding~new("pam.empty-password", "hole", who "has an empty password and pam_unix.so says nullok", who "logs on without a password.", self~passwordFile, self~lineWith(self~passwordFile, "nullok")))
  end; end
  /* lines that name modules which are not there, in files that nobody uses now */
  if s~world~isDir("/etc/pam.d") then do f over s~world~children("/etc/pam.d")
    st = .PamStack~new(s, f)
    do b over st~badLines
      k = b[2] b[3]; if seen~hasIndex(k) then iterate; seen~put(k)
      out~append(.Finding~new("pam.bad-line", "note", b[1], "libpam writes this to the log and treats the line as a failure.", b[2], b[3]))
    end
  end
  self~byHand(out); self~unread(out)
  n = .NameService~passwd(s, "root"); first = "files"; if n["sources"]~items > 0 then first = n["sources"][1]; else first = "nothing"
  if n["line"] > 0, first \== "files", first \== "compat", first \== "systemd" then do
    /* only a server on the network makes people wait: a service of this machine that does not run is passed over at once */
    dead = .false; if n["tried"]~items > 0 then dead = (n["tried"][1]~pos("Can't contact") > 0)
    if first == "sss", \s~unitRunning("sssd.service") then nop
    else if dead then out~append(.Finding~new("pam.slow-names", "broken", "the name service asks" first "before the local file, and it does not answer:" n["tried"][1], "Each log-on, each 'ls -l' and each service that starts waits for the time-out first.", "/etc/nsswitch.conf", n["line"]))
    else out~append(.Finding~new("pam.remote-first", "note", "the name service asks" first "before the local file", "When that server is away every look-up waits for it, root included.", "/etc/nsswitch.conf", n["line"]))
  end
  return out

/* the files that a program of the distribution makes, changed by hand: the next run of that program wipes the change or stops */
::method byHand
  use strict arg out
  s = self~server; w = s~world
  if s~family == "redhat" then do
    if .Authselect~current(w) == .nil then return
    do b over .Authselect~changed(w)
      if b~pos("was not created") > 0 then iterate
      parse var b "[" p "]"
      f = .Finding~new("pam.changed-by-hand", "note", "authselect check:" b, "The next 'authselect apply-changes' or 'enable-feature' refuses; 'authselect select ... --force' wipes the change.", p); out~append(f)
    end
  end
  if s~family == "suse" then do n over .array~of("auth", "account", "password", "session")
    p = "/etc/pam.d/common-" || n
    if w~present(p), \w~isLink(p) then out~append(.Finding~new("pam.changed-by-hand", "note", p "is a file of its own; pam-config says: File" p "is no symlink to common-" || n || "-pc. New config from common-" || n || "-pc is not in use!", "What YaST or pam-config changes from now on has no effect on who can log on.", p))
  end

/* files with the names of another family: nothing here reads them */
::method unread
  use strict arg out
  s = self~server; w = s~world; names = .array~of("common-auth", "common-account", "common-session", "common-password"); here = "password-auth and system-auth"
  if s~family \== "redhat" then do; names = .array~of("system-auth", "password-auth"); here = "common-auth and its sisters"; end
  do n over names
    p = "/etc/pam.d/" || n; if s~textOf(p) == .nil then iterate
    used = .false; do f over w~children("/etc/pam.d"); if f == n then iterate; do l over s~linesOf("/etc/pam.d/" || f); if l~strip~left(1) \== "#", l~wordPos(n) > 0 then used = .true; end; end
    if \used then out~append(.Finding~new("pam.nobody-reads", "inert", p "is included by no service of this machine (here it is" here || ")", "What stands in it holds for nobody. Whoever wrote it thinks that it does.", p))
  end
  if w~exists("/etc/nslcd.conf"), \s~installed~hasIndex("nslcd"), \s~installed~hasIndex("nss-pam-ldapd") then out~append(.Finding~new("pam.nobody-reads", "inert", "/etc/nslcd.conf is there and nslcd is not installed", "Nothing reads the file: no account of that server can log on.", "/etc/nslcd.conf"))

::method lineWith
  use strict arg path, word
  l = self~server~linesOf(path); if l == .nil then return 0
  do i = 1 to l~items; if l[i]~strip~left(1) \== "#", l[i]~pos(word) > 0 then return i; end
  return 0

::method refused
  use strict arg out, seen, r, svc, user
  effect = user "cannot log on with the right password (" || svc || ")."
  if r["code"] == "abort" then do
    k = "abort" r["abort"][2] r["abort"][3]; if seen~hasIndex(k) then return; seen~put(k)
    out~append(.Finding~new("pam.include-missing", "broken", r["abort"][1], "Nobody can log on by" svc || ", root included: libpam gives up before the first module.", r["abort"][2], r["abort"][3])); return
  end
  if r["nss"]["source"] == "" then do
    k = "nss" user; if seen~hasIndex(k) then return; seen~put(k)
    why = ""; if r["nss"]["tried"]~items > 0 then why = " (" || r["nss"]["tried"]~makeString("L", "; ") || ")"
    if r["nss"]["line"] > 0 then f = .Finding~new("pam.name-unknown", "broken", "the name service does not find the local account" user || why, user "does not exist for this machine: no log-on, no cron job, no file owner by name.", "/etc/nsswitch.conf", r["nss"]["line"])
    else f = .Finding~new("pam.name-unknown", "broken", "the account" user "is not in /etc/passwd", user "cannot log on.", "/etc/passwd", 0, user || ":")
    out~append(f); return
  end
  e = r["entry"]
  if r["missing"]~hasItem(e) then do
    k = "missing" e["path"] e["line"]; if seen~hasIndex(k) then return; seen~put(k)
    out~append(.Finding~new("pam.module-missing", "broken", "PAM unable to dlopen(" || e["module"] || "): cannot open shared object file: No such file or directory", "The line is" self~strength(e) || ", so" effect, e["path"], e["line"])); return
  end
  if e == .nil then do
    out~append(.Finding~new("pam.empty", "broken", "/etc/pam.d/" || svc "has" r["code"], effect, "/etc/pam.d/" || svc, 0)); return
  end
  /* the deny line at the end is not to blame: the line that should have said yes is gone, or its server is away */
  k = "deny" e["path"] e["line"]; if seen~hasIndex(k) then return; seen~put(k)
  text = e["module"] "ends it with" r["code"]; path = e["path"]; line = e["line"]; sought = ""; id = "pam.refused"
  if e["module"] == "pam_deny.so" | r["code"] == "authinfo_unavail" then do
    remote = .nil
    do t over r["trace"]; if t~pos("authinfo_unavail") > 0 then remote = t; end
    st = self~server~textOf(path); if st~pos("pam_unix.so") = 0 then do
      sought = "pam_unix.so"; text = "no line asks for the local password any more (pam_unix.so is gone); what is left refuses"; id = "pam.local-gone"
      if remote \== .nil then text = text || ":" remote
      /* a line that is there and refuses is a fact; who took the other one out is the question */
    end
    else if remote \== .nil then text = "the LDAP server does not answer and the stack insists on it:" remote
  end
  f = .Finding~new(id, "broken", text, effect, path, line, sought)
  out~append(f)
::method strength
  use strict arg e
  d = e["table"]["default"]
  select; when d == "bad" then return "required"; when d == "die" then return "requisite"; otherwise return "[default=" || d || "]"; end

/* pam-auth-update --package | --enable NAME | --remove NAME | --force */
::class CmdPamAuthUpdate subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "security_config"
::method run
  use strict arg exec, argv, io
  server = .LinuxServer~of(exec~world)
  if exec~world~user \== "root" then do; self~err(io, "pam-auth-update: must be run as root"); return 1; end
  on = .set~new; force = .false
  do p over .PamProfiles~profiles(server); if p["Default"] == "yes" then on~put(p["file"]); end
  i = 2; done = .false
  do while i <= argv~items
    select
      when argv[i] == "--package" then done = .true
      when argv[i] == "--force" then do; force = .true; done = .true; end
      when argv[i] == "--enable" then do; done = .true; do while i < argv~items; i = i + 1; if \server~world~exists("/usr/share/pam-configs/" || argv[i]) then do; self~err(io, "pam-auth-update: unknown profile" argv[i]); iterate; end; on~put(argv[i]); end; end
      when argv[i] == "--remove" | argv[i] == "--disable" then do; done = .true; do while i < argv~items; i = i + 1; on~remove(argv[i]); end; end
      otherwise return self~notModelled(exec, argv, io, "command")
    end
    i = i + 1
  end
  if \done then return self~notModelled(exec, argv, io, "command")      /* the dialog */
  /* a file that was edited by hand is left alone, as the real program leaves it, unless --force */
  do n over .array~of("auth", "account", "session", "password")
    p = "/etc/pam.d/common-" || n; was = server~pristine~at(p); now = server~textOf(p)
    if was == .nil | now == .nil then iterate
    if \force, now \== was[1] then do; self~err(io, "pam-auth-update: Local modifications to /etc/pam.d/common-*, not updating."); self~err(io, "pam-auth-update: Run pam-auth-update --force to override."); return 0; end
  end
  .PamProfiles~write(server, "", on)
  return 0

/* ------------------------------------------------------------------ the subsystem ldap: the client of a directory */
::class SubLdap subclass Subsystem public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant name "ldap"
::constant about "accounts from an LDAP server: nslcd"
::method packages
  if self~sss then return "sssd-common sssd-client sssd-ldap"
  if self~server~family == "suse" then return "nss-pam-ldapd"
  return "nslcd libpam-ldapd libnss-ldapd"
::method sss; return self~server~family == "redhat"
::method units; if self~sss then return "sssd.service"; return "nslcd.service"
::method reads; if self~sss then return .array~of("/etc/sssd"); return .array~of("/etc/nslcd.conf")
::method commands; c = .directory~new; if self~sss then c["sssctl"] = .CmdSssctl; return c
::method setUp
  s = self~server; w = s~world
  if self~sss then do
    /* Rocky: an administrator who did it well. The package comes without a sssd.conf */
    d = .directory~new; d["base"] = "dc=example,dc=com"; d["users"] = .directory~new; d["users"]["anna"] = "directory pass"; s~directories["ldap.example.com"] = d
    n = w~file("/etc/sssd/sssd.conf", "[sssd]" || "0a"x || "services = nss, pam" || "0a"x || "domains = example.com" || "0a0a"x || "[domain/example.com]" || "0a"x || "id_provider = ldap" || "0a"x || "auth_provider = ldap" || "0a"x || "ldap_uri = ldaps://ldap.example.com" || "0a"x || "ldap_search_base = dc=example,dc=com" || "0a"x, "0600")
    n["mode"] = "0600"; n["owner"] = "root"; n["group"] = "root"; s~origin["/etc/sssd/sssd.conf"] = "the administrator who set the machine up"; return
  end
  /* the package asks for the address when it is installed; the answer is what a well-run place would give */
  n = w~node("/etc/nslcd.conf")
  d = .directory~new; d["base"] = "dc=example,dc=com"; d["users"] = .directory~new; d["users"]["anna"] = "directory pass"
  s~directories["ldap.example.com"] = d
  out = ""
  do l over n["data"]~makeArray("0a"x)
    if l~word(1) == "uri" then l = "uri ldap://ldap.example.com/"
    if l~word(1) == "base" then l = "base dc=example,dc=com"
    out = out || l || "0a"x
  end
  n["data"] = out
  /* openSUSE: the administrator turns LDAP on with pam-config --add --ldap; this is what that program writes */
  if s~family == "suse" then do
    who = "pam-config --add --ldap, as the administrator ran it"; .CmdPamConfig~write(s, .true, who)
    n = w~node("/etc/nsswitch.conf")
    do k over .array~of("passwd", "group", "shadow"); n["data"] = n["data"]~changeStr(k || ":" || "0909"x || "compat", k || ":" || "0909"x || "compat ldap"); end
  end
::method keywords; return "threads uid gid log uri ldap_version binddn bindpw rootpwmoddn rootpwmodpw sasl_mech sasl_realm sasl_authcid sasl_authzid sasl_secprops sasl_canonicalize krb5_ccname base scope deref referrals filter map bind_timelimit timelimit idle_timelimit reconnect_sleeptime reconnect_retrytime ssl tls_reqcert tls_cacertdir tls_cacertfile tls_randfile tls_ciphers tls_cert tls_key tls_reqsan tls_crlcheck tls_crlfile pagesize nss_initgroups_ignoreusers nss_min_uid nss_uid_offset nss_gid_offset nss_nested_groups nss_getgrent_skipmembers nss_disable_enumeration validnames ignorecase pam_authc_ppolicy pam_authc_search pam_authz_search pam_password_prohibit_message reconnect_invalidate cache"
::method check
  if self~sss then return self~checkSssd
  s = self~server; out = .array~new; p = "/etc/nslcd.conf"; l = s~linesOf(p)
  if l == .nil then return .array~of(.Finding~new("ldap.no-config", "broken", "nslcd:" p || ": No such file or directory", "nslcd does not start; accounts of the directory are unknown.", p))
  secret = 0
  do i = 1 to l~items
    t = l[i]~translate(" ", "09"x)~strip; if t == "" | t~left(1) == "#" then iterate
    k = t~word(1)
    if wordPos(k~lower, self~keywords) = 0 then out~append(.Finding~new("ldap.unknown-keyword", "broken", "nslcd:" p || ":" || i || ": unknown keyword: '" || k || "'", "nslcd does not start; accounts of the directory are unknown.", p, i))
    if k == "bindpw" then secret = i
    if k == "tls_reqcert" then if wordPos(t~word(2), "never allow") > 0 then out~append(.Finding~new("ldap.no-certificate-check", "hole", "the certificate of the LDAP server is not checked (tls_reqcert" t~word(2) || ")", "Whoever stands between this machine and the server can answer as the server and collect passwords.", p, i))
  end
  if secret > 0 then if s~world~node(p)["mode"]~right(1) \== "0" then out~append(.Finding~new("ldap.secret-readable", "hole", p "holds the bind password and everybody on the machine can read it (mode" s~world~node(p)["mode"] || ")", "Any account of this machine can take the password of the directory.", p, secret))
  if out~items = 0 | \out~items = 0 then do
    q = .LdapClient~ask(s, "ldap", "anna")
    if q["state"] == "UNAVAIL", q["path"] \== "nslcd.service" | self~wantedRunning then do
      f = .Finding~new("ldap.unreachable", "broken", q["text"], "Accounts of the directory cannot log on.", q["path"], q["line"]); f~when = "now (nslcd itself starts and keeps trying)"
      if q["path"] == "nslcd.service" then f~when = "now, because nslcd does not run"
      out~append(f)
    end
  end
  self~lost(out, "ldap")
  return out
/* sssd.conf. The words are those of sssd 2.9.9 of Rocky Linux 9 */
::method checkSssd
  s = self~server; w = s~world; out = .array~new; p = "/etc/sssd/sssd.conf"; n = w~node(p); gone = "sssd does not start: accounts of the directory cannot log on."
  if n == .nil then return .array~of(.Finding~new("ldap.no-config", "broken", "SSSD couldn't load the configuration database [1432158246]: No domain is enabled", gone, p))
  if n["owner"] \== "root" | (n["mode"]~right(3) \== "600" & n["mode"]~right(3) \== "400") then return .array~of(.Finding~new("ldap.sssd-mode", "broken", "SSSD couldn't load the configuration database [1432158325]: File ownership and permissions check failed (" || n["owner"] || "," n["mode"] || "; expected root and 0600)", gone, p))
  l = s~linesOf(p); section = ""; domains = ""; line = 0; have = .directory~new
  do i = 1 to l~items
    t = l[i]~translate(" ", "09"x)~strip; if t == "" | pos(t~left(1), "#;") > 0 then iterate
    if t~left(1) == "[" then do
      if t~pos("]") = 0 then return .array~of(.Finding~new("ldap.sssd-syntax", "broken", "Error (2) on line" i || ": No closing bracket.", gone, p, i))
      parse var t "[" section "]"; if section~left(7) == "domain/" then have[section~substr(8)] = i; iterate
    end
    if t~pos("=") = 0 then return .array~of(.Finding~new("ldap.sssd-syntax", "broken", "Error (5) on line" i || ": Equal sign is missing.", gone, p, i))
    parse var t k "=" v; k = k~strip; v = v~strip
    if section == "sssd", k == "domains" then do; domains = v~translate(" ", ",")~space(1); line = i; end
    if section~left(7) == "domain/" then do
      if k == "ldap_tls_reqcert", wordPos(v, "never allow") > 0 then out~append(.Finding~new("ldap.no-certificate-check", "hole", "the certificate of the LDAP server is not checked (ldap_tls_reqcert =" v || ")", "Whoever stands between this machine and the server can answer as the server and collect passwords.", p, i))
      if wordPos(k, "ldap_uris uri base ldap_server") > 0 then out~append(.Finding~new("ldap.sssd-option", "inert", "[rule/allowed_domain_options]: Attribute '" || k || "' is not allowed in section '" || section || "'. Check for typos.", "sssd passes over the line and starts. 'sssctl config-check' says it.", p, i))
      if k == "ldap_auth_disable_tls_never_use_in_production", v~lower == "true" then out~append(.Finding~new("ldap.no-tls", "hole", k "= true", "Passwords go over the network as they are typed.", p, i))
    end
  end
  if domains == "" then do; out~append(.Finding~new("ldap.sssd-no-domain", "broken", "SSSD couldn't load the configuration database [1432158246]: No domain is enabled", gone, p, 0, "domains")); return out; end
  good = .false; do d over domains~makeArray(" "); if have~hasIndex(d) then good = .true; else out~append(.Finding~new("ldap.sssd-domain", "note", "Unknown domain [" || d || "]", "sssd leaves this domain out.", p, line)); end
  if \good then do; x = out~lastItem; x~kind = "broken"; x~text = x~text || "; No properly configured domains, fatal error!"; x~effect = gone; return out; end
  q = .LdapClient~ask(s, "sss", "anna")
  if q["state"] == "UNAVAIL", .Systemd~state(s, "sssd.service") \== "masked" then do
    f = .Finding~new("ldap.unreachable", "broken", q["text"], "Accounts of the directory cannot log on, unless sssd has them in its cache.", q["path"], q["line"]); f~when = "now (sssd itself starts and works offline)"; f~fatal = .false
    if q["path"] == "sssd.service" then f~when = "now, because sssd does not run"
    out~append(f)
  end
  self~lost(out, "sss")
  return out
/* the server answers and knows the person: does this machine ask it, and let her in */
::method lost
  use strict arg out, how
  s = self~server; if \s~subsystems~hasIndex("pam") then return
  q = .LdapClient~ask(s, how, "anna"); if q["state"] \== "FOUND" then return
  n = .NameService~passwd(s, "anna"); word = how
  if n["source"] == "" then do
    f = .Finding~new("ldap.not-asked", "broken", "the name service does not ask the directory any more: passwd:" n["sources"]~makeString("L", " "), "The server answers, and its accounts are unknown to this machine: nobody of the directory can log on.", "/etc/nsswitch.conf", n["line"], word); f~fatal = .false; out~append(f); return
  end
  d = s~directories~allItems; pw = .nil; do x over d; if x["users"]~hasIndex("anna") then pw = x["users"]["anna"]; end
  r = .PamLogin~try(s, "sshd", "anna", pw, "anna"); if r["ok"] then return
  t = .PamLogin~try(s, "sshd", "tom", s~passwords~at("tom"), "tom"); if \t["ok"] then return          /* then nobody gets in, and pam says why */
  e = r["entry"]; p = "/etc/pam.d/sshd"; l = 0; if e \== .nil then do; p = e["path"]; l = e["line"]; end
  f = .Finding~new("ldap.refused", "broken", "an account of the directory is refused with the right password:" r["text"], "Local accounts still get in, those of the directory do not.", p, l, "pam_" || how); f~fatal = .false; out~append(f)
::method wantedRunning
  /* not running although it was set up to run */
  return .Systemd~state(self~server, "nslcd.service") \== "masked"
::method start
  use strict arg unit
  do f over self~check; if f~kind == "broken", f~id \== "ldap.unreachable" then return f~text; end
  return ""

/* sssctl config-check */
::class CmdSssctl subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "checker"
::method run
  use strict arg exec, argv, io
  s = .LinuxServer~of(exec~world); nl = "0a"x
  if argv~items \= 2 then return self~notModelled(exec, argv, io, "command"); if argv[2] \== "config-check" then return self~notModelled(exec, argv, io, "command")
  l = s~subsystems~at("ldap"); if l == .nil then return self~notModelled(exec, argv, io, "command")
  if s~textOf("/etc/sssd/sssd.conf") == .nil then do; self~out(io, "File /etc/sssd/sssd.conf does not exist." || nl || "There is no configuration." || nl); return 1; end
  n = 0; text = ""
  do f over l~check
    if f~id == "ldap.sssd-mode" then do; self~out(io, "File ownership and permissions check failed. Expected root:root and 0600." || nl); return 1; end
    if f~id == "ldap.sssd-syntax" then do; self~out(io, "Failed to load configuration from /etc/sssd/sssd.conf." || nl); return 1; end
    if f~id == "ldap.sssd-option" then do; n = n + 1; text = text || f~text || nl; end
  end
  self~out(io, "Issues identified by validators:" n || nl || text || nl || "Messages generated during configuration merging: 0" || nl || nl || "Used configuration snippet files: 0" || nl)
  return n > 0

/* pam-config --add --ldap | --delete --ldap | --query --ldap. What it writes is what pam-config 1.1 of openSUSE Leap 15.6 wrote */
::class CmdPamConfig subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "security_config"
::method write class
  use strict arg server, ldap, who = ""
  w = server~world; tab = "09"x; nl = "0a"x
  do n over .array~of("auth", "account", "password", "session")
    p = "/etc/pam.d/common-" || n || "-pc"; node = w~node(p); if node == .nil then iterate
    out = ""
    do l over .GenuineConfigs~read(.GenuineConfigs~home || "/made/" || server~distro || p)~makeArray(nl)
      if ldap, l~left(1) \== "#", l~pos("pam_unix.so") > 0 then select
        when n == "auth" then l = "auth" || tab || "sufficient" || tab || "pam_unix.so" || tab || "try_first_pass " || nl || "auth" || tab || "required" || tab || "pam_ldap.so" || tab || "use_first_pass"
        when n == "account" then l = "account" || tab || "requisite" || tab || "pam_unix.so" || tab || "try_first_pass " || nl || "account" || tab || "sufficient" || tab || "pam_localuser.so " || nl || "account" || tab || "required" || tab || "pam_ldap.so" || tab || "use_first_pass"
        when n == "password" then l = "password" || tab || "sufficient" || tab || "pam_unix.so" || tab || "use_authtok nullok shadow try_first_pass " || nl || "password" || tab || "required" || tab || "pam_ldap.so" || tab || "try_first_pass use_authtok "
        otherwise l = l || nl || "session" || tab || "optional" || tab || "pam_ldap.so" || tab
      end
      out = out || l || nl
    end
    node["data"] = out
    if who \== "" then do; server~origin[p] = who; server~pristine~remove(p); end
  end
::method run
  use strict arg exec, argv, io
  s = .LinuxServer~of(exec~world); w = exec~world
  if argv~items \= 3 then return self~notModelled(exec, argv, io, "command")
  verb = argv[2]; if verb == "-a" then verb = "--add"; if verb == "-d" then verb = "--delete"; if verb == "-q" then verb = "--query"
  if argv[3] \== "--ldap" | wordPos(verb, "--add --delete --query") = 0 then return self~notModelled(exec, argv, io, "command")
  on = (s~textOf("/etc/pam.d/common-auth-pc")~pos("pam_ldap.so") > 0)
  if verb == "--query" then do; if on then self~out(io, "auth:" || "0a"x || "account:" || "0a"x || "password:" || "0a"x || "session:" || "0a"x); return 0; end
  if w~user \== "root" then do; self~err(io, "pam-config: permission denied"); return 1; end
  if verb == "--add", \s~hasPamModule("pam_ldap.so") then do; self~err(io, "ERROR: module /lib64/security/pam_ldap.so is not installed."); return 1; end
  .CmdPamConfig~write(s, verb == "--add"); st = 0
  do n over .array~of("account", "auth", "password", "session")
    p = "/etc/pam.d/common-" || n
    if \w~isLink(p) then do; self~err(io, "File" p "is no symlink to common-" || n || "-pc." || "0a"x || "New config from common-" || n || "-pc is not in use!"); st = 1; end
  end
  return st

/* ------------------------------------------------------------------ the subsystem ssh */
::class SubSsh subclass Subsystem public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant name "ssh"
::constant about "sshd: /etc/ssh/sshd_config"
::method packages; return "openssh-server"
::method units; if self~server~family == "debian" then return "ssh.service"; return "sshd.service"
::method reads; return .array~of("/etc/ssh/sshd_config", "/etc/ssh/sshd_config.d", "/etc/pam.d/sshd")
::method commands; c = .directory~new; c["sshd"] = .CmdSshd; return c
::method keywords; return "acceptenv addressfamily allowagentforwarding allowgroups allowstreamlocalforwarding allowtcpforwarding allowusers authenticationmethods authorizedkeyscommand authorizedkeyscommanduser authorizedkeysfile authorizedprincipalscommand authorizedprincipalscommanduser authorizedprincipalsfile banner casignaturealgorithms chrootdirectory ciphers clientalivecountmax clientaliveinterval compression denygroups denyusers disableforwarding exposeauthinfo fingerprinthash forcecommand gatewayports gssapiauthentication gssapicleanupcredentials gssapistrictacceptorcheck gssapikeyexchange gssapistorecredentialsonrekey gssapikexalgorithms hostbasedacceptedalgorithms hostbasedauthentication hostbasedusesnamefrompacketonly hostcertificate hostkey hostkeyagent hostkeyalgorithms ignorerhosts ignoreuserknownhosts include ipqos kbdinteractiveauthentication challengeresponseauthentication skeyauthentication kerberosauthentication kerberosgetafstoken kerberosorlocalpasswd kerberosticketcleanup kexalgorithms listenaddress logingracetime loglevel logverbose macs match maxauthtries maxsessions maxstartups modulifile passwordauthentication permitemptypasswords permitlisten permitopen permitrootlogin permittty permittunnel permituserenvironment permituserrc persourcemaxstartups persourcenetblocksize pidfile port printlastlog printmotd pubkeyacceptedalgorithms pubkeyacceptedkeytypes hostbasedacceptedkeytypes pubkeyauthentication pubkeyauthoptions rekeylimit requiredrsasize revokedkeys rdomain securitykeyprovider setenv streamlocalbindmask streamlocalbindunlink strictmodes subsystem syslogfacility tcpkeepalive trustedusercakeys unusedconnectiontimeout channeltimeout usedns usepam versionaddendum x11displayoffset x11forwarding x11uselocalhost xauthlocation debianbanner"
::method silent; return "protocol"       /* sshd 9 passes over it without a word */
::method old; return "useprivilegeseparation keyregenerationinterval serverkeybits rsaauthentication rhostsrsaauthentication uselogin rhostsauthentication dsaauthentication fallbacktorsh useblacklistedrsa"
/* the settings in force: the first value of a keyword counts. name -> Array of (value, path, line) */
::method load
  s = self~server; self~set = .directory~new; self~all = .array~new; self~bad = .array~new; self~matching = .false
  self~readFile("/etc/ssh/sshd_config", 0)
  return self~set
::attribute set
::attribute all
::attribute bad
::attribute matching
::method readFile
  use strict arg path, depth
  s = self~server; l = s~linesOf(path)
  if l == .nil then do; if depth = 0 then self~bad~append(.array~of("gone", path || ": No such file or directory", path, 0)); return; end
  do i = 1 to l~items
    t = l[i]~translate(" ", "09"x)~strip; if t == "" | t~left(1) == "#" then iterate
    parse var t k v; if k~pos("=") > 0 then parse var t k "=" v; k = k~lower; v = v~strip
    if wordPos(k, self~silent) > 0 then do; self~bad~append(.array~of("silent", "'" || t~word(1) || "' is passed over without a word: sshd has had one protocol only since version 7.6", path, i)); iterate; end
    if wordPos(k, self~old) > 0 then do; self~bad~append(.array~of("old", path "line" i || ": Deprecated option" t~word(1), path, i)); iterate; end
    if wordPos(k, self~keywords) = 0 then do; self~bad~append(.array~of("unknown", path || ": line" i || ": Bad configuration option:" t~word(1), path, i)); iterate; end
    if v == "" then do; self~bad~append(.array~of("unknown", path "line" i || ": no argument after keyword" '"' || t~word(1) || '"', path, i)); iterate; end
    if k == "include" then do; do pat over v~space(1)~makeArray(" "); if pat~left(1) \== "/" then pat = "/etc/ssh/" || pat; do f over s~globbed(pat); self~readFile(f, depth + 1); end; end; iterate; end
    if k == "match" then do; self~matching = (v~lower \== "all"); iterate; end
    if self~matching then iterate
    if wordPos(k, "permitrootlogin passwordauthentication pubkeyauthentication usepam permitemptypasswords x11forwarding kbdinteractiveauthentication") > 0 then do
      ok = "yes no"; if k == "permitrootlogin" then ok = ok "without-password prohibit-password forced-commands-only"
      if wordPos(v~word(1)~lower, ok) = 0 then do; self~bad~append(.array~of("value", path "line" i || ": unsupported option" '"' || v || '".', path, i)); iterate; end
    end
    self~all~append(.array~of(k, v, path, i))
    if k == "port" | k == "listenaddress" | k == "hostkey" | k == "allowusers" then do; if \self~set~hasIndex(k) then self~set[k] = .array~of(v, path, i); else if k == "allowusers" then self~set[k][1] = self~set[k][1] v; iterate; end
    if \self~set~hasIndex(k) then self~set[k] = .array~of(v, path, i)
  end
::method value
  use strict arg k, default
  v = self~set~at(k); if v == .nil then return .array~of(default, "/etc/ssh/sshd_config", 0)
  return v
::method check
  s = self~server; out = .array~new; self~load
  do b over self~bad
    if b[1] == "old" | b[1] == "silent" then out~append(.Finding~new("ssh.old-option", "note", b[2], "The line does nothing in this version of sshd.", b[3], b[4]))
    else out~append(.Finding~new("ssh.bad-option", "broken", b[2], "sshd does not start: nobody reaches the machine from outside.", b[3], b[4]))
  end
  /* a setting that a later line tries to change: the first one counts */
  do a over self~all
    if wordPos(a[1], "port listenaddress hostkey allowusers acceptenv subsystem setenv denyusers allowgroups denygroups") > 0 then iterate
    f = self~set[a[1]]; if f[2] == a[3] & f[3] == a[4] then iterate
    if f[1]~caselessCompareTo(a[2]) = 0 then iterate
    /* a file of sshd_config.d that overrides what was shipped is how it is meant; a later line that changes nothing is the mistake */
    mine = s~ledger~stepOf(a[3], a[4]); if mine == .nil then iterate
    theirs = s~ledger~stepOf(f[2], f[3]); if theirs \== .nil then if theirs~seq > mine~seq then iterate
    out~append(.Finding~new("ssh.ignored-setting", "inert", a[1] a[2] "does nothing: sshd takes the first value, and that is '" || f[1] || "' in" f[2] "line" f[3], "Whoever wrote the line thinks that it is in force.", a[3], a[4]))
  end
  v = self~value("permitemptypasswords", "no"); if v[1]~lower == "yes" then out~append(.Finding~new("ssh.empty-passwords", "hole", "PermitEmptyPasswords yes", "An account without a password is open to everybody.", v[2], v[3]))
  v = self~value("permitrootlogin", "prohibit-password"); pw = self~value("passwordauthentication", "yes")
  if v[1]~lower == "yes", pw[1]~lower == "yes" then out~append(.Finding~new("ssh.root-password", "hole", "PermitRootLogin yes, with passwords", "Everybody who reaches port 22 may guess the password of root.", v[2], v[3]))
  v = self~value("usepam", "no"); if v[1]~lower == "no" then out~append(.Finding~new("ssh.no-pam", "note", "UsePAM no: /etc/pam.d/sshd is not asked", "Rules written for PAM (lock-out, LDAP, expired accounts) do not hold for ssh.", v[2], v[3]))
  v = self~value("x11forwarding", "no"); if v[1]~lower == "yes" then out~append(.Finding~new("ssh.x11", "note", "X11Forwarding yes", "A server without a desktop does not need it; a hostile server can reach the display of whoever connects with -X.", v[2], v[3]))
  /* who can still come in? */
  if self~hasBroken(out) then return out
  ways = .false
  do who over .array~of("root", "tom")
    if self~may(who) == "" then ways = .true
  end
  if \ways then do
    why = self~may("tom"); parse var why text "|" path "|" line
    out~append(.Finding~new("ssh.locked-out", "broken", "no account of this machine can log on by ssh any more:" text, "Sessions that are open stay open. The next log-on fails, for everybody.", path, line))
    if s~unitRunning(self~units) then out~lastItem~when = "after the next restart of" self~units; else out~lastItem~when = "now"
  end
  return out
::method hasBroken; use strict arg list; do f over list; if f~kind == "broken" then return .true; end; return .false
/* "" when this person can log on by ssh, else text|path|line */
::method may
  use strict arg who
  s = self~server
  a = self~set~at("allowusers"); if a \== .nil then do; ok = .false; do p over a[1]~space(1)~makeArray(" "); parse var p u "@" .; if .ShellPath~match(u, who) then ok = .true; end; if \ok then return "AllowUsers" a[1] "|" || a[2] || "|" || a[3]; end
  a = self~set~at("allowgroups"); if a \== .nil then do; ok = .false; do g over s~groupsOf(who)~makeArray(" "); if wordPos(g, a[1]) > 0 then ok = .true; end; if \ok then return "AllowGroups" a[1] || ", and" who "is in none of them|" || a[2] || "|" || a[3]; end
  a = self~set~at("denyusers"); if a \== .nil then if wordPos(who, a[1]) > 0 then return "DenyUsers" a[1] || "|" || a[2] || "|" || a[3]
  home = "/home/" || who; if who == "root" then home = "/root"
  keys = s~textOf(home || "/.ssh/authorized_keys") \== .nil & self~value("pubkeyauthentication", "yes")[1]~lower == "yes"
  root = self~value("permitrootlogin", "prohibit-password")
  if who == "root" then if root[1]~lower == "no" | (wordPos(root[1]~lower, "yes") = 0 & \keys) then return "PermitRootLogin" root[1] || "|" || root[2] || "|" || root[3]
  if keys then return ""
  pw = self~value("passwordauthentication", "yes")
  if pw[1]~lower == "no" then return "PasswordAuthentication no, and no account has a key in ~/.ssh/authorized_keys|" || pw[2] || "|" || pw[3]
  return ""
::method start
  use strict arg unit
  self~load
  do b over self~bad; if b[1] \== "old" & b[1] \== "silent" then return b[2]; end
  return ""
::class CmdSshd subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "server"
::method run
  use strict arg exec, argv, io
  if argv~items \= 2 then return self~notModelled(exec, argv, io, "command")
  s = .LinuxServer~of(exec~world)~subsystems~at("ssh"); if s == .nil then return self~notModelled(exec, argv, io, "command")
  s~load
  if argv[2] == "-t" then do
    n = 0
    do b over s~bad
      if b[1] == "silent" then iterate
      self~err(io, b[2]); if b[1] == "value" then return 255; if b[1] \== "old" then n = n + 1
    end
    if n > 0 then do; self~err(io, "/etc/ssh/sshd_config: terminating," n "bad configuration options"); return 255; end
    return 0
  end
  if argv[2] == "-T" then do; do k over .ShellSystem~sortNames(s~set~allIndexes); self~out(io, k s~set[k][1] || "0a"x); end; return 0; end
  return self~notModelled(exec, argv, io, "command")

/* ------------------------------------------------------------------ the subsystem sudo */
::class SubSudo subclass Subsystem public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant name "sudo"
::constant about "sudo: /etc/sudoers"
::method packages; return "sudo"
::method reads; return .array~of("/etc/sudoers", "/etc/sudoers.d", "/etc/pam.d/sudo")
::method setUp
  /* the person who looks after the machine */
  g = self~server~adminGroup; if g \== "" then self~server~addToGroup(g, "tom")
::method commands; c = .directory~new; c["visudo"] = .CmdVisudo; return c
::attribute rules       /* Array of (who, text, path, line) */
::attribute bad         /* Array of (text, path, line) */
::attribute targetpw
::attribute skipped
::method load
  self~rules = .array~new; self~bad = .array~new; self~targetpw = .false; self~skipped = .array~new
  self~readFile("/etc/sudoers", 0)
::method readFile
  use strict arg path, depth
  s = self~server; n = s~world~node(path)
  if n == .nil then do; self~bad~append(.array~of("unable to open" path || ": No such file or directory", path, 0)); return; end
  if n["owner"] \== "root" then do; self~bad~append(.array~of(path "is owned by" n["owner"] || ", should be root", path, 0)); return; end
  if pos(n["mode"]~right(1), "2367") > 0 then do; self~bad~append(.array~of(path "is world writable", path, 0)); return; end
  if pos(n["mode"]~right(2)~left(1), "2367") > 0, n["group"] \== "root" then do; self~bad~append(.array~of(path "is owned by gid" n["group"] || ", should be 0", path, 0)); return; end
  l = n["data"]~makeArray("0a"x); i = 0
  do while i < l~items
    i = i + 1; at = i; t = l[i]
    do while t~right(1) == "\" & i < l~items; i = i + 1; t = t~left(t~length - 1) l[i]; end
    t = t~translate(" ", "09"x)~strip
    w = t~word(1)
    if w == "@include" | w == "#include" then do; self~readFile(t~word(2), depth + 1); iterate; end
    if w == "@includedir" | w == "#includedir" then do
      if s~world~isDir(t~word(2)) then do f over s~world~children(t~word(2))
        if f~pos(".") > 0 | f~right(1) == "~" then do; self~skipped~append(t~word(2) || "/" || f); iterate; end
        self~readFile(t~word(2) || "/" || f, depth + 1)
      end
      iterate
    end
    if t~pos("#") > 0 then t = t~left(t~pos("#") - 1)~strip
    if t == "" then iterate
    if w~left(8) == "Defaults" then do
      parse var t . v
      do x over v~makeArray(","); x = x~strip; if x == "targetpw" | x == "rootpw" then self~targetpw = .true; if x == "!targetpw" then self~targetpw = .false; end
      iterate
    end
    if wordPos(w, "User_Alias Runas_Alias Host_Alias Cmnd_Alias") > 0 then do; if t~pos("=") = 0 then self~bad~append(.array~of(path || ":" || at || ": syntax error", path, at)); iterate; end
    if t~pos("=") = 0 | t~words < 2 then do
      /* sudo points at the word where it expected the = */
      col = t~length + 1; if t~words > 2 then col = t~wordIndex(3)
      self~bad~append(.array~of(path || ":" || at || ":" || col || ": syntax error", path, at, l[at] || "0a"x || " "~copies(col - 1) || "^" || "~"~copies(max(0, t~substr(min(col, t~length))~word(1)~length - 1)))); iterate
    end
    parse var t who . "=" what; what = what~strip
    if what == "" | (what~left(1) == "(" & what~pos(")") = 0) then do; self~bad~append(.array~of(path || ":" || at || ": syntax error", path, at)); iterate; end
    self~rules~append(.array~of(who, what, path, at))
  end
::method check
  s = self~server; out = .array~new; self~load
  do b over self~bad
    fatal = (b[1]~pos("syntax error") = 0)
    if fatal then out~append(.Finding~new("sudo.unusable", "broken", "sudo:" b[1], "sudo refuses everybody. Without the password of root nobody can administer the machine.", b[2], b[3]))
    else out~append(.Finding~new("sudo.syntax", "broken", b[1], "sudo writes the error each time and leaves the line out; the right that the line gives does not exist.", b[2], b[3]))
  end
  do f over self~skipped; out~append(.Finding~new("sudo.file-ignored", "inert", f "is not read: its name has a dot or ends in ~", "The rules in it do not exist for sudo.", f)); end
  do r over self~rules
    wide = (r[1] == "ALL")
    if wide, \self~targetpw then out~append(.Finding~new("sudo.everybody", "hole", "everybody may run everything as root with their own password:" r[1] "..." r[2], "Each account of the machine is root.", r[3], r[4], "targetpw"))
    else if wide then out~append(.Finding~new("sudo.everybody-if", "note", "everybody may run everything, and only 'Defaults targetpw' asks for the password of root", "The day somebody removes that one line, each account is root.", r[3], r[4]))
    if r[2]~pos("NOPASSWD") > 0, r[2]~word(r[2]~words) == "ALL" then out~append(.Finding~new("sudo.nopasswd", "hole", r[1] "may run everything as root without a password", "Whoever takes that account over has the machine.", r[3], r[4]))
  end
  /* does the admin get through PAM? */
  if self~bad~items = 0, self~may("tom") then do
    r = .PamLogin~try(s, "sudo", self~askedFor("tom"), s~passwords~at(self~askedFor("tom")), "tom")
    if \r["ok"] then do
      e = r["entry"]; p = "/etc/pam.d/sudo"; n = 0; if r~at("abort") \== .nil then do; p = r["abort"][2]; n = r["abort"][3]; end; else if e \== .nil then do; p = e["path"]; n = e["line"]; end
      out~append(.Finding~new("sudo.pam", "broken", "sudo: PAM authentication error:" r["text"], "tom cannot become root with the right password.", p, n))
    end
  end
  return out
::method askedFor; use strict arg user; if self~targetpw then return "root"; return user
::method may
  use strict arg user
  do r over self~rules; if r[1] == user | r[1] == "ALL" then return .true; if r[1]~left(1) == "%" then if wordPos(r[1]~substr(2), self~server~groupsOf(user)) > 0 then return .true; end
  return .false
/* the words of sudo's refusal, or "" */
::method refuses
  use strict arg user
  s = self~server; self~load
  do b over self~bad; if b[1]~pos("syntax error") = 0 then return "sudo:" b[1] || "0a"x || "sudo: error initializing audit plugin sudoers_audit"; end
  if \self~may(user) then return user "is not in the sudoers file."
  who = self~askedFor(user)
  r = .PamLogin~try(s, "sudo", who, s~passwords~at(who), user)
  if r["ok"] then return ""
  if r["code"] == "abort" then return "sudo: unable to initialize PAM: Critical error - immediate abort"
  if r["stage"] == "account" then return "sudo: PAM account management error:" r["code"]
  return "Sorry, try again." || "0a"x || "sudo: 3 incorrect password attempts"
::class CmdVisudo subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "editor"
::method run
  use strict arg exec, argv, io
  s = .LinuxServer~of(exec~world)~subsystems~at("sudo")
  if s == .nil | argv~items < 2 then return self~notModelled(exec, argv, io, "command")
  if argv[2] \== "-c" & argv[2] \== "-cf" then return self~notModelled(exec, argv, io, "command")
  if argv~items > 2 then return self~notModelled(exec, argv, io, "command")
  s~load
  if s~bad~items = 0 then do; self~out(io, "/etc/sudoers: parsed OK" || "0a"x); return 0; end
  do b over s~bad; self~err(io, b[1]); if b~items > 3 then self~err(io, b[4]); end
  return 1
