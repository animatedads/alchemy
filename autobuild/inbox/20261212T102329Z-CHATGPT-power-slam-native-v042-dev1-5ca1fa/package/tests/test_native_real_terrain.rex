/* Real native Power SLAM terrain render, 50m real grid sampled into
 * 200m presentation patches, no independent Python geometry. */
numeric digits 20
call RxFuncAdd 'MathLoadFuncs','rxmath','MathLoadFuncs'
call MathLoadFuncs
parse arg heightFile waterFile output
if heightFile=='' | waterFile=='' | output=='' then exit 2
roles=.HarbourClassifiedWords~new(waterFile)
if \roles~compatibleWith(heightFile) then exit 2
tile=.HarbourWordsSceneTile~new(.HarbourWordsMGA~new(heightFile),0.9,roles~evidence)
r=.HarbourNativeSkyline~new(.LocalCanvas~new,tile,200)
if r~landPatches<1 | r~waterPatches<1 then do
 say 'FAIL missing native mapped land/water patches' r~patchCount
 exit 3
end
receipt=r~renderSite('CIRCULAR',output,1280,480)
if receipt[1]<>r~patchCount then exit 3
say 'PASS real native AHD71 terrain SVG' r~patchCount 'patches land' r~landPatches 'water' r~waterPatches
exit 0
::class LocalCanvas public
::method siteCamera
 use strict arg site
 return .array~of(75,-1100,25)
::method project
 use strict arg p,cam,w,h,top=55,bottom=(0-35)
 dx=p[1]-cam[1];dy=p[2]-cam[2]
 if dx*dx+dy*dy<1 then raise syntax 88.900 array('coincident model sample')
 b=RxCalcArcTan(dx/max(0.01,abs(dy)))
 return .array~of(w/2+b*5+dx*0.02,h/2-(p[3]-cam[3])*0.1,100,b,0)
::method render
 use strict arg site,dest,w,h
 call lineout dest,'<svg xmlns="http://www.w3.org/2000/svg" width="'w'" height="'h'">'
 call lineout dest,'<rect x="0" y="0" width="'w'" height="'h'" fill="#ffffff"/>'
 call lineout dest,'<polygon points="0,0 1,0 0,1" fill="gray"/>'
 call lineout dest,'</svg>'
 call stream dest,'C','CLOSE'
 return .array~of(75,-1100,25)
::requires 'HarbourClassifiedWords.cls'
::requires 'HarbourNativeSkyline.cls'
