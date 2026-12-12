/* Read a path-sorted union: Git and alternative SHA-256, then relative path. */
service=.ApiReview~new
seen=.set~new
do while lines()>0
  parse pull lhs rhs path
  if path == '' | seen~hasIndex(path) then do
    say 'INVALID PATH' path
    exit 2
  end
  seen~put(path)
  outcome=service~handle('PAIR' lhs rhs,.nil)
  if outcome \== 'SAME' then say outcome path
end
say service~handle('SUMMARY',.nil)
parse value service~state with same changed leftOnly rightOnly invalid
if invalid>0 | seen~items==0 then exit 2
if changed+leftOnly+rightOnly>0 then exit 1
exit 0
::requires 'ApiReview.cls'
