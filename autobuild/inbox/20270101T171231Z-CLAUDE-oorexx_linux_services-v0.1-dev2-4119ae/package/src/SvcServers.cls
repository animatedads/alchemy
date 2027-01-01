/* SvcServers.cls -- Apache with its modules, BIND and MySQL/MariaDB on a virtual Linux.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 1 January 2027.
 * Each reads its genuine files with the rules of its program (include, <IfModule>, which value counts) and says what the program
 * says. A setting that this model does not know is a note, never an error: it is the model that does not know.
 */
.Subsystem~store(.SubApache); .Subsystem~store(.SubBind); .Subsystem~store(.SubMysql)
::requires "LinuxServer.cls"

/* ------------------------------------------------------------------ Apache */
::class SubApache subclass Subsystem public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant name "apache"
::constant about "web server and its modules: /etc/apache2, /etc/httpd"
::attribute modules     /* name as in LoadModule (rewrite_module) -> Array of (file, path, line) */
::attribute problems    /* Array of (text, path, line, fatal) */
::attribute found       /* Array of (directive in lower case, value, path, line, section) */
::attribute unknown
::attribute defines
::attribute vars
::attribute ignored     /* openSUSE: modules of APACHE_MODULES that are not installed */
::method init; use strict arg server; self~init:super(server); self~first = .nil
::method suse; return self~server~family == "suse"
::method red; return self~server~family == "redhat"
::method top; if self~red then return "/etc/httpd"; return "/etc/apache2"
::method prog; if self~red then return "httpd"; if self~suse then return "httpd-prefork"; return "apache2"       /* its name in its own messages */
/* a name without / at its start is meant from ServerRoot */
::method full
  use strict arg v
  if v~left(1) \== "/" then v = self~top || "/" || v
  if v~left(19) == "/etc/httpd/modules/" then return "/usr/lib64/httpd/modules/" || v~substr(20)
  return v
::method packages
  d = self~server~distro
  if self~red then return "httpd-filesystem httpd-core httpd httpd-tools mod_lua mod_ssl"
  if d == "leap156" then return "apache2 apache2-prefork apache2-utils"
  if d == "debian12" then return "apache2 apache2-bin libapache2-mod-php8.2"
  return "apache2 apache2-bin"
::method units; if self~red then return "httpd.service"; return "apache2.service"
::method reads; if self~red then return .array~of("/etc/httpd"); if self~suse then return .array~of("/etc/apache2", "/etc/sysconfig/apache2"); return .array~of("/etc/apache2")
::method main; if self~red then return "/etc/httpd/conf/httpd.conf"; if self~suse then return "/etc/apache2/httpd.conf"; return "/etc/apache2/apache2.conf"
::method commands
  c = .directory~new
  c["apachectl"] = .CmdApachectl
  if self~red then do; c["httpd"] = .CmdApachectl; return c; end
  c["apache2ctl"] = .CmdApachectl
  if self~suse then do; c["start_apache2"] = .CmdApachectl; c["a2enmod"] = .CmdA2Suse; c["a2dismod"] = .CmdA2Suse; c["a2enflag"] = .HeldProgram; end
  else do n over .array~of("a2enmod", "a2dismod", "a2ensite", "a2dissite", "a2enconf", "a2disconf"); c[n] = .CmdA2; end
  return c

/* directive -> its module; "" is the core. Modules by their source name without mod_ */
::method owners class
  expose t known
  if \var("T") then do
    t = .directory~new; known = .set~new
    /* what two real Apaches said that they know, all their modules loaded (httpd -L): DIRECTIVE (mod_NAME.c) */
    do d over .array~of("rocky9", "ubuntu2404")
      do l over .GenuineConfigs~read(.GenuineConfigs~home || "/asked/" || d || "/httpd-directives.txt")~makeArray("0a"x)
        parse var l n "(" m ".c)"; n = n~strip~lower; if n == "" then iterate
        m = m~strip; if m~left(4) == "mod_" then m = m~substr(5); else if m == "util_ldap" then m = "ldap"; else if wordPos(m, "event worker prefork") > 0 then m = "mpm_" || m; else m = "core"
        /* the same word of two modules: any of them */
        if t~hasIndex(n), wordPos(m, t[n]~translate(" ", "+")) = 0 then m = t[n] || "+" || m; else if t~hasIndex(n) then m = t[n]
        t[n] = m; do x over m~makeArray("+"); known~put(x || "_module"); end
      end
    end
    do l over .resources~directives          /* modules of others: PHP, ModSecurity */
      parse var l m ":" list
      do d over list~space(1)~makeArray(" "); if d \== "" then t[d~lower] = m~strip; end
    end
  end
  return t

/* is a module loaded whose directives this model has not: then a word nobody knows may be one of them */
::method strangers
  ignore = self~class~owners
  do m over self~modules~allIndexes; if self~class~foreign(m) then return .true; end
  return .false
::method foreign class
  expose known
  use strict arg m
  if known~hasIndex(m) then return .false
  f = self~plain; return wordPos(m~left(m~length - 7), f) = 0 & m~left(4) \== "mpm_" & m~left(3) \== "php"
::method plain class; return "core so http unixd systemd watchdog authz_core authz_host authz_user authz_owner authz_dbm authz_dbd authn_anon authn_dbm authn_dbd authn_socache access_compat auth_digest allowmethods asis actions brotli buffer charset_lite data dialup dumpio echo env ext_filter heartbeat heartmonitor info lbmethod_bybusyness lbmethod_byrequests lbmethod_bytraffic lbmethod_heartbeat log_config log_debug log_forensic logio macro negotiation proxy_ajp proxy_balancer proxy_connect proxy_express proxy_fcgi proxy_fdpass proxy_ftp proxy_hcheck proxy_http proxy_http2 proxy_scgi proxy_uwsgi proxy_wstunnel ratelimit reflector remoteip request sed session slotmem_plain slotmem_shm socache_dbm socache_memcache socache_redis socache_shmcb socache_dc speling status substitute suexec unique_id version vhost_alias cgi cgid file_cache imagemap include authn_file authz_groupfile optional_hook_export optional_hook_import optional_fn_export optional_fn_import bucketeer case_filter case_filter_in xml2enc authnz_fcgi authz_dbd usertrack auth_form"
::attribute first       /* the ports on which the sites answered when the machine was ready */
::method portList
  out = .array~new
  do f over self~found; if f[1] \== "listen" then iterate; p = f[2]~word(1); p = p~substr(p~lastPos(":") + 1); if \out~hasItem(p) then out~append(p); end
  return out
::method ready; self~load; self~first = self~portList
::method load
  s = self~server; self~modules = .directory~new; self~problems = .array~new; self~found = .array~new; self~unknown = .array~new
  self~defines = .set~new; self~vars = .directory~new; self~ignored = .array~new
  if self~suse then do
    do b over ("core so http unixd systemd mpm_prefork")~makeArray(" "); self~modules[b || "_module"] = .array~of("(built in)", "", 0); end
    do d over .array~of("SYSCONFIG", "SYSTEMD", "FOREGROUND"); self~defines~put(d); end
    v = s~sysconfig("/etc/sysconfig/apache2", "APACHE_SERVER_FLAGS")
    if v \== .nil then do f over v[1]~space(1)~makeArray(" "); if f~left(2) == "-D" then f = f~substr(3); if f \== "" then self~defines~put(f); end
    v = s~sysconfig("/etc/sysconfig/apache2", "APACHE_MODULES")
    if v \== .nil then do m over v[1]~space(1)~makeArray(" ")
      if m == "" then iterate
      file = "/usr/lib64/apache2-prefork/mod_" || m || ".so"
      if s~has(file) then self~modules[m || "_module"] = .array~of(file, "/etc/sysconfig/apache2", v[2])
      else if \self~modules~hasIndex(m || "_module") then self~ignored~append(.array~of(m, "/etc/sysconfig/apache2", v[2]))
    end
  end
  else if self~red then do b over ("core so http")~makeArray(" "); self~modules[b || "_module"] = .array~of("(built in)", "", 0); end
  else do
    do b over ("core so watchdog http log_config logio version unixd")~makeArray(" "); self~modules[b || "_module"] = .array~of("(built in)", "", 0); end
    l = s~linesOf("/etc/apache2/envvars")
    if l \== .nil then do x over l
      parse value x~strip with "export " n "=" v; if n == "" | n~words \= 1 then iterate
      self~vars[n] = v~changeStr("$SUFFIX", "")~strip(, '"')
    end
  end
  self~chain = .array~new
  self~readFile(self~main, .array~new, 0, "", 0)
  return

::attribute chain       /* the Include lines that led to the file being read: Array of (path, line) */
/* two ways in which Apache says it (compared with 2.4.58 of Ubuntu): while it reads the files it names every Include on the way;
   when it carries a directive out it gives the number AH00526 and a second line */
::method nested
  use strict arg text, path, line
  out = self~prog || ": "
  do c over self~chain; out = out || "Syntax error on line" c[2] "of" c[1] || ": "; end
  self~fail(out || "Syntax error on line" line "of" path || ":" text, path, line)
::method directive
  use strict arg text, path, line
  self~fail("AH00526: Syntax error on line" line "of" path || ":" || "0a"x || text, path, line)
::method fail; use strict arg text, path, line, fatal = .true; self~problems~append(.array~of(text, path, line, fatal))

::method readFile
  use strict arg path, stack, depth, from, fromLine
  s = self~server; l = s~linesOf(path)
  if l == .nil then do; self~fail(self~prog || ": Could not open configuration file" path || ": No such file or directory", path, 0); return .false; end
  if depth > 20 then do; self~fail("Exceeded maximum include depth, there appears to be a recursion", from, fromLine); return .false; end
  height = stack~items; i = 0
  do while i < l~items
    i = i + 1; at = i; t = l[i]
    do while t~right(1) == "\" & i < l~items; i = i + 1; t = t~left(t~length - 1) || l[i]; end
    t = t~translate(" ", "09"x || "0d"x)~strip
    if t == "" | t~left(1) == "#" then iterate
    skipping = .false; do k over stack; if k[3] then skipping = .true; end
    if t~left(2) == "</" then do
      parse var t "</" n ">"
      if stack~items <= height then do; if skipping then iterate; self~nested("</" || n || "> without matching <" || n || "> section", path, at); return .false; end
      top = stack[stack~items]
      if top[1]~caselessCompareTo(n~strip) \= 0 then do; self~nested("Expected </" || top[1] || "> but saw </" || n || ">", path, at); return .false; end
      stack~delete(stack~items); iterate
    end
    if t~left(1) == "<" then do
      parse var t "<" n rest; n = n~strip("T", ">"); closed = (t~right(1) == ">"); arg = rest~strip; if arg~right(1) == ">" then arg = arg~left(arg~length - 1)~strip
      if \closed, \skipping then do; self~nested("<" || n || "> directive missing closing '>'", path, at); return .false; end
      skip = .false; low = n~lower
      if \skipping then do
        if low == "ifmodule" then skip = \self~holds(arg)
        else if low == "ifdefine" then do; if arg~left(1) == "!" then skip = self~defines~hasIndex(arg~substr(2)); else skip = \self~defines~hasIndex(arg); end
        else if low == "ifdirective" then skip = \self~class~owners~hasIndex(arg~lower)
        else if low == "iffile" then skip = \s~world~exists(self~full(arg~strip(, '"')))
        else if wordPos(low, "ifversion if elseif else") > 0 then nop
        else do
          if \self~class~owners~hasIndex("<" || low) then do; self~invalid("<" || n, path, at); return .false; end
          self~note("<" || low, self~expand(arg), path, at, stack)
        end
      end
      stack~append(.array~of(n, arg, skip, path, at)); iterate
    end
    if skipping then iterate
    parse var t d v; v = self~expand(v~strip); low = d~lower
    select
      when low == "include" | low == "includeoptional" then do
        v = self~full(v~strip(, '"'))
        files = s~globbed(v)
        if files~items = 0, low == "include" then do
          if .ShellPath~hasGlob(v) then do
            if \s~world~isDir(.ShellPath~parentOf(v)) then self~nested("Include/IncludeOptional: Could not open directory" .ShellPath~parentOf(v) || ": No such file or directory", path, at)
            else if self~red then self~nested("Include/IncludeOptional: No matches for the wildcard '" || .ShellPath~baseOf(v) || "' in '" || .ShellPath~parentOf(v) || "', failing", path, at)
            else self~nested("No matches for the wildcard '" || .ShellPath~baseOf(v) || "' in '" || .ShellPath~parentOf(v) || "', failing (use IncludeOptional if required)", path, at)
          end
          else self~nested("Could not open configuration file" v || ": No such file or directory", path, at)
          return .false
        end
        self~chain~append(.array~of(path, at))
        do f over files; if \self~readFile(f, stack, depth + 1, path, at) then return .false; end
        self~chain~delete(self~chain~items)
      end
      when low == "loadmodule" then do
        parse var v n file; asked = file~strip~strip(, '"'); file = self~full(asked); said = file; if asked~left(1) \== "/" then said = self~top || "/" || asked
        if \s~has(file) then do; self~nested("Cannot load" asked "into server:" said || ": cannot open shared object file: No such file or directory", path, at); return .false; end
        if self~modules~hasIndex(n) then self~fail("AH01574: module" n "is already loaded, skipping", path, at, .false)
        else self~modules[n] = .array~of(file, path, at)
      end
      when low == "define" then do; parse var v n x; self~defines~put(n); self~vars[n] = x~strip(, '"'); end
      otherwise do
        o = self~class~owners~at(low)
        if o == .nil then do
          if self~strangers then do; self~unknown~append(.array~of(d, path, at)); iterate; end
          self~invalid(d, path, at); return .false
        end
        if \self~loaded(o) then do; self~invalid(d, path, at); return .false; end
        if low == "options" then do
          signed = 0; plain = 0
          do w over v~space(1)~makeArray(" ")
            if pos(w~left(1), "+-") > 0 then do; signed = signed + 1; w = w~substr(2); end; else plain = plain + 1
            if wordPos(w~lower, "none all indexes includes includesnoexec followsymlinks symlinksifownermatch execcgi multiviews") = 0 then do; self~directive("Illegal option" w, path, at); return .false; end
          end
          if signed > 0 & plain > 0 then do; self~directive("Either all Options must start with + or -, or no Option may.", path, at); return .false; end
        end
        self~note(low, v, path, at, stack)
      end
    end
  end
  if stack~items > height then do; top = stack[stack~items]; self~nested(top[4] || ":" || top[5] || ": <" || top[1] || "> was not closed.", top[4], top[5]); return .false; end
  return .true

::method note
  use strict arg d, v, path, at, stack
  sec = ""; do k over stack; if wordPos(k[1]~lower, "directory location files virtualhost filesmatch directorymatch locationmatch proxy") > 0 then sec = k[1]~lower self~expand(k[2])~strip(, '"'); end
  self~found~append(.array~of(d, v, path, at, sec))
::method invalid
  use strict arg d, path, at
  self~directive("Invalid command '" || d || "', perhaps misspelled or defined by a module not included in the server configuration", path, at)
::method expand
  use strict arg v
  do while v~pos("${") > 0
    parse var v a "${" n "}" b
    if \self~vars~hasIndex(n) then return v
    v = a || self~vars[n] || b
  end
  return v
/* a module of the table: "" is the core; several names by + mean any of them */
::method loaded
  use strict arg o
  if o == "core" then return .true
  /* without an MPM Apache says so itself, later */
  if o~left(4) == "mpm_" then do; any = .false; do m over self~modules~allIndexes; if m~left(4) == "mpm_" then any = .true; end; if \any then return .true; end
  do m over o~makeArray("+"); if self~modules~hasIndex(m || "_module") then return .true; end
  return .false
/* <IfModule X>: rewrite_module, mod_rewrite.c, prefork.c */
::method holds
  use strict arg arg
  no = .false; if arg~left(1) == "!" then do; no = .true; arg = arg~substr(2)~strip; end
  arg = arg~strip(, '"')
  if arg~right(2) == ".c" then do
    n = arg~left(arg~length - 2); if n~left(4) == "mod_" then n = n~substr(5); else n = "mpm_" || n
    yes = self~modules~hasIndex(n || "_module")
  end
  else yes = self~modules~hasIndex(arg)
  if no then return \yes
  return yes
::method last
  use strict arg d, section = .nil
  r = .nil
  do f over self~found; if f[1] == d then if section == .nil then r = f; else if f[5] == section then r = f; end
  return r

::method check
  s = self~server; out = .array~new; self~load
  away = "The web sites of this machine do not answer after the next start."
  do p over self~problems
    if p[4] then do; out~append(.Finding~new("apache.config", "broken", p[1], away, p[2], p[3])); end
    else out~append(.Finding~new("apache.warning", "note", p[1], "", p[2], p[3]))
  end
  do m over self~ignored
    e = "Apache starts without it: what the module did is no longer done."; k = "inert"
    if m[1]~left(3) == "php" then do; e = "Apache starts, and visitors get the text of the PHP files, passwords in them included."; k = "hole"; end
    out~append(.Finding~new("apache.module-not-installed", k, 'Module "' || m[1] || '" is not installed, ignoring.', e, m[2], m[3]))
  end
  do u over self~unknown; out~append(.Finding~new("apache.unknown-to-model", "note", "this model does not know the directive" u[1], "It may be right; Apache itself would say.", u[2], u[3])); end
  fatal = .false; do f over out; if f~kind == "broken" then fatal = .true; end
  if fatal then return out
  /* what Apache looks at after the syntax */
  mpm = .array~new; do m over self~modules~allIndexes; if m~left(4) == "mpm_" then mpm~append(m); end
  if mpm~items = 0 then out~append(.Finding~new("apache.no-mpm", "broken", "AH00534:" self~prog || ": Configuration error: No MPM loaded.", away, self~mpmFile, 0))
  if mpm~items > 1 then do
    last = self~modules[mpm[1]]; do m over mpm; if s~stepFor(.Finding~new("x.x", "note", "", "", self~modules[m][2], 0)) \== .nil then last = self~modules[m]; end
    out~append(.Finding~new("apache.two-mpm", "broken", "AH00534:" self~prog || ": Configuration error: More than one MPM loaded.", away, last[2], 0))
  end
  f = self~last("user"); if f \== .nil then if f[2]~left(1) \== "#", s~userLine(f[2]) == "" then out~append(.Finding~new("apache.bad-user", "broken", "AH00543:" self~prog || ": bad user name" f[2], away, f[3], f[4]))
  f = self~last("group"); if f \== .nil then if f[2]~left(1) \== "#", \self~isGroup(f[2]) then out~append(.Finding~new("apache.bad-group", "broken", "AH00544:" self~prog || ": bad group name" f[2], away, f[3], f[4]))
  ports = .directory~new; n = 0
  do f over self~found
    if f[1] \== "listen" then iterate
    n = n + 1; p = f[2]~word(1); if p~pos(":") > 0 then p = p~substr(p~lastPos(":") + 1)
    if \p~datatype("W") then do; out~append(.Finding~new("apache.bad-port", "broken", "Port must be specified: Listen" f[2], away, f[3], f[4])); iterate; end
    k = f[2]~word(1)
    if ports~hasIndex(k) then out~append(.Finding~new("apache.port-twice", "broken", "(98)Address already in use: AH00072: make_sock: could not bind to address" k "(also in" ports[k][3] "line" ports[k][4] || ")", away, f[3], f[4]))
    else ports[k] = f
  end
  if n = 0 then do; p = "/etc/apache2/ports.conf"; if self~suse then p = "/etc/apache2/listen.conf"; if self~red then p = self~main; out~append(.Finding~new("apache.no-listen", "broken", "no listening sockets available, shutting down (AH00015: Unable to open logs)", away, p, 0, "Listen")); end
  /* Apache runs, and who comes to the old port finds nobody */
  now = self~portList
  if n > 0, self~first \== .nil then do p over self~first
    if now~hasItem(p) then iterate
    where = self~last("listen"); do f over self~found; if f[1] == "listen" then if s~ledger~stepOf(f[3], f[4]) \== .nil then where = f; end
    x = .Finding~new("apache.port-gone", "broken", "nothing listens on port" p "any more; Apache listens on" now~makeString("L", ", "), "Who opens the site as before gets 'connection refused', and nothing in the log says why: for Apache all is well.", where[3], where[4], "Listen" p); x~fatal = .false; out~append(x)
  end
  do f over self~found
    select
      when f[1] == "documentroot" then do
        d = f[2]~strip(, '"')
        if \s~world~isDir(d), f[5] == "" then out~append(.Finding~new("apache.no-docroot", "broken", "AH00526: Syntax error on line" f[4] "of" f[3] || ":" || "0a"x || "DocumentRoot '" || d || "' is not a directory, or is not readable", away, f[3], f[4]))
        else if \s~world~isDir(d) then do; x = .Finding~new("apache.no-docroot", "broken", "AH00112: Warning: DocumentRoot [" || d || "] does not exist", "The site answers every page with 404.", f[3], f[4]); x~fatal = .false; out~append(x); end
      end
      when wordPos(f[1], "sslcertificatefile sslcertificatekeyfile") > 0 then do
        d = f[2]~strip(, '"'); if \s~world~exists(d), self~class~snake(s, d) = .false then out~append(.Finding~new("apache.no-certificate", "broken", "AH00526: Syntax error on line" f[4] "of" f[3] || ":" || "0a"x || self~properName(f[1]) || ": file '" || d || "' does not exist or is empty", away, f[3], f[4]))
      end
      when f[1] == "options" then if f[2]~caselessWordPos("Indexes") > 0 | f[2]~caselessWordPos("+Indexes") > 0 then do
        if f[5]~pos("icons") > 0 then iterate
        out~append(.Finding~new("apache.indexes", "hole", "Options" f[2] "for" f[5], "A folder without an index page shows all its files to everybody: backups, dumps, .env copies.", f[3], f[4]))
      end
      when f[1] == "servertokens" then if wordPos(f[2]~lower, "full os") > 0 then out~append(.Finding~new("apache.tells-version", "note", "ServerTokens" f[2], "Each answer names the system and the version, which is what scanners look for.", f[3], f[4]))
      when f[1] == "traceenable" then if f[2]~lower == "on" then out~append(.Finding~new("apache.trace", "note", "TraceEnable On", "", f[3], f[4]))
      when f[1] == "require" then do
        if f[2]~lower~space(1) == "all granted" then do
          if f[5] == "directory /" then out~append(.Finding~new("apache.root-open", "hole", "Require all granted for <Directory />", "Any path that an Alias or a link reaches is served, /etc included.", f[3], f[4]))
          if f[5]~pos("location /server-status") = 1 | f[5]~pos("location /server-info") = 1 then out~append(.Finding~new("apache.status-open", "hole", "the status page is open to everybody", "Every visitor sees the addresses and requests of all others.", f[3], f[4]))
        end
      end
      when f[1] == "sslprotocol" then if f[2]~caselessPos("+SSLv3") > 0 | f[2]~caselessPos("+TLSv1 ") > 0 | f[2]~space(1)~lower == "all" then out~append(.Finding~new("apache.old-tls", "hole", "SSLProtocol" f[2], "Old protocols with known breaks are accepted.", f[3], f[4]))
      otherwise nop
    end
  end
  return out
::method mpmFile; if self~red then return "/etc/httpd/conf.modules.d/00-mpm.conf"; if self~suse then return "/etc/sysconfig/apache2"; return "/etc/apache2/mods-enabled/mpm_event.load"
::method properName; use strict arg d; do n over ("SSLCertificateFile SSLCertificateKeyFile")~makeArray(" "); if n~lower == d then return n; end; return d
::method snake class      /* the self-made certificate of the package ssl-cert is there on Debian */
  use strict arg s, d
  return d~pos("ssl-cert-snakeoil") > 0 & s~family == "debian"
::method isGroup
  use strict arg g
  do l over self~server~linesOf("/etc/group"); if l~left(g~length + 1) == g || ":" then return .true; end
  return .false

::class CmdApachectl subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "service_manager"
::method run
  use strict arg exec, argv, io
  server = .LinuxServer~of(exec~world); a = server~subsystems~at("apache"); v = ""; if argv~items > 1 then v = argv[2]
  if a == .nil then return self~notModelled(exec, argv, io, "command")
  if argv[1]~right(5) == "httpd" & v == "configtest" then return self~notModelled(exec, argv, io, "command")
  select
    when v == "configtest" | v == "-t" then do
      /* what the check of the syntax sees; ports are tried at the start only */
      do f over a~check
        if f~kind \== "broken" | wordPos(f~id, "apache.port-twice apache.no-listen") > 0 then iterate
        self~err(io, f~text); if f~fatal then return 1
      end
      do q over a~problems; if \q[4] then self~err(io, q[1]); end
      self~err(io, "Syntax OK"); return 0
    end
    when v == "-M" then do
      a~load; self~out(io, "Loaded Modules:" || "0a"x)
      do m over .ShellSystem~sortNames(a~modules~allIndexes); k = "shared"; if a~modules[m][1]~left(1) == "(" then k = "static"; self~out(io, " " m "(" || k || ")" || "0a"x); end
      return 0
    end
    when wordPos(v, "start stop restart graceful") > 0 then do
      if v == "stop" then do; server~stopUnit(a~units); return 0; end
      why = server~startUnit(a~units); if why == "" then return 0
      self~err(io, why); return 1
    end
    otherwise return self~notModelled(exec, argv, io, "command")
  end

/* a2enmod and its sisters, Debian's */
::class CmdA2 subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "service_config"
::method run
  use strict arg exec, argv, io
  server = .LinuxServer~of(exec~world); w = exec~world; st = 0
  parse value argv[1] with "a2" what; on = (what~left(2) == "en"); if on then kind = what~substr(3); else kind = what~substr(4)
  dir = "sites"; word = "Site"; if kind == "mod" then do; dir = "mods"; word = "Module"; end; if kind == "conf" then do; dir = "conf"; word = "Conf"; end
  if w~user \== "root" then do; self~err(io, argv[1] || ": Permission denied"); return 1; end
  changed = .false
  do i = 2 to argv~items
    n = argv[i]; if n~left(1) == "-" then iterate
    if n~right(5) == ".conf" then n = n~left(n~length - 5); if n~right(5) == ".load" then n = n~left(n~length - 5)
    ext = ".conf"; if kind == "mod" then ext = ".load"
    if \w~exists("/etc/apache2/" || dir || "-available/" || n || ext) then do; self~err(io, "ERROR:" word n "does not exist!"); st = 1; iterate; end
    if on then do
      if kind == "mod" then do l over server~linesOf("/etc/apache2/mods-available/" || n || ".load")
        if l~left(12) == "# Conflicts:" then do con over l~substr(13)~space(1)~makeArray(" ")
          if con == "" then iterate
          self~out(io, "Considering conflict" con "for" n || ":" || "0a"x)
          if w~present("/etc/apache2/mods-enabled/" || con || ".load") then hit = con; else if \var("HIT") then hit = ""
        end
        if l~left(10) == "# Depends:" then do dep over l~substr(11)~space(1)~makeArray(" ")
          if dep == "" then iterate
          self~out(io, "Considering dependency" dep "for" n || ":" || "0a"x)
          if .GenuineConfigs~enable(server, "mods", dep) then do; self~out(io, "Enabling module" dep || "." || "0a"x); changed = .true; end; else self~out(io, "Module" dep "already enabled" || "0a"x)
        end
      end
      if kind == "mod", var("HIT") then if hit \== "" then do; self~err(io, "ERROR: Module" hit "is enabled - cannot proceed due to conflicts. It needs to be disabled first!"); st = 1; drop hit; iterate; end
      if .GenuineConfigs~enable(server, dir, n) then do; self~out(io, "Enabling" word~lower n || "." || "0a"x); changed = .true; end
      else self~out(io, word n "already enabled" || "0a"x)
    end
    else do
      if \w~present("/etc/apache2/" || dir || "-enabled/" || n || ext) then do; self~out(io, word n "already disabled" || "0a"x); iterate; end
      do e over .array~of(".load", ".conf"); w~remove("/etc/apache2/" || dir || "-enabled/" || n || e); end
      self~out(io, word n "disabled." || "0a"x); changed = .true
    end
  end
  if changed then do; verb = "reload"; if kind == "mod" then verb = "restart"; self~out(io, "To activate the new configuration, you need to run:" || "0a"x || "  systemctl" verb "apache2" || "0a"x); end
  return st
/* openSUSE's a2enmod writes APACHE_MODULES in /etc/sysconfig/apache2 */
::class CmdA2Suse subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "service_config"
::method run
  use strict arg exec, argv, io
  server = .LinuxServer~of(exec~world); p = "/etc/sysconfig/apache2"; n = exec~world~node(p)
  if n == .nil | argv~items \= 2 then return self~notModelled(exec, argv, io, "command")
  v = server~sysconfig(p, "APACHE_MODULES"); if v == .nil then return self~notModelled(exec, argv, io, "command")
  if argv[2] == "-l" then do; self~out(io, v[1] || "0a"x); return 0; end
  if exec~world~user \== "root" then do; self~err(io, argv[1] || ":" p || ": Permission denied"); return 1; end
  list = v[1]~space(1); k = wordPos(argv[2], list)
  if argv[1] == "a2enmod" then do; if k > 0 then do; self~out(io, '"' || argv[2] || '" already present' || "0a"x); return 0; end; list = list argv[2]; end
  else do; if k = 0 then do; self~out(io, '"' || argv[2] || '" not present' || "0a"x); return 0; end; list = list~delWord(k, 1)~space(1); end
  l = n["data"]~makeArray("0a"x); l[v[2]] = 'APACHE_MODULES="' || list || '"'; n["data"] = l~makeString("L", "0a"x) || "0a"x
  return 0

/* ------------------------------------------------------------------ BIND */
::class SubBind subclass Subsystem public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant name "bind"
::constant about "name server: named.conf and the zone files"
::attribute problems    /* Array of (text, path, line) : named does not start */
::attribute zones       /* Array of Directory: name type file path line */
::attribute options     /* name -> Array of (words, path, line) */
::attribute unknown
::attribute said         /* words of named that stop nothing */
::method suse; return self~server~family \== "debian"          /* one file /etc/named.conf, package bind */
::method red; return self~server~family == "redhat"
::method packages; if self~red then return "bind bind-utils"; if self~suse then return "bind"; return "bind9 bind9-utils"
::method units; return "named.service"
::method main; if self~suse then return "/etc/named.conf"; return "/etc/bind/named.conf"
::method reads; if self~red then return .array~of("/etc/named.conf", "/etc/named.rfc1912.zones", "/etc/named.root.key", "/var/named"); if self~suse then return .array~of("/etc/named.conf", "/var/lib/named"); return .array~of("/etc/bind")
::method commands; c = .directory~new; c["named-checkconf"] = .CmdNamedCheckconf; c["named-checkzone"] = .CmdNamedCheckzone; return c
::method known; return "options zone include logging acl key controls view server trust-anchors managed-keys trusted-keys masters primaries statistics-channels dnssec-policy tls http plugin parental-agents"
::method inOptions; return "directory dnssec-validation listen-on listen-on-v6 allow-query allow-query-cache allow-recursion allow-recursion-on allow-transfer allow-update allow-notify also-notify forwarders forward recursion notify version hostname server-id pid-file session-keyfile dump-file secroots-file recursing-file deny-answer-addresses deny-answer-aliases disable-algorithms disable-ds-digests statistics-file memstatistics-file managed-keys-directory key-directory auth-nxdomain empty-zones-enable disable-empty-zone stale-answer-enable stale-cache-enable stale-answer-ttl max-stale-ttl geoip-directory minimal-responses rate-limit response-policy max-cache-size max-cache-ttl max-ncache-ttl transfer-format transfers-in transfers-out transfer-source notify-source query-source query-source-v6 edns-udp-size max-udp-size interface-interval tcp-clients recursive-clients querylog blackhole check-names ixfr-from-differences masterfile-format zone-statistics port qname-minimization prefetch cleaning-interval sortlist rrset-order tkey-gssapi-keytab dns64 bindkeys-file serial-query-rate allow-new-zones require-server-cookie send-cookie"
::method inZone; return "type file masters primaries allow-query allow-transfer allow-update allow-notify also-notify notify forwarders forward update-policy key-directory auto-dnssec inline-signing dnssec-policy zone-statistics check-names masterfile-format max-journal-size journal ixfr-from-differences serial-update-method request-ixfr in-view"

::method load
  self~problems = .array~new; self~zones = .array~new; self~options = .directory~new; self~unknown = .array~new; self~said = .array~new
  self~readFile(self~main, 0, "", 0)
::method fail; use strict arg text, path, line; self~problems~append(.array~of(path || ":" || line || ":" text, path, line))

/* tokens: Array of (text, line, kind); kind word, string, punct */
::method tokens
  use strict arg text, path
  out = .array~new; i = 1; n = text~length; line = 1
  do while i <= n
    c = text~subchar(i)
    select
      when c == "0a"x then do; line = line + 1; i = i + 1; end
      when c == " " | c == "09"x | c == "0d"x then i = i + 1
      when c == "#" | text~substr(i, 2) == "//" then do; e = text~pos("0a"x, i); if e = 0 then e = n + 1; i = e; end
      when text~substr(i, 2) == "/*" then do
        e = text~pos("*/", i); if e = 0 then do; self~fail("unterminated comment", path, line); return .nil; end
        line = line + text~substr(i, e - i)~countStr("0a"x); i = e + 2
      end
      when c == '"' then do
        e = text~pos('"', i + 1); if e = 0 then do; self~fail("unterminated string", path, line); return .nil; end
        s = text~substr(i + 1, e - i - 1); if s~pos("0a"x) > 0 then do; self~fail("unterminated string", path, line); return .nil; end
        out~append(.array~of(s, line, "string")); i = e + 1
      end
      when pos(c, "{};") > 0 then do; out~append(.array~of(c, line, "punct")); i = i + 1; end
      otherwise do
        e = text~verify('{};" ' || "090a0d"x, "M", i); if e = 0 then e = n + 1
        out~append(.array~of(text~substr(i, e - i), line, "word")); i = e
      end
    end
  end
  return out

/* statements of a block: Array of Directory: words (Array of tokens), block (Array or .nil), line. cursor is an Array of one number */
::method block
  use strict arg toks, cursor, path, inner, opened
  out = .array~new; st = .directory~new; st["words"] = .array~new; st["block"] = .nil
  do forever
    if cursor[1] > toks~items then do
      last = 1; if toks~items > 0 then last = toks[toks~items][2]
      if inner then do; self~openEnd(path, opened); return .nil; end
      if st["words"]~items > 0 then do; self~fail("missing ';' before end of file", path, last); return .nil; end
      return out
    end
    t = toks[cursor[1]]; cursor[1] = cursor[1] + 1
    select
      when t[3] == "punct", t[1] == ";" then do
        if st["words"]~items > 0 | st["block"] \== .nil then out~append(st)
        st = .directory~new; st["words"] = .array~new; st["block"] = .nil
      end
      when t[3] == "punct", t[1] == "{" then do
        b = self~block(toks, cursor, path, .true, t[2]); if b == .nil then return .nil
        st["block"] = b; if st["words"]~items = 0 then st["words"]~append(.array~of("", t[2], "word"))
      end
      when t[3] == "punct" then do
        if \inner then do; self~fail("syntax error near '}'", path, t[2]); return .nil; end
        if st["words"]~items > 0 then do; self~fail("missing ';' before '}'", path, t[2]); return .nil; end
        return out
      end
      otherwise do
        /* a word after a block, or a known name at the start of a later line: the ; of the statement before it is missing */
        w = st["words"]
        late = (st["block"] \== .nil)
        if \late, w~items > 0 then if t[2] > w[w~items][2], t[3] == "word", wordPos(t[1], self~known self~inOptions self~inZone) > 0 then late = .true
        if late then do; self~fail("missing ';' before '" || t[1] || "'", path, t[2]); return .nil; end
        w~append(t)
      end
    end
  end

/* an open { : named reads on in the files that are included after this one, calls what it finds there unknown, and reports the
   end of named.conf. The line to show is the one with the {; the words are named's */
::method openEnd
  use strict arg path, opened
  s = self~server; l = s~linesOf(self~main)
  if path \== self~main then do
    after = .false
    do x over l
      w = x~translate(" ", "09"x)~strip; if w~word(1) \== "include" then iterate
      parse var w '"' f '"'; if f == path then do; after = .true; iterate; end
      if \after then iterate
      n = 0; deep = 0
      do y over s~linesOf(f)
        n = n + 1; k = self~clean(y)~word(1)
        if deep = 0, k \== "", pos(k~left(1), "{}") = 0, wordPos(k~lower, self~inOptions) = 0 then self~problems~append(.array~of(f || ":" || n || ": unknown option '" || k || "'", path, opened))
        deep = deep + self~clean(y)~countStr("{") - self~clean(y)~countStr("}")
      end
    end
  end
  self~problems~append(.array~of(self~main || ":" || l~items + 1 || ": '}' expected near end of file", path, opened))
::method clean; use strict arg t; t = t~translate(" ", "09"x)~strip; if t~left(2) == "//" | t~left(1) == "#" then return ""; return t

::method readFile
  use strict arg path, depth, from, fromLine
  s = self~server; text = s~textOf(path)
  if text == .nil then do
    if depth > 0 & self~red then do; self~fail("open:" path || ": file not found", from, fromLine); return .false; end       /* version 9.16 */
    if depth = 0 then self~problems~append(.array~of("open:" path || ": file not found", path, 0)); else self~fail("parsing failed: file not found", from, fromLine)
    return .false
  end
  toks = self~tokens(text, path); if toks == .nil then return .false
  top = self~block(toks, .array~of(1), path, .false, 0); if top == .nil then return .false
  do st over top
    w = st["words"]; k = w[1][1]~lower; line = w[1][2]
    if wordPos(k, self~known) = 0 then do
      if wordPos(k, self~inOptions) > 0 | wordPos(k, self~inZone) > 0 then self~fail("unknown option '" || k || "'", path, line)
      else self~fail("unknown option '" || k || "'", path, line)
      return .false
    end
    if k == "include" then do; if \self~readFile(w[2][1], depth + 1, path, line) then return .false; iterate; end
    if k == "options" then do
      if self~options~hasIndex(" ") then do; self~fail("'options' redefined near 'options'", path, line); return .false; end
      self~options[" "] = .array~of("", path, line)
      do o over st["block"]
        if o["words"][1][1]~lower == "include" then do; if \self~included(o["words"][2][1], path, o["words"][1][2]) then return .false; iterate; end
        if \self~option(o, path, self~inOptions) then return .false
      end
    end
    if k == "zone" then do
      z = .directory~new; z["name"] = w[2][1]; z["path"] = path; z["line"] = line; z["type"] = ""; z["file"] = ""; z["fileLine"] = line; z["transfer"] = .nil
      if st["block"] == .nil then do; self~fail("zone '" || w[2][1] || "': '{' expected", path, line); return .false; end
      do o over st["block"]
        n = o["words"][1][1]~lower; v = ""; if o["words"]~items > 1 then v = o["words"][2][1]
        if wordPos(n, self~inZone) = 0 then do; self~fail("unknown option '" || n || "'", path, o["words"][1][2]); return .false; end
        if n == "type" then z["type"] = v~lower
        if n == "file" then do; z["file"] = v; z["fileLine"] = o["words"][1][2]; end
        if n == "allow-transfer" then z["transfer"] = self~names(o)
        if n == "allow-update" then do; z["update"] = self~names(o); z["updateLine"] = o["words"][1][2]; end
      end
      do y over self~zones; if y["name"] == z["name"] then do; self~fail("zone '" || z["name"] || "': already exists previous definition:" y["path"] || ":" || y["line"], path, line); return .false; end; end
      self~zones~append(z)
    end
  end
  return .true
/* an include inside the options: Red Hat's rule for the ciphers stands there */
::method included
  use strict arg file, from, line
  text = self~server~textOf(file); if text == .nil then do; self~fail("open:" file || ": file not found", from, line); return .false; end
  toks = self~tokens(text, file); if toks == .nil then return .false
  top = self~block(toks, .array~of(1), file, .false, 0); if top == .nil then return .false
  do o over top; if \self~option(o, file, self~inOptions) then return .false; end
  return .true
::method option
  use strict arg o, path, allowed
  n = o["words"][1][1]~lower; line = o["words"][1][2]
  if wordPos(n, "dnssec-enable dnssec-lookaside") > 0 then do
    if \self~red then do; self~fail("option '" || n || "' no longer exists", path, line); return .false; end
    self~said~append(.array~of(path || ":" || line || ": option '" || n || "' is obsolete and should be removed ", path, line)); return .true
  end
  if wordPos(n, allowed) = 0 then do; self~fail("unknown option '" || n || "'", path, line); return .false; end
  v = ""; do i = 2 to o["words"]~items; v = v o["words"][i][1]; end
  self~options[n] = .array~of((v self~names(o))~strip, path, line)
  return .true
::method names
  use strict arg o
  if o["block"] == .nil then return ""
  v = ""; do b over o["block"]; v = v b["words"][1][1]; end
  return v~strip

::method zonePath
  use strict arg file
  if file~left(1) == "/" then return file
  d = self~options~at("directory"); base = "/"; if d \== .nil then base = d[1]
  return base || "/" || file
::method check
  s = self~server; out = .array~new; self~load
  away = "The name server does not start: no name of this domain is found, and machines that use this server for everything find nothing."
  /* several messages of one fault are one finding */
  seen = .nil
  do p over self~problems
    if seen \== .nil then if seen~path == p[2] & seen~line = p[3] then do; seen~text = seen~text || "0a"x || p[1]; iterate; end
    seen = .Finding~new("bind.config", "broken", p[1], away, p[2], p[3]); out~append(seen)
  end
  if out~items > 0 then return out
  d = self~options~at("directory"); if d \== .nil then if \s~world~isDir(d[1]) then return .array~of(.Finding~new("bind.no-directory", "broken", d[2] || ":" || d[3] || ": change directory to '" || d[1] || "' failed: file not found", away, d[2], d[3]))
  r = self~options~at("allow-recursion"); if r \== .nil then if wordPos("any", r[1]) > 0 | wordPos("0.0.0.0/0", r[1]) > 0 then out~append(.Finding~new("bind.open-resolver", "hole", "allow-recursion {" r[1] "}", "Everybody on the internet may use this server for look-ups; it will be used to attack others.", r[2], r[3]))
  do x over self~said; out~append(.Finding~new("bind.obsolete", "note", x[1]~strip, "named starts; the next version stops here.", x[2], x[3])); end
  t = self~options~at("allow-transfer")
  r = self~options~at("dnssec-validation"); if r \== .nil then if r[1] == "no" then out~append(.Finding~new("bind.no-dnssec", "hole", "dnssec-validation no", "A forged answer is taken for a true one.", r[2], r[3]))
  do z over self~zones
    if wordPos(z["type"], "master primary hint") = 0 then iterate
    f = self~zonePath(z["file"])
    if s~textOf(f) == .nil then do; x = .Finding~new("bind.no-zone-file", "broken", "zone" z["name"] || "/IN: loading from master file" z["file"] "failed: file not found", "The server runs and answers SERVFAIL for" z["name"] || ".", z["path"], z["fileLine"]); x~fatal = .false; out~append(x); iterate; end
    if z["type"] == "hint" then iterate
    do e over .ZoneFile~problems(s, f, z["name"])
      x = .Finding~new("bind.zone", e[1], e[2], e[3], f, e[4]); x~fatal = .false; out~append(x)
    end
    if z~hasIndex("update") then if wordPos("any", z["update"]) > 0 then out~append(.Finding~new("bind.open-update", "hole", "zone" z["name"] || ": allow-update { any; }", "Everybody can change the records of the zone.", z["path"], z["updateLine"]))
    own = (z["name"]~left(9) \== "localhost" & z["name"]~right(5) \== ".arpa")
    who = z["transfer"]; if who == .nil then do; who = "any"; if t \== .nil then who = t[1]; end
    if own, wordPos("any", who) > 0 then out~append(.Finding~new("bind.open-transfer", "hole", "zone" z["name"] || ": everybody may copy the whole zone (allow-transfer is not set)", "The list of all machines of the domain is public.", z["path"], z["line"]))
  end
  return out

::class ZoneFile public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
/* Array of (kind, text, effect, line) */
::method problems class
  use strict arg server, path, zone
  out = .array~new; l = server~linesOf(path); soa = 0; ns = 0; owner = "@"; origin = zone || "."; types = .directory~new; ttl = .false; i = 0
  gone = "The server runs and answers SERVFAIL for" zone || "."
  do while i < l~items
    i = i + 1; at = i; t = self~clean(l[i])
    do while t~countStr("(") > t~countStr(")") & i < l~items; i = i + 1; t = t self~clean(l[i]); end
    if t~countStr("(") > t~countStr(")") then do; out~append(.array~of("broken", path || ":" || at || ": unbalanced parentheses", gone, at)); return out; end
    t = t~translate("  ", "()"); if t~strip == "" then iterate
    if t~left(1) == "$" then do; if t~word(1) == "$TTL" then ttl = .true; if t~word(1) == "$ORIGIN" then origin = t~word(2); iterate; end
    w = t~space(1)
    if t~left(1) \== " " & t~left(1) \== "09"x then do; owner = w~word(1); w = w~subWord(2); end
    do while w \== ""
      a = w~word(1)~upper
      if wordPos(a, "IN CH HS") > 0 | a~verify("0123456789SMHDW") = 0 then do; if a~datatype("W") | a~left(1)~datatype("W") | wordPos(a, "IN CH HS") > 0 then do; if wordPos(a, "IN CH HS") = 0 then ttl = .true; w = w~subWord(2); iterate; end; end
      leave
    end
    type = w~word(1)~upper; data = w~subWord(2)
    if wordPos(type, "A AAAA NS MX CNAME TXT SOA PTR SRV CAA DS DNSKEY TLSA SSHFP NAPTR HINFO SPF RRSIG NSEC LOC DNAME HTTPS SVCB") = 0 then do; out~append(.array~of("broken", path || ":" || at || ": unknown RR type '" || w~word(1) || "'", gone, at, "unknown class/type")); return out; end
    if type == "SOA" then do; soa = soa + 1; if data~words < 7 then do; out~append(.array~of("broken", path || ":" || at || ": unexpected end of line (the SOA has" data~words "of 7 parts)", gone, at)); return out; end; end
    if type == "NS", owner == "@" | owner == zone || "." then ns = ns + 1
    if type == "A" then do; ok = (data~countStr(".") = 3); do o over data~makeArray("."); if \o~datatype("W") then ok = .false; else if o > 255 then ok = .false; end
      if \ok then do; out~append(.array~of("broken", "dns_rdata_fromtext:" path || ":" || at || ": near '" || data || "': bad dotted quad", gone, at, "bad dotted quad")); return out; end; end
    if wordPos(type, "CNAME NS MX PTR") > 0 then do
      target = data~word(data~words); if target~right(1) \== "." then if target~caselessPos(zone) > 0 then out~append(.array~of("hole", "'" || target || "' has no dot at its end, so it means" target || "." || origin, "The name is not found; mail or web for it goes nowhere.", at))
    end
    k = owner~lower; have = types~at(k); if have == .nil then have = ""
    if type == "CNAME" & have \== "" | type \== "CNAME" & wordPos("CNAME", have) > 0 then do; out~append(.array~of("broken", "dns_master_load:" path || ":" || at || ":" self~fullName(owner, origin) || ": CNAME and other data", gone, at, "CNAME and other data")); return out; end
    types[k] = have type
  end
  if soa = 0 then out~append(.array~of("broken", "zone" zone || "/IN: has 0 SOA records", gone, 0))
  else if ns = 0 then out~append(.array~of("broken", "zone" zone || "/IN: has no NS records", gone, 0))
  return out
::method fullName class; use strict arg o, origin; if o == "@" then o = origin; else if o~right(1) \== "." then o = o || "." || origin; return o~strip("T", ".")
::method clean class
  use strict arg l
  q = .false
  do i = 1 to l~length; c = l~subchar(i); if c == '"' then q = \q; if c == ";", \q then return l~left(i - 1); end
  return l

::class CmdNamedCheckconf subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "checker"
::method run
  use strict arg exec, argv, io
  b = .LinuxServer~of(exec~world)~subsystems~at("bind"); zones = .false
  if b == .nil then return self~notModelled(exec, argv, io, "command")
  do i = 2 to argv~items; if argv[i] == "-z" then zones = .true; else return self~notModelled(exec, argv, io, "command"); end
  b~load; do p over b~said; self~out(io, p[1] || "0a"x); end; do p over b~problems; self~out(io, p[1] || "0a"x); end
  if b~problems~items > 0 then return 1
  st = 0
  if zones then do f over b~check; if wordPos(f~id, "bind.zone bind.no-zone-file bind.no-directory") > 0, f~kind == "broken" then do; self~out(io, f~text || "0a"x); st = 1; end; end
  return st
::class CmdNamedCheckzone subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "checker"
::method run
  use strict arg exec, argv, io
  if argv~items \= 3 then return self~notModelled(exec, argv, io, "command")
  s = .LinuxServer~of(exec~world); p = exec~world~abs(argv[3])
  if s~textOf(p) == .nil then do; self~out(io, "zone" argv[2] || "/IN: loading from master file" argv[3] "failed: file not found" || "0a"x || "zone" argv[2] || "/IN: not loaded due to errors." || "0a"x); return 1; end
  bad = .false; do e over .ZoneFile~problems(s, p, argv[2]); if e[1] == "broken" then do
      self~out(io, e[2] || "0a"x); bad = .true
      if e~items > 4 then self~out(io, "zone" argv[2] || "/IN: loading from master file" argv[3] "failed:" e[5] || "0a"x)
    end
  end
  if bad then do; self~out(io, "zone" argv[2] || "/IN: not loaded due to errors." || "0a"x); return 1; end
  self~out(io, "OK" || "0a"x); return 0

/* ------------------------------------------------------------------ MySQL and MariaDB */
::class SubMysql subclass Subsystem public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant name "mysql"
::constant about "MariaDB (Debian, openSUSE) or MySQL 8 (Ubuntu)"
::attribute settings     /* Array of (name with _, value, path, line) of the server's groups, in order */
::attribute problems     /* Array of (kind, text, path, line, effect) */
::method red; return self~server~family == "redhat"
::method maria; return self~server~distro \== "ubuntu2404"
::method packages
  d = self~server~distro
  if d == "debian12" then return "mariadb-common mariadb-server mariadb-server-core"
  if self~red then return "mariadb-connector-c-config mariadb-common mariadb mariadb-server"
  if d == "leap156" then return "mariadb"
  return "mysql-common mysql-server-8.0 mysql-server-core-8.0"
::method units; if self~maria then return "mariadb.service"; return "mysql.service"
::method main; if self~server~family \== "debian" then return "/etc/my.cnf"; return "/etc/mysql/my.cnf"
::method reads; if self~server~family \== "debian" then return .array~of("/etc/my.cnf", "/etc/my.cnf.d"); return .array~of("/etc/mysql")
::method setUp; s = self~server; if s~userLine("mysql") == "" then do; n = s~world~node("/etc/passwd"); n["data"] = n["data"] || "mysql:x:105:112:MySQL Server,,,:/nonexistent:/bin/false" || "0a"x; end
::method load; self~settings = .array~new; self~problems = .array~new; self~readFile(self~main, 0)
::method readFile
  use strict arg path, depth
  s = self~server; n = s~world~node(path); l = s~linesOf(path); if l == .nil | depth > 9 then return
  if pos(n["mode"]~right(1), "2367") > 0 then do
    self~problems~append(.array~of("ignored", "[Warning] World-writable config file '" || path || "' is ignored.", path, 0, "The server starts with its built-in values as if this file were not there.")); return
  end
  group = ""
  do i = 1 to l~items
    t = l[i]~translate(" ", "09"x || "0d"x)~strip; if t == "" | pos(t~left(1), "#;") > 0 then iterate
    if t~left(11) == "!includedir" then do; d = t~word(2)~strip("T", "/"); do f over s~globbed(d || "/*.cnf"); self~readFile(f, depth + 1); end; iterate; end
    if t~left(8) == "!include" then do; self~readFile(t~word(2), depth + 1); iterate; end
    if t~left(1) == "[" then do; if t~pos("]") = 0 then do; self~problems~append(.array~of("fatal", "error: Wrong group definition in config file" path "at line" i, path, i, "")); return; end; parse var t "[" group "]"; iterate; end
    if group == "" then do; self~problems~append(.array~of("fatal", self~noGroup(path, i), path, i, "")); return; end
    server = (wordPos(group, "mysqld server mysqld-8.0 mysqld_safe") > 0 & group \== "mysqld_safe") | (self~maria & (group~left(7) == "mariadb" | group == "mysqld"))
    if \server then iterate
    parse var t k "=" v; k = k~strip~translate("_", "-")~lower; v = v~strip; if v~pos(" #") > 0 then v = v~left(v~pos(" #") - 1)~strip
    self~settings~append(.array~of(k, v~strip(, '"')~strip(, "'"), path, i))
  end
::method noGroup
  use strict arg path, i
  if self~maria then return "error: Found option without preceding group in config file" path "at line" i
  return "mysqld: [ERROR] Found option without preceding group in config file" path "at line" i || "."
::method gone8; return "query_cache_size query_cache_type query_cache_limit query_cache_min_res_unit query_cache_wlock_invalidate log_warnings innodb_file_format innodb_file_format_max innodb_large_prefix innodb_file_format_check innodb_locks_unsafe_for_binlog innodb_undo_logs innodb_support_xa sync_frm secure_auth multi_range_count tx_isolation tx_read_only log_syslog ignore_builtin_innodb old_passwords max_tmp_tables metadata_locks_cache_size"
::method knownNames; return "user pid_file basedir datadir tmpdir socket port bind_address mysqlx_bind_address mysqlx_port lc_messages_dir lc_messages skip_external_locking skip_name_resolve skip_networking skip_grant_tables skip_log_bin key_buffer_size max_allowed_packet thread_stack thread_cache_size max_connections max_user_connections max_connect_errors table_open_cache table_cache table_definition_cache open_files_limit log_error log_error_verbosity slow_query_log slow_query_log_file long_query_time log_queries_not_using_indexes general_log general_log_file log_output server_id log_bin log_bin_index binlog_format expire_logs_days binlog_expire_logs_seconds max_binlog_size sync_binlog relay_log character_set_server collation_server init_connect sql_mode default_storage_engine default_authentication_plugin innodb_buffer_pool_size innodb_buffer_pool_instances innodb_log_file_size innodb_log_buffer_size innodb_flush_log_at_trx_commit innodb_flush_method innodb_file_per_table innodb_io_capacity innodb_read_io_threads innodb_write_io_threads innodb_lock_wait_timeout innodb_data_home_dir innodb_log_group_home_dir innodb_data_file_path innodb_force_recovery innodb_thread_concurrency join_buffer_size sort_buffer_size read_buffer_size read_rnd_buffer_size myisam_recover_options myisam_sort_buffer_size tmp_table_size max_heap_table_size wait_timeout interactive_timeout connect_timeout net_read_timeout net_write_timeout local_infile secure_file_priv symbolic_links ssl ssl_ca ssl_cert ssl_key require_secure_transport tls_version event_scheduler performance_schema group_concat_max_len lower_case_table_names explicit_defaults_for_timestamp read_only gtid_mode enforce_gtid_consistency default_time_zone transaction_isolation plugin_load_add back_log concurrent_insert gtid_domain_id wsrep_on wsrep_provider wsrep_cluster_address feedback net_buffer_length replicate_do_db binlog_do_db binlog_ignore_db"
::method check
  s = self~server; out = .array~new; self~load; away = "The database does not start: each program that needs it fails."
  do p over self~problems
    if p[1] == "fatal" then out~append(.Finding~new("mysql.config", "broken", p[2], away, p[3], p[4]))
    else out~append(.Finding~new("mysql.file-ignored", "hole", p[2], p[5], p[3], p[4]))
  end
  /* the server stops at the first line that it cannot read */
  do f over out; if f~id == "mysql.config" then return out; end
  force = .directory~new
  do x over self~settings
    k = x[1]; if k~left(6) == "loose_" then iterate
    if \self~maria, wordPos(k, self~gone8) > 0 then do; out~append(.Finding~new("mysql.unknown-variable", "broken", "[ERROR] [MY-000067] [Server] unknown variable '" || k || "=" || x[2] || "'.", away, x[3], x[4])); iterate; end
    if \self~maria, k == "sql_mode", x[2]~upper~pos("NO_AUTO_CREATE_USER") > 0 then do; out~append(.Finding~new("mysql.unknown-value", "broken", "[ERROR] [MY-000077] [Server] /usr/sbin/mysqld: Error while setting value '" || x[2] || "' to 'sql_mode'.", away, x[3], x[4])); iterate; end
    if wordPos(k, self~knownNames self~gone8) = 0, k~left(5) \== "skip_" then out~append(.Finding~new("mysql.unknown-to-model", "note", "this model does not know the setting" k, "If the server does not know it either, it does not start.", x[3], x[4]))
    force[k] = x
  end
  x = force~at("datadir"); if x \== .nil then if \s~world~isDir(x[2]) then out~append(.Finding~new("mysql.no-datadir", "broken", "Can't change dir to '" || x[2] || "/' (Errcode: 2 " || '"No such file or directory")', away "The data itself is still in the old folder.", x[3], x[4]))
  x = force~at("user"); if x \== .nil then do; if s~userLine(x[2]) == "" then out~append(.Finding~new("mysql.no-user", "broken", "Fatal error: Can't change to run as user '" || x[2] || "' ;  Please check that the user exists!", away, x[3], x[4])); if x[2] == "root" then out~append(.Finding~new("mysql.as-root", "hole", "the database runs as root", "A fault in the database is a fault of the whole machine.", x[3], x[4])); end
  x = force~at("skip_grant_tables"); if x \== .nil then out~append(.Finding~new("mysql.no-passwords", "hole", "skip-grant-tables: no password is asked and everybody is root of the database", "All data is open to whoever connects.", x[3], x[4]))
  x = force~at("bind_address"); if x \== .nil then do; if wordPos(x[2], "0.0.0.0 :: *") > 0 then out~append(.Finding~new("mysql.open-network", "hole", "bind-address" x[2], "The database answers the whole network, not only this machine.", x[3], x[4])); end
  else do
    c = .nil; do p over .array~of("/etc/mysql/mariadb.conf.d/50-server.cnf", "/etc/mysql/mysql.conf.d/mysqld.cnf", self~main); if c == .nil, s~ledger~lost(p, "bind-address") \== .nil then c = p; end
    if c == .nil then c = self~main
    out~append(.Finding~new("mysql.open-network", "hole", "no bind-address: the server listens on every address", "The database answers the whole network, not only this machine.", c, 0, "bind-address"))
  end
  return out

::resource directives
security2: SecRuleEngine SecRule SecAction SecRequestBodyAccess SecAuditLog
php+php8.2+php7: php_value php_flag php_admin_value php_admin_flag PHPIniDir
::END
