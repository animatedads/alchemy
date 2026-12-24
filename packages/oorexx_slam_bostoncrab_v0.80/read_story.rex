/* read_story.rex - read a story into concepts, check it, say it again;  */
/* writes <outdir>/reading.json (v0.46: nothing else).                    */
/* Usage: rexx read_story.rex datadir outdir [vocab=DIR] [quiet] [unknownKinds] */
/*   vocab=DIR: compiled words in DIR, not datadir; quiet: no summary   */
/*   line (v0.59, for BostonMcp.cls)                                    */
/*   unknownKinds: an unknown plural after a number ("28 marbles") is a */
/*   new kind, listed under kindsTaken in the reading (v0.71)          */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                       */
/* SHA-256 for the reading id on OpenSSL through Foreign Runtime, with
   crypto's native ooRexx as the fallover (v0.48) */
how = bostonFastCrypto()
if how~word(1) == 'native' then .error~lineout('crypto:' how)
parse arg dir outdir opts
if outdir~caselessStartsWith('vocab=') | outdir~lower == 'quiet' | outdir~lower == 'unknownkinds' then do
  opts = outdir opts
  outdir = ''
end
if outdir == '' then outdir = dir'/out'
vocab = dir
quiet = .false
kinds = .false
do opt over opts~subWords
  if opt~caselessStartsWith('vocab=') then vocab = opt~substr(7)
  else if opt~lower == 'quiet' then quiet = .true
  else if opt~lower == 'unknownkinds' then kinds = .true
end
call SysMkDir outdir
rd = .Reader~new(vocab)
rd~unknownKinds = kinds
rd~readFile(dir'/story.txt')

/* v0.46: the reading is written once, as reading.json (below). The text
   files of earlier versions (graph.words, entities.words, realised.txt,
   findings.txt, unread.txt, gloss_view.txt) were a testing kludge and are
   gone; rexx reading_view.rex <reading.json> [said|unread|findings|story]
   gives the text views when someone wants to read them. */

/* 1. findings, in English from ids */
rf = .Realiser~new(rd)
do id over rd~ents~allIndexes
  rf~seen[id] = 1
end
nc = .Directory~new
fTexts = .Array~new
do fd over rd~findings
  fTexts~append(render(fd, rf, rd, nc))
end

/* 2. the reading as JSON (v0.43): the source line by line, what each line
   said back, the propositions with their sentences cut into segments that
   keep their entity or concept, the entities and the findings. Concepts
   by name and OEWN synset, never C.nnnn. Built by the objects at the last
   moment; .BostonReading~fromJson reads it back into objects. */
jr = .BostonReading~new(rd, fTexts, dir'/story.txt')
call SysFileDelete outdir'/reading.json'
j = .Stream~new(outdir'/reading.json')~~open('write replace')
j~charout(jr~toJson)
j~lineout('')
j~close

if \quiet then say 'props:' rd~order~items '  entities:' rd~ents~items '  findings:' rd~findings~items '  unread:' rd~unread~items
exit 0

render: procedure
  use arg fd, rf, rd, nc
  t = fd['TYPE']
  select
    when t == 'PRONOUN-MISMATCH' then do
      p = fd['PROP']
      parse value fd['PRE'] with . '~' tgt
      return 'PRONOUN  "'fd['WORD']'" fits nobody here who can be' rf~verb(fd['EVENT'], 'ing') '(that needs the' rf~noun(tgt, .false)'). Only' rf~ent(fd['CHOSEN'], nc) 'fits. Read as:' rf~sentence(p)
    end
    when t == 'PRECONDITION-FAILS' then do
      p = fd['PROP']
      if fd['UNSURE'] == 1 then return 'UNSURE    'rf~sentence(p) '- that looks impossible, but a sentence about' rf~ent(fd['CHOSEN'], nc) 'just before was unread, so it may have changed.'
      w = fd['CHOSEN']
      parse value fd['PRE'] with . '.' op '=' r2
      wh = ''
      if fd['LOC'] \== .nil then wh = rf~pp('at', fd['LOC'], nc)
      if op == 'on-same' | op == 'within' then return 'NEEDS     'rf~sentence(p) '- but' rf~ent(w, nc) 'was' wh', not on that.'
      if fd['PRE']~pos('!~') > 0 then return 'NEEDS     'rf~sentence(p) '- but' rf~ent(w, nc) 'was' wh'.'
      if fd['PRE']~pos('~') > 0 then do
        parse value fd['PRE'] with . '~' tgt
        return 'NEEDS     'rf~sentence(p) '- but' rf~ent(w, nc) 'was' wh', not in the' rf~noun(tgt, .false)'.'
      end
      return 'NEEDS     'rf~sentence(p) '- but' rf~ent(w, nc) 'was' wh'.'
    end
    when t == 'WHICH' then do
      who = ''
      do b over fd['IDS']~makeArray(' ')
        if who \== '' then who = who', '
        who = who || rd~ents[b]~name
      end
      return 'WHICH?   "'fd['NAME']'" could be:' who
    end
    when t == 'BRIDGE' then return 'SAME?    "the' rf~noun(fd['CONCEPT'], .false)'" was taken as' describe(fd['A'], rf, rd, nc)', the nearest place of a sibling kind'
    when t == 'MAYBE-SAME' then return 'SAME?    ' describe(fd['A'], rf, rd, nc) 'may be' describe(fd['B'], rf, rd, nc)
    when t == 'CLAIM' then do
      p = fd['PROP']
      h = p['ROLES']['holder']
      return 'CLAIM    ' tf(fd['TRUE']) rf~sentence(p) '- at that point' rf~ent(h, nc) 'was' rf~pp('at', fd['LOC'], nc)'.'
    end
    when t == 'PREMISE' then do
      p = fd['PROP']
      w = fd['WHO']
      return 'PREMISE  ' tf(fd['TRUE']) rf~sentence(p) '- that order needs' rf~ent(w, nc) 'to be there; at that point' rf~ent(w, nc) 'was' rf~pp('at', fd['LOC'], nc)'.'
    end
    when t == 'RULE' then do
      /* story_rules.cls: why is words and the propositions they point at */
      w = ''
      do x over fd['WHY']
        if rd~props~hasIndex(x) then w = w '"'rf~sentence(rd~props[x])'"'
        else if x~left(5) == 'NOUN:' then w = w rf~noun(x~substr(6), .false)
        else w = w x
      end
      return left(fd['RULE'], 9) '('fd['VERDICT']')' rf~sentence(fd['PROP']) '-'w
    end
    when t == 'CONSISTENT' then return 'CHECK     (consistent)' rf~sentence(fd['PROP']) '- matches what we knew.'
    when t == 'CONFLICT' then return 'CHECK     (conflict)' rf~sentence(fd['PROP']) '- but it was' rf~pp('at', fd['OLD'], nc)'.'
    when t == 'COUNT' then do
      what = 'in all'
      if fd['WHAT'] == 'remaining' then what = 'still out (not buried)'
      cl = 'conflict'
      if fd['TRUE'] then cl = 'consistent'
      st = rf~sentence(fd['PROP'])
      st = st~changeStr('[someone]', 'one of the' fd['CLAIMED'] 'remaining' rf~noun(fd['CONCEPT'], .true))
      return 'COUNT     ('cl')' st '- the text says' fd['CLAIMED']'; the story world has' fd['ACTUAL'] rf~noun(fd['CONCEPT'], fd['ACTUAL'] \= 1) what'.'
    end
    when t == 'CONFLICT-NUMBER' then return 'NUMBER    (conflict)' rf~sentence(fd['PROP']) '- that thing already has another number.'
    when t == 'ANSWER' then return 'ANSWER   ' rf~sentence(fd['PROP']) 'answers' rf~sentence(fd['Q'])
    otherwise return t
  end

tf: procedure
  use arg b
  if b then return '(true)'
  return '(false)'

describe: procedure
  use arg id, rf, rd, nc
  en = rd~ents[id]
  adjs = ''
  do a over en~attrs~subWords
    adjs = adjs rf~w('A/'||a)
  end
  out = 'the' adjs~strip rf~noun(en~concept, en~plural)
  if en~loc \== '' then out = out '('rf~pp('at', en~loc, nc)')'
  return space(out)

::requires 'reader.cls'
::requires 'realiser.cls'
::requires 'reading.cls'
