/* Input: prepared overlay folder, compiled by Boston's normal compiler.
   Output contains timestamps and aggregate graph scores, not subtitle text. */
parse arg root window
if root == '' then exit 2
r = .Reader~new(root)
m = .GraphTopicModel~new(root,r~cs)
if window == '' then window = 48
s = m~session(window)
scanner = .TopicModel~new
first = .table~new
firstDoc = .table~new
say 'timestamp|observed|matched|root-leaders|locked-topics'
do line over scanner~records(root'/captions.txt')
  parse var line stamp '|' text
  caption = s~observeCaption(stamp,text)
  active = s~active
  leaders = ''
  do rank over s~rank
    if rank~weight <= 0 then iterate
    leaders = leaders rank~node~id'='format(rank~weight,3,2)'/'rank~support
  end
  locked = ''
  do rank over active
    id = rank~node~id
    locked = locked id
    if \first~hasIndex(id) then first[id] = stamp
  end
  say stamp'|'s~observed'|'s~matched'|'leaders~strip'|'locked~strip
  do rank over s~active(.true)
    id = rank~node~id
    if \firstDoc~hasIndex(id) then do
      cueWords = ''
      do cue over rank~sources
        cueWords = cueWords cue~lexeme~lemma
      end
      firstDoc[id] = stamp'|'s~observed'|'cueWords~strip
    end
  end
end
  /* Document-wide locks are separate from the changing local window. */
say 'FIRST_LOCKS'
do id over first~allIndexes~sort
  say id first[id]
end
say 'DOCUMENT_FIRST_LOCKS timestamp|words|supporting lemmas'
do id over firstDoc~allIndexes~sort
  say id firstDoc[id]
end
say 'DOCUMENT_FINAL'
do rank over s~active(.true)
  say rank~node~id rank~support format(rank~weight,6,2)
end
say 'TOTAL_WORDS' s~observed 'MATCHED_WORDS' s~matched 'CONTENT_EVENTS' s~content
::requires 'GraphTopicFollower.cls'
::requires 'reader.cls'
