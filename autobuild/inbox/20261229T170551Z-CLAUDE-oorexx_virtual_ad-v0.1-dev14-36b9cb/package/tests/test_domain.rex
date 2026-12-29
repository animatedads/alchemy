/* test_domain.rex - the domain's own rules, read back from the directory.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
t = .AdTest~new("domain")
clock = .AdClock~new
d = .AdDomain~new("corp.example", "DC1", clock)
d~found("Lab-Admin-1")
base = "DC=corp,DC=example"
t~is(d~dnOf(d~idBySam("Administrator")), "CN=Administrator,CN=Users," || base, "administrator stands")
r = d~add("OU", base, "Sales", dir("protected TRUE")); t~is(r~ok, 1, "OU made")
r = d~add("USER", "OU=Sales," || base, "Priya Shah", dir("samaccountname pshah|unicodepwd Winter-2026x|useraccountcontrol 512"))
t~is(r~ok, 1, "user made" r~code r~detail); priya = r~value
t~is(d~directory~entryById(priya)~loginName, "pshah", "the core directory holds the account name")
t~is(d~directory~entryById(priya)~state, "ACTIVE", "the core directory holds the state")
t~is(d~sidOf(priya)~word(1)~right(5), "-1000", "first RID is 1000")
r = d~add("USER", "OU=Sales," || base, "Other", dir("samaccountname PSHAH")); t~is(r~code, "AD_ACCOUNT_EXISTS", "account names are unique, case ignored")
r = d~add("USER", "OU=Sales," || base, "Weak", dir("unicodepwd password")); t~is(r~code, "AD_PASSWORD_RESTRICTION", "weak password refused")
t~is(d~idBySam("Weak"), "", "and nothing was made")
r = d~add("GROUP", "OU=Sales," || base, "GG-Sales", dir("")); gg = r~value
r = d~add("GROUP", "OU=Sales," || base, "DL-Share", dir("grouptype -2147483644")); dl = r~value
t~is(d~scopeOf(dl), "DomainLocal", "scope read from groupType")
t~is(mod(d, gg, "ADD member" d~dnOf(priya)), "", "member added")
t~is(mod(d, dl, "ADD member" d~dnOf(gg)), "", "global into domain local")
t~is(mod(d, gg, "ADD member" d~dnOf(dl)), "AD_GROUP_NESTING", "domain local into global refused")
t~is(d~ancestors(priya)~hasIndex(dl), 1, "nested membership found")
t~is(mod(d, gg, "ADD member" d~dnOf(priya)), "AD_MEMBER_IN_GROUP", "twice is refused")
r = d~delete(d~idByDn("OU=Sales," || base)); t~is(r~code, "AD_ACCESS_DENIED", "protected OU refused")
mod(d, d~idByDn("OU=Sales," || base), "REPLACE protected FALSE")
r = d~delete(d~idByDn("OU=Sales," || base)); t~is(r~code, "AD_NOT_ALLOWED_ON_NON_LEAF", "OU with contents refused")
r = d~move(d~idByDn("OU=Sales," || base), "OU=Trade", base); t~is(r~ok, 1, "OU renamed" r~code)
t~is(d~dnOf(priya), "CN=Priya Shah,OU=Trade," || base, "its people moved with it")
t~is(d~ancestors(priya)~hasIndex(dl), 1, "groups survive a move")
r = d~move(d~idByDn("OU=Trade," || base), "OU=Trade", "OU=Trade," || base); t~is(r~code, "AD_NAMING_VIOLATION", "not below itself")
/* passwords */
key = d~keyFor("Winter-2026x"); now = clock~now
good = .DirectoryCanonical~hash(key || ":" || now)
t~is(d~check(priya, good, now), "OK", "good password")
do 5; last = d~check(priya, "x", now); end
t~is(last, "52e", "bad password"); t~is(d~check(priya, good, now), "775", "locked after five")
clock~advance(1801); t~is(d~check(priya, good, now), "OK", "lockout runs out")
clock~advance(43 * 86400); t~is(d~check(priya, good, now), "532", "password too old")
mod(d, priya, "REPLACE userAccountControl" 512 + 65536); t~is(d~check(priya, good, now), "OK", "unless it never expires")
mod(d, priya, "REPLACE userAccountControl 514"); t~is(d~check(priya, good, now), "533", "disabled")
/* a ticket is a picture of the past */
ticket = d~issue(priya); mod(d, d~idBySam("Domain Admins"), "ADD member" d~dnOf(priya))
t~is(d~accept(ticket)~pos(d~idBySam("Domain Admins")), 0, "an old ticket does not know a new group")
t~is(d~accept(ticket || "0"), "", "a changed ticket is refused")
/* rewind */
before = d~digest; text = d~freeze
d~delete(priya); t~is(d~digest == before, 0, "the digest sees a deletion")
d~thaw(text); t~is(d~digest, before, "rewind is exact"); t~is(d~dnOf(priya), "CN=Priya Shah,OU=Trade," || base, "she is back")
t~is(d~ancestors(priya)~hasIndex(dl), 1, "and so are her groups")
/* two controllers */
e = .AdDomain~new("corp.example", "DC2", clock)
e~learn("DC1", d~changesSince(0), d~usn)
t~is(e~dnOf(priya), d~dnOf(priya), "a second controller has her"); t~is(e~members(gg)~items, 1, "and the group")
x = d~add("USER", "CN=Users," || base, "One", dir(""))~value; e~ridNext = 2000; e~ridEnd = 2099
y = e~add("USER", "CN=Users," || base, "Two", dir(""))~value
mod(d, gg, "ADD member" d~dnOf(x)); mod(e, gg, "ADD member" e~dnOf(y))
mod(d, priya, "REPLACE title Manager"); clock~advance(5); mod(e, priya, "REPLACE title Director")
call sync d, e
t~is(d~members(gg)~items e~members(gg)~items, "3 3", "both additions survive")
t~is(d~get(priya, "title") e~get(priya, "title"), "Director Director", "the later change wins on both")
a = d~add("USER", "CN=Users," || base, "Same", dir(""))~value; clock~advance(1); b = e~add("USER", "CN=Users," || base, "Same", dir(""))~value
call sync d, e
t~is(d~idBySam("Same") = b & e~idBySam("Same") = b, 1, "the later account keeps the name")
t~is(d~exists(a) & e~exists(a), 1, "the other one still exists"); t~is(e~dnOf(a)~pos("CNF:") > 0 | e~dnOf(b)~pos("CNF:") > 0, 1, "as a marked conflict")
d~delete(x); call sync d, e; t~is(e~exists(x), 0, "a deletion replicates")
d~add("OU", base, "Temp", dir("")); call sync d, e
d~delete(d~idByDn("OU=Temp," || base)); o = e~add("USER", "OU=Temp," || base, "Orphan", dir(""))~value
call sync d, e
t~is(e~dnOf(o), "CN=Orphan,CN=LostAndFound," || base, "an orphan goes to LostAndFound")
t~is(d~dnOf(o), e~dnOf(o), "on both")
z = d~add("USER", "CN=Users," || base, "Brief", dir(""))~value; mod(d, gg, "ADD member" d~dnOf(z)); d~delete(z); call sync d, e
t~is(e~exists(z), 0, "made and deleted between two replications"); t~is(e~members(gg)~items, d~members(gg)~items, "and the group agrees")
/* guests: what another domain says is believed only of its own people */
g = d~add("GROUP", "CN=Users," || base, "DL-Guests", dir("grouptype -2147483644"))~value; one = "S-1-5-21-1-1-1"; two = "S-1-5-21-2-2-2"
t~is(mod(d, g, "ADD member <SID="one"-1000;ONE\a>"), "LDAP_NO_SUCH_MEMBER", "nobody of a domain that is not trusted"); d~setTrust("one.example", "ONE", one, 2, "k1"); d~setTrust("two.example", "TWO", two, 2, "k2"); t~is(mod(d, g, "ADD member <SID="one"-1000;ONE\a>"), "", "trusted: a guest")
t~is(d~accept(d~admit(d~trustFor("ONE"), one"-1000"))~word(4), g, "his ticket has the group"); t~is(d~accept(d~admit(d~trustFor("TWO"), two"-5" one"-1000"))~words, 3, "another domain cannot claim his SID"); d~setTrust("one.example", "ONE", one, 1, ""); d~dropTrust("one.example", 2); t~is(d~get(d~trustFor("one.example"), "trustDirection"), 1, "one direction less"); t~is(mod(d, g, "ADD member <SID="one"-1001;ONE\b>"), "LDAP_NO_SUCH_MEMBER", "inbound only: no guests")
exit t~finish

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
