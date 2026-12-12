/* Canonical ooRexx Maths v0.21 integration gate (never a local Maths shim).
 * Run under Autobuilder with REXX_PATH containing Maths/rexx and this src.
 * Uses only synthetic camera/plate dimensions and numerical references.
 */
numeric digits 30
checks=0
ctx=.MathContext~decimal(30)
call near .Maths~sqrt(100,ctx),10,'0.000000000000001','canonical Math sqrt'
basis=.ApronRoadBasis~fromDegrees(0,0,0,ctx)
call near basis~yawSin,0,'0.000000000000001','Maths zero yaw sin'
call near basis~yawCos,1,'0.000000000000001','Maths zero yaw cos'
call near basis~pitchSin,0,'0.000000000000001','Maths zero pitch sin'
call near basis~rollCos,1,'0.000000000000001','Maths zero roll cos'
basis90=.ApronRoadBasis~fromDegrees(90,0,0,ctx)
call near basis90~yawSin,1,'0.000000000000001','Maths quadrant yaw sin'
call near basis90~yawCos,0,'0.000000000000001','Maths quadrant yaw cos'
orientation=.ApronOrientation~fromYawDegrees(90,ctx)
call near orientation~sine,1,'0.000000000000001','Maths original car orientation sine'
call near orientation~cosine,0,'0.000000000000001','Maths original car orientation cosine'
cam=.ApronRoadCamera~new(2560,1440,1000,1000,4,basis)
road=.ApronRoadSection~new(6.4,0)
car=.ApronRoadCarBox~new
scene=.ApronRoadScene~new(cam,road,car,8,0,0)
dims=scene~platePixelDimensions(.5,ctx)
call yes dims[1]>0 & dims[2]>0,'real Maths projection dimensions'
sq=scene~platePixelDimensionsSquared(.5)
call near dims[1]*dims[1],sq[1],'0.0000001','Maths width sqrt squares back'
call near dims[2]*dims[2],sq[2],'0.0000001','Maths height sqrt squares back'
shot=.ApronPlateExposureSampler~new~evaluate(scene,.5,1000)
call equal 7,shot~slots~items,'new slot oracle coexists with Maths'
say 'PASS Apron dev6 canonical MathsBootstrap integration='checks
exit 0
near: procedure expose checks
 use strict arg actual,expected,tolerance,label
 if abs(actual-expected)>tolerance then call fail label
 checks+=1
 return
yes: procedure expose checks
 use strict arg p,label
 if \p then call fail label
 checks+=1
 return
equal: procedure expose checks
 use strict arg expected,actual,label
 if expected<>actual then call fail label
 checks+=1
 return
fail: procedure
 use strict arg m
 say 'FAIL:'m
 exit 1
::requires '../src/ApronPlateExposure.cls'
::requires '../src/ApronGeometry.cls'
::requires 'MathsBootstrap.cls'
