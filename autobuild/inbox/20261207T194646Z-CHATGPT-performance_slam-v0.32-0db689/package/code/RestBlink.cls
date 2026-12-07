/* Physiological idle blink. Measured rate, authored bilateral envelope.
   This is not a learned conversational reaction. */
::class RestBlink public
::attribute rate get
::attribute rateSource get
::attribute started get
::method init
 expose rate rateSource started elapsed phase seq interval lastTime quietSince
 use strict arg expr,profile
 rate=0;rateSource="none";started=0;elapsed=0;phase=0;seq=1;interval=0;lastTime=.nil;quietSince=.nil
 d=.ConversationDirector~new(expr,profile)
 x=expr["blinksPerMinute"];rateSource="general-observed"
 if d~listeningQualified then do;x=expr["listening"]["blinksPerMinute"];rateSource="listening-observed";end
 if x==.nil then do;rateSource="none";return;end
 if \x~datatype("N") then do;rateSource="none";return;end
 if x<=0 | x>90 then do;rateSource="none";return;end
 /* A conservative upper cap prevents detector overcounts from producing
    an incessant twitch. No source evidence means no authored rate. */
 rate=min(24,x);interval=60000/rate*.82
 return
::method advance
 expose rate started elapsed phase seq interval lastTime quietSince
 use strict arg t,own,quietRemaining
 if \t~datatype("W") | t<0 | \quietRemaining~datatype("W") | quietRemaining<0 then raise syntax 88.900 array("Invalid blink clock")
 if lastTime\==.nil then if t-lastTime<>40 then raise syntax 88.900 array("Non-contiguous blink clock")
 lastTime=t
 if own then do;phase=0;quietSince=.nil;return 0;end
 if quietSince==.nil then quietSince=t
 if rate=0 then return 0
 if t-quietSince<480 then return 0
 elapsed+=40
 if phase=0 & elapsed>=interval & quietRemaining>=240 then do
   phase=1;elapsed=0;started+=1
   factors=.array~of(.82,1.27,.94,1.12,.72,1.18)
   seq=seq//factors~items+1;interval=60000/rate*factors[seq]
 end
 if phase=0 then return 0
 pulse=.array~of(.18,.45,.78,.45,.18)
 v=pulse[phase];phase+=1;if phase>pulse~items then phase=0
 return v
::requires "ConversationDirector.cls"
