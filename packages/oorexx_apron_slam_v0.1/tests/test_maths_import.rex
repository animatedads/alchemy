/* Each public source package must import its own Maths dependency. */
numeric digits 30
checks=0
a=.ApronOrientation~fromYawDegrees(30)
b=.ApronRoadBasis~fromDegrees(90,0,0)
v=.ApronImageMotion~new(3,4,3,1000)
call near a~sine,.5,'1E-14','orientation sine'
call near a~cosine*a~cosine,.75,'1E-14','orientation cosine squared'
call near b~yawSin,1,'1E-14','road yaw sine'
call near b~pitchCos,1,'1E-14','road pitch cosine'
call near v~magnitude,5,'1E-14','motion magnitude'
say 'PASS Apron independent Maths imports='checks
exit 0
near: procedure expose checks
 use strict arg actual,expected,tolerance,label
 if abs(actual-expected)>tolerance then do
   say 'FAIL' label actual expected
   exit 1
 end
 checks+=1
 return
::requires '../src/ApronGeometry.cls'
::requires '../src/ApronRoadGeometry.cls'
::requires '../src/ApronTransientMotion.cls'
