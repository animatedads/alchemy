#!/usr/bin/env python3
"""Dependency-free package/sphere semantic checks; NOT a runtime XTP test."""
import json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
SPHERE=ROOT/'sphere'
def check(condition,why):
    if not condition:raise AssertionError(why)
manifest=json.loads((ROOT/'integration.json').read_text())
check(manifest['schema']=='alchemy.autobuild.integration/0.3','Autobuild schema')
check(manifest['package']['version']=='0.1-candidate11','candidate version')
check(manifest['publish']['tree']['path']=='packages/oorexx_memory_fabric_xtp_candidate11','source destination')
pack=SPHERE/'packs/memory-fabric'
meta=json.loads((pack/'00-sphere.json').read_text())
policy=json.loads((pack/'01-access-policy.json').read_text())
profile=json.loads((SPHERE/'profiles/memory-fabric.json').read_text())
check(meta['kind']=='sphere' and meta['id']=='memory-fabric','sphere identity')
check(meta['access_policy']==policy['id'],'sphere policy ref')
check('packs/memory-fabric' in profile['packs'],'sphere activation pack')
asserted=set()
for f in sorted((pack/'articles').glob('*.json')):
    obj=json.loads(f.read_text()); asserted.add(obj['id'])
    check(obj['kind']=='article' and obj['sphere']=='memory-fabric','article namespace')
    check(obj['id']==f.stem and len(obj['invariants'])>2,'article identity/content')
    for p in obj['provenance']:
        check(len(p['sha256'])==64 and p['member'] and p['claim'],'provenance evidence')
check(set(meta['start_here'])==asserted,'sphere references')
glossary=json.loads((pack/'corpora/memory-fabric.glossary.json').read_text())
check(glossary['sphere']=='memory-fabric' and len(glossary['records'])>=8,'glossary')
src=(ROOT/'src/MemoryXtpAdmission.cls').read_text()
planner=(ROOT/'src/MemoryXtpTransferPlanning.cls').read_text()
for token in ['registry~resolveBlock','replicaVerifier~verifies','capacityRate(rate)','governor~acquire','governor~release', 'governor~reconcile','namedManager~descriptor','authority~current','socket~hasMethod']:
    check(token in src,'missing adapter contract: '+token)
check('capacitySlots=policy~aggregateCapPercent%policy~perContextCapPercent' in planner,'aggregate overcommit regression')
check('XtpNamedServiceAddress~multicast' in (ROOT/'docs/XTP_ADMISSION_DEV25.md').read_text(),'multicast gap explicit')
paths={x['path'] for x in manifest['publish'].get('files',[])}
for file in SPHERE.rglob('*'):
    if file.is_file():check('spheres/memory_fabric_gopher_sphere_v0.10/'+file.relative_to(SPHERE).as_posix() in paths,'unpublished sphere file '+str(file))
ingress=(ROOT/'src/MemoryXtpReadIngress.cls').read_text()
for token in ['registry~resolveBlock','authenticator~identityFor','acl~canRead','services~resolve','seen~items>=maxSeen','gate~readContext','provider~membershipEpoch','intent~expiresAtMs']:
    check(token in ingress,'missing read ingress contract: '+token)
check('arch.memory-fabric.read-ingress' in asserted,'missing read-ingress doctrine')
check('arch.memory-fabric.protected-xtp-message' in asserted,'missing dev34 security doctrine')
check('arch.memory-fabric.zoning' in asserted,'missing zone doctrine')
import hashlib
zone_article=json.loads((pack/'articles/arch.memory-fabric.zoning.json').read_text())
for p in zone_article['provenance']:
    check(p['sha256']==hashlib.sha256((ROOT/p['member']).read_bytes()).hexdigest(),'zoning source provenance mismatch')
security_article=json.loads((pack/'articles/arch.memory-fabric.protected-xtp-message.json').read_text())
check(security_article['provenance'][0]['sha256']==hashlib.sha256((ROOT/'src/MemoryXtp34ProtectedRead.cls').read_bytes()).hexdigest(),'protected source provenance mismatch')
protected=(ROOT/'src/MemoryXtp34ProtectedRead.cls').read_text()
for token in ['.XtpNamedAcceptedSocket','keyPrincipal','protection',"<>'encrypt'",'keys~list','epochSeconds','NOTAFTER','readIngress','gate~admit','maxWire+1']:
    check(token in protected,'missing protected-read contract: '+token)
vendor=(ROOT/'vendor/storage-zoning/StorageZoning.cls').read_bytes()
check(hashlib.sha1(b'blob '+str(len(vendor)).encode()+b'\0'+vendor).hexdigest()=='fa983be109781e1e1a72b6c55ed9ff0fd1d58240','upstream shared Storage source mismatch')
secured=(ROOT/'src/MemorySecuredPageRead.cls').read_text()
for token in ['readPage protected','readVerified package','matches package','MemoryBlockBag','SHA256','pageContext','MemoryReadSurfaceFactory','SecuredSurfaceRegistry','READ_DENIED','poisoned=.true']:
    check(token in secured,'missing native read authority: '+token)
check(secured.split('::class MemoryReadSurfaceFactory')[0].count('permit~pageContext(')==2,'read needs pre/post native admission')
for token in ['BOOK_GENERATION','routeExpiryMillis','reservationLeaseUntil']:
    check(token in (ROOT/'src/MemoryZoneGate.cls').read_text()+(ROOT/'src/MemoryZonedFabric.cls').read_text(),'missing canonical authority fence: '+token)
check('book~generation\\==bookGeneration' in ingress,'permit generation fence')
adapter=(ROOT/'src/MemoryRoleZoneAuthority.cls').read_text()
for token in ['contextFor','proofResolver~proofFor','BOOK_GENERATION','zoneBook','INGRESS_FOOTPRINT','EXECUTION_FOOTPRINT','DATA',"::requires 'ApplicationAuthorization.cls'"]:
    check(token in adapter,'missing canonical role evidence: '+token)
check('matchesTransport' in ingress and 'matchesTransport' in secured,'session proof binding')
check('legacyUnzoned' not in adapter,'no legacy downgrade')
check('arch.memory-fabric.role-zoning' in asserted,'canonical role zoning doctrine')
print(f'PASS static package + {len(asserted)} Gopher articles, glossary, provenance, publish map (not live qualification)')
