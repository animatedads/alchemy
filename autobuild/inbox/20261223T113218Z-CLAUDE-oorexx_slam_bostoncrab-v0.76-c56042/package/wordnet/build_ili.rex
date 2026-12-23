/* build_ili.rex - the Interlingual Index id of each synset Boston imported */
/* (v0.50, for ChatGPT's Knowledge Field, REQ-00008713).                     */
/* Reads Open English WordNet 2025 JSON (CC BY 4.0) with json.cls: each     */
/* synset file (not entries-*.json, not frames.json) maps synset id to an   */
/* object whose "ili" key holds its ILI id (i1, i2, ...). Writes            */
/* wordnet/wn_ili.words: provenance lines starting "#", then "synset|ili"   */
/* for every synset in wordnet/wn_map.words that has one. A synset with no  */
/* ILI in the source has no line: readers treat it as no ILI.               */
/* Usage: rexx wordnet/build_ili.rex <oewn json dir> [wordnet dir]          */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                         */
parse arg jdir wdir .
if wdir == '' then wdir = 'wordnet'
want = .StringTable~new
s = .Stream~new(wdir'/wn_map.words')~~open('read')
do while s~lines > 0
  parse value s~linein with sid '|' .
  if sid~strip \== '' then want[sid~strip] = ''
end
s~close
say 'synsets in wn_map:' want~items
call SysFileTree jdir'/*.json', 'f.', 'FO'
got = 0
do i = 1 to f.0
  nm = filespec('name', f.i)
  if nm~left(8) == 'entries-' | nm == 'frames.json' then iterate
  d = .json~fromJsonFile(f.i)
  n = 0
  do sid over d~allIndexes
    if \want~hasIndex(sid) then iterate
    e = d[sid]
    if \e~isA(.Directory) & \e~isA(.StringTable) then iterate
    if \e~hasIndex('ili') then iterate
    want[sid] = e['ili']
    n += 1
  end
  got += n
  say nm':' n 'ILI ids'
end
o = .Stream~new(wdir'/wn_ili.words')~~open('write replace')
o~lineout('# wn_ili.words: the Interlingual Index id of each synset in wn_map.words that has one.')
o~lineout('# Source: Open English WordNet 2025 (CC BY 4.0), JSON release, each synset''s "ili" key.')
o~lineout('# Written by wordnet/build_ili.rex (Boston Crab v0.50). Format: synset|ili.')
o~lineout('# Use an ILI only as a candidate join (for example to Wikidata P8814): compare members and gloss before accepting.')
none = ''
do sid over want~allIndexes~sort
  if want[sid] == '' then none = none sid
end
/* tests/check_wn_map.sh holds every synset in wn_map.words to a line here
   or to this list, so an import that adds synsets without rebuilding this
   file fails the test */
o~lineout('# no ILI in the source:' none~strip)
do sid over want~allIndexes~sort
  if want[sid] \== '' then o~lineout(sid'|'want[sid])
end
o~close
say 'wrote' got 'of' want~items 'to' wdir'/wn_ili.words'
::requires 'json.cls'
