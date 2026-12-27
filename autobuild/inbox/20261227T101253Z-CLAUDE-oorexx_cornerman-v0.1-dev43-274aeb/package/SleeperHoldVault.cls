/* SleeperHoldVault.cls -- the BYOK key vault for the Sleeper Hold service
 *
 *  Architecture: Tom Dyer (bring your own key: the user registers an API key
 *                for each provider; the product never sells model time)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-05
 *
 *  A user registers provider keys on the product's web page, never through
 *  an MCP tool, so no model ever sees or handles a key. The vault keeps each
 *  key encrypted at rest:
 *
 *    encrypt-then-MAC with the estate's crypto.cls
 *      cipher   ChaCha20 (RFC 8439), a fresh 96-bit nonce per key
 *      MAC      HMAC-SHA-512 over tenant | provider | nonce | ciphertext,
 *               so a row copied to another tenant or provider fails its MAC
 *      keys     the encryption and MAC keys are derived from one 256-bit
 *               master key by HMAC-SHA-512 with distinct labels; the master
 *               key lives in a file outside the database (mode 600)
 *      nonces   from /dev/urandom (crypto.cls has no random source)
 *
 *  reveal() is the only way a key comes out, and only the opinion sender
 *  calls it, to put the key in one request header. Results never carry it.
 *  Each key has a per-call cap and a daily cap in USD.
 *
 *  dev41: a link to the customer's own account at a provider (CornermanLinked.cls)
 *  is kept in vault_link in the same way: its tokens enciphered and MACed, its
 *  state, times and caps in clear.  Where a link is, it pays, and not the key.
 */

::requires "crypto.cls"
::requires "RexxSqlBackend.cls"
::requires "CornermanFs.cls"

::class ShKeyVault public
::constant module_version "0.1-dev41"
::constant module_lastChanged "2026-12-25"

::method init
  expose session encKey macKey
  use strict arg dbPath, masterHex
  masterHex = masterHex~strip~lower
  if masterHex~length <> 64 | masterHex~verify("0123456789abcdef") > 0 then raise syntax 88.900 array("vault master key must be 64 hex digits (256 bits)")
  encKey = .HMACSHA512~digest(masterHex, "sleeperhold-vault-encrypt")~left(64)
  macKey = .HMACSHA512~digest(masterHex, "sleeperhold-vault-mac")
  session = .RexxSqlSqliteSession~open(dbPath)
  r = session~execute("CREATE TABLE IF NOT EXISTS vault_key (tenant TEXT, provider TEXT, nonce TEXT, cipher TEXT, tag TEXT, per_call_cap TEXT, daily_cap TEXT, created TEXT, PRIMARY KEY (tenant, provider))")
  if r~status = "ERROR" then raise syntax 88.900 array("vault DDL failed:" r~message)
  r = session~execute("CREATE TABLE IF NOT EXISTS vault_link (tenant TEXT, provider TEXT, state TEXT, profile TEXT, connection TEXT, nonce TEXT, cipher TEXT, tag TEXT, access_until TEXT, refresh_until TEXT, per_call_cap TEXT, daily_cap TEXT, made TEXT, trouble TEXT, PRIMARY KEY (tenant, provider))")
  if r~status = "ERROR" then raise syntax 88.900 array("vault DDL failed:" r~message)

::method close
  expose session
  if session \== .nil then session~close
  session = .nil
  return .true

/* 32 random bytes as hex, for a new master key */
::method newMasterHex class
  return .ShKeyVault~randomHex(32)

::method randomHex class
  use strict arg bytes
  return self~randomBytes(bytes)~c2x~lower

/* dev17 (ES07): Cornerman's one source of random bytes. The estate has no
   shared CSPRNG class, so this reads /dev/urandom (no shell), and every
   token, id, nonce, handle and key Cornerman makes comes from here. */
::method randomBytes class
  use strict arg bytes
  s = .stream~new("/dev/urandom")
  s~open("read")
  b = s~charIn(, bytes)
  s~close
  if b~length <> bytes then raise syntax 98.948 array("CSPRNG_UNAVAILABLE could not read" bytes "bytes from /dev/urandom")
  return b

/* The master key from its file: 64 hex digits on the first line. */
::method masterFromFile class
  use strict arg file
  if \.File~new(file)~exists then raise syntax 88.900 array("no vault master key file:" file)
  return .stream~new(file)~lineIn~strip

::method writeMasterFile class
  use strict arg file
  hex = .ShKeyVault~newMasterHex
  s = .stream~new(file)
  s~open("write replace")
  s~lineOut(hex)
  s~close
  fsOk = .CmFs~setMode(file, "600")
  return hex

::method tagFor private
  expose macKey
  use strict arg tenant, provider, nonce, cipherHex
  return .HMACSHA512~digest(macKey, tenant || "|" || provider || "|" || nonce || "|" || cipherHex)

::method exec private
  expose session
  use strict arg sql, values = (.array~new)
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v))
  end
  r = session~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("vault:" r~message)
  return r

::method store
  expose encKey
  use strict arg tenant, provider, apiKey, perCallCap = "1.00", dailyCap = "10.00"
  if apiKey~strip = "" then raise syntax 88.900 array("empty API key")
  nonce = .ShKeyVault~randomHex(12)
  cipherHex = .ChaCha20~crypt(apiKey, encKey, nonce)~c2x~lower
  tag = self~tagFor(tenant, provider~lower, nonce, cipherHex)
  self~exec("INSERT OR REPLACE INTO vault_key (tenant, provider, nonce, cipher, tag, per_call_cap, daily_cap, created) VALUES (?,?,?,?,?,?,?,?)", -
    .array~of(tenant, provider~lower, nonce, cipherHex, tag, perCallCap, dailyCap, .DateTime~new~utcIsoDate))
  return .true

::method setCaps
  use strict arg tenant, provider, perCallCap, dailyCap
  self~exec("UPDATE vault_key SET per_call_cap = ?, daily_cap = ? WHERE tenant = ? AND provider = ?", .array~of(perCallCap, dailyCap, tenant, provider~lower))
  return .true

::method remove
  use strict arg tenant, provider
  self~exec("DELETE FROM vault_key WHERE tenant = ? AND provider = ?", .array~of(tenant, provider~lower))
  return .true

/* What can pay for a tenant, with the caps that hold: a link where there is one, else the key.  Never a secret. */
::method providers
  use strict arg tenant
  links = .directory~new
  do row over self~exec("SELECT provider, per_call_cap, daily_cap, made FROM vault_link WHERE tenant = ? AND state <> 'NONE'", .array~of(tenant))~rows
    d = .directory~new
    d~PROVIDER = row["PROVIDER"]
    d~PER_CALL_CAP = row["PER_CALL_CAP"]
    d~DAILY_CAP = row["DAILY_CAP"]
    d~CREATED = row["MADE"]
    links[d~PROVIDER] = d
  end
  all = .directory~new
  do p over self~keyProviders(tenant)
    all[p~PROVIDER] = p
  end
  do id over links~allIndexes
    all[id] = links[id]
  end
  out = .array~new
  do id over all~allIndexes~sort
    out~append(all[id])
  end
  return out

/* Providers with a stored key, with its caps: never the key. */
::method keyProviders
  use strict arg tenant
  out = .array~new
  r = self~exec("SELECT provider, per_call_cap, daily_cap, created FROM vault_key WHERE tenant = ? ORDER BY provider", .array~of(tenant))
  do row over r~rows
    d = .directory~new
    d~PROVIDER = row["PROVIDER"]
    d~PER_CALL_CAP = row["PER_CALL_CAP"]
    d~DAILY_CAP = row["DAILY_CAP"]
    d~CREATED = row["CREATED"]
    out~append(d)
  end
  return out

::method caps
  use strict arg tenant, provider
  do p over self~providers(tenant)
    if p~PROVIDER = provider~lower then return p
  end
  return .nil

/* ---- dev41: links ---------------------------------------------------- */
::method linkRow
  /* STATE PROFILE CONNECTION ACCESS_UNTIL REFRESH_UNTIL PER_CALL_CAP DAILY_CAP MADE TROUBLE, or .nil */
  use strict arg tenant, provider
  r = self~exec("SELECT * FROM vault_link WHERE tenant = ? AND provider = ?", .array~of(tenant, provider~lower))
  if r~rowCount = 0 then return .nil
  row = r~rows[1]
  d = .directory~new
  do n over .array~of("STATE", "PROFILE", "CONNECTION", "ACCESS_UNTIL", "REFRESH_UNTIL", "PER_CALL_CAP", "DAILY_CAP", "MADE", "TROUBLE")
    d[n] = row[n]
  end
  return d

::method linkProfile
  /* keeps the first profile; answers the one that is kept */
  use strict arg tenant, provider, profile
  self~exec("INSERT OR IGNORE INTO vault_link (tenant, provider, state, profile, connection, nonce, cipher, tag, access_until, refresh_until, per_call_cap, daily_cap, made, trouble) VALUES (?,?,'NONE',?,'','','','','0','0','0','0','0','')", .array~of(tenant, provider~lower, profile))
  return self~linkRow(tenant, provider)~PROFILE

::method linkStore
  use strict arg tenant, provider, connection, access, refresh, accessUntil, refreshUntil, perCallCap, dailyCap, made
  s = self~linkSeal(tenant, provider, connection, access, refresh)
  self~exec("UPDATE vault_link SET state = 'LINKED', connection = ?, nonce = ?, cipher = ?, tag = ?, access_until = ?, refresh_until = ?, per_call_cap = ?, daily_cap = ?, made = ?, trouble = '' WHERE tenant = ? AND provider = ?", -
    .array~of(connection, s[1], s[2], s[3], accessUntil, refreshUntil, perCallCap, dailyCap, made, tenant, provider~lower))
  return .true

::method linkRenew
  /* the new pair in place of the one that was used */
  use strict arg tenant, provider, access, refresh, accessUntil, refreshUntil
  s = self~linkSeal(tenant, provider, self~linkRow(tenant, provider)~CONNECTION, access, refresh)
  self~exec("UPDATE vault_link SET state = 'LINKED', nonce = ?, cipher = ?, tag = ?, access_until = ?, refresh_until = ?, trouble = '' WHERE tenant = ? AND provider = ? AND state = 'RENEWING'", -
    .array~of(s[1], s[2], s[3], accessUntil, refreshUntil, tenant, provider~lower))
  return .true

::method linkState
  use strict arg tenant, provider, state, trouble
  self~exec("UPDATE vault_link SET state = ?, trouble = ? WHERE tenant = ? AND provider = ?", .array~of(state, trouble, tenant, provider~lower))
  return .true

::method linkStale
  /* the access token is not good any more: renew before the next call */
  use strict arg tenant, provider
  self~exec("UPDATE vault_link SET access_until = '0' WHERE tenant = ? AND provider = ?", .array~of(tenant, provider~lower))
  return .true

::method linkEnd
  /* no link any more; only the profile stays, for the next one */
  use strict arg tenant, provider
  self~exec("UPDATE vault_link SET state = 'NONE', connection = '', nonce = '', cipher = '', tag = '', access_until = '0', refresh_until = '0', trouble = '' WHERE tenant = ? AND provider = ?", .array~of(tenant, provider~lower))
  return .true

::method linkSecrets
  /* ACCESS and REFRESH after the MAC verifies, or .nil */
  expose encKey
  use strict arg tenant, provider
  r = self~exec("SELECT connection, nonce, cipher, tag FROM vault_link WHERE tenant = ? AND provider = ?", .array~of(tenant, provider~lower))
  if r~rowCount = 0 then return .nil
  row = r~rows[1]
  if row["CIPHER"] == "" then return .nil
  if \self~linkSound(tenant, provider~lower, row) then return .nil
  parse value .ChaCha20~crypt(row["CIPHER"]~x2c, encKey, row["NONCE"]) with access "0a"x refresh
  d = .directory~new
  d~ACCESS = access
  d~REFRESH = refresh
  return d

::method linkSeal private
  expose encKey
  use strict arg tenant, provider, connection, access, refresh
  nonce = .ShKeyVault~randomHex(12)
  cipherHex = .ChaCha20~crypt(access || "0a"x || refresh, encKey, nonce)~c2x~lower
  return .array~of(nonce, cipherHex, self~tagFor(tenant, "link:" || provider~lower || ":" || connection, nonce, cipherHex))

::method linkSound private
  expose macKey
  use strict arg tenant, provider, row
  return .HMACSHA512~verify(macKey, tenant || "|link:" || provider || ":" || row["CONNECTION"] || "|" || row["NONCE"] || "|" || row["CIPHER"], row["TAG"])

/* The key, after its MAC verifies; .nil when absent or tampered. */
::method reveal
  expose encKey
  use strict arg tenant, provider
  r = self~exec("SELECT nonce, cipher, tag FROM vault_key WHERE tenant = ? AND provider = ?", .array~of(tenant, provider~lower))
  if r~rowCount = 0 then return .nil
  row = r~rows[1]
  if \.HMACSHA512~verify(self~macKeyHex, tenant || "|" || provider~lower || "|" || row["NONCE"] || "|" || row["CIPHER"], row["TAG"]) then return .nil
  return .ChaCha20~crypt(row["CIPHER"]~x2c, encKey, row["NONCE"])

/* For the restore drill (dev2): how many rows fail their MAC. Nothing is
   decrypted and no key is returned.                                     */
::method verifyAll
  r = self~exec("SELECT tenant, provider, nonce, cipher, tag FROM vault_key")
  bad = 0
  do row over r~rows
    if \.HMACSHA512~verify(self~macKeyHex, row["TENANT"] || "|" || row["PROVIDER"] || "|" || row["NONCE"] || "|" || row["CIPHER"], row["TAG"]) then bad = bad + 1
  end
  n = r~rowCount
  r = self~exec("SELECT tenant, provider, connection, nonce, cipher, tag FROM vault_link WHERE cipher <> ''")
  do row over r~rows
    if \self~linkSound(row["TENANT"], row["PROVIDER"], row) then bad = bad + 1
  end
  out = .directory~new
  out~ROWS = n + r~rowCount
  out~BAD = bad
  return out

/* ---- dev3: moving a tenant into its zone ---------------------------
   The tenant's keys are revealed here and stored again in a separate
   vault file under the transfer key (Tom provisions it, the same on both
   nodes of a move); nothing is printed or logged.                      */
::method exportTenant
  use strict arg tenant, file, transferHex
  out = .ShKeyVault~new(file, transferHex)
  n = 0
  do p over self~keyProviders(tenant)
    key = self~reveal(tenant, p~PROVIDER)
    if key == .nil then do
      out~close
      raise syntax 88.900 array("vault: a key for this tenant fails its MAC; not exported")
    end
    out~store(tenant, p~PROVIDER, key, p~PER_CALL_CAP, p~DAILY_CAP)
    n = n + 1
  end
  if \self~copyLinks(out, tenant) then do
    out~close
    raise syntax 88.900 array("vault: a link of this tenant fails its MAC; not exported")
  end
  out~checkpoint
  out~close
  return n

/* Keys from a transfer vault into this one; -1 when any row fails its MAC
   under the transfer key (nothing is imported then).                    */
::method importFrom
  use strict arg file, transferHex
  src = .ShKeyVault~new(file, transferHex)
  check = src~verifyAll
  if check~BAD > 0 then do
    src~close
    return -1
  end
  n = 0
  r = src~rowsAll
  do row over r
    key = src~reveal(row["TENANT"], row["PROVIDER"])
    self~store(row["TENANT"], row["PROVIDER"], key, row["PER_CALL_CAP"], row["DAILY_CAP"])
    n = n + 1
  end
  x = src~copyLinks(self)
  src~close
  return n

::method copyLinks
  /* dev41 (LB20): links go along, each sealed again under the other vault's key.  .false when one fails its MAC.
     A renewal token that has left does not: on the other node that link has ended */
  use strict arg other, only = ""
  do row over self~exec("SELECT tenant, provider, state, made FROM vault_link ORDER BY tenant, provider")~rows
    if only \== "" & row["TENANT"] \== only then iterate
    l = self~linkRow(row["TENANT"], row["PROVIDER"])
    x = other~linkProfile(row["TENANT"], row["PROVIDER"], l~PROFILE)
    if l~STATE == "NONE" then iterate
    s = self~linkSecrets(row["TENANT"], row["PROVIDER"])
    if s == .nil then return .false
    other~linkStore(row["TENANT"], row["PROVIDER"], l~CONNECTION, s~ACCESS, s~REFRESH, l~ACCESS_UNTIL, l~REFRESH_UNTIL, l~PER_CALL_CAP, l~DAILY_CAP, l~MADE)
    if l~STATE == "RENEWING" then other~linkState(row["TENANT"], row["PROVIDER"], "ENDED", "RENEWAL_LOST")
    else other~linkState(row["TENANT"], row["PROVIDER"], l~STATE, l~TROUBLE)
  end
  return .true

::method rowsAll
  return self~exec("SELECT tenant, provider, per_call_cap, daily_cap FROM vault_key ORDER BY tenant, provider")~rows

::method purgeTenant
  use strict arg tenant
  self~exec("DELETE FROM vault_key WHERE tenant = ?", .array~of(tenant))
  self~exec("DELETE FROM vault_link WHERE tenant = ?", .array~of(tenant))
  self~checkpoint
  return .true

::method checkpoint
  /* deleted rows leave bytes in free pages and the WAL until this */
  expose session
  session~execute("VACUUM")
  session~execute("PRAGMA wal_checkpoint(TRUNCATE)")
  return .true

::method macKeyHex private
  expose macKey
  return macKey
