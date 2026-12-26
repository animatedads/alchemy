/* role_reseal.rex -- seals the next epoch of this node's LDAP role record with a new seed list.
 * Grid plan v0.11.  Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 7 December 2026.
 *   kit-rexx role_reseal.rex [--dir DIR] SEEDS        (root, on LDAP.main only; DIR defaults to /etc/xtpd)
 * SEEDS is a comma list of node names: the peers, besides main and spare, that a node may
 * catch the role up from.  The record's seventh field is that seed list (it is not a witness).
 * It RE-SIGNS THE RECORD EVERY NODE TRUSTS: it needs Tom's direct approval.
 * What it does, checking before it changes anything:
 *   reads DIR/role and verifies it with the role key in DIR/role.keys (it must verify);
 *   refuses unless this node (the "node" line of DIR/xtpd.conf) is the record's main;
 *   builds the same record with epoch + 1, version 1 and the new seeds, and parses it with
 *   the role component's own class; seals it with the same key; keeps DIR/role.prev;
 *   replaces DIR/role atomically, mode 600; reads it back and verifies it.
 * The key is used in place: it is not copied, made or printed.  Restart xtpd afterwards. */
parse arg args
dir = '/etc/xtpd'
if args~word(1) == '--dir' then do; dir = args~word(2); args = args~subWord(3); end
seeds = args~strip
signal on syntax name broken
if seeds == '' | seeds~words \= 1 then call fail 'usage: role_reseal.rex [--dir DIR] SEEDS'
do s over seeds~makeArray(',')
  if \authName(s) then call fail 'bad seed name:' s
end
lines = authLines(dir'/role')
if lines~items \= 3 then call fail dir'/role is not a three-line role envelope'
old = .XtpRoleRecord~new(lines[1])
keys = .XtpdRoleKeys~load(dir'/role.keys')
verifier = .XtpTestRoleVerifier~new(keys)
if \verifier~verify(lines[2], old~canonical, lines[3]) then call fail 'the current role does not verify with this node''s role key'
node = ''
do l over authLines(dir'/xtpd.conf')
  if l~word(1) == 'node' then node = l~word(2)
end
if node \== old~main then call fail 'this node ('node') is not the role''s main ('old~main'): re-seal only on main'
new = 'ROLE|'old~name'|'old~main'|'old~spare'|'old~epoch + 1'|1|'seeds'|'old~keys~makeString('L', ',')
rec = .XtpRoleRecord~new(new)
if \rec~newerThan(old) then call fail 'the new record is not newer'
tag = .HMACSHA512~digest(keys[lines[2]], 'XTP-ROLE-TEST/1:'new)
envelope = new || '0a'x || lines[2] || '0a'x || tag
call authWrite dir'/role.prev', lines~makeString('L', '0a'x), 384
call authWrite dir'/role', envelope, 384
back = authLines(dir'/role')
if back~items \= 3 | back[1] \== new | \verifier~verify(back[2], back[1], back[3]) then do
  call authWrite dir'/role', lines~makeString('L', '0a'x), 384
  call fail 'the new role did not verify after writing; the old one is put back'
end
drop keys tag
say 'was' old~canonical
say 'now' new
say 'PASS role_reseal: epoch' rec~epoch 'sealed, seeds' seeds'; the old record is in' dir'/role.prev. Restart xtpd.'
exit 0

fail:
  parse arg text
  say 'FAIL' text
  exit 1
broken:
  say 'FAIL' condition('O')['ADDITIONAL']~makeString
  exit 1

::requires 'AuthCore.cls'
::requires 'Xtpd.cls'
::requires 'XtpRoleBootstrap.cls'
::options digits 20
