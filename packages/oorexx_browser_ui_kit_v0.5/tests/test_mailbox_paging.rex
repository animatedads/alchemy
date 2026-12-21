/* test_mailbox_paging.rex -- MailboxClient~unread reads a paging mailbox page by page, reads cut bodies whole,
 * and still works against a mailbox that does not page.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 21 December 2026.
 *   bin/kit.sh rexx tests/test_mailbox_paging.rex      (needs only src/ and json.cls)
 *
 * Why (Tom, 21 Dec 2026: "if large messages have been sent, it blocks up a chat"): ALCHEMYTEST's one-answer
 * listing had grown to 573,179 bytes, and from 20 Dec curl gave up after 30 s on most polls.
 */
parse source . . me
kit=filespec('location', me)'..'
work=value('TMPDIR',,'ENVIRONMENT')
if work=='' then work='/tmp'
work=work'/kit-paging-test-'date('S')'-'random(1, 99999)
address system 'mkdir -p "'work'" && chmod 700 "'work'"'
call mbWrite work'/token', 'faketoken'
address system 'chmod 600 "'work'/token"'
pass=0
fail=0
log=work'/calls.log'
call value 'MAILBOX_FAKE_LOG', log, 'ENVIRONMENT'
whole=mbFile(kit'/tests/fakes/mailbox-paged/WHOLE.txt')

/* a mailbox that pages */
mail=.MailboxClient~new('https://mailbox.invalid/mcp', work'/token', 'sh' kit'/tests/fakes/curl-mailbox-paged-fake', 'ALCHEMYTEST', work'/tmp')
f=.TestFindings~new
got=mail~unread(f)
ids=''
do q over got; ids=ids q['requestId']~string; end
ids=ids~strip
calls=mbFile(log)
call check 'paged: both pages read, unread mail to me only (P1, P4, P5)', ids=='REQ-P1 REQ-P4 REQ-P5', ids
call check 'paged: first call asks for pages with no bodies', calls~pos('"limit":100')>0 & calls~pos('"maxBodyBytes":0')>0, calls~left(300)
call check 'paged: second call carries afterId REQ-P2', calls~pos('"afterId":"REQ-P2"')>0
call check 'paged: P1 body read whole with project.request.get, two pages', got[1]['body']~string==whole & countOf(calls, '"requestId":"REQ-P1"')==2, got[1]['body']~string~length
call check 'paged: P1 no longer marked cut', got[1]['bodyTruncated']==0
call check 'paged: an empty body that is not cut (P4) needs no get', countOf(calls, '"requestId":"REQ-P4"')==0
call check 'paged: read requests (P3) and my own (P2) are not fetched', calls~pos('"requestId":"REQ-P3"')==0 & calls~pos('"requestId":"REQ-P2"')==0
call check 'paged: no findings', f~items==0, f~text

/* a body that cannot be read whole is left for the next round, never acted on cut */
address system 'rm -f "'log'"'
call value 'MAILBOX_FAKE_GET', 'fail', 'ENVIRONMENT'
f=.TestFindings~new
got=mail~unread(f)
ids=''
do q over got; ids=ids q['requestId']~string; end
call check 'get fails: the cut ones (P1, P5) skipped, P4 still delivered', ids~strip=='REQ-P4', ids
call check 'get fails: a WARN finding names P1', f~text~pos('WARN')>0 & f~text~pos('REQ-P1')>0, f~text
call value 'MAILBOX_FAKE_GET', '', 'ENVIRONMENT'

/* paging that does not advance stops with a STOP finding instead of looping */
call value 'MAILBOX_FAKE_STUCK', '1', 'ENVIRONMENT'
f=.TestFindings~new
got=mail~unread(f)
call check 'stuck paging: STOP, nothing delivered', got~items==0 & f~text~pos('did not advance')>0, f~text
call value 'MAILBOX_FAKE_STUCK', '', 'ENVIRONMENT'

/* a mailbox that does not page (before 21 Dec 2026): the whole list in one answer is the only page */
address system 'rm -f "'log'"'
old=.MailboxClient~new('https://mailbox.invalid/mcp', work'/token', 'sh' kit'/tests/fakes/curl-mailbox-fake', 'ALCHEMYFETCH', work'/tmp2')
f=.TestFindings~new
got=old~unread(f)
calls=mbFile(log)
call check 'old mailbox: one list call, no get', countOf(calls, 'list'||'09'x)==1 & calls~pos('project.request.get')==0, calls~left(200)
call check 'old mailbox: unread requests delivered with their bodies', got~items>0 & got[1]['body']~string~left(5)=='FETCH', got~items
call check 'old mailbox: no findings', f~items==0, f~text

call check 'module_version 0.5.0, changed 2026-12-21', .MailboxClient~module_version=='0.5.0' & .MailboxClient~module_lastChanged=='2026-12-21'

address system 'rm -rf "'work'"'
say 'mailbox paging tests:' pass 'passed,' fail 'failed'
exit (fail>0)

countOf: procedure
  use arg hay, needle
  n=0
  p=hay~pos(needle)
  do while p>0
    n=n+1
    p=hay~pos(needle, p+1)
  end
  return n

check:
  parse arg name
  if arg(2) then do
    pass=pass+1
    say 'PASS' name
  end
  else do
    fail=fail+1
    say 'FAIL' name
    if arg(3, 'e') then say '     ' arg(3)~string~left(400)
  end
  return

::class TestFindings
::method init
  expose list
  list=.array~new
::method add
  expose list
  use strict arg level, area, text
  list~append(level area text)
::method items
  expose list
  return list~items
::method text
  expose list
  return list~makeString('L', ' | ')

::requires 'MailboxClient.cls'
