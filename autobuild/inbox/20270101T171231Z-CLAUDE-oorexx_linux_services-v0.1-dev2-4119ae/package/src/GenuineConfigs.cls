/* GenuineConfigs.cls -- the configuration files of real packages, put on a virtual Linux as the package puts them there.
 * Architecture: Tom Dyer ("the config files must be genuine"). Coding: Claude (Opus 5.6), 1 January 2027.
 * The files were fetched and verified by the package oorexx_linux_genuine_configs; its configs/lock.txt has the SHA-256 of each.
 * What an installation makes beside them (the links of mods-enabled, common-auth out of its template) is done here, step by
 * step as the package's own install script says; that script is kept as text and never run.
 */
::requires "ShellWorld.cls"
::requires "Authselect.cls"

::class GenuineConfigs public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute distro get
::attribute packages get      /* name -> Directory: version sha url files links holds */
::attribute made get          /* path -> Array: of a file (mode, owner, group), of a link (target): what the real install scripts made */

::method home class
  d = value("LINUX_SERVICES_CONFIGS", , "ENVIRONMENT")
  if d \== "" then return d
  /* beside this package: packages/oorexx_linux_genuine_configs_v0.1-dev2 */
  return filespec("location", .context~package~name) || "../../oorexx_linux_genuine_configs_v0.1-dev2/configs"

::method for class
  expose sets
  use strict arg distro
  if \var("SETS") then sets = .directory~new
  if \sets~hasIndex(distro) then sets[distro] = self~new(distro)
  return sets[distro]

::method read class
  use strict arg path
  s = .stream~new(path); if s~open("read") \== "READY:" then return .nil
  n = s~chars; d = ""; if n > 0 then d = s~charIn(1, n)
  s~close
  return d

::method init
  expose distro packages made
  use strict arg distro
  packages = .directory~new; made = .directory~new
  text = .GenuineConfigs~read(.GenuineConfigs~home || "/made.lock")
  if text \== .nil then do l over text~makeArray("0a"x)
    if l~word(2) \== distro then iterate
    if l~word(1) == "made" then do; parse var l . . mode owner ":" group sha path; made[path] = .array~of(mode, owner, group); end
    if l~word(1) == "madelink" then do; parse var l . . path " -> " target; made[path] = .array~of(target); end
  end
  text = .GenuineConfigs~read(.GenuineConfigs~home || "/lock.txt")
  if text == .nil then raise syntax 93.900 array("GenuineConfigs: no lock.txt in" .GenuineConfigs~home || ". The package oorexx_linux_genuine_configs has it; set LINUX_SERVICES_CONFIGS to its folder configs")
  do l over text~makeArray("0a"x)
    if l~word(2) \== distro then iterate
    parse var l kind . p rest
    if kind == "index" | kind == "absent" then iterate
    if \packages~hasIndex(p) then do
      e = .directory~new; e["name"] = p; e["version"] = ""; e["files"] = .array~new; e["links"] = .array~new; e["holds"] = .array~new; e["dirs"] = .array~new
      packages[p] = e
    end
    e = packages[p]
    select
      when kind == "package" then do; parse var rest version sha url; e["version"] = version; e["sha"] = sha; e["url"] = url; end
      when kind == "file" then do; parse var rest mode sha path; e["files"]~append(.array~of(path, mode, sha)); end
      when kind == "link" then do; parse var rest path " -> " target; e["links"]~append(.array~of(path, target)); end
      when kind == "dir" then do; parse var rest mode path; e["dirs"]~append(.array~of(path, mode)); end
      when kind == "holds" then e["holds"]~append(rest)
      otherwise nop
    end
  end
  if packages~items = 0 then raise syntax 93.900 array("GenuineConfigs: lock.txt has nothing for" distro)

::method dataOf
  expose distro
  use strict arg p, path
  d = .GenuineConfigs~read(.GenuineConfigs~home || "/files/" || distro || "/" || p || path)
  if d == .nil then raise syntax 93.900 array("GenuineConfigs: the file of the package is not there:" p path)
  return d

/* the answer of a genuine program that was recorded; .nil: none */
::method asked
  expose distro
  use strict arg name
  return .GenuineConfigs~read(.GenuineConfigs~home || "/asked/" || distro || "/" || name || ".txt")

/* is there a package of this name in the archives; where the names were not recorded: of those that were fetched */
::method sold
  expose distro packages names
  use strict arg name
  if \var("NAMES") then do; names = .set~new; t = .GenuineConfigs~read(.GenuineConfigs~home || "/names/" || distro || ".txt"); if t \== .nil then do n over t~makeArray("0a"x); names~put(n); end; end
  return names~hasIndex(name) | packages~hasIndex(name)

/* put what the real install script made; the paths by blanks. .false when it was not recorded for this system */
::method putMade
  expose distro made
  use strict arg server, paths, who
  w = server~world; all = .true
  do p over paths~space(1)~makeArray(" ")
    m = made~at(p); if m == .nil then do; all = .false; iterate; end
    if m~items = 1 then do; if w~present(p) then w~remove(p); w~link(p, m[1]); n = w~lnode(p); n["owner"] = "root"; n["group"] = "root"; server~origin[p] = who; end
    else do
      self~put(server, p, .GenuineConfigs~read(.GenuineConfigs~home || "/made/" || distro || p), m[1], who)
      n = w~node(p); n["owner"] = m[2]; n["group"] = m[3]
    end
  end
  return all

/* /lib is /usr/lib on these Debian and Ubuntu versions */
::method place class
  use strict arg path
  do pre over .array~of("/lib/", "/lib64/", "/bin/", "/sbin/")
    if path~left(pre~length) == pre then return "/usr" || path
  end
  return path

/* ------------------------------------------------------------------ installing */
::method install
  expose distro packages
  use strict arg server, p
  e = packages~at(p)
  if e == .nil then return .false
  if server~installed~hasIndex(p) then return .true
  w = server~world; who = p e["version"]
  do d over e["dirs"]; if \w~isDir(d[1]) then do; w~mkdir(d[1], d[2]); n = w~node(d[1]); n["owner"] = "root"; n["group"] = "root"; end; end
  /* systemd brings some two hundred units of its own, of which this model does none: they are left out */
  own = (p == "systemd" | p == "util-linux-systemd")
  do f over e["files"]
    if own, f[1]~pos("/systemd/system/") > 0 then iterate
    path = .GenuineConfigs~place(f[1])
    if f[1]~pos("/licenses/") > 0 | f[1]~right(10) == "/copyright" then iterate
    self~put(server, path, self~dataOf(p, f[1]), f[2], who)
  end
  do l over e["links"]
    if own, l[1]~pos("/systemd/system/") > 0 then iterate
    path = .GenuineConfigs~place(l[1]); to = l[2]; if to~left(1) == "/" then to = .GenuineConfigs~place(to)
    w~link(path, to); n = w~lnode(path); n["owner"] = "root"; n["group"] = "root"
    server~origin[path] = who
  end
  do h over e["holds"]; server~holds[.GenuineConfigs~place(h)] = p; end
  server~installed[p] = e["version"]
  /* dh_apparmor: the install script makes an empty file for the changes of the administrator */
  t = w~node("/var/lib/dpkg/info/" || p || ".postinst")
  if t \== .nil then do
    rest = t["data"]; mark = 'LOCAL_APP_PROFILE="'
    do while rest~pos(mark) > 0
      parse var rest (mark) local '"' rest
      if local~left(1) == "/", \w~exists(local) then self~put(server, local, "# Site-specific additions and overrides for" .ShellPath~baseOf(local) || "." || "0a"x || "# For more details, please see /etc/apparmor.d/local/README." || "0a"x, "0644", who || ", its install script")
    end
  end
  m = "AFTER_" || p~translate("__", "-.")~upper
  if self~hasMethod(m) then self~send(m, server, who || ", its install script")
  return .true

::method put
  use strict arg server, path, data, mode, who
  w = server~world
  n = w~file(path, data, mode); n["mode"] = mode; n["owner"] = "root"; n["group"] = "root"
  server~origin[path] = who; server~pristine[path] = .array~of(data, mode)

/* ---- what the install scripts do. Debian and Ubuntu: read in the postinst of each package */
::method after_libc_bin
  use strict arg server, who
  t = server~world~node("/usr/share/libc-bin/nsswitch.conf")
  if t \== .nil then self~put(server, "/etc/nsswitch.conf", t["data"], "0644", who)

::method after_openssh_server
  use strict arg server, who
  ignore = self~putMade(server, "/etc/crypto-policies/back-ends/opensshserver.config /etc/sysconfig/ssh", who)
  t = server~world~node("/usr/share/openssh/sshd_config")
  if t \== .nil then self~put(server, "/etc/ssh/sshd_config", t["data"], "0644", who)
  server~world~mkdir("/etc/ssh/sshd_config.d")

::method after_base_passwd
  use strict arg server, who
  /* the two accounts of the machine beside those of the package */
  w = server~world
  do pair over .array~of(.array~of("passwd", "passwd.master"), .array~of("group", "group.master"))
    t = w~node("/usr/share/base-passwd/" || pair[2]); if t == .nil then iterate
    self~put(server, "/etc/" || pair[1], t["data"]~changeStr("root:*:", "root:x:"), "0644", who)
  end

::method after_apache2
  expose distro
  use strict arg server, who
  w = server~world
  if distro == "leap156" then do
    ignore = self~putMade(server, "/etc/sysconfig/apache2", who); w~mkdir("/srv/www/htdocs"); w~mkdir("/srv/www/cgi-bin"); w~mkdir("/var/log/apache2"); w~mkdir("/etc/apache2/conf.d"); return
  end
  do m over ("mpm_event authz_core authz_host authn_core auth_basic access_compat authn_file authz_user alias dir autoindex env mime negotiation setenvif filter deflate status reqtimeout")~makeArray(" ")
    .GenuineConfigs~enable(server, "mods", m, who)
  end
  do c over ("charset localized-error-pages other-vhosts-access-log security serve-cgi-bin")~makeArray(" ")
    .GenuineConfigs~enable(server, "conf", c, who)
  end
  .GenuineConfigs~enable(server, "sites", "000-default", who)
  w~mkdir("/var/www/html"); w~file("/var/www/html/index.html", "It works!" || "0a"x); w~mkdir("/var/log/apache2"); w~mkdir("/usr/lib/cgi-bin")

/* a2enmod, a2enconf and a2ensite make relative links */
::method enable class
  use strict arg server, kind, name, who = ""
  w = server~world; made = .false
  do ext over .array~of(".load", ".conf")
    from = "/etc/apache2/" || kind || "-available/" || name || ext
    if \w~exists(from) then iterate
    to = "/etc/apache2/" || kind || "-enabled/" || name || ext
    if w~present(to) then iterate
    w~link(to, "../" || kind || "-available/" || name || ext); n = w~lnode(to); n["owner"] = "root"; n["group"] = "root"
    if who \== "" then server~origin[to] = who
    made = .true
  end
  return made

::method after_libapache2_mod_php8_2
  use strict arg server, who
  /* mod_php needs the prefork MPM: its install script switches */
  w = server~world
  do ext over .array~of(".load", ".conf"); w~remove("/etc/apache2/mods-enabled/mpm_event" || ext); end
  .GenuineConfigs~enable(server, "mods", "mpm_prefork", who); .GenuineConfigs~enable(server, "mods", "php8.2", who)

::method after_bind9
  use strict arg server, who
  w = server~world; w~mkdir("/var/cache/bind"); w~mkdir("/var/lib/bind"); w~mkdir("/usr/share/dns")
  w~file("/usr/share/dns/root.hints", ".  3600000  NS  A.ROOT-SERVERS.NET." || "0a"x || "A.ROOT-SERVERS.NET.  3600000  A  198.41.0.4" || "0a"x)
  do p over w~walk("/etc/bind"); n = w~lnode(p); if n["type"] \== "l" then n["group"] = "bind"; end

::method after_bind
  expose distro
  use strict arg server, who
  w = server~world
  if distro == "rocky9" then do
    ignore = self~putMade(server, "/etc/crypto-policies/back-ends/bind.config", who); w~mkdir("/var/named/data"); w~mkdir("/var/named/dynamic")
    do p over .array~of("/etc/named.conf", "/etc/named.rfc1912.zones"); n = w~node(p); n["group"] = "named"; end
    return
  end
  ignore = self~putMade(server, "/etc/sysconfig/named /etc/named.conf.include /var/lib/named/named.conf.include /var/lib/named/named.root.key /etc/crypto-policies/back-ends/bind.config /var/lib/named/localhost.zone /var/lib/named/127.0.0.zone /var/lib/named/root.hint /etc/bind.keys /etc/named.d/rndc-access.conf", who)
  w~mkdir("/var/lib/named/dyn"); w~mkdir("/var/log/named")

::method after_mariadb_common
  use strict arg server, who
  if server~family \== "debian" then return          /* Rocky has a package of the same name, with nothing to do */
  self~alternative(server, "/etc/mysql/mariadb.cnf", who)
::method after_mysql_server_8_0
  use strict arg server, who
  self~alternative(server, "/etc/mysql/mysql.cnf", who); server~world~mkdir("/var/lib/mysql")
::method after_mariadb_server
  use strict arg server, who
  server~world~mkdir("/var/lib/mysql")
::method after_mariadb
  use strict arg server, who
  server~world~mkdir("/var/lib/mysql"); server~world~mkdir("/etc/my.cnf.d")
::method alternative
  use strict arg server, target, who
  w = server~world; w~mkdir("/etc/mysql/conf.d"); w~link("/etc/alternatives/my.cnf", target); w~link("/etc/mysql/my.cnf", "/etc/alternatives/my.cnf")
  server~origin["/etc/mysql/my.cnf"] = who; server~origin["/etc/alternatives/my.cnf"] = who

::method after_nslcd
  use strict arg server, who
  /* the template stands in the install script; taken out of it, so the text is genuine */
  t = server~world~node("/var/lib/dpkg/info/nslcd.postinst"); if t == .nil then return
  parse value t["data"] with "# /etc/nslcd.conf" . ; mark = "# nslcd configuration file. See nslcd.conf(5)"
  at = t["data"]~pos(mark); stop = t["data"]~pos("0a"x || "EOM", at)
  if at > 0, stop > at then self~put(server, "/etc/nslcd.conf", t["data"]~substr(at, stop - at + 1), "0640", who)
::method after_libnss_ldapd
  use strict arg server, who
  n = server~world~node("/etc/nsswitch.conf"); if n == .nil then return
  out = ""
  do l over n["data"]~makeArray("0a"x)
    if wordPos(l~word(1), "passwd: group: shadow:") > 0, l~wordPos("ldap") = 0 then l = l~strip("T") "ldap"
    out = out || l || "0a"x
  end
  self~put(server, "/etc/nsswitch.conf", out, "0644", who)
::method after_libpam_runtime
  use strict arg server, who
  .PamProfiles~write(server, who)
::method after_libpam_ldapd
  use strict arg server, who
  .PamProfiles~write(server, who)
::method after_libpam_modules
  use strict arg server, who
  .PamProfiles~write(server, who)
::method after_docker_io
  use strict arg server, who
  server~addGroup("docker"); server~world~mkdir("/etc/docker"); server~world~mkdir("/var/lib/docker")

::method after_docker
  use strict arg server, who
  ignore = self~putMade(server, "/etc/sysconfig/docker", who); server~addGroup("docker"); server~world~mkdir("/var/lib/docker"); server~world~mkdir("/etc/docker")
/* docker-ce of Docker's own archive: /etc/docker is there after the first start */
::method after_docker_ce
  use strict arg server, who
  server~addGroup("docker"); server~world~mkdir("/var/lib/docker"); server~world~mkdir("/etc/docker")
::method after_cronie
  use strict arg server, who
  ignore = self~putMade(server, "/etc/sysconfig/cron", who)
::method after_pam_config
  use strict arg server, who
  list = ""; do n over .array~of("auth", "account", "password", "session")
    p = "/etc/pam.d/common-" || n; server~world~remove(p); server~pristine~remove(p); list = list p || "-pc" p
  end
  ignore = self~putMade(server, list, who)
::method after_mod_ssl
  use strict arg server, who
  /* httpd-init.service makes a certificate at the first start; the text here only says so */
  w = server~world; w~file("/etc/pki/tls/certs/localhost.crt", "(the certificate that httpd-ssl-gencerts makes)" || "0a"x); w~file("/etc/pki/tls/private/localhost.key", "(its key)" || "0a"x, "0600")
::method after_httpd_core
  use strict arg server, who
  w = server~world; w~mkdir("/var/www/html"); w~mkdir("/var/www/cgi-bin"); w~mkdir("/var/log/httpd"); w~mkdir("/usr/share/httpd/icons"); w~mkdir("/usr/share/httpd/noindex")
::method after_selinux_policy_targeted
  use strict arg server, who
  ignore = self~putMade(server, "/etc/selinux/config /etc/sysconfig/selinux /etc/selinux/targeted/contexts/files/file_contexts /etc/selinux/targeted/contexts/files/file_contexts.homedirs", who)
::method after_authselect_libs
  use strict arg server, who
  ignore = self~putMade(server, "/etc/nsswitch.conf /etc/authselect/user-nsswitch.conf", who); server~world~mkdir("/var/lib/authselect/backups")
/* the installer of a Rocky Linux chooses a profile; so does this machine */
::method after_authselect
  use strict arg server, who
  w = server~world; who = "authselect select sssd with-silent-lastlog, as the installer of the system runs it"
  if \w~exists("/etc/authselect/user-nsswitch.conf") then return
  .Authselect~writeAll(w, "sssd", .set~of("with-silent-lastlog"))
  do f over .Authselect~files
    parse var f n place
    do p over .array~of("/etc/authselect/" || n, place); if w~present(p) then do; server~origin[p] = who; server~pristine~remove(p); end; end
  end
::method after_sssd_common
  use strict arg server, who
  w = server~world; w~mkdir("/etc/sssd/conf.d"); n = w~node("/etc/sssd"); n["owner"] = "sssd"; n["group"] = "sssd"

/* ------------------------------------------------------------------ pam-auth-update */
/* The files common-* of Debian and Ubuntu are made by pam-auth-update from the template in /usr/share/pam and the profiles in
   /usr/share/pam-configs. This does what that program does with the profiles that say "Default: yes" (and any named). */
::class PamProfiles public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method profiles class
  use strict arg server
  w = server~world; out = .array~new
  if \w~isDir("/usr/share/pam-configs") then return out
  do name over w~children("/usr/share/pam-configs")
    d = .directory~new; d["file"] = name; d["Priority"] = 0; d["Default"] = "no"; field = ""
    do l over w~node("/usr/share/pam-configs/" || name)["data"]~makeArray("0a"x)
      if l~left(1) == " " | l~left(1) == "09"x then do
        if field \== "", l~strip(, " " || "09"x) \== "" then d[field] = d[field] || l~strip(, " " || "09"x) || "0a"x
        iterate
      end
      parse var l f ":" v; f = f~strip
      if f == "" then iterate
      d[f] = v~strip; field = f; if v~strip == "" then d[f] = ""
    end
    out~append(d)
  end
  /* the highest priority first */
  do i = 2 to out~items
    v = out[i]; j = i - 1
    do while j >= 1
      if out[j]["Priority"] >= v["Priority"] then leave
      out[j + 1] = out[j]; j = j - 1
    end
    out[j + 1] = v
  end
  return out

::method write class
  use strict arg server, who, chosen = .nil
  w = server~world; all = self~profiles(server); on = .array~new
  do p over all
    take = (p["Default"] == "yes"); if chosen \== .nil then take = chosen~hasIndex(p["file"])
    if take then on~append(p)
  end
  if on~items = 0 then return
  do pair over .array~of("auth Auth", "account Account", "password Password", "session Session", "session-noninteractive Session")
    parse var pair file kind
    t = w~node("/usr/share/pam/common-" || file); if t == .nil then iterate
    type = kind~lower
    do block over .array~of("Primary", "Additional")
      lines = .array~new; first = .true
      do p over on
        if p~at(kind || "-Type") \== block then iterate
        if file == "session-noninteractive", p~at("Session-Interactive-Only") == "yes" then iterate
        text = .nil; if first then text = p~at(kind || "-Initial")
        if text == .nil then text = p~at(kind); if text == .nil then iterate
        first = .false
        do l over text~makeArray("0a"x); if l \== "" then lines~append(l); end
      end
      body = ""
      do i = 1 to lines~items
        /* success=end jumps over what is left of the block and the deny line after it */
        n = lines~items - i + 1
        l = lines[i]~changeStr("success=end", "success=" || n)
        l = l~changeStr("new_authtok_reqd=end", "new_authtok_reqd=" || n)
        body = body || type || "09"x || l || "0a"x
      end
      /* no primary module: the program writes a line that jumps over the deny line */
      if block == "Primary", lines~items = 0 then body = type || "09"x || "[default=1]" || "09090909"x || "pam_permit.so" || "0a"x
      short = type; if file == "session-noninteractive" then short = "session_nonint"
      t2 = "$" || short || "_" || block~lower
      if block == "Primary" then out = t["data"]
      out = out~changeStr(t2 || "0a"x, body)
    end
    n = w~file("/etc/pam.d/common-" || file, out); n["mode"] = "0644"; n["owner"] = "root"; n["group"] = "root"
    if who \== "" then do; server~origin["/etc/pam.d/common-" || file] = who; server~pristine["/etc/pam.d/common-" || file] = .array~of(out, "0644"); end
  end
