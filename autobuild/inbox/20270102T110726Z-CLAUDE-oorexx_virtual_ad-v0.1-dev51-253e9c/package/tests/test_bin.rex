/* test_bin.rex - deletion, the Recycle Bin, and bringing back; also between
   two controllers.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
t = .AdTest~new("bin"); base = "DC=corp,DC=example"
/* without the bin: a shell comes back */
call build; d = .local["AD_D"]; e = .local["AD_E"]
ann = d~idBySam("ann"); gg = d~idBySam("GG-Pay"); sid = d~sidOf(ann)
t~is(d~remains(ann), "", "who lives is not in the bin"); t~is(d~delete(ann)~ok, 1, "ann is deleted")
t~is(d~exists(ann) d~remains(ann) d~members(gg)~items, "0 SHELL 1", "a tombstone, and out of the group")
t~is(d~get(ann, "key") || d~get(ann, "title"), "", "it keeps no password and no title"); t~is(d~get(ann, "samaccountname"), "ann", "but its account name")
t~is(d~deadDn(ann), "CN=Ann Lee\0ADEL:"ann",CN=Deleted Objects,"base, "its address"); t~is(d~deadByDn(d~deadDn(ann)), ann, "and back"); t~is(d~lastParent(ann), "OU=Desk,OU=Sales,"base, "where it stood")
was = d~freeze; f = .AdDomain~new("corp.example", "DC1", d~clock); f~thaw(was); t~is(f~freeze == was, 1, "frozen and thawed with a dead one"); t~is(f~deleted~items, 1, "still there to be restored")
r = d~restore(ann); t~is(r~ok, 1, "restored" r~code); t~is(d~sidOf(ann), sid, "the same SID"); t~is(d~dnOf(ann), "CN=Ann Lee,OU=Desk,OU=Sales,"base, "in its place")
t~is(d~get(ann, "enabled") d~members(gg)~items d~remains(ann), "0 1 ", "disabled, in no group"); call sync d, e
t~is(e~get(ann, "enabled") || e~get(ann, "title") || e~get(ann, "key") e~members(gg)~items, "0 1", "a partner that never saw the deletion loses the same"); t~is(same(d, e), "", "both are equal")
t~is(d~restore(ann)~code, "LDAP_NO_SUCH_OBJECT", "one that lives cannot be restored")
/* the bin comes too late for tom, and in time for all others */
call build; d = .local["AD_D"]; e = .local["AD_E"]
tom = d~idBySam("tom"); ann = d~idBySam("ann"); gg = d~idBySam("GG-Pay"); dl = d~idBySam("DL-Pay"); desk = d~idByDn("OU=Desk,OU=Sales,"base); sales = d~idByDn("OU=Sales,"base)
d~delete(tom); call sync d, e; t~is(e~remains(tom) (e~deadDn(tom) == d~deadDn(tom)), "SHELL 1", "the partner knows the tombstone")
t~is(d~enableBin~ok d~enableBin~code, "1 AD_FEATURE_ENABLED", "the bin, once"); call sync d, e
t~is(d~remains(tom) e~remains(tom) d~deleted~items, "GONE GONE 0", "what was deleted before is lost, on both"); t~is(d~restore(tom)~code, "LDAP_NO_SUCH_OBJECT", "and is not restored")
all = picture(d); key = d~get(ann, "key")
do x over .array~of(ann, d~idBySam("bob"), desk, gg, sales); t~is(d~delete(x)~ok, 1, "deleted" x); end
t~is(d~members(dl)~items, 0, "an empty group is left"); call sync d, e; t~is(picture(e), picture(d), "the partner has it"); t~is(e~deleted~items d~deleted~items, "5 5", "five in each bin")
t~is(e~restore(ann)~code, "AD_PARENT_DELETED", "the child before the parent"); t~is(e~restore(desk)~code, "AD_PARENT_DELETED", "also an OU")
t~is(e~lastParent(ann), e~deadDn(desk), "the last parent is in the bin")
do x over .array~of(sales, desk, ann, bobOf(e), gg); t~is(e~restore(x)~ok, 1, "restored at the partner" x); end
t~is(picture(e), all, "whole: places, groups, state, attributes"); t~is(e~get(ann, "key"), key, "and the password")
call sync d, e; t~is(picture(d), all, "the first controller learns it in one go"); t~is(d~get(ann, "key"), key, "with the password"); t~is(d~deleted~items e~deleted~items, "0 0", "the bins are empty")
t~is(d~ancestors(ann)~hasIndex(dl), 1, "nested rights are back")
/* deleted and restored between two replications: the partner sees no difference */
d~delete(ann); d~restore(ann); call sync d, e; t~is(picture(e) == all, 1, "nothing lost on the way")
/* deleted here, changed there */
d~delete(ann); call mod e, ann, "REPLACE title Chief"; call sync d, e; t~is(e~exists(ann) d~exists(ann), "0 0", "the deletion wins")
t~is(d~restore(ann)~ok, 1, "and is taken back"); call sync d, e; t~is(d~get(ann, "title") e~get(ann, "title"), "Chief Chief", "with the later change")
/* the name is taken again */
d~delete(ann); new = d~add("USER", "OU=Desk,OU=Sales,"base, "Ann Lee", dir("samaccountname ann"))~value; call sync d, e
t~is(e~dnOf(new) e~get(new, "samaccountname"), "CN=Ann Lee,OU=Desk,OU=Sales,"base "ann", "a new object takes the name also at the partner")
t~is(d~sidOf(new) == d~sidOf(ann), 0, "but it is somebody else"); t~is(d~members(gg)~hasItem(new), 0, "without the groups")
t~is(d~restore(ann)~code, "LDAP_ALREADY_EXISTS", "the old one finds its place taken"); t~is(d~restore(ann, "OU=Sales,"base, "CN=Ann Old")~code, "AD_ACCOUNT_EXISTS", "and its account name")
call mod d, new, "REPLACE samaccountname ann2"; t~is(d~restore(ann, "OU=Sales,"base, "CN=Ann Old")~ok, 1, "elsewhere, by another name"); call sync d, e; t~is(e~dnOf(ann), "CN=Ann Old,OU=Sales,"base, "also at the partner")
/* restored below an OU that the partner has not heard of */
bob = d~idBySam("bob"); d~delete(bob); call sync d, e; d~add("OU", base, "Rescue", dir("")); t~is(d~restore(bob, "OU=Rescue,"base)~ok, 1, "to a new OU"); call sync d, e
t~is(e~dnOf(bob), "CN=Bob Ray,OU=Rescue,"base, "both arrive together")
/* moved away, and then the OU goes: one replication */
c = d~add("OU", base, "Old", dir(""))~value; m = d~add("USER", "OU=Old,"base, "Mia", dir(""))~value; call sync d, e
d~move(m, "CN=Mia", "OU=Rescue,"base); d~delete(c); call sync d, e; t~is(e~dnOf(m) e~exists(c), "CN=Mia,OU=Rescue,"base "0", "who moved out in time does not go to LostAndFound")
/* both restore, one here and one there, and a new controller joins */
d~delete(m); call sync d, e; d~restore(m); e~restore(m); call sync d, e; t~is(picture(d) == picture(e), 1, "restored on both sides")
d~delete(m); n = .AdDomain~new("corp.example", "DC3", d~clock); n~learn("DC1", d~changesSince(0), d~usn); t~is(picture(n), picture(d), "a new controller has the living"); t~is(n~remains(m) n~restore(m)~ok, "WHOLE 1", "and the bin")
n~delete(m); t~is(n~restore(m, "CN=Ann Old,OU=Sales,"base)~code, "AD_NAMING_VIOLATION", "not below a person"); n~restore(m)
t~is(n~dnOf(m) n~get(m, "enabled"), "CN=Mia,OU=Rescue,"base "0", "restored where nobody knew it")
d~clock~advance(181 * 86400); t~is(d~remains(m) d~deleted~items d~restore(m)~code, "GONE 0 LDAP_NO_SUCH_OBJECT", "after 180 days it is gone")
exit t~finish

build: procedure
  c = .AdClock~new; d = .AdDomain~new("corp.example", "DC1", c); d~found("Lab-Admin-1"); base = "DC=corp,DC=example"
  d~add("OU", base, "Sales", dir("")); d~add("OU", "OU=Sales,"base, "Desk", dir(""))
  do n over .array~of("Ann Lee|ann", "Bob Ray|bob", "Tom Jones|tom")
    parse var n n "|" s; r = d~add("USER", "OU=Desk,OU=Sales,"base, n, dir("samaccountname" s"|unicodepwd Winter-2026x|useraccountcontrol 512|title Clerk|displayname" n)); if \r~ok then say r~code r~detail
  end
  d~add("GROUP", "OU=Sales,"base, "GG-Pay", dir("")); d~add("GROUP", "CN=Users,"base, "DL-Pay", dir("grouptype -2147483644"))
  call mod d, d~idBySam("GG-Pay"), "ADD member CN=Ann Lee,OU=Desk,OU=Sales,"base; call mod d, d~idBySam("GG-Pay"), "ADD member CN=Bob Ray,OU=Desk,OU=Sales,"base; call mod d, d~idBySam("DL-Pay"), "ADD member CN=GG-Pay,OU=Sales,"base
  e = .AdDomain~new("corp.example", "DC2", c); e~ridNext = 5000; e~ridEnd = 5499; call sync d, e
  .local["AD_D"] = d; .local["AD_E"] = e
  return ""
bobOf: procedure
  use arg d
  do id over d~deleted; if d~get(id, "samaccountname") = "bob" then return id; end
  return "?"
/* everything that can be seen, without the times */
picture: procedure
  use arg d
  out = ""
  do l over d~inventory~makeArray("0a"x); do k over .array~of("whencreated", "pwdlastset", "badcount"); parse var l a (k) "=" . " |" z; if l~pos(" "k"=") > 0 then l = a || z; end; out = out || l || "0a"x; end
  return out
same: procedure
  use arg d, e
  a = picture(d)~makeArray("0a"x); b = picture(e)~makeArray("0a"x)
  do i = 1 to max(a~items, b~items); if a~at(i) \== b~at(i) then return a~at(i) "<>" b~at(i); end
  return ""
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
