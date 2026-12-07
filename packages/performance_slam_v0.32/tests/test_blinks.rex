e=.directory~new;e["schema"]="performance-slam.expression-library/1";e["profile"]="p-000000000000";e["blinksPerMinute"]=28.6
b=.RestBlink~new(e,e["profile"])
if b~rate<>24 | b~rateSource\=="general-observed" then raise syntax 88.900 array("Rate cap")
count=0
do t=0 to 12000 by 40
 own=(t<2000 | (t>=7000 & t<9000))
 if t<7000 then rem=7000-t;else rem=12040-t
 if own then rem=0
 v=b~advance(t,own,rem)
 if own & v<>0 then raise syntax 88.900 array("Overwrote own eyelids")
 if v<0 | v>.78 then raise syntax 88.900 array("Invalid eyelid weight")
 if v>0 then count+=1
end
if b~started<1 | b~started>3 | count<>b~started*5 then raise syntax 88.900 array("Blink envelope not contained")
e["blinksPerMinute"]=.nil;b=.RestBlink~new(e,e["profile"])
do t=0 to 8000 by 40;if b~advance(t,.false,8040-t)<>0 then raise syntax 88.900 array("Invented missing blink rate");end
say "PASS: idle blink rate cap, complete envelope, own-speech protection, missing evidence"
exit 0
::requires "RestBlink.cls"
