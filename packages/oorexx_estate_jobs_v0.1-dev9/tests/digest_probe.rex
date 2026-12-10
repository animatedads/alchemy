#!/usr/bin/env rexx
/* digest_probe.rex - run by tests/stage3.rex under the namespace: the
 * SHA-256 of a file through EstateCrypto (Storage Fabric byte source into
 * Crypto's streaming OpenSSL digest), with this process's peak resident
 * memory before and after.
 *
 * Prints: DIGEST <hex> <hwmBeforeKB> <hwmAfterKB>
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  9 Dec 2026.
 */
parse arg root file .
config = .EstateConfig~new(root)
ignore = .EstateCrypto~install(config)
before = hwm()
d = .EstateCrypto~sha256File(file)
say "DIGEST" d before hwm()
exit 0

/* VmHWM: the peak resident set of this process, in kB. Read by grep:
   /proc files report a size of 0, so lines() and chars() see nothing */
hwm: procedure
  out = .array~new
  address system "grep VmHWM: /proc/" || SysQueryProcess("PID") || "/status" with output using (out)
  if out~items = 0 then return -1
  return word(out[1], 2)

::requires "EstateCrypto.cls"
