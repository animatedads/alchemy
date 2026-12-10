/* reading_view.rex - a Boston Crab reading.json as text, for people.       */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                        */
/*                                                                          */
/* The reading is kept as objects and written as reading.json (v0.43); this */
/* flattens it to text only when someone wants to read it (v0.46). It needs */
/* json.cls alone, not the Reader.                                          */
/*                                                                          */
/* usage: rexx reading_view.rex <reading.json> [said|unread|findings|story|links|id] */
/*   said      each sentence said back, in the text's order                 */
/*   unread    each sentence not read, with the reason; then each read      */
/*             proposition that carries a note, as "P05: note"              */
/*   findings  each finding in English                                      */
/*   story     the source line by line: the text, then "  > " what was said */
/*             back from it and "  x " what was not read (the default)      */
/*   links     each claim joining two references (v0.47), one a line:       */
/*             "denotes E03 -> wikidata:Q42 (candidate, by X, 0.7)"          */
/*   id        the reading's id, sha256:<hex> (v0.47)                       */
parse arg file view .
if file == '' then do
  say 'usage: rexx reading_view.rex <reading.json> [said|unread|findings|story|links|id]'
  exit 1
end
if view == '' then view = 'story'
s = .Stream~new(file)
if s~open('read') \= 'READY:' then do
  say 'cannot read' file
  exit 1
end
text = s~charIn(1, s~chars)
s~close
r = .json~fromJson(text)
lines = r['lines']
props = r['propositions']
select
  when view == 'said' then do ld over lines
    if \ld~hasIndex('read') then iterate
    do e over ld['read']
      say e['said']
    end
  end
  when view == 'unread' then do
    do ld over lines
      if \ld~hasIndex('unread') then iterate
      do x over ld['unread']
        say x
      end
    end
    do ld over lines
      if \ld~hasIndex('read') then iterate
      do e over ld['read']
        pid = e['ref']['proposition']
        if props[pid]~hasIndex('note') then say pid':' props[pid]['note']
      end
    end
  end
  when view == 'findings' then do f over r['findings']
    if f~hasIndex('text') then say f['text']
    else say ''
  end
  when view == 'story' then do ld over lines
    if ld~hasIndex('heading') then say '#' ld['heading']
    else say ld['text']
    if ld~hasIndex('read') then do e over ld['read']
      say '  >' e['said']
    end
    if ld~hasIndex('unread') then do x over ld['unread']
      say '  x' x
    end
  end
  when view == 'links' then do
    if \r~hasIndex('links') then exit 0
    do l over r['links']
      t = l['link'] refText(l['from'], r['id']) '->' refText(l['to'], r['id']) '('l['status']', by' l['by']
      if l~hasIndex('score') then t = t',' l['score']
      say t')'
    end
  end
  when view == 'id' then do
    if r~hasIndex('id') then say r['id']
  end
  otherwise do
    say 'unknown view' view': said, unread, findings, story, links or id'
    exit 1
  end
end
exit 0

/* a reference as a short word: E03 (or E03@ and the first 12 of another
   reading's hash), P05, a concept's name, wikidata:Q42, enwiki:123@456 */
refText: procedure
  use arg rf, own
  if \rf~isInstanceOf(.Directory) then return rf
  do kind over .array~of('entity', 'proposition')
    if rf~hasIndex(kind) then do
      t = rf[kind]
      if rf~hasIndex('reading') then if rf['reading'] \== own then t = t'@'rf['reading']~substr(8, 12)
      return t
    end
  end
  if rf~hasIndex('concept') then return rf['concept']
  if rf~hasIndex('wikidata') then return 'wikidata:'rf['wikidata']
  if rf~hasIndex('wikipedia') then do
    t = rf['wikipedia']
    if rf~hasIndex('pageid') then t = t':'rf['pageid']
    if rf~hasIndex('revision') then t = t'@'rf['revision']
    return t
  end
  return '?'
::requires 'json.cls'
