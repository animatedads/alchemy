/* Security admission regression for receiver/flight identifiers.
   Architecture: Tom Dyer. Code/tests: ChatGPT GPT-6. */
n=0
allowed='ABCxyz09_.:-'
do i=1 to length(allowed)
  if \.Wgs84Trajectory~validId(substr(allowed,i,1)) then call bad 'legal char refused'
  n+=1
end
badBytes='00 01 02 03 04 05 06 07 08 09 0a 0b 0c 0d 0e 0f 10 11 12 13 14 15 16 17 18 19 1a 1b 1c 1d 1e 1f 7f 80 ff'
do i=1 to words(badBytes)
  id='CELL'||x2c(word(badBytes,i))||'X'
  if .Wgs84Trajectory~validId(id) then call bad 'control admitted at' i
  n+=1
end
badChars=' !"#$%&()*+,/;<=>?@[\]^`{|}~'
do i=1 to length(badChars)
  if .Wgs84Trajectory~validId('X'||substr(badChars,i,1)) then call bad 'punctuation admitted at' i
  n+=1
end
if .Wgs84Trajectory~validId('') then call bad 'empty token admitted'
if .Wgs84Trajectory~validId(copies('X',65)) then call bad 'oversize token admitted'
n+=2
say 'PASS' n 'strict ASCII identity-admission assertions'
exit 0
bad: procedure
  parse arg msg
  say 'FAIL:' msg
  exit 2
::requires 'src/Wgs84Trajectory.cls'
