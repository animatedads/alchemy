"""Static packaging/contract checks; not a substitute for native Rexx execution."""
import json
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
integration = json.loads((ROOT / 'integration.json').read_text())
assert integration['schema'] == 'alchemy.autobuild.integration/0.3'
assert integration['package']['version'] == '0.1-dev11'
assert integration['publish']['tree']['path'] == 'packages/alchemy_event_continuation_v0.1-dev11'
assert integration['tests'][0]['argv'] == ['sh', 'run_tests.sh']
core = (ROOT / 'src/ContinuationCore.cls').read_text()
host = (ROOT / 'src/host.rex').read_text()
browser = (ROOT / 'web/browser.rex').read_text()
html = (ROOT / 'web/index.html').read_text()
for marker in ['::method rearm guarded', "'S|'||watchId", "'K|'||eventId", '::method claim guarded', '::method receive guarded', '::method complete guarded', '::method tick guarded']:
    assert marker in core, marker
for marker in ["server~route('POST','/api/claim'", 'coordinator~claim(id,owner)', 'coordinator~complete(id,owner)', "'Cross-Origin-Embedder-Policy'"]:
    assert marker in host, marker
for marker in ["self~post('/api/claim',permit)", "self~post('/api/received',permit)", 'storage~setItem(key,currentChat']:
    assert marker in browser, marker
assert "return (date('B') - 738000)" in core
assert 'use strict arg now=.ContinuationClock~now' not in core
assert 'now=.ContinuationClock~now,seconds' not in core
assert '::attribute receiptOwner get' in core
assert "ev~receiptOwner<>owner" in core
assert 'script type="text/rexx" src="/browser.rex"' in html
assert not (ROOT / 'assets/ooRexx.js').exists(), 'Do not vendor upstream browser WASM in source package'
print('PASS static package metadata, recovery, lease API, DOM adapter and asset policy')

assert "config~transportMode=" not in host
for marker in ["config~certificateFile=cert", "config~privateKeyFile=key", "config~bridgeDirectory=bridge", "'https://127.0.0.1:'", "server~route('GET','/api/demo/mailbox'"]:
    assert marker in host, marker
assert "'The event you registered a request for '||watchId" in core
assert "return eventId||'09'x||target||'09'x||self~nudge" in core
assert "if app~completedId<>eventId" not in browser
assert "controller~onNudgeSent(completedId)" in browser
assert "::method onNudgeSent" in browser
assert "'D|'||id||'|RETRY_EXHAUSTED'" in core
assert "'W3|'||id" in core and "'E3|'||id" in core
assert "::class ContinuationPredicateRegistry public" in core
assert (ROOT/'tests/test_delivery.rex').is_file()
import os
upstream = Path(os.environ.get('ALCHEMY_REPO_ROOT','/nonexistent')) / 'packages/oorexx_https_server/rexx/https_server.cls'
if upstream.is_file():
    server = upstream.read_text()
    for marker in ('::attribute certificateFile', '::attribute privateKeyFile', '::attribute bridgeDirectory'):
        assert marker in server, marker
    assert '::attribute transportMode' not in server
print('PASS dev5 HTTPS interface, nudge result separation, callback and DLQ static contract')

# Rexx methods belong to the nearest preceding ::class declaration.
watch = core.split('::class ContinuationWatch public', 1)[1].split('::class ContinuationPredicateRegistry public', 1)[0]
assert '::method sample' in watch, 'ContinuationWatch.sample must be a watch method, not an orphan under another class'
file_predicate = core.split('::class ContinuationFilePredicate public',1)[1].split('::class ContinuationEvent public',1)[0]
assert '::method sample' not in file_predicate
print('PASS ooRexx class-method membership regression')

# dev7 registration/lease safety checks. Native tests remain authoritative.
assert "when type='W3'" in core
assert 'counts[ev~watchId]=counts[ev~watchId]+1' in core
assert '::method fireCount guarded' in core and '::method allowed guarded' in core
assert "if ev~attempts>=maxAttempts then do" in core.split('::method claim guarded')[1]
assert r'if \ev~deliverable(now) then return ev~leaseOwner==owner' in core
assert '::method tick guarded' in core and 'ev=watch~sample(store,predicates,now)' in core
assert (ROOT/'tests/test_policy.rex').exists()
print('PASS dev7 durable watch limits and claim bypass guards')

# dev8 publishes an explicit result receipt before granting a nudge lease.
for marker in ['::method unpublished guarded', '::method publishResult guarded', '::method markMailboxRead guarded', "'P|'||eventId", "'M|'||eventId", '::class ContinuationDemoResultSink public', 'published=self~flushResults']:
    assert marker in core, marker
assert "ev~publicationRef==''" in core.split('::method claim guarded')[1]
assert r'\ev~mailboxRead' in core.split('::method complete guarded')[1]
assert "server~route('POST','/api/demo/mark-read'" in host
assert "self~post('/api/demo/mark-read'" in browser
assert (ROOT/'tests/test_publication.rex').is_file()
print('PASS dev8 publish-before-nudge and read-before-complete contract')

# Evidence identity and clock must survive replay, and new leases clear old receipts.
assert "when type='E3'" in core and '::method evidenceBytes' in core
assert "counts[watchId]=counts[watchId]+1" in core
assert "receiptOwner=''" in core.split('::method setLease')[1].split('::method markPublished')[0]
evidence = (ROOT/'src/ContinuationEvidence.cls').read_text()
assert ".SHA256~new(bytes)~digest" in evidence and "::requires 'crypto.cls'" in evidence
assert "envelope['canonicalHex']" in evidence and "envelope['sha256']" in evidence
assert (ROOT/'tests/test_evidence.rex').is_file()
print('PASS dev9 evidence envelope and lease receipt reset contract')

# Dev10: RESULT clobber fix, journal integrity chain, unread escalation.
# ooRexx uppercases names, so a variable named result IS RESULT and a
# message-send statement such as result['x']='y' drops it. No source file
# may use result as a variable again.
import re
for source in list((ROOT/'src').glob('*.cls')) + list((ROOT/'src').glob('*.rex')):
    for line in source.read_text().splitlines():
        code = line.split('/*')[0]
        assert not re.match(r"\s*result\s*(\[|=|~)", code), (source, line)
assert '::class ContinuationDigest public' in core
assert '::method sha256Hex class' in core
assert "'|#'||digest" in core and 'Journal integrity failure at line' in core
assert 'Undigested journal record after integrity chain' in core
assert '::method escalateUnread guarded' in core and "'X|'||id" in core
assert '::method journalIntegrity guarded' in core
assert '::method verify class' in evidence
assert (ROOT/'tests/test_integrity.rex').is_file()
assert (ROOT/'tests/test_escalation.rex').is_file()
# Asserts must raise: EXIT in a ::routine does not terminate ooRexx programs.
# Dev10 checked only for the marker string, which header comments satisfied
# while five inherited suites still ended asserts with exit 2. Dev11 checks
# the assert routine body itself, with comments stripped.
for suite in ('test_core','test_delivery','test_policy','test_publication','test_evidence','test_integrity','test_escalation'):
    text = (ROOT/'tests'/f'{suite}.rex').read_text()
    assert 'signal on syntax name onSyntax' in text, suite
    body = text.split('::routine assert', 1)[1]
    body = '\n'.join(line.split('/*')[0] for line in body.splitlines()[:8])
    assert "raise syntax 93.900 array('assert failed: '" in body, suite
    assert 'exit 2' not in body, suite
print('PASS dev10 RESULT-clobber, journal integrity and escalation contract')

# Dev11: journal SHA-256 delegates to the estate crypto class. crypto.cls
# switches to the Foreign Runtime accelerator when installed and falls back
# to its own native implementation; there is no package-local SHA-256.
assert "::requires 'crypto.cls'" in core
assert '.SHA256~new(message)~digest' in core
assert '::method providerReport class' in core
assert "report['digestEngine']" in core and "report['foreignRuntimeAccelerator']" in core
for remnant in ('::method rotr', '::method and32', '::method xor32', '::method not32', "'428a2f98'", 'Pure-ooRexx SHA-256 (FIPS'):
    assert remnant not in core, remnant
entries = integration['environment']['rexx_path']['entries']
assert '${REPO_ROOT}/packages/oorexx_crypto_v0.8.7/src' in entries, entries
assert integration['environment']['rexx_path']['require_entries'] is True
assert all('_sphere_v0.6/' in f['path'] for f in integration['publish']['files'])
print('PASS dev11 crypto-class journal digest contract')
