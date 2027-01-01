/* test_password.rex - the rules for passwords: age, history, lockout, and
   whose rules hold for whom.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
t = .AdTest~new("password"); base = "DC=corp,DC=example"; day = 86400
clock = .AdClock~new; d = .AdDomain~new("corp.example", "DC1", clock); d~found("Lab-Admin-1"); .local["AD_D"] = d
do n over .array~of("ann", "bob", "tom"); r = d~add("USER", "CN=Users,"base, n, dir("unicodepwd Winter-2026x|useraccountcontrol 512")); end
ann = d~idBySam("ann"); bob = d~idBySam("bob"); tom = d~idBySam("tom"); top = d~top
/* a change by the person */
t~is(swap(ann, "Winter-2026x", "Summer-2027y"), "AGE", "not on the first day"); clock~advance(day)
t~is(swap(ann, "wrong", "Summer-2027y"), "52e", "the old password is wrong"); t~is(d~get(ann, "badCount"), 1, "and that counts")
t~is(swap(ann, "Winter-2026x", "short1A"), "OK", "seven characters are enough"); t~is(swap(ann, "short1A", "Summer-2027y"), "AGE", "again only after a day"); clock~advance(day)
t~is(swap(ann, "short1A", "ab1A"), "WEAK", "too short"); t~is(swap(ann, "short1A", "alllowercase"), "WEAK", "too simple"); t~is(swap(ann, "short1A", "Ann-is-2027"), "WEAK", "the account's name in it")
t~is(swap(ann, "short1A", "short1A"), "HISTORY", "the same again"); t~is(swap(ann, "short1A", "Winter-2026x"), "HISTORY", "an earlier one")
call mod d, top, "REPLACE pwdHistoryLength 2"; t~is(swap(ann, "short1A", "Winter-2026x"), "HISTORY", "two are remembered: this one and the last"); t~is(swap(ann, "short1A", "Third-2027z"), "OK", "a new one"); clock~advance(day)
t~is(swap(ann, "Third-2027z", "Winter-2026x"), "OK", "the first is forgotten"); call mod d, top, "REPLACE pwdHistoryLength 24"; clock~advance(day); t~is(swap(ann, "Winter-2026x", "Third-2027z"), "HISTORY", "and known again when more are remembered")
/* a reset asks neither for age nor history */
t~is(mod(d, ann, "REPLACE unicodePwd Third-2027z"), "", "a reset takes an old one, at once"); t~is(swap(ann, "Third-2027z", "Fourth-2027z"), "AGE", "the person must wait a day")
call mod d, ann, "REPLACE pwdLastSet 0"; t~is(swap(ann, "Third-2027z", "Fourth-2027z"), "OK", "but not when the change is asked for"); t~is(sign(ann, "Fourth-2027z"), "OK", "and signs on")
clock~advance(43 * day); t~is(sign(ann, "Fourth-2027z"), "532", "too old"); t~is(swap(ann, "Fourth-2027z", "Fifth-2027z"), "OK", "one that is too old can be changed")
call mod d, ann, "REPLACE useraccountcontrol 514"; clock~advance(day); t~is(swap(ann, "Fifth-2027z", "Sixth-2027z"), "533", "a disabled account changes nothing"); call mod d, ann, "REPLACE useraccountcontrol 512"
t~is(d~inventory~pos(d~get(ann, "key")) + d~inventory~pos(d~get(ann, "keyHistory")~word(1)), 0, "no key in what a judge reads")
/* without rules */
call mod d, top, "REPLACE pwdProperties 0"; call mod d, top, "REPLACE minPwdAge 0"; call mod d, top, "REPLACE pwdHistoryLength 0"; t~is(swap(ann, "Fifth-2027z", "alllowercase"), "OK", "no complexity"); t~is(swap(ann, "alllowercase", "alllowercase"), "OK", "no age and no history")
call mod d, top, "REPLACE pwdProperties 1"; call mod d, top, "REPLACE minPwdAge -864000000000"; call mod d, top, "REPLACE pwdHistoryLength 24"; d~setKey(bob, "Winter-2026x"); d~setKey(tom, "Winter-2026x")
/* lockout: the window, and for ever */
do 4; call sign bob, "x"; end; clock~advance(1800); call sign bob, "x"; t~is(sign(bob, "Winter-2026x"), "OK", "four, half an hour, one: not locked"); do 5; call sign bob, "x"; end; t~is(sign(bob, "Winter-2026x"), "775", "five: locked"); clock~advance(1800); t~is(sign(bob, "Winter-2026x"), "OK", "for half an hour")
call mod d, top, "REPLACE lockoutDuration 0"; do 5; call sign bob, "x"; end; clock~advance(9 * day); t~is(sign(bob, "Winter-2026x"), "775", "duration 0: until somebody unlocks"); call mod d, bob, "REPLACE lockoutTime 0"; t~is(sign(bob, "Winter-2026x"), "OK", "and he does"); call mod d, top, "REPLACE lockoutDuration -18000000000"
/* whose rules? */
a = pso("Long", "10 14"); b = pso("Short", "20 8"); c = pso("Own", "90 10"); gg = d~add("GROUP", "CN=Users,"base, "GG", dir(""))~value; g2 = d~add("GROUP", "CN=Users,"base, "G2", dir(""))~value
dl = d~add("GROUP", "CN=Users,"base, "DL", dir("grouptype -2147483644"))~value; ds = d~add("GROUP", "CN=Users,"base, "DIST", dir("grouptype 2"))~value; call mod d, dl, "ADD member CN=ann,CN=Users,"base; call mod d, ds, "ADD member CN=ann,CN=Users,"base
t~is(d~psoOf(ann), "", "none yet"); call link a, dl; t~is(d~psoOf(ann), "", "a domain local group does not count"); call link a, ds; t~is(d~psoOf(ann), "", "nor one without security"); call link b, d~idBySam("Domain Users"); t~is(d~psoOf(ann), b, "Domain Users does, without being a member of it")
call mod d, g2, "ADD member CN=ann,CN=Users,"base; call mod d, gg, "ADD member CN=G2,CN=Users,"base; call link a, gg; t~is(d~psoOf(ann) d~psoOf(bob), a b, "the lower number wins, also through a nested global group"); call link c, ann; t~is(d~psoOf(ann), c, "one's own beats all groups")
call mod d, c, "DELETE msDS-PSOAppliesTo CN=ann,CN=Users,"base; t~is(d~psoOf(ann), a, "and is taken off"); call mod d, b, "REPLACE msDS-PasswordSettingsPrecedence 10"; first = b; if a < b then first = a; t~is(d~psoOf(ann), first, "equal numbers: the lower GUID"); call mod d, b, "REPLACE msDS-PasswordSettingsPrecedence 20"
t~is(mod(d, a, "ADD msDS-PSOAppliesTo CN=Users,"base), "AD_PSO_SUBJECT", "not a container"); t~is(d~subjects(a)~items, 3, "three subjects")
t~is(mod(d, ann, "REPLACE unicodePwd Twelve-20271"), "AD_PASSWORD_RESTRICTION", "fourteen characters, also for a reset"); t~is(mod(d, bob, "REPLACE unicodePwd Eight-27"), "", "eight for bob"); t~is(d~psoOf(d~idBySam("Administrator")), b, "the administrator too")
call mod d, a, "REPLACE msDS-MaximumPasswordAge -1728000000000"; d~setKey(ann, "Fourteen-chars-1"); d~setKey(bob, "Eight-27"); clock~advance(3 * day); t~is(sign(ann, "Fourteen-chars-1") sign(bob, "Eight-27"), "532 OK", "two days for ann only"); t~is(mod(d, a, "REPLACE msDS-MaximumPasswordAge -9223372036854775808") || sign(ann, "Fourteen-chars-1"), "OK", "or never")
call mod d, a, "REPLACE msDS-LockoutThreshold 2"; do 2; call sign ann, "x"; call sign bob, "x"; end; t~is(sign(ann, "Fourteen-chars-1") sign(bob, "Eight-27"), "775 OK", "two mistakes lock ann, not bob")
/* values that do not go together */
do w over .array~of("PasswordSettingsPrecedence 0", "MinimumPasswordLength 256", "PasswordHistoryLength 1025", "MinimumPasswordLength x", "MinimumPasswordAge 5", "PasswordComplexityEnabled yes", "LockoutDuration -600000000"); t~is(mod(d, a, "REPLACE msDS-"w), "LDAP_CONSTRAINT_VIOLATION", w); end
t~is(mod(d, b, "REPLACE msDS-MinimumPasswordAge -36288000000000"), "LDAP_CONSTRAINT_VIOLATION", "the least age as high as the greatest"); r = d~add("PSO", "CN=Users,"base, "Elsewhere", dir("")); t~is(r~code, "AD_NAMING_VIOLATION", "only in its own container")
/* a partner has the same */
e = .AdDomain~new("corp.example", "DC2", clock); call sync d, e; t~is(e~psoOf(ann) e~psoOf(bob) (e~get(ann, "keyHistory") == d~get(ann, "keyHistory")), a b 1, "the partner agrees")
d~enableBin; d~delete(a); t~is(d~psoOf(ann), b, "a policy that is deleted"); d~restore(a); t~is(d~psoOf(ann), a, "and brought back, still linked"); call sync d, e; t~is(e~psoOf(ann), a, "at the partner too")
exit t~finish

swap: procedure; use arg id, old, new; d = .local["AD_D"]; return d~change(id, proof(d, old), d~time, new)
sign: procedure; use arg id, pw; d = .local["AD_D"]; return d~check(id, proof(d, pw), d~time)
proof: procedure; use arg d, pw; return .DirectoryCanonical~hash(d~keyFor(pw) || ":" || d~time)
link: procedure; use arg p, id; d = .local["AD_D"]; r = d~modify(p, .array~of(.LdapModification~new("ADD", "msDS-PSOAppliesTo", .array~of(d~dnOf(id))))); if \r~ok then say "link" r~code r~detail; return ""
pso: procedure
  use arg name, v
  parse var v rank length; d = .local["AD_D"]
  r = d~add("PSO", "CN=Password Settings Container,CN=System,DC=corp,DC=example", name, dir("msds-passwordsettingsprecedence" rank"|msds-minimumpasswordlength" length"|msds-passwordhistorylength 24|msds-minimumpasswordage -864000000000|msds-maximumpasswordage -36288000000000|msds-passwordcomplexityenabled TRUE|msds-lockoutthreshold 5|msds-lockoutduration -18000000000|msds-lockoutobservationwindow -18000000000"))
  if \r~ok then say "pso" r~code r~detail
  return r~value
dir: procedure
  use arg text
  out = .directory~new
  do pair over text~makeArray("|"); parse var pair k v; if k <> "" then out[k] = v; end
  return out
mod: procedure
  use arg dom, id, text
  parse var text op name value
  r = dom~modify(id, .array~of(.LdapModification~new(op, name, .array~of(value))))
  if r~ok then return ""
  return r~code
sync: procedure
  use arg p, q
  do 3
    n = 0; if q~watermarks~hasIndex(p~dcName) then n = q~watermarks[p~dcName]
    q~learn(p~dcName, p~changesSince(n), p~usn)
    n = 0; if p~watermarks~hasIndex(q~dcName) then n = p~watermarks[q~dcName]
    p~learn(q~dcName, q~changesSince(n), q~usn)
  end
  return
::requires "AdDomain.cls"
::requires "AdTest.cls"
