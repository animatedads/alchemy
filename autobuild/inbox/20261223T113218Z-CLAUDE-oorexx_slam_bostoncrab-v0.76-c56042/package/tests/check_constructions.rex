/* check_constructions.rex -- the constructions v0.60 to v0.76 read, and
 * the misreadings they removed, each pinned by its say-back or its unread
 * reason. Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-12.
 * Usage: rexx tests/check_constructions.rex   (from the package root)
 * Each case is one story line: SAID means the line is read and said back
 * as given; UNREAD means it is unread and its entry contains the text
 * given (a reason, or the words); NOTSAID means no proposition of the
 * line is said back as given (a misreading that must not come back). */
parse source . . me
pkg = filespec('location', me)'..'
sep = .File~separator
work = '/tmp/boston_constructions_' || date('S') || time('L')~changeStr(':', '')~changeStr('.', '')
call SysMkDir work
cases = .array~new
/* v0.60: lists */
call add 'Mara ate bread and milk.',                    'SAID',    'Mara ate bread and milk.'
call add 'Mara drank milk, water and milk.',            'SAID',    'Mara drank milk, water and milk.'
call add 'Tom, Mara and Leo were friends.',             'SAID',    'Tom, Mara and Leo were friends.'
call add 'Tom and Mara were friends.',                  'SAID',    'Tom and Mara were friends.'
call add 'Tom, Mara ran.',                              'UNREAD',  'unread front: tom'
/* v0.60: commas */
call add 'Mara sat, Tom ran.',                          'SAID',    'Mara sat.'
call add 'In 1943, Tom ran.',                           'UNREAD',  'unread front: in 1943'
call add 'Seen from the hill, the dog sat.',            'UNREAD',  'unread front: seen from the hill'
call add 'Tom reached the house, where the dog sat.',   'NOTSAID', 'Where do'
call add 'They were enormous, gleaming engines.',       'NOTSAID', 'They were enormous.'
/* v0.60: misreadings removed */
call add 'The work done.',                              'UNREAD',  'participle with no auxiliary: done'
call add 'The work done.',                              'NOTSAID', 'The work made.'
call add 'Tom took command of a submarine.',            'NOTSAID', 'Tom took of a submarine command.'
call add 'Tom took command of a submarine.',            'UNREAD',  'unread words: command of a submarine'
/* v0.60: words */
call add 'Mara ate bread for breakfast.',               'SAID',    'Mara ate bread for breakfast.'
call add 'Mara ate bread for Tom.',                     'SAID',    'Mara ate bread for Tom.'
call add 'Tom had 0.5 dogs.',                           'SAID',    'Tom had 0.5 dogs.'
call add 'Tom had 03 dogs.',                            'UNREAD',  'unread words: 03 dogs'
call add 'The sun shone.',                              'SAID',    'The sun shone.'
/* v0.61: spans of time */
call add 'Tom ran for 3 hours.',                        'SAID',    'Tom ran for three hours.'
call add 'Tom ran for an hour.',                        'SAID',    'Tom ran for an hour.'
call add 'Tom ran for two days.',                       'SAID',    'Tom ran for two days.'
call add 'Tom ran for 2.5 minutes.',                    'SAID',    'Tom ran for 2.5 minutes.'
call add 'Tom ran 3 hours.',                            'SAID',    'Tom ran for three hours.'
call add 'Tom ran an hour.',                            'SAID',    'Tom ran for an hour.'
call add 'Tom took the hours.',                         'SAID',    'Tom took the hours.'
/* v0.62: linking verbs */
call add 'Barnaby looked surprised.',                   'SAID',    'Barnaby looked surprised.'
call add 'Mara seemed tired.',                          'SAID',    'Mara seemed tired.'
call add 'The sky turned grey.',                        'SAID',    'The sky turned grey.'
call add 'Tom looked at the door.',                     'SAID',    'Tom looked at the door.'
call add 'Mara looked back at the bank.',               'SAID',    'Mara looked back at the bank.'
call add 'Tom was happy and tired.',                    'SAID',    'Tom was happy and tired.'
call add 'Tom was happy and tired.',                    'NOTSAID', 'Tom tired.'
call add 'Tom looked happy and tired.',                 'SAID',    'Tom looked happy and tired.'
call add 'Tom slipped and fell.',                       'SAID',    'Tom fell.'
/* v0.63: degree */
call add 'Mara was very happy.',                        'SAID',    'Mara was very happy.'
call add 'Mara was very happy.',                        'NOTSAID', 'Mara was happy.'
call add 'Mara seemed very tired.',                     'SAID',    'Mara seemed very tired.'
call add 'Mara was very happy and tired.',              'SAID',    'Mara was very happy and tired.'
/* v0.68: passives and reflexives */
call add 'The door was opened.',                         'SAID',    'The door was opened.'
call add 'The door was not opened.',                     'SAID',    'The door was not opened.'
call add 'The door was opened by Tom.',                  'SAID',    'Tom opened the door.'
call add 'The acorn was eaten by the dog.',              'SAID',    'The dog ate the acorn.'
call add 'The acorn was eaten by the river.',            'SAID',    'The acorn was eaten near the river.'
call add 'The door must be opened.',                     'SAID',    'The door must be opened.'
call add 'Mara was tired.',                              'SAID',    'Mara was tired.'
call add 'The boy is called Tom.',                       'NOTSAID', 'called'
call add 'The door opened itself.',                      'SAID',    'The door opened itself.'
call add 'Mara saw herself.',                            'SAID',    'Mara saw Mara.'
call add 'Tom looked at himself.',                       'SAID',    'Tom looked at Tom.'
call add 'The dog looked up and down.',                  'SAID',    'The dog looked up and down.'
call add 'The dog ran up and down the path.',            'UNREAD',  'unread words: and down the path'
/* v0.69: passives with a receiver, a closing adverb, and that-clauses */
call add 'Mara gave Tom a book.',                        'SAID',    'Mara gave Tom a book.'
call add 'Tom was given a book.',                        'SAID',    'Someone gave Tom a book.'
call add 'Tom was given a book by Mara.',                'SAID',    'Mara gave Tom a book.'
call add 'Mara sent Tom a book.',                        'SAID',    'Mara sent Tom a book.'
call add 'The door was opened yesterday.',               'SAID',    'The door was opened yesterday.'
call add 'The boy is called Tom.',                       'NOTSAID', 'Someone called'
call add 'Mara told Tom that the door was open.',        'SAID',    'Mara told Tom that the door was open.'
call add 'Tom was told that the door was open.',         'SAID',    'Someone told Tom that the door was open.'
call add 'Mara said that the door was open.',            'SAID',    'Mara said that the door was open.'
call add 'Mara watched Tom open the door.',              'SAID',    'Mara watched Tom open the door.'
/* v0.70: comparisons (REQ-00013853, lane slam-decision-index) */
call add 'Mara has two more acorns than Tom.',           'SAID',    'Mara had 2 more acorns than Tom.'
call add 'Mara has 3 fewer acorns than Tom.',            'SAID',    'Mara had 3 fewer acorns than Tom.'
call add 'Mara has more acorns than Tom.',               'SAID',    'Mara had more acorns than Tom.'
call add 'Mara is eight pounds lighter than Tom.',       'SAID',    'Mara was 8 pounds lighter than Tom.'
call add 'Mara is two years older than Tom.',            'SAID',    'Mara was 2 years older than Tom.'
call add 'Mara is older than Tom.',                      'SAID',    'Mara was older than Tom.'
call add 'Mara has twice as many acorns as Tom.',        'SAID',    'Mara had twice as many acorns as Tom.'
call add 'Mara has half as many acorns as Tom.',         'SAID',    'Mara had half as many acorns as Tom.'
call add 'A zoo has 3 times as many pythons as boas.',   'SAID',    'A zoo had 3 times as many pythons as boas.'
call add 'Mara has 3 times more acorns than Tom.',       'UNREAD',  'is said for both N times and N + 1 times'
call add 'Mara has two more zorbs than Tom.',            'UNREAD',  'zorbs'
call add 'Mara ate more bread.',                         'NOTSAID', 'than'
/* v0.71: number words in a row, and numbered things */
call add 'Mara had twenty five acorns.',                 'SAID',    'Mara had twenty five acorns.'
call add 'Mara had two hundred and fifty acorns.',       'SAID',    'Mara had two hundred and fifty acorns.'
call add 'Mara had ten thousand acorns.',                'SAID',    'Mara had ten thousand acorns.'
call add 'Mara had 3 hundred acorns.',                   'SAID',    'Mara had 3 hundred acorns.'
call add 'Mara had twenty thirty acorns.',               'NOTSAID', '50'
call add 'The second school had three acorns.',          'SAID',    'The second school had three acorns.'
/* v0.74 (Claude (Fable 5.2)): money, ages, "than Tom does", and a noun
   that is the verb of its clause */
call add 'Mara has $30.',                                'SAID',    'Mara had thirty dollars.'
call add 'Mara paid $5 for a pizza.',                    'SAID',    'Mara paid five dollars for a pizza.'
call add 'Mara has £30.',                                'UNREAD',  '£30'
call add 'Tom is 12 years old.',                         'SAID',    'Tom was 12 years old.'
call add 'Tom is 12 years old.',                         'NOTSAID', 'Tom was old.'
call add 'Mara has two more acorns than Tom does.',      'SAID',    'Mara had 2 more acorns than Tom.'
call add 'A pizza costs ten dollars.',                   'SAID',    'A pizza cost ten dollars.'
call add 'The release notes.',                           'UNREAD',  'the release notes'
/* v0.76: "if", numbers before "of", wholes, and what was dropped in silence */
call add 'If Mara ate two acorns.',                      'SAID',    'If Mara ate two acorns.'
call add 'Mara had 20 cups of flour.',                   'SAID',    'Mara had twenty cups of flour.'
call add 'Mara had 20 cups of flour.',                   'NOTSAID', 'a cups'
call add 'There were some baskets of apples.',           'SAID',    'There were some baskets of apples.'
call add 'Mara had a total of ten acorns.',              'SAID',    'Mara had ten acorns in total.'
call add 'There were ten acorns altogether.',            'SAID',    'There were ten acorns in total.'
call add 'Mara lost some of the acorns at the park.',    'SAID',    'Mara lost some of the acorns at the park.'
call add 'Mara made nine shirts yesterday.',             'SAID',    'Mara made nine shirts yesterday.'
call add 'Mara played tag with Tom on Monday.',          'SAID',    'Mara played tag with Tom on monday.'
call add 'It took Mara ten days to finish the book.',    'NOTSAID', 'The book took'
call add 'Mara got ten books.',                          'SAID',    'Mara got ten books.'
call add 'Mara arrived at the park at 3:20.',            'SAID',    'Mara arrived at the park at 3:20.'

/* one story, one line a case; the vocabulary compiled beside it */
lines = .array~new
do c over cases
  lines~append(c[1])
end
call writeLines work || sep'story.txt', lines
do f over .array~of('concepts.src', 'lexicon.src', 'lexicon_uk.src', 'rules.src')
  call copyFile pkg || sep || f, work || sep || f
end
call SysMkDir work || sep'wordnet'
do f over .array~of('concepts_wn.src', 'lexicon_wn.src', 'wn_map.words', 'wn_ili.words')
  call copyFile pkg || sep'wordnet'sep || f, work || sep'wordnet'sep || f
end
call (pkg || sep'compile.rex') work 'quiet'
call (pkg || sep'read_story.rex') work work || sep'out quiet'
r = .json~fromJsonFile(work || sep'out'sep'reading.json')

checks = 0
fails = 0
do i = 1 to cases~items
  c = cases[i]
  ln = .nil
  do l over r['lines']
    if l['line'] = i then ln = l
  end
  said = ''
  unread = ''
  if ln \== .nil then do
    if ln~hasIndex('read') then do x over ln['read']
      said = said '|' x['said']
    end
    if ln~hasIndex('unread') then do u over ln['unread']
      unread = unread '|' u
    end
  end
  checks = checks + 1
  select
    when c[2] == 'SAID' then ok = said~pos('|' c[3]) > 0
    when c[2] == 'NOTSAID' then ok = said~pos(c[3]) = 0
    otherwise ok = unread~pos(c[3]) > 0
  end
  if \ok then do
    fails = fails + 1
    say 'FAIL line' i '"'c[1]'"' c[2] '"'c[3]'"; said:' said~strip '; unread:' unread~strip
  end
end
call removeTree work
if fails = 0 then say 'PASS constructions:' checks 'checks'
else say 'FAIL constructions:' fails 'of' checks 'checks failed'
exit (fails > 0)

add:
  cases~append(.array~of(arg(1), arg(2), arg(3)))
  return

writeLines: procedure
  use arg path, a
  s = .Stream~new(path)~~open('write replace')
  do l over a
    s~lineout(l)
  end
  s~close
  return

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

removeTree: procedure
  use arg dir
  call SysFileTree dir'/*', 'f.', 'FOS'
  do i = 1 to f.0
    call SysFileDelete f.i
  end
  call SysFileTree dir'/*', 'g.', 'DOS'
  do i = g.0 to 1 by -1
    call SysRmDir g.i
  end
  call SysRmDir dir
  return

::requires 'json.cls'
