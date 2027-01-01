/* AdPki.cls - certificates and signatures as they are outside: X.509 in DER
   (RFC 5280), RSA with SHA-256 (PKCS #1 v1.5), and the Authenticode block of a
   PowerShell script (PKCS #7 SignedData). OpenSSL reads what is written here.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026. RSA and SHA-256
   are those of oorexx_crypto, through the Foreign Runtime (AdCrypto.cls).
   The private keys come from data/labkeys.txt, in turn: a lab has to be the
   same each time it is built. They are no secret, and good for a lab only. */
::requires "crypto.cls"
::requires "AdCrypto.cls"
::requires "AdSchema.cls"
::options digits 20

/* ------------------------------------------------------------------- DER */
::class AdDer public
::constant module_version "0.1-dev46"
::constant module_lastChanged "2026-12-31"
::method tlv class
  use strict arg tag, body
  n = body~length
  if n < 128 then return tag || d2c(n) || body
  l = d2c(n); return tag || d2c(128 + l~length) || l || body
::method seq class; use arg text = ""; t = ""; do i = 1 to arg(); t = t || arg(i); end; return self~tlv("30"x, t)
::method set class; use strict arg body; return self~tlv("31"x, body)
/* in a SET OF the elements stand in the order of their bytes */
::method setOf class; use strict arg list; return self~tlv("31"x, list~sort~makeString("L", ""))
::method int class                          /* from bytes, highest first, not negative */
  use strict arg bytes
  bytes = bytes~strip("L", "00"x); if bytes == "" then bytes = "00"x
  if bytes~left(1)~c2d > 127 then bytes = "00"x || bytes
  return self~tlv("02"x, bytes)
::method octets class; use strict arg s; return self~tlv("04"x, s)
::method bits class; use strict arg s, unused = 0; return self~tlv("03"x, d2c(unused) || s)
::method null class; return "0500"x
::method true class; return "0101FF"x
::method oid class
  use strict arg text
  a = text~makeArray("."); t = d2c(a[1] * 40 + a[2])
  do i = 3 to a~items
    n = a[i]; b = d2c(n // 128); n = n % 128
    do while n > 0; b = d2c(128 + n // 128) || b; n = n % 128; end
    t = t || b
  end
  return self~tlv("06"x, t)
::method time class
  use strict arg seconds
  parse value .AdClock~generalized(seconds) with g "."
  if g~left(4) < 2050 then return self~tlv("17"x, g~substr(3) || "Z")
  return self~tlv("18"x, g || "Z")
::method context class; use strict arg n, body, built = .true; base = 128; if built then base = 160; return self~tlv(d2c(base + n), body)
/* one element at a place: a Directory with tag, body, raw, next */
::method read class
  use strict arg s, at = 1
  d = .directory~new; d["tag"] = s~substr(at, 1)~c2x; n = s~substr(at + 1, 1)~c2d; from = at + 2
  if n > 127 then do; k = n - 128; if k = 0 | k > 4 then raise syntax 93.900 array("DER: a length that is not allowed"); n = s~substr(from, k)~c2d; from = from + k; end
  if from + n - 1 > s~length then raise syntax 93.900 array("DER: the data end too early")
  d["body"] = s~substr(from, n); d["next"] = from + n; d["raw"] = s~substr(at, from + n - at)
  return d
::method parts class
  use strict arg body
  out = .array~new; at = 1
  do while at <= body~length; d = self~read(body, at); out~append(d); at = d["next"]; end
  return out
::method seconds class
  use strict arg d
  t = d["body"]~strip("T", "Z"); if d["tag"] = "17" then do; if t~left(2) < 50 then t = "20"t; else t = "19"t; end
  return (date("B", t~left(8), "S") - 719162) * 86400 + t~substr(9, 2) * 3600 + t~substr(11, 2) * 60 + t~substr(13, 2)

/* -------------------------------------------------------------- the crypto */
::class AdPki public
::constant module_version "0.1-dev46"
::constant module_lastChanged "2026-12-31"
::constant RSA "1.2.840.113549.1.1.1"
::constant RSASHA256 "1.2.840.113549.1.1.11"
::constant SHA256 "2.16.840.1.101.3.4.2.1"
::constant CODESIGNING "1.3.6.1.5.5.7.3.3"
::constant TIMESTAMPING "1.3.6.1.5.5.7.3.8"
/* key number k of the lab: Array of modulus and private exponent, as bytes */
::method key class
  expose keys
  use strict arg k
  if \var("keys") then do
    here = .context~package~name; f = .stream~new(here~left(here~lastPos("/")) || "../data/labkeys.txt"); keys = .array~new
    do l over f~arrayIn; if l~left(1) <> "#", l <> "" then keys~append(l); end; f~close
  end
  if k > keys~items then raise syntax 93.900 array("virtual AD: this lab has" keys~items "keys for certificates, and all are given out")
  parse value keys[k] with n d; return .array~of(x2c(n), x2c(d))
::method hash class; use strict arg s; ignore = .AdCrypto~install; return x2c(.CryptoHash~hashString(s, "SHA256"))
/* EMSA-PKCS1-v1_5 of a SHA-256 */
::method padded class
  use strict arg hash, size
  t = .AdDer~seq(.AdDer~seq(.AdDer~oid(self~SHA256), .AdDer~null), .AdDer~octets(hash))
  return "0001"x || copies("FF"x, size - t~length - 3) || "00"x || t
::method sign class
  use strict arg data, k
  numeric digits 1300
  ignore = .AdCrypto~install; key = self~key(k); size = key[1]~length
  s = .RSA~sign(self~padded(self~hash(data), size)~c2d, key[2]~c2d, key[1]~c2d)
  return d2x(s, size * 2)~x2c
::method good class
  use strict arg data, signature, modulus
  numeric digits 1300
  if signature~length <> modulus~length then return .false
  ignore = .AdCrypto~install; m = .RSA~verify(signature~c2d, 65537, modulus~c2d)
  return d2x(m, modulus~length * 2)~x2c == self~padded(self~hash(data), modulus~length)
/* SHA-1: Windows names a certificate by it, and nothing is trusted for it */
::method sha1 class
  use strict arg s
  numeric digits 22
  m = 4294967296; h = .array~of(1732584193, 4023233417, 2562383102, 271733878, 3285377520)
  t = s || "80"x; t = t || copies("00"x, (120 - t~length // 64) // 64) || d2c(s~length * 8, 8)
  do at = 1 to t~length by 64
    w = .array~new(80); do i = 1 to 16; w[i] = t~substr(at + 4 * i - 4, 4); end
    do i = 17 to 80
      x = w[i-3]~bitXor(w[i-8])~bitXor(w[i-14])~bitXor(w[i-16])~c2d; w[i] = d2c((x * 2) // m + x % 2147483648, 4)
    end
    a = h[1]; b = d2c(h[2], 4); c = d2c(h[3], 4); d = d2c(h[4], 4); e = h[5]
    do i = 1 to 80
      select
        when i <= 20 then do; f = b~bitAnd(c)~bitOr(b~bitXor("FFFFFFFF"x)~bitAnd(d)); k = 1518500249; end
        when i <= 40 then do; f = b~bitXor(c)~bitXor(d); k = 1859775393; end
        when i <= 60 then do; f = b~bitAnd(c)~bitOr(b~bitAnd(d))~bitOr(c~bitAnd(d)); k = 2400959708; end
        otherwise do; f = b~bitXor(c)~bitXor(d); k = 3395469782; end
      end
      n = ((a * 32) // m + a % 134217728 + f~c2d + e + k + w[i]~c2d) // m
      e = d~c2d; d = c; x = b~c2d; c = d2c((x * 1073741824) // m + x % 4, 4); b = d2c(a, 4); a = n
    end
    h[1] = (h[1] + a) // m; h[2] = (h[2] + b~c2d) // m; h[3] = (h[3] + c~c2d) // m; h[4] = (h[4] + d~c2d) // m; h[5] = (h[5] + e) // m
  end
  r = ""; do x over h; r = r || d2x(x, 8); end
  return r

/* ------------------------------------------------------------- certificates */
::class AdCertificate public
::constant module_version "0.1-dev46"
::constant module_lastChanged "2026-12-31"
::constant TYPES "2.5.4.3 CN 0.9.2342.19200300.100.1.25 DC 2.5.4.11 OU 2.5.4.10 O 2.5.4.6 C"
::attribute der get
::attribute key                              /* the number of its private key in this lab, or "" : then only the certificate is here */
::attribute serial get                       /* hex */
::attribute issuer get                       /* the name in DER */
::attribute subject get
::attribute from get
::attribute until get
::attribute modulus get
::attribute authority get
::attribute uses get                         /* the extended key usages, OIDs */
::attribute template get
::attribute tbs get
::attribute signature get
/* CN=ann,OU=Finance,DC=shop,DC=example -> the name in DER: root first */
::method nameOf class
  use strict arg dn
  t = ""
  do r over .LdapDn~parse(dn)~value~rdns
    type = r~avas[1]~attributeType~upper; value = r~avas[1]~value; at = self~TYPES~wordPos(type)
    if at = 0 then raise syntax 93.900 array("a certificate cannot carry the name part" type)
    tag = "0C"x; if type = "DC" then tag = "16"x
    t = .AdDer~set(.AdDer~seq(.AdDer~oid(self~TYPES~word(at - 1)), .AdDer~tlv(tag, value))) || t
  end
  return .AdDer~seq(t)
/* and back, as Windows shows it: CN=ann, OU=Finance, DC=shop, DC=example */
::method shownName class
  use strict arg name
  t = ""
  do r over .AdDer~parts(.AdDer~read(name)["body"])
    p = .AdDer~parts(.AdDer~parts(r["body"])[1]["body"]); type = "?"
    do i = 1 to self~TYPES~words by 2; if .AdDer~oid(self~TYPES~word(i)) == p[1]["raw"] then type = self~TYPES~word(i + 1); end
    t = type"="p[2]["body"] || ", " || t
  end
  return t~strip("T", " ")~strip("T", ",")
/* a new one. by: the certificate of the authority (.nil: signed by itself);
   kind: CA, CODE or TIME */
::method make class
  use strict arg subject, kind, k, by, serial, from, until, template = ""
  der = .AdDer; pki = .AdPki; ext = ""
  mine = x2c(pki~sha1(pki~key(k)[1])); his = mine; issuer = subject; signer = k
  if by \== .nil then do; his = x2c(pki~sha1(by~modulus)); issuer = by~subject; signer = by~key; end
  if kind = "CA" then do
    ext = ext || der~seq(der~oid("2.5.29.19"), der~true, der~octets(der~seq(der~true)))
    ext = ext || der~seq(der~oid("2.5.29.15"), der~true, der~octets(der~bits("86"x, 1)))
  end
  else do
    ext = ext || der~seq(der~oid("2.5.29.15"), der~true, der~octets(der~bits("80"x, 7)))
    use = pki~CODESIGNING; if kind = "TIME" then use = pki~TIMESTAMPING
    if kind = "TIME" then ext = ext || der~seq(der~oid("2.5.29.37"), der~true, der~octets(der~seq(der~oid(use))))
    else ext = ext || der~seq(der~oid("2.5.29.37"), der~octets(der~seq(der~oid(use))))
  end
  if template <> "" then do; t = ""; do i = 1 to template~length; t = t || "00"x || template~substr(i, 1); end; ext = ext || der~seq(der~oid("1.3.6.1.4.1.311.20.2"), der~octets(der~tlv("1E"x, t))); end
  ext = ext || der~seq(der~oid("2.5.29.14"), der~octets(der~octets(mine))) || der~seq(der~oid("2.5.29.35"), der~octets(der~seq(der~context(0, his, .false))))
  how = der~seq(der~oid(pki~RSASHA256), der~null)
  open = der~seq(der~seq(der~oid(pki~RSA), der~null), der~bits(der~seq(der~int(pki~key(k)[1]), der~int("010001"x))))
  tbs = der~seq(der~context(0, der~int("02"x)), der~int(x2c(serial)), how, issuer, der~seq(der~time(from), der~time(until)), subject, open, der~context(3, der~seq(ext)))
  c = self~new(der~seq(tbs, how, der~bits(pki~sign(tbs, signer)))); c~key = k
  return c
::method init
  expose der key serial issuer subject from until modulus authority uses template tbs signature
  use strict arg der
  key = ""; authority = .false; uses = ""; template = ""
  p = .AdDer~parts(.AdDer~read(der)["body"]); tbs = p[1]["raw"]; signature = p[3]["body"]~substr(2)
  t = .AdDer~parts(p[1]["body"]); serial = t[2]["body"]~c2x~strip("L", "0"); if serial~length // 2 = 1 then serial = "0"serial
  issuer = t[4]["raw"]; v = .AdDer~parts(t[5]["body"]); from = .AdDer~seconds(v[1]); until = .AdDer~seconds(v[2]); subject = t[6]["raw"]
  modulus = .AdDer~parts(.AdDer~read(.AdDer~parts(t[7]["body"])[2]["body"]~substr(2))["body"])[1]["body"]~strip("L", "00"x)
  do i = 8 to t~items
    if t[i]["tag"] <> "A3" then iterate
    do e over .AdDer~parts(.AdDer~read(t[i]["body"])["body"])
      x = .AdDer~parts(e["body"]); oid = x[1]["raw"]; inside = .AdDer~read(x~lastItem["body"])
      if oid == .AdDer~oid("2.5.29.19") then do; b = .AdDer~parts(inside["body"]); if b~items > 0 then authority = b[1]["raw"] == "0101FF"x; end
      if oid == .AdDer~oid("2.5.29.37") then do u over .AdDer~parts(inside["body"])
        do known over .array~of(.AdPki~CODESIGNING, .AdPki~TIMESTAMPING); if .AdDer~oid(known) == u["raw"] then uses = (uses known)~strip; end
      end
      if oid == .AdDer~oid("1.3.6.1.4.1.311.20.2") then template = inside["body"]~changeStr("00"x, "")
    end
  end
::method thumbprint
  expose der thumb
  if \var("thumb") then thumb = .AdPki~sha1(der)
  return thumb
::method subjectName; expose subject; return .AdCertificate~shownName(subject)
::method issuerName; expose issuer; return .AdCertificate~shownName(issuer)
::method selfSigned; expose issuer subject; return issuer == subject
::method isFrom
  expose tbs signature issuer
  use strict arg by
  if by~subject \== issuer | \by~authority & \self~selfSigned then return .false
  return .AdPki~good(tbs, signature, by~modulus)
::method validAt; expose from until; use strict arg t; return t >= from & t <= until
/* the certificate alone, as another machine gets it */
::method bare; expose der; return self~class~new(der)

/* ------------------------------------------- the signature block of a script */
::class AdAuthenticode public
::constant module_version "0.1-dev46"
::constant module_lastChanged "2026-12-31"
::constant BEGIN "# SIG # Begin signature block"
::constant END "# SIG # End signature block"
::constant DATA "1.3.6.1.4.1.311.2.1.4"
/* what is signed is the text in UTF-16, without the block and its line end */
::method wide class
  use strict arg s
  if s~left(3) == "EFBBBF"x then s = s~substr(4)
  b = .mutableBuffer~new; i = 1
  do while i <= s~length
    c = s~subChar(i)~c2d
    select
      when c < 128 then do; b~append(d2c(c), "00"x); i = i + 1; iterate; end
      when c >= 240 then do; u = (c - 240) * 262144 + s~substr(i + 1, 1)~c2d // 64 * 4096 + s~substr(i + 2, 1)~c2d // 64 * 64 + s~substr(i + 3, 1)~c2d // 64; i = i + 4; end
      when c >= 224 then do; u = (c - 224) * 4096 + s~substr(i + 1, 1)~c2d // 64 * 64 + s~substr(i + 2, 1)~c2d // 64; i = i + 3; end
      when c >= 192 then do; u = (c - 192) * 64 + s~substr(i + 1, 1)~c2d // 64; i = i + 2; end
      otherwise do; u = c; i = i + 1; end
    end
    if u > 65535 then do; u = u - 65536; b~append(d2c(55296 + u % 1024, 2)~reverse, d2c(56320 + u // 1024, 2)~reverse); end
    else b~append(d2c(u, 2)~reverse)
  end
  return b~string
/* Array of the text before the block, and the PKCS #7 in it or "" */
::method split class
  use strict arg data
  at = data~pos(self~BEGIN); if at = 0 then return .array~of(data, "")
  text = data~left(at - 1); if text~right(2) == "0d0a"x then text = text~left(text~length - 2); else if text~right(1) == "0a"x then text = text~left(text~length - 1)
  parse value data~substr(at + self~BEGIN~length) with block (.AdAuthenticode~END) .
  t = ""; do l over block~changeStr("0d"x, "")~makeArray("0a"x); t = t || l~strip~strip("L", "#")~strip; end
  return .array~of(text, t~decodeBase64)
/* the script, signed. time: .nil, or an object that signs the time (stamp) */
::method sign class
  use strict arg data, cert, chain, time = .nil
  der = .AdDer; pki = .AdPki; text = self~split(data)[1]; sha = der~seq(der~oid(pki~SHA256), der~null)
  /* SpcIndirectDataContent; the GUID is that of the PowerShell provider for signatures */
  sip = der~seq(der~oid("1.3.6.1.4.1.311.2.1.30"), der~seq(der~int("010000"x), der~octets("1FCC3B60594BB84E B7245CD7E9D5BB65"x), der~int("00"x), der~int("00"x), der~int("00"x), der~int("00"x), der~int("00"x)))
  content = der~seq(sip, der~seq(sha, der~octets(pki~hash(self~wide(text)))))
  inside = der~read(content)["body"]
  signed = .array~of(self~attr("1.2.840.113549.1.9.3", der~oid(self~DATA)), self~attr("1.2.840.113549.1.9.4", der~octets(pki~hash(inside))))
  value = pki~sign(der~setOf(signed), cert~key); all = cert~der; have = .array~of(cert~thumbprint)
  extra = ""
  if time \== .nil then do
    s = time~stamp(value); if s == .nil then return ""
    extra = der~context(1, self~attr("1.2.840.113549.1.9.6", s[1]))
    do c over s[2]; if \have~hasItem(c~thumbprint) then do; have~append(c~thumbprint); all = all || c~der; end; end
  end
  do c over chain; if \have~hasItem(c~thumbprint) then do; have~append(c~thumbprint); all = all || c~der; end; end
  signer = self~signer(cert, signed, value, extra)
  p7 = der~seq(der~oid("1.2.840.113549.1.7.2"), der~context(0, der~seq(der~int("01"x), der~set(sha), der~seq(der~oid(self~DATA), der~context(0, content)), der~context(0, all), der~set(signer))))
  b = p7~encodeBase64; crlf = "0d0a"x; out = text || crlf || self~BEGIN || crlf
  do i = 1 to b~length by 64; out = out || "# " || b~substr(i, min(64, b~length - i + 1)) || crlf; end
  return out || self~END || crlf
::method attr class; use strict arg oid, value; return .AdDer~seq(.AdDer~oid(oid), .AdDer~set(value))
::method signer class
  use strict arg cert, signed, value, extra
  der = .AdDer; pki = .AdPki
  return der~seq(der~int("01"x), der~seq(cert~issuer, der~int(x2c(cert~serial))), der~seq(der~oid(pki~SHA256), der~null), der~context(0, signed~sort~makeString("L", "")), der~seq(der~oid(pki~RSA), der~null), der~octets(value) || extra)
/* PKCS #9 countersignature: who says when this signature was there */
::method counter class
  use strict arg value, cert, now
  der = .AdDer; signed = .array~of(self~attr("1.2.840.113549.1.9.3", der~oid("1.2.840.113549.1.7.1")), self~attr("1.2.840.113549.1.9.5", der~time(now)), self~attr("1.2.840.113549.1.9.4", der~octets(.AdPki~hash(value))))
  return self~signer(cert, signed, .AdPki~sign(der~setOf(signed), cert~key), "")
/* What a file says about itself, with nobody's trust in it: a Directory with
   state "NONE", "BROKEN", "CHANGED" or "SIGNED", cert, certs, and when (the time
   of a time stamp whose arithmetic is right) and stamper, or .nil */
::method look class
  use strict arg data
  d = .directory~new; d["state"] = "NONE"; d["cert"] = .nil; d["certs"] = .array~new; d["when"] = .nil; d["stamper"] = .nil
  s = self~split(data); if data~pos(self~BEGIN) = 0 then return d
  d["state"] = "BROKEN"
  signal on syntax name broken
  der = .AdDer; p = der~parts(der~read(der~parts(der~read(s[2])["body"])[2]["body"])["body"])
  content = der~read(der~parts(p[3]["body"])[2]["body"])["body"]
  do c over der~parts(p[4]["body"]); d["certs"]~append(.AdCertificate~new(c["raw"])); end
  i = der~parts(der~parts(p[5]["body"])[1]["body"])
  cert = self~whose(i[2], d["certs"]); if cert == .nil then return d
  d["cert"] = cert; signed = i[4]["body"]; value = i[6]["body"]
  if self~valueIn(signed, "1.2.840.113549.1.9.4") \== .AdPki~hash(content) then return d
  if \.AdPki~good(der~set(signed), value, cert~modulus) then return d
  told = der~parts(der~parts(der~read(s[2])["body"])[1]["raw"])      /* touched, so that a cut file ends here and not later */
  digest = der~parts(der~parts(content)[2]["body"])[2]["body"]
  parse value data~substr(data~pos(self~BEGIN)) with (.AdAuthenticode~END) behind      /* nothing may stand behind the block */
  if digest \== .AdPki~hash(self~wide(s[1])) | behind~verify("0d0a20"x) > 0 then do; d["state"] = "CHANGED"; return d; end
  d["state"] = "SIGNED"
  if i~items > 6 then do
    a = der~parts(der~parts(i[7]["body"])[1]["body"]); c = der~parts(der~parts(a[2]["body"])[1]["body"])
    who = self~whose(c[2], d["certs"])
    if who \== .nil then if self~valueIn(c[4]["body"], "1.2.840.113549.1.9.4") == .AdPki~hash(value) then if .AdPki~good(der~set(c[4]["body"]), c[6]["body"], who~modulus) then do
      do x over der~parts(c[4]["body"]); y = der~parts(x["body"]); if y[1]["raw"] == der~oid("1.2.840.113549.1.9.5") then d["when"] = der~seconds(der~read(y[2]["body"])); end
      d["stamper"] = who
    end
  end
  return d
broken: d["state"] = "BROKEN"; return d
::method whose class
  use strict arg id, certs
  p = .AdDer~parts(id["body"])
  do c over certs; if c~issuer == p[1]["raw"], .AdDer~int(x2c(c~serial)) == p[2]["raw"] then return c; end
  return .nil
::method valueIn class
  use strict arg signed, oid
  do x over .AdDer~parts(signed); y = .AdDer~parts(x["body"]); if y[1]["raw"] == .AdDer~oid(oid) then return .AdDer~read(y[2]["body"])["body"]; end
  return ""
::requires "src/LdapDn.cls"
