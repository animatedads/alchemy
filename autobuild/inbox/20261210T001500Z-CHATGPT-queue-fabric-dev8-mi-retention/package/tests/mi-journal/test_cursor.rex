parse arg root n
if n = "" then n = 3000
numeric digits 30
assertions=0
p=root||'/journal'
/* Fixed size records; include NUL and CR inside payload to test byte fidelity. */
s=.stream~new(p)
if s~open('write replace')\='READY:' then exit 2
payload='record|'||copies('xyz',60)||'00'x||'0d'x||'last'
do i=1 to n
  ignore=s~lineOut(right(i,10,'0')||'|'||payload)
end
ignore=s~close
cursor=.QueueMiJournalCursor~new(p,256,31)
do i=1 to n
  line=cursor~nextLine
  if line\==right(i,10,'0')||'|'||payload then do
    say 'FAIL record' i
    exit 1
  end
end
call check cursor~nextLine==.nil,'EOF'
call check cursor~nextLine==.nil,'stable EOF'
call check cursor~recordCount=n,'count'
call check cursor~bytesRead=cursor~expectedBytes,'exact bytes'
call check cursor~close,'close idempotent'
call check cursor~close,'second close'
missing=.QueueMiJournalCursor~new(root||'/absent',256,31)
call check missing~nextLine==.nil,'absent empty'
call check .stream~new(root||'/absent')~query('exists')='','no file created'
call writeBytes root||'/empty',''
empty=.QueueMiJournalCursor~new(root||'/empty',4,1)
call check empty~nextLine==.nil,'empty'
call writeBytes root||'/exact','1234'||'0a'x
exact=.QueueMiJournalCursor~new(root||'/exact',4,3)
call check exact~nextLine=='1234','exact maximum'
call check exact~nextLine==.nil,'exact EOF'
call writeBytes root||'/crlf','abc'||'0d0a'x
crlf=.QueueMiJournalCursor~new(root||'/crlf',4,2)
call check crlf~nextLine=='abc','CRLF'
call check crlf~nextLine==.nil,'CRLF EOF'
call writeBytes root||'/blank','0a'x
blank=.QueueMiJournalCursor~new(root||'/blank',4,1)
call check blank~nextLine=='','blank distinct from EOF'
call check blank~nextLine==.nil,'blank EOF'
call writeBytes root||'/too-big','12345'||'0a'x
call check fails(root||'/too-big',4,2,'exceeds bound'),'oversize across chunks'
call check fails(root||'/too-big',4,16,'exceeds bound'),'oversize same chunk'
call writeBytes root||'/torn','1234'
call check fails(root||'/torn',4,2,'unterminated'),'torn tail'
call writeBytes root||'/growth','a'||'0a'x
changed=.QueueMiJournalCursor~new(root||'/growth',4,2)
call check changed~nextLine=='a','growth first record'
s=.stream~new(root||'/growth'); ignore=s~open('write append'); ignore=s~lineOut('b'); ignore=s~close
call check nextFails(changed,'size changed'),'growth refused'
call check nextFails(changed,'not open'),'failed cursor remains failed'
call writeBytes root||'/close','a'||'0a'x
closed=.QueueMiJournalCursor~new(root||'/close',4,2)
call check closed~close,'early close'
call check nextFails(closed,'not open'),'early close not EOF'
say 'PASS assertions='assertions 'records='n 'bytes='cursor~bytesRead
exit 0
check: procedure expose assertions
 use arg yes,label
 assertions+=1
 if \yes then do
   say 'FAIL' label
   exit 1
 end
 return
writeBytes: procedure
 use arg p,b
 s=.stream~new(p)
 ignore=s~open('write replace')
 ignore=s~charOut(b)
 ignore=s~close
 return
fails: procedure
 use arg p,m,c,reason
 v=.QueueMiJournalCursor~new(p,m,c)
 return nextFails(v,reason)
nextFails: procedure
 use arg cursor,reason
 signal on syntax name expected
 line=cursor~nextLine
 signal off syntax
 return .false
expected:
 d=condition('O')['MESSAGE']
 signal off syntax
 return d~pos(reason)>0
::requires 'QueueMiJournalCursor.cls'
