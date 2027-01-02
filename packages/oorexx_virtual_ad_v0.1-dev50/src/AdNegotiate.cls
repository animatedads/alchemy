/* AdNegotiate.cls - the words of a Windows login over the network: who makes
   them, and who reads them. SQL Server and the web server both do.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026.

     KRB name ids when seal    a ticket for this service, sealed with its key
     NTLM name when proof      the service asks a controller
     ANON name                 nobody */
::requires "AdDomain.cls"
::options digits 20

::class AdNegotiate public
::constant module_version "0.1-dev50"
::constant module_lastChanged "2027-01-01"
/* Kerberos when the service has a name in the directory; NTLM when it has none,
   when two accounts have the same name, or on the same machine. Is the name
   there and on the wrong account, then there is no way back to NTLM.
   names: one, or an Array that is tried in its order */
::method token class
  use strict arg client, names, host, ip
  s = client~session; if s == .nil then return "ANON" c2x("-")
  if ip <> client~net~endpoint~ipAddress then do
    parse var host . "." dns; if dns~translate("", "0123456789.") = "" then dns = client~dnsName
    if names~isA(.String) then names = .array~of(names)
    do name over names
      t = client~serviceFor(name, dns)
      if t~isA(.Array) then return "KRB" c2x(s~user) c2x(t[1]) t[3] t[2]
      if t = "HOP" then return "ANON" c2x("-")
      if t <> "NAME" then leave
    end
  end
  t = client~challenge; if t = "" then return "ANON" c2x("-")
  return "NTLM" t
/* the same for a service whose password changes by itself: a ticket may still be
   for the password of before. old: that one, or "-" */
::method either class
  use strict arg client, key, old, token, flat, address
  d = self~who(client, key, token, flat, address); if d~isA(.String), d = "SPN", old <> "-" then d = self~who(client, old, token, flat, address)
  return d
/* the visit is over */
::method gone class
  use strict arg client, d
  if client~log \== .nil, d~hasIndex("seat") then client~log~left(d["name"], d["seat"]); d~remove("seat")
/* Who is it? A directory with name, ids, scheme, when and seal; or a word: SPN
   (the ticket is for another account), UNTRUSTED, ANON, or NO CODE NAME when a
   controller refused the NTLM login. client, key: of the service */
::method who class
  use strict arg client, key, token, flat, address = "-"
  parse var token kind hexName rest
  if \hexName~datatype("X") | hexName = "" then return "UNTRUSTED"
  name = x2c(hexName); dom = ""; bare = name; if name~pos("\") > 0 then parse var name dom "\" bare; else if name~pos("@") > 0 then parse var name bare "@" dom
  if dom~caselessEquals(flat) | dom~caselessEquals(client~dnsName) then dom = ""
  d = .directory~new; d["name"] = name; if dom = "" then d["name"] = flat"\"bare
  d["when"] = ""; d["seal"] = ""
  select
    when kind = "ANON" then return "ANON"
    when kind = "KRB" then do
      parse var rest hex when seal .
      if .DirectoryCanonical~hash(key":"hex":"when) \== seal then return "SPN"
      if abs(client~time - when) > 300 then return "UNTRUSTED"
      d["ids"] = x2c(hex); d["scheme"] = "KERBEROS"; d["when"] = when; d["seal"] = seal
      /* the name is only said; the id in the ticket is proof */
      if dom = "", client~local~idOf(bare) <> d["ids"]~word(1) then return "UNTRUSTED"
    end
    when kind = "NTLM" then do
      parse var rest when proof .
      d["ids"] = client~passThrough(name, when, proof); d["scheme"] = "NTLM"
      if d["ids"]~left(3) = "NO " then do
        if client~log \== .nil then client~log~failed(d["name"], d["ids"]~word(2), 3, "NTLM", address)
        return "NO" d["ids"]~word(2) d["name"]
      end
    end
    otherwise return "UNTRUSTED"
  end
  d["seat"] = ""; if client~log \== .nil then d["seat"] = client~log~came(d["name"], 3, d["scheme"]~changeStr("KERBEROS", "Kerberos"), address)
  return d
