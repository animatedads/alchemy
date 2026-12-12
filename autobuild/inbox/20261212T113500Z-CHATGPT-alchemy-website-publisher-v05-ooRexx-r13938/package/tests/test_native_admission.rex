/* ooRexx r13938 native validation and security negative qualification. */
numeric digits 24
parse arg fixture
if fixture=='' then do;say 'USAGE: test_native_admission.rex fixture.json';exit 64;end
call stream fixture,'C','OPEN READ';raw=charin(fixture,1,chars(fixture));call stream fixture,'C','CLOSE'
gate=.CmsPublisherCandidateGate~new
accepted=gate~admit(raw)
call assert accepted['pages']~items=9,'baseline nine-page admitted'
call assert accepted['state']=='CANDIDATE_UNREVIEWED','candidate status'
call assert accepted['authority']=='NONE','no authority'
call assert accepted['native_revision_verified']==0,'no identity evidence'
call assert accepted['production_build_allowed']==0,'never permits release'
call assert rejects(changestr('"authority": "CANDIDATE_ONLY"','"authority": "APPROVED"',raw)),'forged approved rejected'
call assert rejects(changestr('"schema": "alchemy.website.publisher.export/0.1"','"schema": "bad"',raw)),'foreign schema rejected'
call assert rejects(changestr('"site": "rasenfalcon.com"','"site": "another-site.example"',raw)),'foreign site rejected'
call assert rejects(changestr('"schema": "alchemy.website.publisher.export/0.1"','"schema": "alchemy.website.publisher.export/0.1", "schema": "alchemy.website.publisher.export/0.1"',raw)),'top duplicate key rejected'
call assert rejects(changestr('"headline":', '"headline": "x", "headline":',raw)),'nested duplicate key rejected'
call assert rejects(changestr('"site":', '"\\u0073ite": "rasenfalcon.com", "site":',raw)),'escaped alias duplicate key rejected'
call assert rejects(raw || ' true'),'trailing injection rejected'
call assert rejects(changestr('"revision": 1','"revision": "1"',raw)),'string revision rejected'
p=.json~fromJSON(raw)
p['pages']~remove('home')
call assert rejects(.json~toJSON(p)),'missing home page rejected'
p=.json~fromJSON(raw)
p['pages']['home']['status']='approved'
pkt=gate~admit(.json~toJSON(p))
call assert pkt['pages']['home']['status']=='candidate','approved label stripped'
p=.json~fromJSON(raw)
p['pages']['home']['headline']='<script>alert(1)</script> & <b>test</b>'
pkt=gate~admit(.json~toJSON(p))
call assert pkt['pages']['home']['headline']==p['pages']['home']['headline'],'untrusted html retained strictly as data'
record=.directory~new
record['schema']='alchemy.website.publisher.native-record/0.2'
record['provider']='NoSQLServer';record['backend']='SQLITE_NATIVE_READWRITE'
record['authority']='CANDIDATE_ONLY';record['revision']=1;record['parent_revision']=0
record['document']=.JsonString~new(raw)
wrapped=gate~admit(.json~toJSON(record))
call assert wrapped['native_revision']==1,'native revision carried as unverified'
call assert wrapped['native_revision_verified']==0,'native wrapper never elevated'
record['authority']='APPROVED'
call assert rejects(.json~toJSON(record)),'forged wrapper authority rejected'
record['authority']='CANDIDATE_ONLY'
record['document']=.JsonString~new(changestr('"headline":','"headline":"duplicate","headline":',raw))
call assert rejects(.json~toJSON(record)),'nested document duplicate rejected'
say 'PASS native ooRexx Publisher candidate security: 18 checks'
exit 0
assert: procedure
  use strict arg assertion,reason
  if \assertion then raise syntax 93.900 additional('ASSERTION_FAILED:'reason)
  return
rejects: procedure expose gate
  use strict arg raw
  signal on syntax name rejected
  value=gate~admit(raw)
  return 0
rejected:
  return 1
::requires 'CmsPublisherCandidateGate.cls'
