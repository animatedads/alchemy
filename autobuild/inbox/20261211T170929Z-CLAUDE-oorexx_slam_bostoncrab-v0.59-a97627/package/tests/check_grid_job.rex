/* check_grid_job.rex - Boston Crab's grid job reads through the Storage    */
/* Fabric and gives the readings read_story gives (v0.52).                 */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                         */
/* usage: rexx tests/check_grid_job.rex <job data file> [mode]              */
/*   mode ids (default): every story in the data, bound on the node from    */
/*     its pins (grid/BostonStorage.cls), must give the reading id that     */
/*     Reader~readFile gives reading the story from its folder; every lease */
/*     must be VERIFIED on foreign.openssl.crypto; no folder may be left in */
/*     the workspace; the job's add must be order-free.                     */
/*   mode stale: the store's copy of the first story changes after the      */
/*     store published it; the job must refuse (DIGEST_MISMATCH) and read   */
/*     nothing.                                                             */
/*   mode parts: the data split by rows into parts, as the grid splits it  */
/*     (rexxos_grid_emulator: per = ceil(rows / parts)), each part a job of */
/*     its own; together they give what the whole data gives (v0.54).       */
/*   mode moved: the store's copy changed before it published; the store    */
/*     no longer holds the pinned ref and the job must refuse.              */
parse arg data mode .
if mode == '' then mode = 'ids'
call bostonFastCrypto
s = .Stream~new(data)~~open('read')
text = s~charIn(1, s~chars)
s~close
/* the grid drops a data file's first line; so does this test */
text = text~substr(text~pos('0a'x) + 1)
job = .BostonReadJob~new(text, 1)
if mode == 'parts' then signal parts
if mode \== 'ids' then signal changed
fails = 0
total = job~zero
rev = job~zero
home = .Reader~home
do k = 1 to job~steps
  got = job~compute(k)
  parse var got nm '=' id
  dir = nm
  if nm == 'root' then dir = '.'
  rd = .Reader~new(home)
  rd~readFile(dir'/story.txt')
  want = .BostonReading~new(rd, .nil, nm)~id
  if id \== want then do
    say 'FAIL' nm': job' id 'but read_story' want
    fails += 1
  end
  total = job~add(total, got)
  rev = job~add(got, rev)
end
if total \== rev then do
  say 'FAIL add depends on order'
  fails += 1
end
leases = 0
do e over job~evidence
  leases += 1
  if e~word(2) \== 'VERIFIED' | e~word(e~words) \== 'foreign.openssl.crypto' then do
    say 'FAIL lease' e
    fails += 1
  end
end
call SysFileTree '/tmp/boston-fabric-*', 'left.', 'DO'
if left.0 > 0 then do
  say 'FAIL workspace left behind:' left.1
  fails += 1
end
say job~steps 'stories,' leases 'leases verified on foreign.openssl.crypto:' job~report(total)~word(1)
if fails > 0 then exit 1
say 'PASS grid job: every story bound from its Storage Fabric pins reads to the id read_story gives from its folder'
exit 0

/* the rows split among parts as the grid splits them (v0.54) */
parts:
whole = job~zero
do k = 1 to job~steps
  whole = job~add(whole, job~compute(k))
end
lines = text~makeArray('0a'x)
do n = 2 to 3
  per = (lines~items + n - 1) % n
  total = job~zero
  do i = 1 to n
    d = .MutableBuffer~new
    do k = (i - 1) * per + 1 to min(i * per, lines~items)
      d~append(lines[k]'0a'x)
    end
    pj = .BostonReadJob~new(d~string, 1)
    do k = 1 to pj~steps
      total = pj~add(total, pj~compute(k))
    end
  end
  if total \== whole then do
    say 'FAIL parts' n': split by rows gives' total~words 'readings, whole gives' whole~words
    exit 1
  end
end
say 'PASS parts: split by rows into 2 and 3 parts, each part alone, together they give the' whole~words 'readings of the whole data'
exit 0

/* a copy of the store's files, the first story's text changed in it */
changed:
root = SysTempFileName('/tmp/boston-store-?????')
call SysMkDir root
call SysMkDir root'/wordnet'
home = .Reader~home
do f over .Array~of('concepts.words', 'lexicon.words', 'rules.words', 'wordnet/wn_map.words', 'wordnet/wn_ili.words')
  call copy home'/'f, root'/'f
end
first = job~firstStory
dir = first
if first == 'root' then dir = '.'
call SysMkDir root'/'dir
call copy home'/'dir'/story.txt', root'/'dir'/story.txt'
if SysFileExists(home'/'dir'/cast.words') then call copy home'/'dir'/cast.words', root'/'dir'/cast.words'
store = .BostonStore~new('boston-store', root)~publishVocabulary
if mode == 'moved' then call edit root'/'dir'/story.txt'
store~publishStory(dir, first)
if mode == 'stale' then call edit root'/'dir'/story.txt'
.BostonFabric~transport = .StoragePeerInProcessTransport~new~bind('boston-store', store~service)
signal on syntax name refused
got = job~compute(1)
signal off syntax
say 'FAIL' mode': the job read a changed story:' got
call cleanup
exit 1
refused:
msg = condition('O')~message
call cleanup
call SysFileTree '/tmp/boston-fabric-*', 'left.', 'DO'
if left.0 > 0 then do
  say 'FAIL' mode': workspace left behind:' left.1
  exit 1
end
want = 'DIGEST_MISMATCH'
if mode == 'moved' then want = 'NOT_SERVED'
if msg~pos(want) = 0 then do
  say 'FAIL' mode': refused, but not with' want':' msg
  exit 1
end
say 'PASS' mode': the job refused:' msg~strip
exit 0

copy: procedure
  use arg from, to
  s = .Stream~new(from)~~open('read')
  t = s~charIn(1, s~chars)
  s~close
  o = .Stream~new(to)~~open('write replace')
  o~charOut(t)
  o~close
  return
/* one more word on the first line */
edit: procedure
  use arg f
  s = .Stream~new(f)~~open('read')
  t = s~charIn(1, s~chars)
  s~close
  p = t~pos('0a'x)
  o = .Stream~new(f)~~open('write replace')
  o~charOut(t~left(p - 1) 'Indeed.'t~substr(p))
  o~close
  return
cleanup:
  call SysFileTree root'/*', 'f.', 'FSO'
  do i = 1 to f.0
    call SysFileDelete f.i
  end
  call SysFileTree root'/*', 'f.', 'DSO'
  do i = f.0 to 1 by -1
    call SysRmDir f.i
  end
  call SysRmDir root
  return
::requires 'grid/BostonReadJob.cls'
::requires 'boston_crypto.cls'
