/* make_service_requests.rex - requests for grid/BostonReaderService.cls    */
/* (v0.56). Architecture: Tom Dyer. Code: Claude (Opus 5.5).                */
/* usage: rexx grid/make_service_requests.rex <job data file> <out file>    */
/* Each story row of the job data becomes a read request ("read" in place */
/* of "##BOSTON-STORY##", which the grid would take for a comment); after every      */
/* fourth, an "id" question about the story read two before and a "count". */
/* Deterministic: made again from the same data, the same file.            */
parse arg data out
s = .Stream~new(data)~~open('read')
rows = .Array~new
do while s~lines > 0
  ln = s~linein
  if ln~word(1) == '##BOSTON-STORY##' then rows~append(ln)
end
s~close
o = .Stream~new(out)~~open('write replace')
o~lineout('# Requests for grid/BostonReaderService.cls, one a line; line k (comments aside) is request r<k>.')
o~lineout('# Made by grid/make_service_requests.rex from' filespec('name', data)'. Claude (Opus 5.5).')
o~lineout('id story2')
n = 0
do k = 1 to rows~items
  o~lineout('read' rows[k]~subWord(2))
  n += 1
  if k // 4 = 0 then do
    o~lineout('id' rows[k - 2]~word(2))
    o~lineout('count')
    n += 2
  end
end
o~lineout('count')
o~close
say 'wrote' n + 2 'requests to' out
