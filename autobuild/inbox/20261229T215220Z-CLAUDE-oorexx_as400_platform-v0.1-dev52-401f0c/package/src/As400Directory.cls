/* As400Directory.cls - who checks passwords: a directory of the host, over LDAP.  The platform asks and keeps nothing.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The LDAP client and TLS: oorexx_ldap_identity (ChatGPT) over OpenSSL.
 * An entry in the directory is not enough to come in: a user profile of the same name has to be here, enabled and with a password. */
::requires "As400Core.cls"

::class As400LdapDoor public inherit As400Module
::attribute host get
::attribute port get
::attribute seconds unguarded                      /* the most that one question may take, from the first byte to the answer */
::attribute trouble get                    /* why the last question had no answer, or "" */
/* settings: .Directory with URL, and
 *   USER              the entry of a user: uid=&USER,ou=people,dc=example,dc=org
 * or BASE and FILTER  where and how to look for it: ou=people,dc=example,dc=org and (uid=&USER); then BINDDN and SECRET, an object
 *                     with a method text, when the directory does not answer to everybody
 *   CA                a file with the certificates that are trusted; without it those of the host
 *   STARTTLS          1: begin plain and turn to TLS before anything is said */
::method init
  expose host port plain settings trouble bridge
  use strict arg settings
  self~seconds = 10; trouble = ""; u = self~at("URL"); parse var u scheme "://" rest; scheme = scheme~lower; rest = rest~strip("T", "/")
  if wordPos(scheme, "ldap ldaps") = 0 | rest == "" | rest~pos("/") > 0 | rest~pos("@") > 0 then call as400Escape "ALC0085", "The directory is ldaps://HOST:PORT or ldap://HOST:PORT, and nothing more."
  parse var rest host ":" port; if port == "" then port = word("389 636", 1 + (scheme == "ldaps")); if \port~datatype("W") then call as400Escape "ALC0085", "The port of the directory is a number."
  plain = scheme == "ldap" & self~at("STARTTLS") \== "1"
  if plain & wordPos(host~lower, "127.0.0.1 localhost ::1") = 0 then call as400Escape "ALC0085", "Without TLS the passwords can be read on the way to" host": ldaps://, or STARTTLS."
  if (self~at("USER") == "") = (self~at("BASE") == "") then call as400Escape "ALC0085", "The entry of a user is given by USER, or it is looked for with BASE and FILTER: one of them."
  if self~at("USER") \== "" & self~at("USER")~pos("&USER") = 0 | self~at("BASE") \== "" & self~at("FILTER")~pos("&USER") = 0 then call as400Escape "ALC0085", "&USER is missing: it is where the name of the user goes."
  if self~at("BINDDN") \== "" & settings["SECRET"] == .nil then call as400Escape "ALC0085", "BINDDN needs its secret; without one many directories say yes to everybody."
  signal on syntax name absent
  p = .context~package~loadPackage("src/LdapWireClient.cls"); bridge = p~name; bridge = bridge~left(bridge~lastPos("src") - 1)"bridge"
  return
absent: call as400Escape "ALC0085", "The estate's LDAP client is not here:" as400Caught(condition("O"))~text
::method at unguarded private
  expose settings
  v = settings[arg(1)]; if v == .nil then return ""; return v
::method string
  expose host port plain
  return "the directory" host":"port word("over_TLS on_this_host_without_TLS", 1 + plain)~translate(" ", "_")
/* .true, .false, or ALC0085 when nobody answered: that is not a wrong password */
::method check
  expose trouble
  use strict arg user, password
  trouble = ""; if password == "" then return .false                             /* a bind with an empty one is anonymous, and succeeds */
  m = self~start("ask", user~lower, password); call time "R"                      /* a directory that says nothing does not hold everybody else */
  do while \m~completed; if time("E") > self~seconds then do; trouble = "no answer in" self~seconds "seconds"; leave; end; call SysSleep .01; end
  if trouble == "" then do; a = m~result; if a \== "YES" & a \== "NO" then trouble = a; end
  if trouble \== "" then call as400Escape "ALC0085", "Passwords cannot be checked now:" self~string "-" trouble"."
  return a == "YES"
::method ask unguarded                     /* YES, NO, or what is wrong */
  expose settings
  use strict arg user, password
  signal on syntax name broken
  tls = .nil; talks = .array~new
  if self~at("USER") \== "" then dn = self~at("USER")~changeStr("&USER", self~tool("LdapDn", "LdapDn")~escapeValue(user))
  else do                                                                         /* look for it, as the service account */
    c = self~open(tls, talks); if c~isA(.String) then return self~over(talks, c)
    if self~at("BINDDN") \== "" then do; r = c~bind(self~at("BINDDN"), settings["SECRET"]~text); if \r~ok then return self~over(talks, "the service account is refused ("r~code")"); end
    f = user; do x over .array~of("5C"x, "*", "(", ")", "00"x); f = f~changeStr(x, "\" || x~c2x~lower); end
    r = c~search(self~at("BASE"), "SUB", self~at("FILTER")~changeStr("&USER", f), .array~of("1.1"))
    if \r~ok then return self~over(talks, "the search is refused ("r~code")"); if r~value~items = 0 then return self~over(talks, "NO"); if r~value~items > 1 then return self~over(talks, "there are" r~value~items "entries for" user)
    dn = r~value[1]~dn
  end
  c = self~open(tls, talks); if c~isA(.String) then return self~over(talks, c)     /* the user's own question gets a connection of its own */
  r = c~bind(dn, password); if r~ok then return self~over(talks, "YES")
  if wordPos(r~code, "LDAP_RESULT_49 LDAP_RESULT_48 LDAP_RESULT_32 LDAP_RESULT_53 LDAP_RESULT_19") > 0 then return self~over(talks, "NO")
  return self~over(talks, r~code)
broken: t = as400Caught(condition("O"))~text; if var("TALKS") then return self~over(talks, t); return t
::method over unguarded private            /* everything is closed, whatever came of it */
  use strict arg talks, answer
  signal on syntax name shut
  do while talks~items > 0; x = talks~delete(talks~items); x[1]~unbind; if x[2] \== .nil then x[2]~close; end
shut: return answer
::method tool unguarded private
  use strict arg file, class
  return .context~package~loadPackage("src/"file".cls")~findClass(class)
::method open unguarded private            /* a client, or what is wrong */
  expose host port plain bridge
  use strict arg tls, talks
  c = self~tool("LdapWireClient", "LdapWireClient")~new(host, port)
  if \plain then do
    k = self~tool("LdapOpenSslClientTls", "LdapClientTlsConfig")~new; k~bridgeDirectory = bridge; k~caFile = self~at("CA"); k~verifyPeer = .true; k~readTimeout = self~seconds; k~writeTimeout = self~seconds
    tls = self~tool("LdapOpenSslClientTls", "OpenSslLdapClientTlsProvider")~new(k); end
  if plain then r = c~connect; else if self~at("STARTTLS") == "1" then do; r = c~connect; if r~ok then r = c~startTls(tls); end; else r = c~connectTls(tls)
  if r~ok then do; talks~append(.array~of(c, tls)); return c; end
  if tls \== .nil then tls~close; d = r~detail; if d == .nil then d = ""; return strip(r~code d)

/* the secret of the service account: a file of the host, read when it is needed, and kept nowhere */
::class As400SecretFile public inherit As400Module
::method init
  expose file
  use strict arg file
  if \SysIsFile(file) then call as400Escape "ALC0085", "There is no file" file"."
::method text
  expose file
  s = .stream~new(file); t = s~lineIn; s~close; return t

/* out of the environment: AS400_LDAP_URL, _USER or _BASE _FILTER _BINDDN _BINDFILE, _CA, _STARTTLS.  .nil when there is no URL */
::routine as400DoorOfHost public
  d = .directory~new
  do n over .array~of("URL", "USER", "BASE", "FILTER", "BINDDN", "BINDFILE", "CA", "STARTTLS"); d[n] = value("AS400_LDAP_"n, , "ENVIRONMENT"); end
  if d["URL"] == "" then return .nil
  if d["BASE"] \== "" & d["FILTER"] == "" then d["FILTER"] = "(uid=&USER)"
  if d["BINDFILE"] \== "" then d["SECRET"] = .As400SecretFile~new(d["BINDFILE"])
  return .As400LdapDoor~new(d)
