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
 */

::requires "crypto.cls"
::requires "RexxSqlBackend.cls"

::class ShKeyVault public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-05"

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
  s = .stream~new("/dev/urandom")
  s~open("read")
  b = s~charIn(, bytes)
  s~close
  if b~length <> bytes then raise syntax 88.900 array("could not read" bytes "bytes from /dev/urandom")
  return b~c2x~lower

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
  address system "chmod 600" '"'file'"'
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

/* Providers registered for a tenant, with caps: never the key. */
::method providers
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
  out = .directory~new
  out~ROWS = r~rowCount
  out~BAD = bad
  return out

::method macKeyHex private
  expose macKey
  return macKey
