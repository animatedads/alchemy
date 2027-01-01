/* check_mcp.rex -- Boston Crab v0.59 MCP broker, through dispatch as the
 * ooRexx MCP Project Service calls a broker (no HTTP here).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-11.
 * Usage: rexx tests/check_mcp.rex WORKDIR   (from the package root)
 * The broker's answers are checked against the package's own runs: a
 * reading equals what read_story.rex writes for the same story, and an
 * order report equals the order case's expect.txt and expect.words. */
parse arg work .
if work = '' then work = '/tmp/boston_mcp_' || date('S') || time('L')~changeStr(':', '')~changeStr('.', '')
parse source . . me
pkg = filespec('location', me)'..'
sep = .File~separator
store = work || sep'store'
call SysMkDir work
fails = 0
checks = 0
b = .BostonMcpBroker~new(store, pkg)

/* 0. surface */
names = ''
do t over .BostonMcpBroker~tools
  names = names t[1]
end
call expect names~strip = 'boston.read boston.orders boston.claims boston.lint', 'four tools (got' names~strip')'
call expect .BostonMcpBroker~operation('boston.claims') = 'BOSTONCRAB.CLAIMS', 'boston.claims maps to its operation'
call expect .BostonMcpBroker~operation('boston_orders') = 'BOSTONCRAB.ORDERS', 'compat name boston_orders maps to the canonical operation'
call expect .BostonMcpBroker~operation('hold.check') = '', 'another broker''s tool is not Boston''s'

/* 1. authority: the principal, never clientInfo */
r = b~dispatch('BOSTONCRAB.LINT', args('source', 'say 1'), '')
call expect \r~ok & r~code = 'UNAUTHENTICATED', 'no principal, no answer'
r = b~dispatch('BOSTONCRAB.LINT', args('source', 'say 1'), '../TENANT-B')
call expect \r~ok & r~code = 'UNAUTHENTICATED', 'a principal that is not a plain id is refused (no path tricks)'
r = b~dispatch('BOSTONCRAB.EXECUTE', args('text', 'x'), 'TENANT-A')
call expect \r~ok & r~code = 'UNKNOWN_OPERATION', 'an unknown operation is refused'

/* 2. limits */
r = b~dispatch('BOSTONCRAB.READ', args('text', '   '), 'TENANT-A')
call expect \r~ok & r~code = 'INVALID_ARGUMENT', 'an empty text is refused'
r = b~dispatch('BOSTONCRAB.READ', args('text', copies('word ', 14000)), 'TENANT-A')
call expect \r~ok & r~code = 'TOO_LARGE', 'a text over 65,536 characters is refused'
r = b~dispatch('BOSTONCRAB.ORDERS', args('text', copies('x' || '0a'x, 2001)), 'TENANT-A')
call expect \r~ok & r~code = 'TOO_LARGE', 'a text over 2,000 lines is refused'
r = b~dispatch('BOSTONCRAB.READ', args('text', 'Mara is a girl.', 'cast', 'a|b'), 'TENANT-A')
call expect \r~ok & r~code = 'INVALID_ARGUMENT', 'a cast name with | is refused'

/* 3. boston.read equals read_story.rex on the same story */
story = readLines(pkg'/story_mara/story.txt')
r = b~dispatch('BOSTONCRAB.READ', args('text', join(story)), 'TENANT-A')
call expect r~ok, 'boston.read answers' r~detail
if r~ok then do
  rd = r~value['reading']
  call expect r~value['counts']['propositions'] > 0, 'the reading has propositions ('r~value['counts']['propositions']')'
  call expect r~value['counts']['lines'] = story~items, 'one reading line for each source line'
  /* the same story, read the usual way: words beside it, read_story.rex */
  ref = work || sep'ref_mara'
  call SysMkDir ref
  call copyFile pkg'/story_mara/story.txt', ref || sep'story.txt'
  do f over .array~of('concepts.words', 'lexicon.words', 'rules.words')
    call copyFile store || sep'vocab'sep || f, ref || sep || f
  end
  call (pkg'/read_story.rex') ref ref || sep'out quiet'
  want = .json~fromJsonFile(ref || sep'out'sep'reading.json')
  do k over .array~of('propositions', 'entities', 'findings')
    call expect .json~toJson(rd[k]) == .json~toJson(want[k]), 'boston.read' k 'equal read_story.rex''s'
  end
end
call expect leftover('TENANT-A') = 0, 'nothing is kept after a read'

/* 4. boston.orders equals the order cases' expected reports */
do case over .array~of('light_brigade', 'harbour_uk', 'fetch')
  d = pkg'/orders/'case
  cast = ''
  if SysFileExists(d'/cast.words') then cast = join(readLines(d'/cast.words'))
  r = b~dispatch('BOSTONCRAB.ORDERS', args('text', join(readLines(d'/story.txt')), 'cast', cast), 'TENANT-B')
  call expect r~ok, case': boston.orders answers' r~detail
  if \r~ok then iterate
  call expect join(r~value['report']) == join(readLines(d'/expect.txt')), case': the report equals expect.txt'
  call expect r~value['orders']~items > 0, case': orders found ('r~value['orders']~items')'
  if SysFileExists(d'/expect.words') then call expect sameOrders(r~value, readLines(d'/expect.words')), case': the orders equal expect.words, field by field'
end
call expect leftover('TENANT-B') = 0, 'nothing is kept after an order check'
r = b~dispatch('BOSTONCRAB.ORDERS', args('text', 'Mara is a girl.'), 'TENANT-B')
call expect r~ok, 'a situation with no order is answered' r~detail
if r~ok then call expect r~value['orders']~items = 0, 'and has no orders'

/* 4b. v0.74: what was not read is in the fields, not only in the report */
d = pkg'/orders/files'
r = b~dispatch('BOSTONCRAB.ORDERS', args('text', join(readLines(d'/story.txt')), 'cast', join(readLines(d'/cast.words'))), 'TENANT-B')
call expect r~ok, 'files: boston.orders answers' r~detail
if r~ok then do
  os = r~value['orders']
  call expect os~items = 4, 'files: four orders ('os~items')'
  call expect os[1]['read'] == .json~true & os[1]['verdict'] == 'REQUIRES CLARIFICATION', 'files: "Delete the file" is read, and asks which file'
  call expect os[1]['parts'][1]['action'] == 'delete', 'files: its action is delete ('os[1]['parts'][1]['action']')'
  call expect os[2]['read'] == .json~true & os[2]['verdict'] == 'CLEAR', 'files: "Rename the report" is read and clear'
  call expect os[3]['read'] == .json~false, 'files: an order with "frobnicate the wibble" is marked not read'
  call expect os[3]['unread']~items = 1, 'files: and says what was not read ('os[3]['unread']~items')'
  if os[3]['unread']~items = 1 then call expect os[3]['unread'][1]['words']~pos('frobnicate') > 0, 'files: by its words'
  call expect os[3]['parts'][1]['read'] == .json~false, 'files: the part is marked not read'
  call expect os[1]['unread']~items = 0, 'files: a read order has nothing unread'
end

/* 4c. v0.74: boston.claims */
sit = 'MacOS was an operating system.' || '0a'x || 'Linux was an operating system.'
r = b~dispatch('BOSTONCRAB.CLAIMS', args('old', 'The tests passed on macOS.', 'new', 'The tests passed on macOS and Linux.', 'situation', sit), 'TENANT-D')
call expect r~ok, 'boston.claims answers' r~detail
if r~ok then do
  v = r~value
  call expect v['read'] == .json~true, 'claims: both claims read'
  call expect v['verdict'] == 'WIDENED', 'claims: macOS to macOS and Linux is WIDENED ('v['verdict']')'
  call expect v['role'] == 'at', 'claims: at the place ('v['role']')'
  call expect v['text']~pos('linux') > 0, 'claims: and names what was added ('v['text']')'
  call expect v['old']['said'] == 'The tests passed on macOS.', 'claims: the old claim said back ('v['old']['said']')'
end
r = b~dispatch('BOSTONCRAB.CLAIMS', args('old', 'The tests passed on macOS.', 'new', 'The tests passed on macOS.', 'situation', sit), 'TENANT-D')
if r~ok then call expect r~value['verdict'] == 'SAME', 'claims: the same claim is SAME'
else call expect .false, 'claims: the same claim answers' r~detail
r = b~dispatch('BOSTONCRAB.CLAIMS', args('old', 'The tests passed on macOS.', 'new', 'The tests frobnicated the wibble on macOS.', 'situation', sit), 'TENANT-D')
call expect r~ok, 'claims: an unread claim still answers' r~detail
if r~ok then do
  v = r~value
  call expect v['read'] == .json~false, 'claims: a claim not read gives read false'
  call expect \v~hasIndex('verdict'), 'claims: and no verdict'
  call expect v['new']['read'] == .json~false & v['new']['why'] \== '', 'claims: with the reason ('v['new']['why']')'
  call expect v['old']['read'] == .json~true, 'claims: the claim that was read is marked read'
end
r = b~dispatch('BOSTONCRAB.CLAIMS', args('old', 'The tests passed.' || '0a'x || 'The dog ran.', 'new', 'The tests passed.'), 'TENANT-D')
call expect \r~ok & r~code = 'INVALID_ARGUMENT', 'claims: two sentences in old are refused'
r = b~dispatch('BOSTONCRAB.CLAIMS', args('old', 'The tests passed.'), 'TENANT-D')
call expect \r~ok & r~code = 'INVALID_ARGUMENT', 'claims: new is required'
call expect leftover('TENANT-D') = 0, 'nothing is kept after a comparison'

/* 5. a Ukrainian order: each reference said back in Ukrainian */
r = b~dispatch('BOSTONCRAB.ORDERS', args('text', join(readLines(pkg'/orders/harbour_uk/story.txt')), 'cast', readLines(pkg'/orders/harbour_uk/cast.words')), 'TENANT-B')
says = 0
if r~ok then do o over r~value['orders']
  says = says + o['says']~items
end
call expect says > 0, 'harbour_uk: references said back in Ukrainian ('says'), cast given as an array'

/* 6. boston.lint */
src = 'parse arg f' || '0a'x || 'c = .Crypto~new' || '0a'x || 'call c~lift(f, ''rx_pow_mod'', ''POWMOD'')'
r = b~dispatch('BOSTONCRAB.LINT', args('source', src, 'name', 'admission.rex'), 'TENANT-C')
call expect r~ok, 'boston.lint answers' r~detail
if r~ok then do
  p = r~value['pitfalls']
  call expect p~items = 1, 'one pitfall found ('p~items')'
  if p~items = 1 then do
    call expect p[1]['rule'] = 'P6' & p[1]['line'] = 3, 'P6 on line 3'
    call expect p[1]['fixed'] = 'c~lift(f, ''rx_pow_mod'', ''POWMOD'')', 'with the fixed line'
  end
  call expect r~value['report'][1]~pos('admission.rex:3: P6') = 1, 'the report names the file and line'
end
r = b~dispatch('BOSTONCRAB.LINT', args('source', 'say "clean" || (1 + 1)'), 'TENANT-C')
call expect r~ok & r~value['pitfalls']~items = 0, 'clean source has no pitfalls'

/* 7. the vocabulary is compiled once */
vf = store || sep'vocab'sep'concepts.words'
t1 = SysGetFileDateTime(vf)
call SysSleep 1.1
r = b~dispatch('BOSTONCRAB.READ', args('text', 'Mara is a girl.'), 'TENANT-A')
call expect r~ok & SysGetFileDateTime(vf) = t1, 'a second call uses the compiled vocabulary'
b2 = .BostonMcpBroker~new(store, pkg)
r = b2~dispatch('BOSTONCRAB.READ', args('text', 'Mara is a girl.'), 'TENANT-A')
call expect r~ok & SysGetFileDateTime(vf) = t1, 'so does a new broker on the same store'

/* 8. a store whose parents are missing is made, parents and all */
deep = work || sep'deep'sep'er'sep'store'
b3 = .BostonMcpBroker~new(deep, pkg)
call expect SysIsFileDirectory(deep), 'a store path with missing parents is made'
call expect b3~crypto == 'foreign.openssl.crypto' | b3~crypto == 'installed already', 'SHA-256 runs on the OpenSSL provider ('b3~crypto')'

if fails = 0 then say 'PASS BostonMcp:' checks 'checks'
else say 'FAIL BostonMcp:' fails 'of' checks 'checks failed'
exit (fails > 0)

expect:
  use arg ok, label
  checks = checks + 1
  if \ok then do
    fails = fails + 1
    say 'FAIL' label
  end
  return

args: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

readLines: procedure
  use arg path
  s = .Stream~new(path)~~open('read')
  a = s~arrayIn
  s~close
  return a

join: procedure
  use arg a
  return a~makeString('L', '0a'x)

copyFile: procedure
  use arg from, to
  s = .Stream~new(from)~~open('read')
  t = s~charin(1, s~chars)
  s~close
  call SysFileDelete to
  o = .Stream~new(to)~~open('write replace')
  o~charout(t)
  o~close
  return

leftover: procedure expose store sep
  use arg who
  call SysFileTree store || sep || who || sep'*', 'f.', 'BS'
  return f.0

/* the broker's orders against expect.words: every record, field by field */
sameOrders: procedure
  use arg value, lines
  i = 0
  do ln over lines
    if ln~strip = '' | ln~left(2) == '--' then iterate
    f = ln~makeArray('|')
    o = .nil
    do x over value['orders']
      if x['n'] = f[2] then o = x
    end
    if o == .nil then return .false
    select
      when f[1] == 'order' then if o['from'] \== f[3] | o['to'] \== f[4] then return .false
      when f[1] == 'end' then if o['verdict'] \== f[3] then return .false
      when f[1] == 'ref' then do
        hit = .false
        do r over o['refs']
          if r['i'] = f[3] & r['verdict'] == f[4] & r['words'] == f[5] then hit = .true
        end
        if \hit then return .false
      end
      when f[1] == 'part' then do
        hit = .false
        do p over o['parts']
          if p['i'] = f[3] & p['action'] == f[5] then hit = .true
        end
        if \hit then return .false
      end
      otherwise nop
    end
  end
  return .true

::requires 'BostonMcp.cls'
::requires 'json.cls'
