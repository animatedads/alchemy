/* test_rights.rex - who may do what: granted, denied, inherited, cut off, and
   what AdminSDHolder makes of it.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
t = .AdTest~new("rights"); base = "DC=corp,DC=example"; clock = .AdClock~new; d = .AdDomain~new("corp.example", "DC1", clock); d~found("Lab-Admin-1"); .local["AD_D"] = d
top = d~top; staff = d~add("OU", base, "Staff", dir(""))~value; desk = d~add("OU", "OU=Staff,"base, "Desk", dir(""))~value; other = d~add("OU", base, "Other", dir(""))~value
ann = person("ann", "OU=Desk,OU=Staff,"base); bob = person("bob", "OU=Other,"base); hal = person("hal", "CN=Users,"base); hd = d~add("GROUP", "CN=Users,"base, "HD", dir(""))~value; gg = d~add("GROUP", "OU=Staff,"base, "GG", dir(""))~value
call join "HD", "hal"; admin = d~idBySam("Administrator")
/* fresh domain */
t~is(d~get(admin, "adminCount") d~get(admin, "noinherit") d~get(ann, "adminCount"), "1 TRUE ", "the built-in administrator is guarded from the first day"); t~is(may(admin, ann, "reset") may(hal, ann, "reset"), "1 0", "an administrator may, another may not")
/* inheritance */
d~grant(staff, "A" hd "S.user reset"); t~is(may(hal, ann, "reset") may(hal, bob, "reset") may(hal, gg, "reset") may(hal, staff, "reset"), "1 0 0 0", "people below the OU, at any depth; not elsewhere, not groups, not the OU")
t~is(may(hal, ann, "wp:lockouttime") may(hal, ann, "ga") may(ann, ann, "reset"), "0 0 0", "that right only, and for that group only")
d~grant(staff, "A" hd "S.group wp:member"); t~is(may(hal, gg, "wp:member") may(hal, gg, "wp:description") may(hal, ann, "wp:member"), "1 0 0", "members of groups"); d~grant(staff, "A" hd "S.user wp:*"); t~is(may(hal, ann, "wp:title") may(hal, ann, "wd"), "1 0", "all attributes, not the rights")
/* what is refused, and in which order */
d~grant(desk, "D" hd "S.user reset"); t~is(may(hal, ann, "reset"), "0", "a refusal that is nearer"); d~grant(ann, "A" hd "T reset"); t~is(may(hal, ann, "reset"), "1", "one's own grant comes before a refusal from above"); d~grant(ann, "D" hd "T reset"); t~is(may(hal, ann, "reset"), "0", "of its own the refusal is first")
d~grant(ann, "-" hd); d~grant(desk, "-" hd); t~is(may(hal, ann, "reset") d~ownAces(ann)~items d~ownAces(staff)~items, "1 0 3", "taken out where it was asked for")
d~grant(staff, "D" hal "S.user reset"); t~is(may(hal, ann, "reset"), "0", "refused to the person, allowed to the group"); d~grant(staff, "-" hal)
/* cut off */
d~grant(desk, "NOINHERIT"); t~is(may(hal, ann, "reset") may(hal, gg, "wp:member"), "0 1", "an OU between is cut off"); d~grant(desk, "INHERIT"); t~is(may(hal, ann, "reset"), "1", "and joined again"); d~move(ann, "CN=ann", "OU=Other,"base); t~is(may(hal, ann, "reset"), "0", "who moves out is out of reach"); d~move(ann, "CN=ann", "OU=Desk,OU=Staff,"base)
d~grant(top, "A" hd "S.* ga"); t~is(may(hal, bob, "reset") may(hal, other, "cc:user") may(hal, admin, "reset") may(hal, d~idBySam("Domain Admins"), "wp:member"), "1 1 0 0", "all of the domain, and still no administrator"); d~grant(top, "-" hd)
/* AdminSDHolder */
call join "Domain Admins", "ann"; t~is(may(hal, ann, "reset"), "1", "within the hour"); t~is(d~guardAdmins > 0, 1, "the hourly work"); t~is(may(hal, ann, "reset") d~get(ann, "adminCount"), "0 1", "and out of reach"); t~is(d~guardAdmins, 0, "nothing more to do")
d~grant(ann, "A" hd "T reset"); d~grant(ann, "INHERIT"); t~is(may(hal, ann, "reset"), "1", "given at the account itself"); d~guardAdmins; t~is(may(hal, ann, "reset") d~get(ann, "noinherit"), "0 TRUE", "lasts an hour at most")
call mod d, d~idBySam("Domain Admins"), "DELETE member" d~dnOf(ann); d~guardAdmins; t~is(may(hal, ann, "reset") d~get(ann, "adminCount"), "0 1", "who leaves keeps the lock and the mark"); d~grant(ann, "INHERIT"); d~guardAdmins; t~is(may(hal, ann, "reset") d~get(ann, "noinherit"), "1 ", "until somebody opens it")
call join "Domain Admins", "HD"; d~guardAdmins; t~is(d~get(hd, "adminCount") d~get(hal, "adminCount") d~get(bob, "adminCount"), "1 1 ", "a group in a guarded group, and its members"); call mod d, d~idBySam("Domain Admins"), "DELETE member" d~dnOf(hd)
holder = d~idByDn("CN=AdminSDHolder,CN=System,"base); d~grant(holder, "A" hd "T reset"); d~guardAdmins; t~is(may(hal, admin, "reset") may(hal, ann, "reset"), "1 1", "a right at AdminSDHolder reaches every administrator"); d~grant(holder, "-" hd); t~is(may(hal, admin, "reset"), "1", "and is still there"); d~guardAdmins; t~is(may(hal, admin, "reset"), "0", "until the next hour")
/* the partner, and the rewind */
e = .AdDomain~new("corp.example", "DC2", clock); call sync d, e; t~is(e~allows(sids(e, hal), ann, "reset") e~allows(sids(e, hal), admin, "reset"), "1 0", "the partner decides alike"); f = .AdDomain~new("corp.example", "DC1", clock); f~thaw(d~freeze); t~is((f~digest == d~digest) f~allows(sids(f, hal), ann, "reset"), "1 1", "frozen and thawed")
d~delete(hd); t~is(may(hal, ann, "reset"), "0", "with the group its rights are gone"); d~grant(ann, "RESET"); t~is(d~ownAces(ann)~items d~get(ann, "noinherit"), "0 ", "back to nothing of its own"); t~is(d~grant(ann, "nonsense")~code, "LDAP_CONSTRAINT_VIOLATION", "nonsense")
exit t~finish
person: procedure; use arg n, ou; d = .local["AD_D"]; return d~add("USER", ou, n, dir("unicodepwd Winter-2026x|useraccountcontrol 512"))~value
join: procedure; use arg g, m; d = .local["AD_D"]; call mod d, d~idBySam(g), "ADD member" d~dnOf(d~idBySam(m)); return
may: procedure; use arg who, id, right; d = .local["AD_D"]; return d~permits(d~accept(d~issue(who)), id, right)~string
sids: procedure; use arg d, who; s = .set~new; s~put(who); s~putAll(d~ancestors(who)~allIndexes); return s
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
