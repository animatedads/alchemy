/* Estate integration gate: original Power SLAM scene, genuine v0.41 arch,
 * real ELVIS heights, real independent map roles, ooRexx SVG output.
 */
numeric digits 20
call RxFuncAdd 'MathLoadFuncs','rxmath','MathLoadFuncs'
call MathLoadFuncs
parse arg heightFile waterFile outputFile
if heightFile=='' | waterFile=='' | outputFile=='' then exit 2
checks=0
roles=.HarbourClassifiedWords~new(waterFile)
call check roles~compatibleWith(heightFile),'role and DEM georeference match'
tile=.HarbourWordsSceneTile~new(.HarbourWordsMGA~new(heightFile),0.9,roles~evidence)
model=.HarbourOcclusionPanorama~new
r=model~configure
before=model~scene~boxes~items
count=.HarbourBridgeArch~apply(model~scene)
call check count==86,'86 native arch/hanger solids'
call check model~scene~boxes~items==before+86,'native model append only'
cam=model~siteCamera('BLUES_PT')
call check abs(cam[3]-85)<0.00001,'Blues Point camera roof plus two metres'
renderer=.HarbourNativeSkyline~new(model,tile,400)
call check renderer~patchCount>100,'classified terrain patches admitted'
call check renderer~landPatches>0,'mapped land visible'
call check renderer~waterPatches>0,'mapped water visible'
receipt=renderer~renderSite('BLUES_PT',outputFile,1280,480)
call check receipt[1]==renderer~patchCount,'SVG terrain emitted'
call check stream(outputFile,'C','QUERY EXISTS')\=='','ooRexx SVG exists'
seen=0;closed=0;tri=0;terrainPolygons=0;inTerrain=.false
 do while lines(outputFile)>0
  line=linein(outputFile)
  if pos('ELVIS_AHD71_CLASSIFIED_TERRAIN',line)>0 then do; seen+=1;inTerrain=.true;end
  if inTerrain & pos('stroke="none"',line)>0 & line~left(8)=='<polygon' then terrainPolygons+=1
  if inTerrain & line=='</g>' then inTerrain=.false
  if pos('</svg>',line)>0 then closed+=1
  if line~left(8)=='<polygon' then tri+=1
end
call stream outputFile,'C','CLOSE'
call check seen==1 & closed==1,'native terrain group and XML close'
call check tri>100,'native cuboid polygons emitted'
call check terrainPolygons>0,'terrain polygons present inside SVG group'
say 'PASS' checks 'Power SLAM native estate scene checks; bridge='count 'terrain='receipt[1]
exit 0
check: procedure expose checks
 use arg yes,description
 if \yes then do
   say 'FAIL' description
   exit 3
 end
 checks+=1
 return
::requires 'HarbourClassifiedWords.cls'
::requires 'HarbourNativeSkyline.cls'
::requires 'SlamHarbourOcclusion.cls'
::requires 'SlamHarbourBridgeArch.cls'
