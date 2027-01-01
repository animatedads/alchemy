/* TlsOpen.cls - reads a recorded TLS connection with the keys its own client handed over.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026, lane cornerman-proxy.

   The proxy never ends a TLS connection. A browser that wants its HTTPS pages searchable
   sends the lines OpenSSL gives for its own connection (the NSS key log form), and this
   class opens the records the proxy kept. No key, no text.
     .TlsTranscript~hello(clientBytes)       client random in hex, or ""
     .TlsTranscript~new(client, server, keys)
        keys: directory "LABEL" -> secret in hex, for this client random
        ok, reason, client, server          the bytes inside, both ways
   TLS 1.3 (AES-GCM, ChaCha20-Poly1305) with key update; TLS 1.2 with the same AEADs.
   Every record is authenticated: a changed byte or a wrong key gives no text.
   Crypto is OpenSSL over the Foreign Runtime.                                          */

::class TlsNative public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
/* one library for the process, loaded when it is first asked for */
::method library class
  expose library
  if \var("LIBRARY") then do
    file = .context~package~name
    dir = file~left(file~lastPos("/") - 1)
    library = .foreign~load(dir~left(dir~lastPos("/")) || "bridge/tls_open.bridge.json")
  end
  return library
::method hmac class unguarded
  use strict arg hash, key, data
  size = 32
  if hash == "SHA384" then size = 48
  out = .foreign~buffer(64)
  n = .foreign~buffer(8)
  p = self~library~q_mac(.nil, "HMAC", .nil, hash, .nil, key, key~length, data, data~length, out, 64, n)
  got = out~bytes~left(size)
  out~close
  n~close
  if p == .nil then raise syntax 88.900 array("OpenSSL HMAC failed")
  return got
::method random class unguarded
  use strict arg count
  out = .foreign~buffer(count)
  rc = self~library~rand_bytes(out, count)
  got = out~bytes~left(count)
  out~close
  if rc \= 1 then raise syntax 88.900 array("OpenSSL gave no random bytes")
  return got
::method sha256 class unguarded
  use strict arg data
  out = .foreign~buffer(32)
  dummy = self~library~sha256(data, data~length, out)
  got = out~bytes~left(32)
  out~close
  return got~c2x~lower

/* one direction under one key at a time */
::class TlsOpener
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose lib ctx out size
  use strict arg cipherName
  lib = .TlsNative~library
  ctx = lib~ctx_new
  if ctx == .nil then raise syntax 88.900 array("EVP_CIPHER_CTX_new failed")
  select
    when cipherName == "AES128" then cipher = lib~aes_128_gcm
    when cipherName == "AES256" then cipher = lib~aes_256_gcm
    otherwise cipher = lib~chacha20_poly1305
  end
  if lib~open_cipher(ctx, cipher, .nil, .nil, .nil) \= 1 then raise syntax 88.900 array("the cipher cannot be used:" cipherName)
  cipher~close
  out = .foreign~buffer(18432)
  size = .foreign~buffer(8)
/* the text, or .nil when it is not genuine */
::method open
  expose lib ctx out size
  use strict arg key, nonce, aad, sealed
  n = sealed~length - 16
  if n < 0 | n > 18400 then return .nil
  if lib~open_key(ctx, .nil, .nil, key, nonce) \= 1 then return .nil
  if lib~open_aad(ctx, .nil, size, aad, aad~length) \= 1 then return .nil
  plain = ""
  if n > 0 then do
    if lib~open_data(ctx, out, size, sealed~left(n), n) \= 1 then return .nil
    plain = out~bytes~left(n)
  end
  /* EVP_CTRL_AEAD_SET_TAG */
  if lib~set_tag(ctx, 17, 16, sealed~right(16)) \= 1 then return .nil
  if lib~open_final(ctx, out, size) \= 1 then return .nil
  return plain
::method close
  expose lib ctx out size
  if ctx == .nil then return
  ctx~close
  ctx = .nil
  out~close
  size~close
::method uninit
  self~close

::class TlsTranscript public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute ok get
::attribute reason get
::attribute client get
::attribute server get
::attribute version get
::attribute cipher get

::method hello class unguarded
  /* record 22, handshake 1, version, then the random */
  use strict arg bytes
  if bytes~length < 43 then return ""
  if bytes~left(1) \== "16"x | bytes~substr(6, 1) \== "01"x then return ""
  return bytes~substr(12, 32)~c2x~lower

::method init
  expose ok reason client server version cipher
  use strict arg clientBytes, serverBytes, keys
  ok = .false
  reason = ""
  client = ""
  server = ""
  version = ""
  cipher = ""
  signal on syntax name broken
  first = .TlsTranscript~hello(clientBytes)
  if first == "" then return self~no("not a TLS connection")
  there = self~records(serverBytes)
  hello = self~serverHello(there)
  if hello == .nil then return self~no("no answer to the TLS hello was kept")
  version = hello["version"]
  suite = hello["suite"]
  select
    when wordpos(suite, "1301 C02B C02F 009C 009E") > 0 then parse value "AES128 16 SHA256" with cipher keyLength hash
    when wordpos(suite, "1302 C02C C030 009D 009F") > 0 then parse value "AES256 32 SHA384" with cipher keyLength hash
    when wordpos(suite, "1303 CCA8 CCA9 CCAA") > 0 then parse value "CHACHA 32 SHA256" with cipher keyLength hash
    otherwise return self~no("cipher suite" suite "is not read")
  end
  here = self~records(clientBytes)
  if version == "1.3" then do
    do wanted over .array~of("CLIENT_HANDSHAKE_TRAFFIC_SECRET", "SERVER_HANDSHAKE_TRAFFIC_SECRET", "CLIENT_TRAFFIC_SECRET_0", "SERVER_TRAFFIC_SECRET_0")
      if \keys~hasIndex(wanted) then return self~no("key line missing:" wanted)
    end
    client = self~read13(here, keys["CLIENT_HANDSHAKE_TRAFFIC_SECRET"]~x2c, keys["CLIENT_TRAFFIC_SECRET_0"]~x2c, hash, keyLength)
    if client == .nil then return self~no("the keys do not open what the client sent")
    server = self~read13(there, keys["SERVER_HANDSHAKE_TRAFFIC_SECRET"]~x2c, keys["SERVER_TRAFFIC_SECRET_0"]~x2c, hash, keyLength)
    if server == .nil then return self~no("the keys do not open what the server sent")
  end
  else do
    if \keys~hasIndex("CLIENT_RANDOM") then return self~no("key line missing: CLIENT_RANDOM")
    fixed = 4
    if cipher == "CHACHA" then fixed = 12
    block = self~prf(keys["CLIENT_RANDOM"]~x2c, "key expansion" || hello["random"] || first~x2c, hash, 2 * (keyLength + fixed))
    client = self~read12(here, block~left(keyLength), block~substr(2 * keyLength + 1, fixed))
    if client == .nil then return self~no("the keys do not open what the client sent")
    server = self~read12(there, block~substr(keyLength + 1, keyLength), block~substr(2 * keyLength + fixed + 1, fixed))
    if server == .nil then return self~no("the keys do not open what the server sent")
  end
  ok = .true
  return
  broken:
  ok = .false
  client = ""
  server = ""
  reason = "the connection could not be read:" condition("O")~message
  return

::method no private
  expose ok reason client server
  use strict arg why
  ok = .false
  client = ""
  server = ""
  reason = why
  return 0

/* array of (type, header, body); a last record that is cut short is left out */
::method records private
  use strict arg bytes
  all = .array~new
  at = 1
  total = bytes~length
  do while at + 4 <= total
    size = bytes~substr(at + 3, 2)~c2d
    if at + 4 + size > total then leave
    all~append(.array~of(bytes~substr(at, 1)~c2d, bytes~substr(at, 5), bytes~substr(at + 5, size)))
    at = at + 5 + size
  end
  return all

::method serverHello private
  use strict arg all
  stream = .MutableBuffer~new
  do r over all
    if r[1] = 20 then iterate
    if r[1] \= 22 then leave
    stream~append(r[3])
    if stream~length > 65536 then leave
  end
  text = stream~string
  at = 1
  do while at + 3 <= text~length
    size = text~substr(at + 1, 3)~c2d
    if at + 3 + size > text~length then leave
    if text~substr(at, 1) == "02"x then do
      m = text~substr(at + 4, size)
      random = m~substr(3, 32)
      /* a hello retry request has this fixed random (RFC 8446, 4.1.3); the real answer follows */
      if random~c2x \== "CF21AD74E59A6111BE1D8C021E65B891C2A211167ABB8C5E079E09E2C8A8339C" then do
        d = .directory~new
        d["random"] = random
        p = 36 + m~substr(35, 1)~c2d
        d["suite"] = m~substr(p, 2)~c2x
        d["version"] = "1.2"
        p = p + 5
        do while p + 3 <= m~length
          n = m~substr(p + 2, 2)~c2d
          if m~substr(p, 2) == "002B"x then if m~substr(p + 4, 2) == "0304"x then d["version"] = "1.3"
          p = p + 4 + n
        end
        return d
      end
    end
    at = at + 4 + size
  end
  return .nil

::method expand private unguarded
  /* HKDF-Expand-Label with an empty context; one block is enough for all that TLS asks here */
  use strict arg hash, secret, label, size
  full = "tls13" label
  return .TlsNative~hmac(hash, secret, d2c(size, 2) || d2c(full~length, 1) || full || "0001"x)~left(size)

::method nonce private unguarded
  use strict arg iv, sequence
  return iv~bitXor("00000000"x || d2c(sequence, 8))

::method read13 private
  expose cipher
  use strict arg all, handshake, application, hash, keyLength
  size = 32
  if hash == "SHA384" then size = 48
  opener = .TlsOpener~new(cipher)
  out = .MutableBuffer~new
  secret = handshake
  phase = 1
  key = self~expand(hash, secret, "key", keyLength)
  iv = self~expand(hash, secret, "iv", 12)
  sequence = 0
  messages = ""
  do r over all
    if r[1] \= 23 then iterate
    inner = opener~open(key, self~nonce(iv, sequence), r[2], r[3])
    if inner == .nil then do
      opener~close
      return .nil
    end
    sequence = sequence + 1
    inner = inner~strip("T", "00"x)
    if inner == "" then iterate
    kind = inner~right(1)~c2d
    body = inner~left(inner~length - 1)
    if kind = 23 then do
      out~append(body)
      iterate
    end
    if kind \= 22 then iterate
    messages = messages || body
    do while messages~length >= 4
      n = messages~substr(2, 3)~c2d
      if messages~length < 4 + n then leave
      type = messages~left(1)~c2d
      messages = messages~substr(5 + n)
      next = ""
      if type = 20 & phase = 1 then do
        phase = 2
        next = application
      end
      else if type = 24 & phase = 2 then next = self~expand(hash, secret, "traffic upd", size)
      if next \== "" then do
        secret = next
        key = self~expand(hash, secret, "key", keyLength)
        iv = self~expand(hash, secret, "iv", 12)
        sequence = 0
      end
    end
  end
  opener~close
  return out~string

::method prf private
  use strict arg secret, seed, hash, wanted
  out = ""
  a = seed
  do while out~length < wanted
    a = .TlsNative~hmac(hash, secret, a)
    out = out || .TlsNative~hmac(hash, secret, a || seed)
  end
  return out~left(wanted)

::method read12 private
  expose cipher
  use strict arg all, key, fixed
  opener = .TlsOpener~new(cipher)
  out = .MutableBuffer~new
  sealed = .false
  sequence = 0
  do r over all
    if r[1] = 20 then do
      sealed = .true
      sequence = 0
      iterate
    end
    if \sealed then iterate
    body = r[3]
    if cipher == "CHACHA" then nonce = self~nonce(fixed, sequence)
    else do
      nonce = fixed || body~left(8)
      body = body~substr(9)
    end
    plain = opener~open(key, nonce, d2c(sequence, 8) || r[2]~left(3) || d2c(max(0, body~length - 16), 2), body)
    if plain == .nil then do
      opener~close
      return .nil
    end
    sequence = sequence + 1
    if r[1] = 23 then out~append(plain)
  end
  opener~close
  return out~string
::requires "foreign.cls"
