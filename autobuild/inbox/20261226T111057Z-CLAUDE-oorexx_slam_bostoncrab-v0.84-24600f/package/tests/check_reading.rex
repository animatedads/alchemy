/* check_reading.rex - a reading as objects and JSON (v0.43).              */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                        */
/* usage: rexx tests/check_reading.rex <story dir> ...                     */
/* For each story: the JSON read back writes the same JSON; no concept     */
/* name is unknown to the build; every line's propositions exist; each     */
/* proposition's segments give its said-back sentence; and each said-back  */
/* sentence seals as a Structured Utterance with its references.           */
call bostonFastCrypto   /* SHA-256 on Foreign Runtime (v0.48) */
parse arg dirs
fails = 0
checks = 0
do d over dirs~subWords
  rd = .Reader~new(d)
  rd~readFile(d'/story.txt')
  r = .BostonReading~new(rd, .nil, d'/story.txt')
  j = r~toJson
  r2 = .BostonReading~fromJson(j, rd)
  call check r2~toJson == j, d': the JSON read back writes the same JSON'
  call check r2~unknown~items = 0, d': no concept name unknown to this build ('r2~unknown~items')'
  call check \hasCid(j), d': no compiled concept id (C.nnnn) anywhere in the file'
  t = r2~tree
  props = t['propositions']
  call check props~items = rd~props~items, d': one entry per proposition, inside ones too ('props~items' of' rd~props~items')'
  placed = 0
  do ld over t['lines']
    if \ld~hasIndex('read') then iterate
    do e over ld['read']
      placed = placed + 1
      if \props~hasIndex(e['ref']~id) then call check .false, d': line' ld['line'] 'names' e['ref']~id 'that is not there'
    end
  end
  call check placed = rd~order~items, d': every proposition is on a line ('placed' of' rd~order~items')'
  bad = 0
  sealed = 0
  do pid over rd~order
    p = props[pid]
    s = ''
    do sd over p['segments']
      sep = ' '
      if sd~hasIndex('sep') then sep = sd['sep']
      s = s||sep||sd['text']
    end
    if s~strip('L') \== p['said']~strip then bad = bad + 1
    u = r2~utterance(pid)
    if u \== .nil then if u~sealed then sealed = sealed + 1
  end
  call check bad = 0, d': segments give the said-back sentence ('bad' differ)'
  call check sealed = rd~order~items, d': every said-back sentence seals as a Structured Utterance ('sealed' of' rd~order~items')'
end
say 'check_reading:' checks 'checks,' fails 'failed'
if fails > 0 then exit 1
exit 0

/* "C." or "X." followed by a digit, anywhere (v0.46: "agent.loc~C.0020"
   inside a string got past a check for '"C.') */
hasCid: procedure
  use arg t
  do pre over .array~of('C.', 'X.')
    p = t~pos(pre)
    do while p > 0
      if datatype(t~substr(p + 2, 1), 'W') then return .true
      p = t~pos(pre, p + 1)
    end
  end
  return .false

check: procedure expose fails checks
  use arg ok, what
  checks = checks + 1
  if ok then return
  fails = fails + 1
  say 'FAIL' what
  return

::requires 'reading.cls'
