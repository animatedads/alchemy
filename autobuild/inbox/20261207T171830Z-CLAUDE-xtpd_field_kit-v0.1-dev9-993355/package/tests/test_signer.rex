/* test_signer.rex -- the Auth signer on its own, with no root, no accounts and no network.
 * Run from the kit's bin directory with kit-rexx (tests/check_kit.sh copies it there).
 * It makes a throwaway key in a scratch folder and sends auth_sign.rex one request per run,
 * the way the signer socket does.  Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 7 Dec 2026. */
bin = .File~new(.context~package~name)~parent
kit = .File~new(bin)~parent
tmp = value('TMPDIR', , 'ENVIRONMENT'); if tmp == '' then tmp = '/tmp'
dir = tmp'/auth-test-'random(1, 99999)
call SysMkDir dir, 448
pass = 0; fail = 0
seed = authRandomHex(32)
pub = .Ed25519~keypair(seed)['public']~string~strip~lower
keyId = pub~left(16)
call authWrite dir'/auth.key', 'grid' keyId seed || '0a'x, 384
call authWrite dir'/auth.pub', 'grid' keyId pub || '0a'x, 420
hash = authSha256('say 1' || '0a'x)

call check ask('STATUS') == 'OK auth grid key' keyId 'node ed209m locked no grant none', 'STATUS with no grant'
call check ask('SIGN 0123456789abcdef cats2' hash)~subWord(1, 2) == 'ERR NO_GRANT', 'no grant, no signature'
parse value ask('GRANT 2 60 tester') with ok word id n until
call check ok word == 'OK GRANT' & authHex(id, 16) & n == 2, 'GRANT 2 60: a grant id comes back'
call check ask('GRANT 2 60 other')~subWord(1, 2) == 'ERR HELD', 'a second holder gets HELD'
parse value ask('SIGN' id 'cats2' hash) with ok env sig
call check ok == 'OK' & authHex(sig, 128), 'SIGN returns an envelope and a 64-byte signature'
parse var env magic '|' auth '|' kid '|' grant '|' seq '|' from '|' to '|' notAfter '|' sha
call check magic == 'NSRUN/1' & auth == 'grid' & kid == keyId & grant == id & seq == 1 & from == 'ed209m' & to == 'cats2' & sha == hash, 'envelope: Auth, key, grant, seq 1, from, to, script hash'
left = notAfter - authNow()
call check left > 50 & left <= 60, 'envelope ends 60 s from now ('left' s left)'
call check .Ed25519~verify(env, sig, pub) == 1, 'the signature verifies with the public key'
call check .Ed25519~verify(env~changeStr('|cats2|', '|ed209k|'), sig, pub) \== 1, 'a changed envelope does not verify'
parse value ask('SIGN' id 'ed209k' hash) with ok env2 .
call check ok == 'OK' & env2~pos('|'id'|2|ed209m|ed209k|') > 0, 'second signature is seq 2'
call check ask('SIGN' id 'cats2' hash)~subWord(1, 2) == 'ERR GRANT_SPENT', 'n is a count: the third request under a grant of 2 is refused'
call check ask('RELEASE' id) == 'OK RELEASED', 'RELEASE'
call authWrite dir'/LOCKED', 'locked' || '0a'x, 420
call check ask('GRANT 1 60 tester')~subWord(1, 2) == 'ERR LOCKED' & ask('STATUS')~pos('locked yes') > 0, 'locked: no grant, and STATUS says so'
call SysFileDelete dir'/LOCKED'
parse value ask('GRANT 5 1 tester') with . . id2 .
call SysSleep 2.2
r = ask('SIGN' id2 'cats2' hash)
call check r~word(1) == 'ERR' & wordpos(r~word(2), 'GRANT_EXPIRED NO_GRANT') > 0, 'n is a time window: a 1 s grant signs nothing after 2 s ('r~word(2)')'
call check ask('SIGN' id2 'cats2 nothex')~subWord(1, 2) == 'ERR BAD_REQUEST' & ask('NONSENSE')~subWord(1, 2) == 'ERR BAD_REQUEST', 'malformed requests are BAD_REQUEST'
log = authLines(dir'/sign.log')~makeString('L', '0a'x)
call check log~pos('SIGNED grant' id 'seq 1 to cats2') > 0 & log~pos('REFUSED') > 0 & log~pos(seed) = 0, 'sign.log has the signatures and refusals, and never the key'
address system 'rm -rf' dir
say 'RESULT pass='pass 'fail='fail
exit fail > 0

ask: procedure expose kit dir
  parse arg line
  address system 'printf "%s\n" "'line'" |' kit'/bin/kit-rexx' kit'/bin/auth_sign.rex --dir' dir 'ed209m 2>/dev/null' with output stem o.
  if o.0 < 1 then return ''
  return o.1

check: procedure expose pass fail
  use arg ok, what
  if ok then do; pass += 1; say 'PASS' what; end
  else do; fail += 1; say 'FAIL' what; end
  return

::requires 'AuthCore.cls'
::options digits 20
