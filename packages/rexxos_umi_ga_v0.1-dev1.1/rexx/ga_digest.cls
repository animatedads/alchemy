/* ga_digest.cls -- rexxos_umi_ga: SHA-256 through the estate's crypto package on the Foreign Runtime, with the
   provider evidence checked on every digest.  Architecture: Tom Dyer.  Claude (Opus 5.5), 15 Dec 2026.
   The native ooRexx crypto classes are the estate's degraded mode (OpenSSL withdrawn), not a fallback for tests:
   if the evidence names any provider other than foreign.openssl.crypto, the digest raises an error. */

::class GaDigest public
::method module_version class
  return "0.1-dev1.1"
::method module_lastChanged class
  return "2026-12-15"

::method init
  expose broker
  installed = .CryptoForeignRuntimeInstaller~install
  broker = installed["broker"]

/* a string's digest */
::method bytes
  expose broker
  use strict arg data
  h = .SHA256~new(data)
  d = h~digest
  self~require(h)
  h~close
  return d

/* a file's digest, streamed in 1 MiB pieces (promotes to the resident OpenSSL stream past 64 KiB) */
::method file
  use strict arg path
  s = .stream~new(path)
  if s~open("read") \== "READY:" then raise syntax 93.900 array("cannot read" path)
  h = .SHA256~new
  left = s~chars
  do while left > 0
    n = min(left, 1048576)
    h~update(s~charin(, n))
    left = left - n
  end
  ignore = s~close
  d = h~digest
  self~require(h)
  h~close
  return d

::method require private
  expose broker
  use strict arg h
  if h~streamProviderId == "foreign.openssl.crypto" then return
  ev = broker~lastEvidence
  if ev \== .nil then
    if ev~providerId == "foreign.openssl.crypto" & ev~outcomeCode == "COMPLETED" then return
  provider = "none"
  if ev \== .nil then provider = ev~providerId "("ev~outcomeCode")"
  raise syntax 93.900 array("SHA-256 did not run on the Foreign Runtime: provider" provider)

::requires "CryptoForeignRuntimeProvider.cls"
