// Narrow overlay on the frozen v0.28 ooRexx controller.
// The renderer, source motion and facial expression logic are unchanged.
import {readFileSync,writeFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
const [input,output]=process.argv.slice(2);
let s=readFileSync(input,'utf8');
if(createHash('sha256').update(s).digest('hex')!=='da92dd7c67de8c2b545cb7922dbf5172288ff1788174e5fa1892bf1e177d19af')throw Error('Unexpected v0.28 composer');
const anchor='if c["planOnly"]=="yes" then do;.json~toJsonFile(c["plan"],plan);exit 0;end';
if(s.split(anchor).length!==2)throw Error('Composer anchor changed');
s=s.replace(anchor,`/* v0.30: modify only already selected stroke timing. Reconstruct the
   same source, expression and semantic plan from the original inputs. */
schedule=.json~fromJsonFile(c["timingSchedule"])
if schedule~items<>plan~items then raise syntax 88.900 array("Timing schedule count mismatch")
do i=1 to plan~items
 d=plan[i];r=schedule[i]
 if r["index"]<>i | r["referenceClip"]\\==d["referenceClip"] | r["originalOffsetMs"]<>d["offsetMs"] | abs(r["originalTargetFraction"]-d["targetMotionAnchorFraction"])>1e-10 | r["activeMs"]<>d["activeMs"] then raise syntax 88.900 array("Frozen timing plan identity mismatch")
 sf=d["sourceMotionAnchorFraction"];tf=r["targetFraction"];offset=r["offsetMs"];old=d["offsetMs"];active=d["activeMs"];slot=d["endMs"]-d["startMs"]
 if offset//40<>0 | offset<0 | offset+active>slot | offset-old>240 | old-offset>320 | tf<sf/1.5-1e-10 | tf>1-(1-sf)/1.5+1e-10 then raise syntax 88.900 array("Correction outside source timing bounds")
 if d["preparationMs"]>0 then do
  pd=d["preparationSourceEndMs"]-d["preparationSourceStartMs"]
  if offset<480 | pd<offset*.5 | pd>offset*1.5 then raise syntax 88.900 array("Preparation speed outside bounds")
  d["preparationMs"]=offset;d["preparationJoinMs"]=min(480,40*trunc(offset/120))
 end
 else if old==0 & offset>160 then raise syntax 88.900 array("Excessive added static hold")
 cross=r["bodyCrossfadeMs"]
 if cross<profile["crossfadeMs"] | cross>min(960,slot) | cross//40<>0 then raise syntax 88.900 array("Body transition outside bounds")
 d["bodyCrossfadeMs"]=cross
 d["offsetMs"]=offset;d["targetMotionAnchorFraction"]=tf
 d["targetMotionAnchorMs"]=d["startMs"]+offset+tf*active
 d["plannedAccentErrorMs"]=abs(d["targetMotionAnchorMs"]-d["accentMs"])
end
`+anchor);
const bodyFade='if oldBody\\==.nil then if oldBody~hasIndex(n) then qq=nlerp(oldBody[n],qq,fade)';
if(s.split(bodyFade).length!==2)throw Error('Body transition anchor changed');
s=s.replace(bodyFade,'if oldBody\\==.nil then if oldBody~hasIndex(n) then qq=nlerp(oldBody[n],qq,smooth(min(1,local/d["bodyCrossfadeMs"])))');
writeFileSync(output,s);
