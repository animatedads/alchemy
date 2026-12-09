/* CornermanFiles.cls -- tenant files at rest, format by content, and the
 * one-use transfer tickets that move them
 *
 *  Architecture: Tom Dyer (7 Dec 2026 17:08: files and storage; readings
 *                confirmed 17:12: 16 MiB per upload, 256 MiB per tenant,
 *                files first).
 *  Code:         Claude (Opus 5.5), 2026-12-07
 *  Expectations: tests/files/expected.txt FS01-FS16 (sealed, REQ-00008337)
 *
 *  Files stay in the tenant's folder of the state root (FS11), so they are
 *  snapshotted, moved and purged with the tenant. Each is sealed with
 *  ChaCha20 and HMAC-SHA-512 under keys derived from the vault master key;
 *  the tag binds the file to its tenant and name, so a sealed file copied
 *  to another place does not open there (FS09).
 */

::requires "crypto.cls"

::class ShFileBox public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-07"
::constant MAGIC "CMF1"

::method init
  expose encKey macKey
  use strict arg vaultMasterHex
  encKey = .HMACSHA512~digest(vaultMasterHex, "cornerman-files-encrypt")~left(64)
  macKey = .HMACSHA512~digest(vaultMasterHex, "cornerman-files-mac")

::method write
  /* bytes sealed into file; place names the file's tenant and name */
  expose encKey macKey
  use strict arg file, bytes, place
  nonce = randomHex(12)
  c = .ChaCha20~crypt(bytes, encKey, nonce)
  tag = .HMACSHA512~digest(macKey, place || "|" || nonce || "|" || c~c2x)
  call SysFileDelete file
  s = .stream~new(file)
  s~open("write replace")
  s~charOut(self~MAGIC || nonce || tag || c)
  s~close
  return bytes~length

::method read
  /* the bytes, or .nil when the file is absent, not ours, or tampered */
  expose encKey macKey
  use strict arg file, place
  if \.File~new(file)~exists then return .nil
  s = .stream~new(file)
  s~open("read")
  n = s~chars
  t = ""
  if n > 0 then t = s~charIn(1, n)
  s~close
  if t~left(4) \== self~MAGIC | t~length < 4 + 24 + 128 then return .nil
  nonce = t~substr(5, 24)
  tag = t~substr(29, 128)
  c = t~substr(157)
  if \.HMACSHA512~verify(macKey, place || "|" || nonce || "|" || c~c2x, tag) then return .nil
  return .ChaCha20~crypt(c, encKey, nonce)

/* ---- dev8: a small secret sealed in memory, for a store's column ---- */
::method seal
  expose encKey macKey
  use strict arg bytes, place
  nonce = randomHex(12)
  c = .ChaCha20~crypt(bytes, encKey, nonce)
  tag = .HMACSHA512~digest(macKey, place || "|" || nonce || "|" || c~c2x)
  return self~MAGIC || nonce || tag || c

::method unseal
  expose encKey macKey
  use strict arg t, place
  if t~left(4) \== self~MAGIC | t~length < 4 + 24 + 128 then return .nil
  nonce = t~substr(5, 24)
  tag = t~substr(29, 128)
  c = t~substr(157)
  if \.HMACSHA512~verify(macKey, place || "|" || nonce || "|" || c~c2x, tag) then return .nil
  return .ChaCha20~crypt(c, encKey, nonce)

/* ---- format from the bytes (FS05) ---------------------------------- */
::method sniff class
  /* xlsx, ods, csv, xls (legacy binary) or "" */
  use strict arg bytes
  if bytes~left(8) == "D0CF11E0A1B11AE1"x then return "xls"
  if bytes~left(4) == "504B0304"x then do
    /* an ODS package stores "mimetype" first, uncompressed, with its type */
    if bytes~substr(31, 8) == "mimetype" & bytes~pos("application/vnd.oasis.opendocument.spreadsheet") > 0 & bytes~pos("application/vnd.oasis.opendocument.spreadsheet") < 200 then return "ods"
    if bytes~pos("[Content_Types].xml") > 0 & bytes~pos("xl/") > 0 then return "xlsx"
    return ""
  end
  if bytes = "" then return ""
  if bytes~pos("00"x) > 0 then return ""
  if \.ShFileBox~utf8(bytes) then return ""
  return "csv"

::method utf8 class
  /* well-formed UTF-8: no overlongs, no surrogates, nothing past U+10FFFF */
  use strict arg b
  i = 1
  n = b~length
  do while i <= n
    p = b~verify(xrange("00"x, "7F"x), , i)
    if p = 0 then return .true
    i = p
    c = b~subchar(i)~c2d
    select
      when c >= 194 & c <= 223 then need = 1
      when c >= 224 & c <= 239 then need = 2
      when c >= 240 & c <= 244 then need = 3
      otherwise return .false
    end
    if i + need > n then return .false
    c2 = b~subchar(i + 1)~c2d
    if c2 < 128 | c2 > 191 then return .false
    if c = 224 & c2 < 160 then return .false
    if c = 237 & c2 > 159 then return .false
    if c = 240 & c2 < 144 then return .false
    if c = 244 & c2 > 143 then return .false
    do k = 2 to need
      ck = b~subchar(i + k)~c2d
      if ck < 128 | ck > 191 then return .false
    end
    i = i + need + 1
  end
  return .true

::method label class
  /* a client's file name as a display label: printable, at most 120
     characters, and never used to find or name a file (FS04)            */
  use strict arg text
  out = ""
  do i = 1 to text~length
    ch = text~subchar(i)
    if ch~c2d < 32 | ch~c2d = 127 then iterate
    out = out || ch
  end
  out = out~strip
  if \.ShFileBox~utf8(out) then out = out~translate("?", xrange("80"x, "FF"x))
  return out~left(120)

/* ------------------------------------------------------------------ */
::class ShTransfers public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-07"
/* One-use transfer tickets, held in the process (FS03, FS07, FS08). The
   ticket is 256 random bits; only its SHA-256 is kept.                   */
::method init
  expose tickets clock seconds
  use strict arg clock, seconds = 600
  tickets = .table~new

::method mint
  expose tickets clock seconds
  use strict arg account, tenant, jobId, direction, maxBytes = 0, label = ""
  numeric digits 20
  self~sweep
  if tickets~items >= 4096 then return ""
  t = randomHex(32)
  r = .directory~new
  r~ACCOUNT = account
  r~TENANT = tenant
  r~JOB = jobId
  r~DIRECTION = direction
  r~MAXBYTES = maxBytes
  r~LABEL = label
  r~EXPIRES = clock~now~fullDate + seconds * 1000000
  tickets[.SHA256~new(t)~digest~lower] = r
  return t

::method redeem
  /* the ticket's record, spent; .nil for a ticket unknown, expired, spent
     or of the other direction (the caller says nothing about which)      */
  expose tickets clock
  use strict arg ticket, direction
  numeric digits 20
  if \ticket~isA(.String) then return .nil
  if ticket~length <> 64 | ticket~verify("0123456789abcdef") > 0 then return .nil
  k = .SHA256~new(ticket)~digest~lower
  r = tickets[k]
  if r == .nil then return .nil
  if r~DIRECTION \== direction then return .nil
  tickets~remove(k)
  if clock~now~fullDate >= r~EXPIRES then return .nil
  return r

::method sweep private
  expose tickets clock
  numeric digits 20
  now = clock~now~fullDate
  do k over tickets~allIndexes
    if tickets[k]~EXPIRES <= now then tickets~remove(k)
  end

::routine randomHex
  use strict arg bytes
  s = .stream~new("/dev/urandom")
  s~open("read")
  b = s~charIn(, bytes)
  s~close
  if b~length <> bytes then raise syntax 98.948 array("CSPRNG unavailable")
  return b~c2x~lower
