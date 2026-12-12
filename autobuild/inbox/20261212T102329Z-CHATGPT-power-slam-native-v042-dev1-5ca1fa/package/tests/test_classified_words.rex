/* Native ooRexx r13938: real Sydney ELVIS + independently-classified W/L/X. */
parse arg water heights
if water=='' then water='harbour_water.words'
if heights=='' then heights='harbour_heights.words'
checks=0
roles=.HarbourClassifiedWords~new(water)
call check roles~columns=226, '226 columns'
call check roles~rows=204, '204 rows'
call check roles~resolution=50, '50m resolution'
call check roles~waterCount=15669, 'real water count'
call check roles~landCount=29496, 'real land count'
call check roles~unknownCount=939, 'real nodata count'
call check roles~compatibleWith(heights),'height and water footprints identical'
call check roles~roleAt(0,0)=='X', 'out of range fails closed'
call check roles~roleAt(227,205)=='X', 'upper bound fails closed'
words=.HarbourWordsMGA~new(heights)
evidence=roles~evidence
scene=.HarbourWordsSceneTile~new(words,0.9,evidence)
call check scene~roleSource==water,'source provenance retained'
call check evidence~roleAt(1,1)==roles~roleAt(1,1),'first cell round trip'
landFound=0;waterFound=0;unknownFound=0
/* sample a cell on the same grid without claiming a scene coordinate */
do row=1 to 204
  do col=1 to 226
    role=roles~roleAt(col,row)
    select
      when role=='W' then waterFound+=1
      when role=='L' then landFound+=1
      otherwise unknownFound+=1
    end
    if role\=='X' then call check evidence~roleAt(col,row)==role,'categorical role roundtrip'
  end
end
call check landFound=roles~landCount,'land conservation'
call check waterFound=roles~waterCount,'water conservation'
call check unknownFound=roles~unknownCount,'unknown conservation'
say 'PASS' checks 'HarbourClassifiedWords assertions; ooRexx native W/L/X grid'
exit 0
check: procedure expose checks
 use arg yes,msg
 if \yes then do
   say 'FAIL' msg
   exit 2
 end
 checks+=1
 return
::requires 'HarbourClassifiedWords.cls'
::requires 'SlamHarbourWordsScene.cls'
