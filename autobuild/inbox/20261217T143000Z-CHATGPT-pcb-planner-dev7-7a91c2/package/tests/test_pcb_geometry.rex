numeric digits 30
a=.PCBRoutePoint~new(0,0); b=.PCBRoutePoint~new(4,0)
c=.PCBRoutePoint~new(2,-1); d=.PCBRoutePoint~new(2,1)
if .PCBCopperGeometry~segmentDistance(a,b,c,d)<>0 then exit 1
c=.PCBRoutePoint~new(0,1); d=.PCBRoutePoint~new(4,1)
if .PCBCopperGeometry~segmentDistance(a,b,c,d)<>1 then exit 2
if .PCBCopperGeometry~segmentDistance(a,b,b,d)<>0 then exit 3
c=.PCBRoutePoint~new(3,4)
if .PCBCopperGeometry~segmentDistance(a,a,c,c)<>5 then exit 4
say 'PASS copper segment geometry: crossing, parallel, touch, degenerate'
::requires 'PCBPlanner.cls'
