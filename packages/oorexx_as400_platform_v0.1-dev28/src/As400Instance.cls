/* As400Instance.cls - a directory of its own for each system, for tests: no two systems share a password, and none knows the real one.
 * Architecture: Tom Dyer ("a per instance LDAP set up for testing use").  Code: Claude (Opus 5.6).
 * In FOLDER/directory, readable by its owner only: people (names and passwords as they are: they are for tests), a certificate and its key.
 * directory.rex runs as a process of its own, because it needs other versions of the estate's packages than the platform does. */
::requires "As400Core.cls"
::requires "As400Directory.cls"
::requires "As400Des.cls"

::class As400InstanceDirectory public inherit As400Module
::attribute port get
::attribute base get
::method init
  expose system folder base packages
  use strict arg system, root
  folder = .File~new(root"/directory")~absolutePath; packages = value("ESTATE_PACKAGES", , "ENVIRONMENT"); if packages == "" then call as400Escape "ALC0085", "ESTATE_PACKAGES has to name the folder of the estate's packages."
  if folder~verify(" '""$`\&;|<>()", "M") > 0 then call as400Escape "ALC0085", "The directory needs a folder without blanks and signs in its name."
  base = "ou=people,dc="system~name~lower",dc=test"
::method people                            /* .Directory name -> password.  Each profile that may sign on has one; the others none */
  expose system folder base
  if \SysIsFileDirectory(folder) then address system "mkdir -m 700 '"folder"'"
  old = .directory~new; f = folder"/people"; if SysIsFile(f) then do; s = .stream~new(f); do l over s~arrayIn; parse var l "user " n p .; if p \== "" then old[n] = p; end; s~close; end; now = .directory~new
  do u over system~qsys~objects("*USRPRF"); if u~noEntry \== "" then iterate; n = u~name~lower; p = old[n]; if p == .nil then p = as400Unguessable(14, "abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789"); now[n] = p; end
  address system "umask 077; : > '"f"'"; s = .stream~new(f); s~open("write replace"); s~lineOut("base" base); do n over now~allIndexes~sort; s~lineOut("user" n now[n]); end; s~close; return now
::method start                             /* -> As400LdapDoor */
  expose folder base port packages
  ignore = self~people; c = folder"/cert.pem"; k = folder"/key.pem"
  address system "umask 077; openssl x509 -checkend 86400 -noout -in '"c"' >/dev/null 2>&1 || openssl req -x509 -newkey rsa:2048 -sha256 -days 365 -nodes -subj /CN=localhost -addext 'subjectAltName=DNS:localhost' -keyout '"k"' -out '"c"' 2>/dev/null"
  if \SysIsFile(c) then call as400Escape "ALC0085", "No certificate: openssl is not here."
  self~run(folder"/people", folder, c k packages"/oorexx_ldap_identity_v0.1-dev9/bridge")
  d = .directory~new; d["URL"] = "ldaps://localhost:"port; d["USER"] = "uid=&USER,"base; d["CA"] = c; return .As400LdapDoor~new(d)
::method run                               /* the process, and until it listens */
  expose port packages
  use strict arg people, at, more
  s = .Socket~new; ignore = s~bind(.InetAddress~new("127.0.0.1", 0)); port = s~getSockName~port; s~close; e = packages; l = e"/oorexx_ldap_identity_v0.1-dev9"; here = .File~new(.context~package~name)~absoluteFile~parentFile~parent
  self~kill(at); call SysFileDelete at"/ready"
  address system "cd '"l"' && REXX_PATH="l":"e"/oorexx_secret_broker_v0.2/src:"e"/alchemy_objects_v0.8/src:"e"/oorexx_crypto_v0.8.3/src:"e"/oorexx_foreign_runtime_v0.22.6/rexx rexx '"here"/directory.rex' '"people"'" port at"/ready" SysQueryProcess("PID") more "> '"at"/log' 2>&1 &"
  do 600; if stream(at"/ready", "C", "QUERY SIZE") > 0 then return; call SysSleep .1; end
  s = .stream~new(at"/log"); t = s~arrayIn~makeString("L", " ")~right(200); s~close; call as400Escape "ALC0085", "The directory did not start:" t
::method stop
  expose folder
  self~kill(folder)
::method kill
  use strict arg at
  f = at"/ready.pid"; if \SysIsFile(f) then return; s = .stream~new(f); n = s~lineIn~strip; s~close; call SysFileDelete f; if \self~isOurs(n) then return
  address system "kill -KILL" n; do 100; if \self~isOurs(n) then return; call SysSleep .05; end; call as400Escape "ALC0085", "The directory, process" n", does not end."
::method isOurs                            /* does a process of this number run directory.rex?  Numbers come again, and nobody else's is ended */
  use strict arg n
  if \n~datatype("W") then return .false; address system "grep -qa directory.rex /proc/"n"/cmdline 2>/dev/null"; return rc = 0

::requires "socket.cls"
