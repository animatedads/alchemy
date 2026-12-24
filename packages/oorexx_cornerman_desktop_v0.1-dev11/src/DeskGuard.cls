/* DeskGuard.cls -- Cornerman desktop: what is read before a message leaves for an agent (CD05).
 * Full Nelson (ChatGPT's SLAM, unchanged) looks for sensitive data on this computer. Two things it does not do are
 * done here beside it: it knows no API keys, and it gives no answer for text that is not plain ASCII.
 * It is a warning to a person. It is not proof that a text is safe, and it never says so.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::requires "FullNelson.cls"
::class DeskGuard public
::constant module_version "0.1-dev11"
::constant module_lastChanged "2026-12-24"
::method init
  expose nelson words
  nelson = .FullNelson~new
  words = .stringTable~new
  do l over .resources["WORDS"]
    parse var l k "=" v
    words[k~strip] = v~strip
  end
/* answers a directory: STOP (.true: ask the person), FOUND (an array of words), LIMIT ("" or what was not checked) */
::method check unguarded
  expose nelson words
  use strict arg text
  r = .directory~new
  r["FOUND"] = .array~new; r["LIMIT"] = ""
  parse value self~plain(text) with changed plain
  a = nelson~inspect(plain)
  f = a~findings
  do k over f~allIndexes~sort
    if f[k] = 0 then iterate
    w = words[k]
    if w == .nil then w = k~translate(" ", "_")~lower
    if \r["FOUND"]~hasItem(w) then r["FOUND"]~append(w)
  end
  if self~keyShaped(plain) then if \r["FOUND"]~hasItem("an access key") then r["FOUND"]~append("an access key")
  if a~evidenceStatus == "COVERAGE_GAP" then r["LIMIT"] = "Part of this could not be checked."
  else if changed * 5 > plain~length then r["LIMIT"] = "Most of this is not in Latin letters, which the check cannot read."
  r["STOP"] = r["FOUND"]~items > 0 | r["LIMIT"] \== ""
  return r
/* how many characters were changed, a blank, the text in ASCII: the usual quotes and dashes as themselves, anything else x */
::method plain private unguarded
  use strict arg t
  do pair over .array~of("e28098 27", "e28099 27", "e2809c 22", "e2809d 22", "e28093 2d", "e28094 2d", "e280a6 2e", "c2a0 20", "c2a3 4c")
    parse var pair from to
    t = t~changeStr(from~x2c, to~x2c)
  end
  n = 0; out = .mutableBuffer~new(, t~length + 1)
  high = xrange("80"x, "ff"x)
  p = 1
  do forever
    q = t~verify(high, "M", p)
    if q = 0 then leave
    out~append(t~substr(p, q - p))
    b = t~substr(q, 1)
    if b >>= "c0"x | b << "80"x then do; out~append("x"); n = n + 1; end
    p = q + 1
  end
  out~append(t~substr(p))
  s = out~string~translate(" ", xrange("00"x, "08"x) || "0b0c"x || xrange("0e"x, "1f"x) || "7f"x)
  return n s
::method keyShaped private unguarded
  use strict arg t
  tail = xrange("A", "Z") || xrange("a", "z") || xrange("0", "9") || "-_"
  do k over .array~of("sk-", "ghp_", "gho_", "github_pat_", "glpat-", "xoxb-", "xoxp-", "AKIA", "AIza", "hf_")
    p = 0
    do forever
      p = t~pos(k, p + 1)
      if p = 0 then leave
      if p > 1 then if tail~pos(t~substr(p - 1, 1)) > 0 then iterate
      e = t~verify(tail, "N", p)
      if e = 0 then e = t~length + 1
      if e - p >= 20 | (k == "AKIA" & e - p = 20) then return .true
    end
  end
  return .false
::resource WORDS
EMAIL=an email address
UK_POSTCODE=a postcode
POSTCODE=a postcode
PHONE=a phone number
NINO=a National Insurance number
SSN=a social security number
NHS=an NHS number
IBAN=a bank account number
UK_BANK_PAIR=a bank account number
AU_BANK_PAIR=a bank account number
GOVID=an identity number
PATIENT_ID=a patient number
MEDICAL_CONTEXT=health details
GENETIC_CONTEXT=genetic details
FINANCIAL_CONTEXT=financial details
EMPLOYMENT_CONTEXT=employment details
LEGAL_CONTEXT=legal details
LOCATION_CONTEXT=where someone is
CREDENTIAL_CONTEXT=something about a password or key
::END
