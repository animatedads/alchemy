/* Dev11: SHA-256 vectors through the estate crypto class, journal
   integrity chain, tamper/torn-write detection, legacy journal upgrade
   and the RESULT clobber regression. Dev10 introduced the chain with a
   pure-ooRexx SHA-256; dev11 delegates to .SHA256 from crypto.cls, which
   uses the Foreign Runtime accelerator when installed and its own native
   fallback otherwise. */
/* Dev10: asserts raise. EXIT inside a ::routine returns from the routine
   in ooRexx and does not terminate the program, so the previous exit 2
   made every assert non-fatal and hid real failures behind PASS lines. */
signal on syntax name onSyntax
parse arg root
if root='' then root=directory()
flag=root||'/input/integrity.flag'
log=root||'/state/integrity-test.journal'
tampered=root||'/state/integrity-tampered.journal'
torn=root||'/state/integrity-torn.journal'
legacy=root||'/state/integrity-legacy.journal'
do p over .array~of(flag,log,tampered,torn,legacy)
  if stream(p,'C','QUERY EXISTS')<>'' then call SysFileDelete p
end

/* FIPS 180-4 / NIST known-answer vectors, computed through the crypto
   class. ContinuationDigest must agree with .SHA256 directly: there is
   no package-local SHA-256 left to agree or disagree with. */
call assert .ContinuationDigest~sha256Hex('')=='e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', 'SHA-256 empty vector'
call assert .ContinuationDigest~sha256Hex('abc')=='ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad', 'SHA-256 abc vector'
call assert .ContinuationDigest~sha256Hex('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq')=='248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1', 'SHA-256 56-byte vector'
big=''
do i=0 to 255
  big=big||d2c(i)
end
big=big||big||big||big
call assert .ContinuationDigest~sha256Hex(big)=='785b0751fc2c53dc14a4ce3d800e69ef9ce1009eb327ccf458afe09c242c26c9', 'SHA-256 1024-byte vector'
call assert .ContinuationDigest~sha256Hex('abc')==.SHA256~new('abc')~digest, 'digest delegates to crypto class'
call assert .ContinuationDigest~sha256Hex(big)==.SHA256~new(big)~digest, 'digest delegation exact on binary bytes'
provider=.ContinuationDigest~providerReport
call assert provider['engine']=='oorexx_crypto_v0.8.7 SHA256', 'digest engine is estate crypto class'
call assert provider['foreignRuntimeAccelerator']==(.CryptoLibraryBuild~referenceSwitch<>.nil), 'accelerator flag matches installed reference switch'
call assert provider~hasIndex('streamProviderId'), 'stream provider id reported'
say 'DIGEST PROVIDER engine='||provider['engine'] 'foreignRuntimeAccelerator='||provider['foreignRuntimeAccelerator'] 'streamProviderId='||provider['streamProviderId']

/* RESULT clobber regression: a directory built with []= statements after
   CALL must retain every field. Naming it RESULT was the dev9 failure. */
call assert .true, 'call before envelope build'
envelope=.directory~new
envelope['schema']='alchemy.event.evidence/1'
envelope['watchId']='WATCH'
envelope['eventId']='EV-00000001'
envelope['target']='ops'
envelope['facts']='disk|90%'
envelope['occurredAt']=101
envelope['clock']='ContinuationClock/1'
envelope['canonicalHex']='00'
envelope['sha256']='00'
call assert envelope~items=9, 'envelope retains all fields after []= statements'
call assert envelope['watchId']=='WATCH' & envelope['sha256']=='00', 'envelope fields exact'

/* Journal chain: every record is digested and replay verifies it. */
c=.ContinuationCoordinator~new(log,.nil,.nil,.ContinuationDemoResultSink~new)
c~addWatch(.ContinuationWatch~new('WATCH','FILE_EXISTS',flag,'ops','disk|90%'))
call lineout flag,'present'
call stream flag,'C','CLOSE'
events=c~tick(100)
call assert events~items=1, 'event fired'
id=events[1]~eventId
call assert c~claim(id,'A',100,10), 'claim'
call assert c~receive(id,'A',101), 'receive'
call assert c~markRead(id,'A',101), 'mailbox read'
call assert c~complete(id,'A',101), 'complete'
report=c~store~journalIntegrity
call assert report['chainStarted'], 'integrity chain started'
call assert report['legacyRecords']=0, 'no legacy records in dev11 journal'
call assert report['digestEngine']=='oorexx_crypto_v0.8.7 SHA256', 'journal integrity reports crypto engine'
call assert report['foreignRuntimeAccelerator']==provider['foreignRuntimeAccelerator'], 'journal integrity reports accelerator state'
lines=0
call stream log,'C','OPEN READ'
do while lines(log)>0
  line=linein(log)
  lines+=1
  call assert line~right(66)~left(2)=='|#', 'every journal record carries a digest'
end
call stream log,'C','CLOSE'
call assert report['verifiedRecords']=lines, 'verified count matches journal lines'
replayed=.ContinuationCoordinator~new(log,.nil,.nil,.ContinuationDemoResultSink~new)
call assert replayed~store~eventById(id)~completed, 'completed state survives verified replay'
call assert replayed~store~journalIntegrity['verifiedRecords']=lines, 'replay verifies every record'
call assert replayed~store~journalIntegrity['lastDigest']==report['lastDigest'], 'chain head stable across replay'

/* Tamper: change one payload character in a middle record, keep its digest. */
call copyJournal log,tampered
call stream tampered,'C','OPEN READ'
journalLines=.array~new
do while lines(tampered)>0
  journalLines~append(linein(tampered))
end
call stream tampered,'C','CLOSE'
victim=journalLines[2]
journalLines[2]=victim~left(3)||'X'||victim~substr(5)
call SysFileDelete tampered
do line over journalLines
  call lineout tampered,line
end
call stream tampered,'C','CLOSE'
call assert replayFails(tampered), 'tampered journal record fails closed'

/* Torn write: truncate the final record inside its digest. */
call copyJournal log,torn
call stream torn,'C','OPEN READ'
journalLines=.array~new
do while lines(torn)>0
  journalLines~append(linein(torn))
end
call stream torn,'C','CLOSE'
last=journalLines[journalLines~items]
journalLines[journalLines~items]=last~left(last~length-20)
call SysFileDelete torn
do line over journalLines
  call lineout torn,line
end
call stream torn,'C','CLOSE'
call assert replayFails(torn), 'torn final record fails closed'

/* Undigested record appended after the chain has started. */
call copyJournal log,torn
call lineout torn,'C|'||id||'|1'
call stream torn,'C','CLOSE'
call assert replayFails(torn), 'undigested record after chain fails closed'

/* Legacy dev9-style journal: no digests, P record without publishedAt.
   It replays as legacy; new appends start the chain from genesis. */
call lineout legacy,'W3|OLD|'||c2x('FILE_EXISTS')||'|'||c2x(flag)||'|'||c2x('ops')||'|'||c2x('old facts')||'|0|0|0|NOTIFY'
call lineout legacy,'E3|EV-00000007|'||c2x('OLD')||'|'||c2x('ops')||'|'||c2x('old facts')||'|50'
call lineout legacy,'P|EV-00000007|'||c2x('demo:EV-00000007')
call stream legacy,'C','CLOSE'
old=.ContinuationCoordinator~new(legacy,.nil,.nil,.ContinuationDemoResultSink~new)
call assert old~store~journalIntegrity['legacyRecords']=3, 'legacy records counted'
call assert \old~store~journalIntegrity['chainStarted'], 'chain not started by legacy journal'
call assert old~store~eventById('EV-00000007')~publishedAt=0, 'legacy publication time unknown'
call assert old~claim('EV-00000007','A',100,10), 'legacy event claimable after upgrade'
upgraded=.ContinuationCoordinator~new(legacy,.nil,.nil,.ContinuationDemoResultSink~new)
call assert upgraded~store~journalIntegrity['chainStarted'], 'chain started by first dev11 append'
call assert upgraded~store~journalIntegrity['legacyRecords']=3, 'legacy prefix still counted'
call assert upgraded~store~journalIntegrity['verifiedRecords']=1, 'only dev11 append verified'
call assert upgraded~store~eventById('EV-00000007')~leaseOwner=='A', 'upgraded journal state exact'

call SysFileDelete flag
say 'PASS test_integrity: crypto-class SHA-256 vectors and provider, journal chain, tamper/torn/undigested fail closed, legacy upgrade'
exit 0

onSyntax:
  say 'FAIL line' sigl':' condition('C') condition('D')
  additional=condition('A')
  if additional<>.nil then do item over additional
    say ' 'item
  end
  exit 2

::routine assert
  use strict arg ok,reason
  if \ok then do
    say 'FAIL: '||reason
    raise syntax 93.900 array('assert failed: '||reason)
  end

::routine copyJournal
  use strict arg from,to
  if stream(to,'C','QUERY EXISTS')<>'' then call SysFileDelete to
  call stream from,'C','OPEN READ'
  do while lines(from)>0
    call lineout to,linein(from)
  end
  call stream from,'C','CLOSE'
  call stream to,'C','CLOSE'

::routine replayFails
  use strict arg path
  signal on syntax name caught
  store=.ContinuationStore~new(path)
  return .false
  caught:
  return .true

::requires 'ContinuationCore.cls'
