/* build_dictionary.rex - the English dictionary of the text extender, from Open English WordNet.      */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Data: Open English WordNet 2025 (CC BY 4.0).    */
/* Reads oewn_lemmas.words and oewn_synsets.words, which Boston Crab's wordnet/build_oewn.rex makes  */
/* from the WordNet JSON, and writes three files, all plain text, a line an entry:                    */
/*   senses.txt     word|pos|numbers of its synsets, the most used first (pos n v a r)                */
/*   irregular.txt  form|pos|word        "mice|n|mouse", "swum|v|swim"                                */
/*   synsets.txt    number|pos|words, ; between|numbers of the synsets above it                       */
/* Usage: rexx tools/build_dictionary.rex <folder of the .words files> <folder to write>             */
parse arg from to .
if to == '' then do
  say 'usage: rexx tools/build_dictionary.rex <folder with oewn_*.words> <folder to write>'
  exit 2
end
number = .StringTable~new
count = 0
s = .Stream~new(from'/oewn_synsets.words')~~open('read')
do while s~lines > 0
  parse value s~linein with id '|' .
  count += 1
  number[id] = count
end
s~close
s~open('read')
out = .Stream~new(to'/synsets.txt')~~open('write replace')
do while s~lines > 0
  parse value s~linein with id '|' pos '|' members '|' above '|' .
  up = ''
  do a over above~subWords
    if number~hasIndex(a) then up = up number[a]
  end
  if pos == 's' then pos = 'a'
  out~lineout(number[id]'|'pos'|'members~lower~strip('T', ';')'|'up~strip)
end
s~close
out~close
words = .StringTable~new
odd = .StringTable~new
s = .Stream~new(from'/oewn_lemmas.words')~~open('read')
do while s~lines > 0
  parse value s~linein with word '|' pos '|' ids '|' forms
  word = word~lower
  if pos == 's' then pos = 'a'
  nums = ''
  do i over ids~subWords
    if number~hasIndex(i) then nums = nums number[i]
  end
  key = word'|'pos
  if words~hasIndex(key) then words[key] = words[key] nums~strip
  else words[key] = nums~strip
  do f over forms~subWords
    f = f~lower~changeStr('_', ' ')
    if f \== word then odd[f'|'pos'|'word] = 1
  end
end
s~close
call write to'/senses.txt', words, .true
call write to'/irregular.txt', odd, .false
say 'words' words~items ' irregular forms' odd~items ' synsets' count
exit 0

write: procedure
  use arg file, table, withValue
  o = .Stream~new(file)~~open('write replace')
  do k over table~allIndexes~sort
    if withValue then o~lineout(k'|'table[k])
    else o~lineout(k)
  end
  o~close
  return
