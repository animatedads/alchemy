/* AdCerts.cls - a certificate authority in the domain, the certificate stores
   of each Windows machine, and who may run a signed script.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026. The shell and
   its execution policy: Claude (Fable 5.2).
     ca  CA1  10.0.10.70 vlan 10 port 6  shop.example
   A server of the domain with the role "Active Directory Certificate Services".
   Its root is published in the directory: each machine of the domain trusts it
   after its next refresh of policy. It also signs the time, at port 80.
   At its console: issued | certtmpl TEMPLATE enroll GROUP | Add-CATemplate
   CodeSigning. At any machine: Get-Certificate, Cert:\, New-SelfSignedCertificate,
   Export- and Import-Certificate, Set- and Get-AuthenticodeSignature. */
::requires "AdPki.cls"
::requires "AdClient.cls"
::requires "PsShell.cls"
::options digits 20

/* What the certificates of one lab have in common: which key comes next, and
   every certificate that was made or read, without its private key */
::class AdKeyRing public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-31"
::attribute given
::attribute seen get
::method init; expose seen; seen = .directory~new; self~given = 0
::method next; self~given = self~given + 1; return self~given
::method know; expose seen; use strict arg cert; seen[cert~thumbprint] = cert~bare; return cert

/* -------------------------------------------------- the stores of a machine */
::class AdStores public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-31"
::constant NAMES "My Root CA TrustedPublisher Disallowed"
::attribute ring get
::method init
  expose client ring own
  use strict arg client, ring
  own = .directory~new; client~stores = self
::method person private
  expose client
  if client~session == .nil then return "user"
  return client~accountOf(client~session~user)
/* Cert:\CurrentUser\My\THUMB -> Array of place, store, thumb, as Windows spells them; .nil: no such place */
::method parse
  use strict arg path
  parse var path . ":" rest; rest = rest~changeStr("/", "\")~strip("B", "\"); parse var rest place "\" store "\" thumb
  if place = "" then return .array~of("", "", "")
  p = ""; if place~caselessEquals("CurrentUser") then p = "CurrentUser"; if place~caselessEquals("LocalMachine") then p = "LocalMachine"
  if p = "" then return .nil
  if store = "" then return .array~of(p, "", "")
  do s over self~NAMES~makeArray(" "); if s~caselessEquals(store) then return .array~of(p, s, thumb~upper); end
  return .nil
::method box private
  expose own
  use strict arg place, store
  k = place"\"store; if place = "CurrentUser" then k = place":"self~person"\"store
  k = k~lower; if \own~hasIndex(k) then own[k] = .directory~new
  return own[k]
/* what stands there: thumb -> certificate. What the domain gives stands with
   the machine, and a person sees the machine's, except in My */
::method inside
  expose client
  use strict arg place, store
  out = self~box(place, store)~copy
  if place = "CurrentUser" then do
    if store <> "My" then do; m = self~inside("LocalMachine", store); do t over m~allIndexes; if \out~hasIndex(t) then out[t] = m[t]; end; end
    return out
  end
  a = client~agent; if a == .nil then return out
  h = a~held~at("C"); if h == .nil then return out
  if store = "Root", h~hasIndex("roots") then do hex over h["roots"]; c = self~read(x2c(hex)); out[c~thumbprint] = c; end
  do s over h["sets"]
    if s[1] <> "cert" then iterate
    if \s[2]~caselessEquals(store) then iterate
    do hex over s[3]~makeArray(" "); c = self~read(x2c(hex)); out[c~thumbprint] = c; end
  end
  return out
/* the bytes are taken apart once */
::method read
  expose ring known
  use strict arg der
  if \var("known") then known = .directory~new
  if \known~hasIndex(der) then known[der] = ring~know(.AdCertificate~new(der))
  return known[der]
/* "" or why not */
::method put
  expose client ring
  use strict arg place, store, cert
  if place = "LocalMachine", client~local \== .nil then if client~local~rules <> "" then return "Access is denied."
  self~box(place, store)[ring~know(cert)~thumbprint] = cert; return ""
::method drop
  expose client
  use strict arg place, store, thumb
  if place = "LocalMachine", client~local \== .nil then if client~local~rules <> "" then return "Access is denied."
  b = self~box(place, store); if \b~hasIndex(thumb) then return "The certificate is not in this store itself: it comes from the machine or from Group Policy."
  b~remove(thumb); return ""
/* A certificate and what is above it, up to a root. Answers Array of "OK" or
   a reason, and the chain */
::method chain
  use strict arg cert, others, when
  chain = .array~of(cert); at = cert
  roots = self~inside("CurrentUser", "Root"); more = .array~new; more~appendAll(others); more~appendAll(self~inside("CurrentUser", "CA")~allItems); more~appendAll(roots~allItems)
  do 8 while \at~selfSigned
    up = .nil
    do c over more; if at~isFrom(c) then do; up = c; leave; end; end
    if up == .nil then return .array~of("PARTIAL", chain)
    chain~append(up); at = up
  end
  if \roots~hasIndex(at~thumbprint) then return .array~of("ROOT", chain)
  do c over chain; if \c~validAt(when) then return .array~of("TIME", chain); end
  return .array~of("OK", chain)
/* WinVerifyTrust: Array of the status, the message, and the certificate */
::method verify
  expose client
  use strict arg data
  d = .AdAuthenticode~look(data); cert = d["cert"]
  if d["state"] = "NONE" then return .array~of("NotSigned", "", .nil, .nil)
  if d["state"] = "CHANGED" then return .array~of("HashMismatch", "CHANGED", cert, .nil)
  if d["state"] = "BROKEN" then return .array~of("UnknownError", "The digital signature of the object did not verify.", .nil, .nil)
  do c over d["certs"]; ignore = self~ring~know(c); end
  when = client~time; stamper = .nil
  /* a time stamp counts when its own certificate is good */
  if d["when"] \== .nil then if d["stamper"]~uses~wordpos(.AdPki~TIMESTAMPING) > 0 then if self~chain(d["stamper"], d["certs"], d["when"])[1] = "OK" then do; when = d["when"]; stamper = d["stamper"]; end
  if cert~uses~wordpos(.AdPki~CODESIGNING) = 0 then return .array~of("UnknownError", "The certificate is not valid for the requested usage.", cert, stamper)
  why = self~chain(cert, d["certs"], when)[1]
  select
    when why = "OK" then return .array~of("Valid", "Signature verified.", cert, stamper)
    when why = "ROOT" then t = "A certificate chain processed, but terminated in a root certificate which is not trusted by the trust provider."
    when why = "TIME" then t = "A required certificate is not within its validity period when verifying against the current system clock or the timestamp in the signed file."
    otherwise t = "A certificate chain could not be built to a trusted root authority."
  end
  return .array~of("UnknownError", t, cert, stamper)
::method changed class
  use strict arg full
  return "The contents of file" full "might have been changed by an unauthorized user or process, because the hash of the file does not match the hash stored in the digital signature. The script cannot run on the specified system."
/* the judge under AllSigned: "" or the words of the refusal */
::method refuses
  use strict arg shell, name, full, text
  more = " For more information, see about_Execution_Policies at https://go.microsoft.com/fwlink/?LinkID=135170."
  v = self~verify(text); head = name": File" full "cannot be loaded. "
  select
    when v[1] = "NotSigned" then return head || "The file" full "is not digitally signed. You cannot run this script on the current system. For more information about running scripts and setting execution policy, see about_Execution_Policies at https://go.microsoft.com/fwlink/?LinkID=135170."
    when v[1] = "HashMismatch" then return head || self~class~changed(full) || more
    when v[1] <> "Valid" then return head || v[2] || more
    otherwise nop
  end
  if self~inside("CurrentUser", "Disallowed")~hasIndex(v[3]~thumbprint) then return head || "The publisher" v[3]~subjectName "is on the list of those that this system does not trust." || more
  if self~inside("CurrentUser", "TrustedPublisher")~hasIndex(v[3]~thumbprint) then return ""
  /* Windows asks the person: [V] Never run [D] Do not run [R] Run once [A] Always run. Nobody can answer here */
  return head || "The file" full "is published by" v[3]~subjectName "and is not trusted on your system. Only run scripts from trusted publishers." || more
::method string
  expose own
  t = "certificates:"
  do k over own~allIndexes~sort; do h over own[k]~allIndexes~sort; key = ""; if own[k][h]~key <> "" then key = " (key)"; t = t || "0a"x || "  " || k h || key; end; end
  return t

/* --------------------------------------------------------------- cmdlets */
::class AdCertCmdlets public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-31"
::method init
  expose stores client table
  use strict arg client
  stores = client~stores; t = .directory~new
  t["get-certificate"] = "template certstorelocation"; t["new-selfsignedcertificate"] = "type subject certstorelocation"
  t["export-certificate"] = "cert filepath force! type"; t["import-certificate"] = "filepath certstorelocation"
  t["set-authenticodesignature"] = "filepath certificate timestampserver hashalgorithm includechain force!"; t["get-authenticodesignature"] = "filepath"
  table = t
::method cmdlets; expose table; return table
::method natives; return "certutil certreq signtool"
::method runNative; use strict arg shell, exe, words; shell~nm("the program" exe)
::method family; return "cert"
::method drives; return "cert"
::method refuses; use strict arg low; return wordpos(low, "export-pfxcertificate import-pfxcertificate get-pfxcertificate test-certificate switch-certificate new-filecatalog") > 0
::method text
  use strict arg shell, o
  if o~type = "certificate" then return "[Subject]" || "0a"x || "  " || o~get("Subject")
  return .nil
::method display
  use strict arg shell, o
  nl = "0a"x; t = ""
  select
    when o~type = "certificate" then do
      if psTruthy(o~get("_first")) then t = nl || "   PSParentPath: Microsoft.PowerShell.Security\Certificate::" || o~get("_in") || nl || nl || "Thumbprint"~left(41) "Subject" || nl || "----------"~left(41) "-------" || nl
      t = t || o~get("Thumbprint")~left(41) o~get("Subject") || nl
    end
    when o~type = "enrollment" then do
      return nl || "Status"~left(10) "Certificate" || nl || "------"~left(10) "-----------" || nl || o~get("Status")~left(10) o~get("Certificate")~get("Subject") || nl || nl
    end
    when o~type = "signature" then do
      who = ""; c = o~get("SignerCertificate"); if c~isA(.PsObj) then who = c~get("Thumbprint")
      if psTruthy(o~get("_first")) then t = nl || "SignerCertificate"~left(41) "Status"~left(13) "Path" || nl || "-----------------"~left(41) "------"~left(13) "----" || nl
      t = t || who~left(41) o~get("Status")~left(13) o~get("Path")~substr(o~get("Path")~lastPos("\") + 1) || nl
    end
    otherwise return .nil
  end
  if psTruthy(o~get("_last")) then t = t || nl
  return t
::method framed private
  use strict arg out
  do i = 1 to out~items; out[i]~set("_first", psB(i = 1)); out[i]~set("_last", psB(i = out~items)); end
  return out
::method shape private
  use strict arg c, place, store
  o = .PsObj~new("certificate")
  o~set("Thumbprint", c~thumbprint); o~set("Subject", c~subjectName); o~set("Issuer", c~issuerName); o~set("SerialNumber", c~serial)
  o~set("NotBefore", .AdClock~shown(c~from)); o~set("NotAfter", .AdClock~shown(c~until)); o~set("HasPrivateKey", psB(c~key <> ""))
  use = ""; if c~uses~wordpos(.AdPki~CODESIGNING) > 0 then use = "Code Signing (1.3.6.1.5.5.7.3.3)"; if c~uses~wordpos(.AdPki~TIMESTAMPING) > 0 then use = "Time Stamping (1.3.6.1.5.5.7.3.8)"
  o~set("EnhancedKeyUsageList", use); o~set("PSPath", "Cert:\" || place"\"store"\"c~thumbprint); o~set("_in", place"\"store)
  return o
/* the certificate behind an object: with its key when it still lies where it was found */
::method behind private
  expose stores
  use strict arg shell, x
  if psKind(x) == "arr" then do; list = shell~enum(x); if list~items <> 1 then shell~perr("Cannot bind parameter: one certificate is wanted, and" list~items "were given."); x = list[1]; end
  if psKind(x) \== "obj" then shell~perr("Cannot bind argument to parameter 'Certificate' because it is null.")
  if x~type <> "certificate" then shell~perr("Cannot bind parameter 'Certificate': the object is no certificate.")
  at = stores~parse(x~get("PSPath")); if at \== .nil then do; c = stores~inside(at[1], at[2])~at(x~get("Thumbprint")); if c \== .nil then return c; end
  c = stores~ring~seen~at(x~get("Thumbprint")); if c == .nil then shell~perr("The certificate is not known here.")
  return c
::method where private
  expose stores
  use strict arg shell, b, name = "certstorelocation", other = "Cert:\CurrentUser\My"
  p = shell~p(b, name); if p == .nil then p = other
  at = stores~parse(shell~str(p)); if at == .nil then shell~perr("Cannot find path '" || shell~str(p) || "' because it does not exist.")
  if at[2] = "" then shell~perr("The path" shell~str(p) "is no certificate store.")
  return at
::method fileOf private
  use strict arg shell, b, name, k
  p = shell~p(b, name, k); if p == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters:" name || ".")
  return shell~pc~norm(shell~str(p))
/* Get-ChildItem, Get-Item, Test-Path and Remove-Item on Cert: */
::method driveCmd
  expose stores
  use strict arg shell, name, b
  if shell~p(b, "path", 1) == .nil, b["input"] \== .nil then do        /* certificates from the pipe, one after the other */
    out = .array~new; do x over b["input"]; b["named"]["path"] = x~get("PSPath"); out~appendAll(self~driveCmd(shell, name, b)); end; return out
  end
  p = shell~str(shell~p(b, "path", 1)); at = stores~parse(p); out = .array~new; sign = .false; if b["named"]~hasIndex("codesigningcert") then sign = shell~has(b, "codesigningcert")
  if name = "test-path" then do
    if at == .nil then return .array~of(.PsFalse)
    if at[3] = "" then return .array~of(.PsTrue)
    return .array~of(psB(stores~inside(at[1], at[2])~hasIndex(at[3])))
  end
  if at == .nil then shell~perr("Cannot find path '" || p || "' because it does not exist.")
  if at[2] = "" then do
    if name <> "get-childitem" | shell~has(b, "recurse") | sign then shell~nm(name "of" p "(name a store, such as Cert:\CurrentUser\My)")
    if at[1] = "" then return .array~of("Location : CurrentUser", "Location : LocalMachine")
    do s over stores~NAMES~makeArray(" "); out~append("Name :" s); end; return out
  end
  all = stores~inside(at[1], at[2])
  if at[3] <> "" then do
    if \all~hasIndex(at[3]) then shell~perr("Cannot find path '" || p || "' because it does not exist.")
    if name = "remove-item" then do; r = stores~drop(at[1], at[2], at[3]); if r <> "" then shell~perr(r); return .array~new; end
    return self~framed(.array~of(self~shape(all[at[3]], at[1], at[2])))
  end
  if name = "remove-item" then shell~nm("removing a whole store")
  do t over all~allIndexes~sort
    if sign then do; c = all[t]; if c~key = "" | c~uses~wordpos(.AdPki~CODESIGNING) = 0 then iterate; end
    out~append(self~shape(all[t], at[1], at[2]))
  end
  return self~framed(out)
::method run
  expose stores client
  use strict arg shell, name, b
  select
    when name = "new-selfsignedcertificate" then do
      if \shell~str(shell~p(b, "type"))~caselessEquals("CodeSigningCert") then shell~nm("New-SelfSignedCertificate without -Type CodeSigningCert")
      s = shell~p(b, "subject"); if s == .nil then shell~nm("New-SelfSignedCertificate without -Subject")
      at = self~where(shell, b, , "Cert:\LocalMachine\My"); s = shell~str(s); if s~pos("=") = 0 then s = "CN="s
      if at[2] <> "My" then shell~perr("A new certificate can only be installed into MY store.")
      k = stores~ring~next; now = client~time
      c = .AdCertificate~make(.AdCertificate~nameOf(s), "CODE", k, .nil, .DirectoryCanonical~hash("self:"s":"k)~left(32)~overlay("5", 1), now, now + 365 * 86400)
      r = stores~put(at[1], at[2], c); if r <> "" then shell~perr(r)
      return self~framed(.array~of(self~shape(c, at[1], at[2])))
    end
    when name = "get-certificate" then return self~enroll(shell, b)
    when name = "export-certificate" then do
      x = shell~p(b, "cert", 1); if x == .nil, b["input"] \== .nil then x = b["input"]; if x == .nil then shell~perr("Cannot bind argument to parameter 'Cert' because it is null.")
      if psKind(x) == "str" then do; at = stores~parse(x); if at == .nil then shell~perr("Cannot find path '" || x || "'."); c = stores~inside(at[1], at[2])~at(at[3]); if c == .nil then shell~perr("Cannot find path '" || x || "' because it does not exist."); end
      else c = self~behind(shell, x)
      k = 2; if b["input"] \== .nil then k = 1
      ignore = shell~pc~file(self~fileOf(shell, b, "filepath", k), c~der); return .array~new
    end
    when name = "import-certificate" then do
      f = self~fileOf(shell, b, "filepath", 1); at = self~where(shell, b); r = stores~put(at[1], at[2], self~fromFile(shell, f)); if r <> "" then shell~perr(r)
      n = shell~pc~node(f); return self~framed(.array~of(self~shape(stores~read(n["data"]), at[1], at[2])))
    end
    when name = "get-authenticodesignature" then do
      f = self~fileOf(shell, b, "filepath", 1); n = shell~pc~node(f); if n == .nil then shell~perr("File" f "was not found.")
      return self~framed(.array~of(self~told(stores~verify(n["data"]), f)))
    end
    otherwise return self~signFile(shell, b)
  end
::method fromFile
  expose stores
  use strict arg shell, f
  n = shell~pc~node(f); if n == .nil then shell~perr("The system cannot find the file specified." f)
  signal on syntax name noCert
  return stores~read(n["data"])
noCert: shell~perr("The file" f "is no certificate.")
::method told private
  use strict arg v, f
  o = .PsObj~new("signature"); t = v[2]; if v[1] = "NotSigned" then t = "The file" f "is not digitally signed. You cannot run this script on the current system. For more information about running scripts and setting execution policy, see about_Execution_Policies at https://go.microsoft.com/fwlink/?LinkID=135170"
  if v[1] = "HashMismatch" then t = .AdStores~changed(f)
  o~set("SignerCertificate", .PsNull); if v[3] \== .nil then o~set("SignerCertificate", self~shape(v[3], "", ""))
  o~set("TimeStamperCertificate", .PsNull); if v[4] \== .nil then o~set("TimeStamperCertificate", self~shape(v[4], "", ""))
  o~set("Status", v[1]); o~set("StatusMessage", t); o~set("Path", f); return o
::method signFile private
  expose stores client
  use strict arg shell, b
  f = self~fileOf(shell, b, "filepath", 1); n = shell~pc~node(f); if n == .nil then shell~perr("File" f "was not found.")
  x = shell~p(b, "certificate", 2); if x == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Certificate.")
  if b["named"]~hasIndex("hashalgorithm") then if \shell~str(b["named"]["hashalgorithm"])~caselessEquals("SHA256") then shell~nm("Set-AuthenticodeSignature -HashAlgorithm" shell~str(b["named"]["hashalgorithm"]))
  if f~right(4)~lower <> ".ps1" then shell~nm("signing a file that is no .ps1")
  c = self~behind(shell, x)
  if c~key = "" | c~uses~wordpos(.AdPki~CODESIGNING) = 0 | \c~validAt(client~time) then shell~perr("Cannot sign code. The specified certificate is not suitable for code signing.")
  up = stores~chain(c, .array~new, client~time)[2]~copy; up~delete(1)
  if up~items > 0 then if up~lastItem~selfSigned then up~delete(up~items)          /* -IncludeChain NotRoot */
  stamp = .nil; if b["named"]~hasIndex("timestampserver") then stamp = .AdStampAsker~new(client, shell~str(b["named"]["timestampserver"]))
  s = .AdAuthenticode~sign(n["data"], c, up, stamp)
  if s = "" then return self~framed(.array~of(self~told(.array~of("UnknownError", "The timestamp server" stamp~url "could not be reached or gave an answer that is not valid.", c, .nil), f)))
  ignore = shell~pc~file(f, s)
  return self~framed(.array~of(self~told(stores~verify(s), f)))
/* Get-Certificate -Template CodeSigning: to the authority that the directory names */
::method enroll private
  expose stores client
  use strict arg shell, b
  t = shell~p(b, "template"); if t == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Template.")
  t = shell~str(t); at = self~where(shell, b); if at[1] at[2] <> "CurrentUser My" then shell~nm("Get-Certificate into" at[1]"\"at[2] "(a certificate for a person goes to CurrentUser\My)")
  if client~session == .nil then shell~perr("CertEnroll::CX509EnrollmentPolicyActiveDirectory::Initialize: Access is denied. 0x80070005 (WIN32: 5 ERROR_ACCESS_DENIED)")
  a = .nil; if client~session~ticket <> "" then a = client~askPolicy("PKI" c2x(client~session~ticket)); if a == .nil then shell~perr("The specified domain either does not exist or could not be contacted.")
  if a~lastItem~word(2) <> "OK" then shell~perr("The server has rejected the client credentials.")
  host = ""; do l over a; if l~word(1) = "CA" then host = l~word(2); end
  if host = "" then shell~perr("No enrollment policy server is configured: there is no certificate authority in this domain.")
  s = client~serviceFor(host, client~dnsName); if s~isA(.String) then shell~perr("The RPC server is unavailable. 0x800706ba (WIN32: 1722 RPC_S_SERVER_UNAVAILABLE)")
  ip = client~net~lookup(host"."client~dnsName); link = "NO-ROUTE"; if ip~isA(.array) then link = client~net~open(ip[1], .CageCaRole~PORT)
  if link~isA(.String) then shell~perr("The RPC server is unavailable. 0x800706ba (WIN32: 1722 RPC_S_SERVER_UNAVAILABLE)")
  k = stores~ring~next; r = link~ask("ENROLL" t k c2x(s[1]) s[2] s[3]); link~close
  if r == .nil then shell~perr("The RPC server is unavailable. 0x800706ba (WIN32: 1722 RPC_S_SERVER_UNAVAILABLE)")
  parse value r~lastItem with . yes rest
  if yes <> "OK" then do
    stores~ring~given = k - 1
    select
      when rest = "TEMPLATE" then shell~perr("CertEnroll::CX509Enrollment::Enroll: The requested certificate template is not supported by this CA. 0x80094800 (-2146875392 CERTSRV_E_UNSUPPORTED_CERT_TYPE)")
      when rest = "DENIED" then shell~perr("CertEnroll::CX509Enrollment::Enroll: The permissions on the certificate template do not allow the current user to enroll for this type of certificate. 0x80094012 (-2146877422 CERTSRV_E_TEMPLATE_DENIED)")
      otherwise shell~perr("CertEnroll::CX509Enrollment::Enroll: The certificate authority denied the request:" rest)
    end
  end
  c = .AdCertificate~new(x2c(rest)); c~key = k; ignore = stores~put("CurrentUser", "My", c)
  o = .PsObj~new("enrollment"); o~set("Status", "Issued"); o~set("Certificate", self~shape(c, "CurrentUser", "My")); return .array~of(o)

/* asks a time stamp server; the certificates behind it come with the answer */
::class AdStampAsker
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-31"
::attribute url get
::method init; expose client url; use strict arg client, url
::method stamp
  expose client url
  use strict arg value
  parse var url scheme "://" host "/" .; parse var host host ":" port; if port = "" then port = 80
  if \scheme~caselessEquals("http") then return .nil
  if host~verify("0123456789.") > 0 then do; if host~pos(".") = 0 then host = host"."client~dnsName; ip = client~net~lookup(host); if ip~isA(.String) then return .nil; host = ip[1]; end
  s = client~net~open(host, port); if s~isA(.String) then return .nil
  a = s~ask("STAMP" c2x(value)); s~close; if a == .nil then return .nil
  parse value a~lastItem with . yes counter certs; if yes <> "OK" then return .nil
  list = .array~new; do h over certs~makeArray(" "); list~append(.AdCertificate~new(x2c(h))); end
  return .array~of(x2c(counter), list)

/* --------------------------------------------------------- the authority */
::class CageCaRole public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-31"
::constant PORT 49670                        /* behind the endpoint mapper in Windows; here one port of its own */
::constant TEMPLATES "CodeSigning"
::attribute root get
::attribute name get
::attribute issued get
::method init
  expose client ring root stamper name issued offered may
  use strict arg client, ring, computer
  parse value client~dnsName with flat "."; name = flat"-"computer"-CA"; issued = .array~new; offered = .directory~new; may = .directory~new
  may["codesigning"] = .directory~new; may["codesigning"]["DA"] = "Domain Admins"
  dc = "DC=" || client~dnsName~changestr(".", ",DC="); now = client~time; day = 86400
  root = ring~know(.AdCertificate~make(.AdCertificate~nameOf("CN="name","dc), "CA", ring~next, .nil, self~number("root"), now, now + 5 * 365 * day)); root~key = ring~given
  stamper = .AdCertificate~make(.AdCertificate~nameOf("CN="computer "Time Stamp,"dc), "TIME", ring~next, root, self~number("time"), now, now + 5 * 365 * day)
::method number private; expose name; use strict arg what; return .DirectoryCanonical~hash(name":"what)~left(32)~overlay("6", 1)
::method answerLine
  expose client ring root stamper issued offered may
  use strict arg service, line, address
  parse var line verb rest
  if service = "TIME" then do
    if verb <> "STAMP" then return .array~of("END NO")
    return .array~of("END OK" c2x(.AdAuthenticode~counter(x2c(rest), stamper, client~time)) c2x(stamper~der) c2x(root~der))
  end
  if verb <> "ENROLL" then return .array~of("END NO WHAT")
  parse var rest template k ids seal when; ids = x2c(ids)
  if .DirectoryCanonical~hash(client~machineKey":"c2x(ids)":"when) \== seal then return .array~of("END NO TICKET")
  t = template~lower; if \offered~hasIndex(t) then return .array~of("END NO TEMPLATE")
  ok = .false; do i = 1 to ids~words; if may[t]~hasIndex(ids~word(i)) then ok = .true; end
  if \ok then return .array~of("END NO DENIED")
  dn = self~dnOf(ids~word(1)); if dn = "" then return .array~of("END NO the directory does not answer")
  now = client~time; c = .AdCertificate~make(.AdCertificate~nameOf(dn), "CODE", k, root, self~number("cert" issued~items + 1), now, min(now + 365 * 86400, root~until), offered[t])
  issued~append(ring~know(c)); return .array~of("END OK" c2x(c~der))
/* the name of a person, from the directory */
::method dnOf private
  expose client
  use strict arg id
  parse value client~machineTicket with yes t; if yes <> "OK" then return ""
  a = client~askPolicy("NAME" c2x(t) id); if a == .nil then return ""
  parse value a~lastItem with . ok hex; if ok <> "OK" then return ""
  return x2c(hex)
::method offers; expose offered; return offered
/* who may enroll: "" or why not */
::method allow
  expose client may
  use strict arg template, who, on
  if \may~hasIndex(template~lower) then return "there is no template" template "here; modelled:" self~TEMPLATES
  id = client~local~idOf(who); if id = "" then return "the directory does not know" who
  if on then may[template~lower][id] = who; else may[template~lower]~remove(id)
  return ""
::method string
  expose name issued offered may
  t = "authority" name "offers:" offered~allItems~sort~makeString("L", " ")
  do k over may~allIndexes~sort; t = t "|" k "may be asked for by" may[k]~allItems~sort~makeString("L", ", "); end
  return t || "0a"x || self~list
::method list
  expose issued
  if issued~items = 0 then return "nothing was issued yet"
  t = ""; do i = 1 to issued~items; c = issued[i]; t = t || "0a"x || i~right(3) c~thumbprint c~template "until" .AdClock~shown(c~until) c~subjectName; end
  return t~substr(2)

::class AdCaCmdlets public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-31"
::method init
  expose role client table
  use strict arg role, client
  table = .directory~new; table["get-catemplate"] = ""; table["add-catemplate"] = "name force!"; table["remove-catemplate"] = "name force!"
::method cmdlets; expose table; return table
::method natives; return "certtmpl"
::method display; return .nil
::method text; return .nil
::method runNative
  expose role client
  use strict arg shell, exe, words
  u = "certtmpl (virtual): TEMPLATE enroll|refuse GROUP-OR-PERSON"
  if words~items <> 3 then shell~perr(u); if wordpos(words[2]~lower, "enroll refuse") = 0 then shell~perr(u)
  if client~local~rules <> "" then shell~perr("Access is denied.")
  r = role~allow(words[1], words[3], words[2]~lower = "enroll"); if r <> "" then shell~perr("certtmpl (virtual):" r); shell~exitOf(0)
  return .array~of(words[1] || ":" words[3] word("may|may no longer", 1 + (words[2]~lower <> "enroll"))~translate(" ", "|") "enroll")
::method run
  expose role client
  use strict arg shell, name, b
  o = role~offers; out = .array~new
  if name = "get-catemplate" then do; do k over o~allIndexes~sort; x = .PsObj~new("custom"); x~set("Name", o[k]); out~append(x); end; return out; end
  if client~local~rules <> "" then shell~perr("CCertAdmin: Access is denied. 0x80070005 (WIN32: 5 ERROR_ACCESS_DENIED)")
  n = shell~p(b, "name", 1); if n == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Name."); n = shell~str(n)
  full = ""; do t over role~TEMPLATES~makeArray(" "); if t~caselessEquals(n) then full = t; end
  if full = "" then shell~nm("the certificate template" n "(modelled:" role~TEMPLATES || ")")
  if name = "add-catemplate" then do; if o~hasIndex(n~lower) then shell~perr("The template" n "is already on this CA."); o[n~lower] = full; end
  else do; if \o~hasIndex(n~lower) then shell~perr("The template" n "is not on this CA."); o~remove(n~lower); end
  return out

/* Two doors in the shell of Fable's machines (asked for in REQ-00017457): who
   judges a script under AllSigned, and a drive that belongs to a module. When
   her shell has them, nothing is done here. Until then they are put into the
   class when this file is loaded; no file of hers is changed. */
::class AdShellDoors public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-31"
::attribute judges class
::method judge class
  use strict arg pc, stores
  if pc~hasMethod("SIGNATURES=") then do; pc~signatures = stores; return; end
  self~open; self~judges[pc] = stores
::method open class private
  expose done
  if var("done") then return
  done = .true; self~judges = .identityTable~new; s = .PsShell
  if s~method("RUNSCRIPT") \== .nil then do
    s~define("AD_RUNSCRIPT", s~method("RUNSCRIPT")); s~define("AD_POLICYNOW", s~method("POLICYNOW"))
    s~define("POLICYNOW", self~instanceMethodOf("policyNow")); s~define("RUNSCRIPT", self~instanceMethodOf("runScript")); s~define("AD_PASSED", self~instanceMethodOf("ad_passed")); s~define("AD_PASS", self~instanceMethodOf("ad_pass"))
  end
  do c over .array~of("GET_CHILDITEM", "GET_ITEM", "TEST_PATH", "REMOVE_ITEM")
    s~define("AD_"c, s~method("CMD_"c)); s~define("CMD_"c, self~instanceMethodOf("cmd_"c))
  end
  s~define("AD_CMDLETS", s~method("CMDLETS")); s~define("CMDLETS", self~instanceMethodOf("cmdlets"))
::method instanceMethodOf class private; use strict arg name; return .AdShellMethods~method(name)

/* what stands in the place of her methods; each calls the old one */
::class AdShellMethods
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-31"
::method policyNow
  if self~ad_passed then do; self~ad_pass(.false); return "RemoteSigned"; end        /* this one script was judged */
  return self~ad_policyNow
::method ad_passed; expose adPassed; if \var("adPassed") then adPassed = .false; return adPassed
::method ad_pass; expose adPassed; use strict arg adPassed
::method runScript
  use strict arg name, full, n, rawArgs, input, dot = .false
  if self~policyNow == "AllSigned" then do
    j = .AdShellDoors~judges[self~pc]
    if j \== .nil then do; why = j~refuses(self, name, full, n["data"]); if why \== "" then self~perr(why); self~ad_pass(.true); end
  end
  return self~ad_runScript(name, full, n, rawArgs, input, dot)
::method cmdlets
  t = self~ad_cmdlets; if t["get-childitem"]~wordpos("codesigningcert!") = 0 then t["get-childitem"] = t["get-childitem"] "codesigningcert!"
  return t
::method cmd_get_childItem; use strict arg b; if adDriveOf(self, b) \== .nil then return adDriveOf(self, b)~driveCmd(self, "get-childitem", b); return self~ad_get_childItem(b)
::method cmd_get_item; use strict arg b; if adDriveOf(self, b) \== .nil then return adDriveOf(self, b)~driveCmd(self, "get-item", b); return self~ad_get_item(b)
::method cmd_test_path; use strict arg b; if adDriveOf(self, b) \== .nil then return adDriveOf(self, b)~driveCmd(self, "test-path", b); return self~ad_test_path(b)
::method cmd_remove_item; use strict arg b; if adDriveOf(self, b) \== .nil then return adDriveOf(self, b)~driveCmd(self, "remove-item", b); return self~ad_remove_item(b)
::routine adDriveOf
  use strict arg shell, b
  p = shell~p(b, "path", 1); pipe = b["input"]
  if p == .nil, pipe \== .nil then if pipe~items > 0 then if psKind(pipe[1]) == "obj" then if pipe[1]~type = "certificate" then do; p = pipe[1]~get("PSPath"); if p = "" then return .nil; end
  if p == .nil then return .nil
  if psKind(p) == "obj" then do; if p~type <> "certificate" then return .nil; b["named"]["path"] = p~get("PSPath"); p = p~get("PSPath"); end
  if psKind(p) \== "str" then return .nil
  parse var p drive ":"; if drive~length < 2 then return .nil
  do m over shell~modules; if m~hasMethod("DRIVES") then if m~drives~wordpos(drive~lower) > 0 then return m; end
  return .nil
