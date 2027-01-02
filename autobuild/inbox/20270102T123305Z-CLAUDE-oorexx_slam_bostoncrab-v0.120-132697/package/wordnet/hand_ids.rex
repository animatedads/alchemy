/* hand_ids.rex - give hand-built concepts their OEWN ids: adds the lines   */
/* of hand_ids.src to wn_map.words, as the last step of reimport.sh, so     */
/* that they do not change what the import makes. A synset the import       */
/* already gave to a concept stays that concept's when an id is looked up   */
/* (Lexicon: the first line stands); the hand concept still names its id.   */
/* Usage: rexx hand_ids.rex [wordnet dir]                                   */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                         */
parse arg wdir .
if wdir == '' then wdir = 'wordnet'
have = .StringTable~new
s = .Stream~new(wdir'/wn_map.words')~~open('read')
do while s~lines > 0
  parse value s~linein with . '|' g
  have[g~strip] = 1
end
s~close
o = .Stream~new(wdir'/wn_map.words')~~open('write append')
s = .Stream~new(wdir'/hand_ids.src')~~open('read')
n = 0
do while s~lines > 0
  ln = s~linein
  if ln~strip == '' | ln~left(1) == '#' then iterate
  parse var ln c '|' sid '|' .
  if have~hasIndex(c) then do
    say 'hand_ids:' c 'has an id from the import'
    iterate
  end
  o~lineout(sid'|'c)
  have[c] = 1
  n += 1
end
s~close
o~close
say 'hand concepts given their OEWN id:' n
