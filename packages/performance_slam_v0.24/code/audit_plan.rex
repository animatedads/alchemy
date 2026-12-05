/* Architecture: Tom Dyer | Coding: ChatGPT.
   Read-only audit of the frozen Performance SLAM author/performer contract.
   Reports evidence, not an estimate of subjective annoyance or naturalness. */
numeric digits 18
parse arg input output
if input=="" | output=="" then call reject "Usage: audit_plan.rex INPUT OUTPUT"
plan=.json~fromJsonFile(input)
if \plan~isA(.array) then call reject 'Plan must be an array'
if plan~items=0 then call reject 'Empty plan'
validShapes=.array~of('open','point','mixed','closed-or-curled')
seen=.directory~new; prior=.nil; repeatRows=.array~new; cues=.array~new
lastEnd=0; exact=0; mixed=0; otherMismatch=0; consecutive=0
reuse=0; reuseDifferentShape=0; prepCount=0; totalPrep=0; totalStroke=0
holdBefore=0; holdAfter=0; outside=0; accentMax=0; shortestGap=.nil
do i=1 to plan~items
 q=plan[i]
 if \q~isA(.directory) then call reject 'Non-object cue' i
 mandatory=.array~of('index','startMs','endMs','offsetMs','activeMs','accentMs','referenceClip','shape','sourceHandShape')
 do k over mandatory
  if \q~hasIndex(k) then call reject 'Missing field' k 'in cue' i
 end
 do k over .array~of('index','startMs','endMs','offsetMs','activeMs','accentMs')
  if \q[k]~datatype('N') then call reject 'Invalid numeric field' k 'in cue' i
 end
 if q['index']<>i then call reject 'Out-of-order index' i
 t0=q['startMs']; t1=q['endMs']; offset=q['offsetMs']; stroke=q['activeMs']; accent=q['accentMs']; span=t1-t0
 prep=0
 if q~hasIndex('preparationMs') then prep=q['preparationMs']
 if \prep~datatype('N') then call reject 'Invalid preparation in cue' i
 if t0<>lastEnd | span<=0 | offset<0 | stroke<=0 | prep<0 | prep>offset then call reject 'Invalid phase timeline in cue' i
 /* A plan can overrun a slot by up to one quantization step; do not silently
    clip it. Preserve the discrepancy as an explicit invalid schedule. */
 if offset+stroke>span then call reject 'Stroke overruns slot in cue' i
 if prep>0 then do
  if \q~hasIndex('preparationClip') then call reject 'Missing preparation provenance in cue' i
  if q['preparationClip']=='' then call reject 'Empty preparation provenance in cue' i
  prepCount+=1
 end
 id=q['referenceClip']; wanted=q['shape']; actual=q['sourceHandShape']
 if id=='' then call reject 'Empty principal clip in cue' i
 if \validShapes~hasItem(wanted) | \validShapes~hasItem(actual) then call reject 'Unknown gesture shape in cue' i
 if wanted==actual then do; category='exact'; exact+=1; end
 else if wanted=='mixed' | actual=='mixed' then do; category='mixed-fallback'; mixed+=1; end
 else do; category='other-mismatch'; otherMismatch+=1; end
 if prior\==.nil then if prior==id then consecutive+=1
 if seen~hasIndex(id) then do
  prev=seen[id]; reuse+=1; gap=t0-prev['timeMs']
  if shortestGap==.nil then shortestGap=gap
  else shortestGap=min(shortestGap,gap)
  changed=(wanted\==prev['shape'])
  if changed then reuseDifferentShape+=1
  repeatRows~append(makeMap('clip',id,'priorCue',prev['cue'],'cue',i,'startGapMs',gap,'priorRequestedShape',prev['shape'],'requestedShape',wanted))
 end
 seen[id]=makeMap('cue',i,'timeMs',t0,'shape',wanted)
 principalStart=t0+offset; principalEnd=principalStart+stroke
 missed=max(0,principalStart-accent,accent-principalEnd)
 if missed>0 then outside+=1
 accentMax=max(accentMax,missed)
 before=offset-prep; after=span-offset-stroke
 totalPrep+=prep; totalStroke+=stroke; holdBefore+=before; holdAfter+=after
 r=makeMap('cue',i,'referenceClip',id,'shapeCategory',category,'slotMs',span,'holdBeforeMs',before,'preparationMs',prep,'strokeMs',stroke,'holdAfterMs',after,'plannedAccentOutsideStrokeMs',missed)
 cues~append(r); prior=id; lastEnd=t1
end
summary=makeMap('cueCount',plan~items,'durationMs',lastEnd,'uniquePrincipalClips',seen~items,'principalReuseCount',reuse,'adjacentPrincipalReuseCount',consecutive,'reuseWithChangedRequestedShape',reuseDifferentShape,'shortestReuseStartGapMs',shortestGap,'exactRequestedShapeCount',exact,'mixedFallbackCount',mixed,'otherShapeMismatchCount',otherMismatch,'preparationCount',prepCount,'preparationMs',totalPrep,'strokeMs',totalStroke,'holdBeforeMs',holdBefore,'holdAfterMs',holdAfter,'nominalHoldMs',holdBefore+holdAfter,'plannedAccentOutsideStrokeCount',outside,'maxPlannedAccentOutsideStrokeMs',accentMax)
result=makeMap('schema','performance-slam.plan-audit/1','summary',summary,'repeatedPrincipalClips',repeatRows,'cues',cues)
.json~toJsonFile(output,result)
say 'Audited' plan~items 'cues; exact' exact '; reused' reuse '; planned hold' holdBefore+holdAfter 'ms'
exit 0
makeMap: procedure
 d=.directory~new
 do j=1 to arg() by 2
  d[arg(j)]=arg(j+1)
 end
 return d
reject: procedure
 use arg reason
 say 'REJECTED:' reason
 exit 2
::requires 'json.cls'
