/* Continuation and framing regressions. */
s=.ThreeWay~new
h=copies('1',64)
k=copies('2',64)
call check 'BEGIN 0','INVALID'
call check 'BEGIN 4','OPEN 4'
call check 'FILE - - - a','INVALID'
call check 'FILE - - 'h' ../test','INVALID'
call check 'FILE - - 'h' a path','RIGHT'
call check 'END','INCOMPLETE 1 4'
call check 'FILE - - 'h' a path','ORDER'
call check 'FILE - - 'h' A','ORDER'
call check 'FILE 'h' - - b','SHARED'
call check 'FILE 'h' - 'k' c','CONFLICT'
call check 'FILE 'h' - 'h' d','LEFT'
call check 'FILE - - 'h' e','FULL'
call check 'END','REVIEW 0 1 1 1 1'
call check 'BEGIN 1','CLOSED'
call check 'STATUS','DONE 4 4 0 1 1 1 1'
s=.ThreeWay~new
call check 'BEGIN 1','OPEN 1'
call check 'FILE 'h h h' unchanged','UNCHANGED'
call check 'END','COMPLETE 1 0 0 0 0'
say 'PASS replay, truncation, ordering, deletion and edit conflicts'
exit 0
check:
  use strict arg line,want
  prior=s~state
  got=s~handle(line,.nil)
  if got\==want then do
    say line 'expected' want 'got' got
    exit 1
  end
  if wordpos(word(got,1),'INVALID ORDER FULL CLOSED INCOMPLETE')>0 then if prior\==s~state then exit 2
  saved=s~state
  s=.ThreeWay~new
  s~state=saved
  return
::requires 'ThreeWay.cls'
