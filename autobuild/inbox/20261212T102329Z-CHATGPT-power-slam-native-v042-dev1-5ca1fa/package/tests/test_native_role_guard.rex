/* Fail-closed synthetic role/height cases for r13938 and estate emulator. */
parse arg waterFile heightFile
if waterFile=='' | heightFile=='' then exit 2
checks=0
m=.HarbourClassifiedWords~new(waterFile)
call check m~compatibleWith(heightFile),'identical coordinate frames'
call check m~roleAt('bad',1)=='X','nonnumeric index unknown'
call check m~roleAt(-1,1)=='X','negative index unknown'
call check m~roleAt(1,9999)=='X','beyond grid unknown'
call check m~unknownCount>0,'source contains true unknowns'
call check m~landCount>0 & m~waterCount>0,'source contains mapped land AND water'
call check m~landCount+m~waterCount+m~unknownCount==m~rows*m~columns,'role conservation'
call check m~originE==330586.9 & m~originN==6259261.5,'MGA56 origin retained'
say 'PASS' checks 'role-grid refusal/provenance checks'
exit 0
check: procedure expose checks
  use arg result,what
  if \result then do
    say 'FAIL' what
    exit 2
  end
  checks+=1
  return
::requires 'HarbourClassifiedWords.cls'
