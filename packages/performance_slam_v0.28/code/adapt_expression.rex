/* Architecture: Tom Dyer; coding: ChatGPT.
   Match observed speaking-event coactivation patterns to the author's
   requested expression, never infer an emotion or reuse source words.
   The author's channel signs and phrase/word timing remain authoritative.
   Protected articulation channels are not eligible. */
numeric digits 18
parse arg cuesFile libraryFile output
cues=.json~fromJsonFile(cuesFile)
lib=.json~fromJsonFile(libraryFile)
names=lib["channelNames"]
safe=.array~new
do n over names
 if \(n~left(5)=="mouth" & n~left(10)\=="mouthSmile" & n~left(10)\=="mouthFrown" & n~left(11)\=="mouthDimple") then safe~append(n)
end
used=.directory~new
do cue over cues["cues"]
 target=cue["face"];mx=0
 do n over target~allIndexes
  if safe~index(n)==.nil then raise syntax 88.900 array("Unsafe authored facial channel" n)
  mx=max(mx,abs(target[n]))
 end
 if mx=0 then iterate
 best=1e9;idx=0;selected=.nil
 do i=1 to lib["events"]~items
  e=lib["events"][i];ch=e["channel"]
  if e["speaking"]<>1 | e["listening"]<>0 | e["durationMs"]<120 | e["durationMs"]>2000 then iterate
  if \target~hasIndex(ch) then iterate
  if target[ch]<=0 | e["apexDelta"]<.05 then iterate
  if e["onsetMs"]>e["apexMs"] | e["apexMs"]>e["offsetMs"] then iterate
  if e["coactivation"]~items<>names~items then iterate
  sum=0
  do n over safe
   want=0;if target~hasIndex(n) then want=target[n]/mx
   have=max(-1.5,min(1.5,e["coactivation"][names~index(n)]/e["apexDelta"]))
   sum+=(want-have)**2
  end
  repeat=0;if used~hasIndex(i) then repeat=used[i]
  score=sum/safe~items+.10*abs(e["durationMs"]-700)/1000+.22*repeat
  if score<best then do;best=score;idx=i;selected=e;end
 end
 if selected==.nil then iterate
 if used~hasIndex(idx) then used[idx]+=1;else used[idx]=1
 /* Only adapt amplitudes of authored channels with compatible signs.
    Bound observed amplitude to the authored magnitude; do not add an
    unrequested motion or rewrite the protected jaw/lip geometry. */
 face=.directory~new
 do n over target~allIndexes
  a=target[n];have=selected["coactivation"][names~index(n)]
  if have*a>0 then do
   v=.65*a+.35*sign(a)*min(abs(a)*1.3,abs(have))
  end
  else v=a
  face[n]=v
 end
 cue["face"]=face
 cue["faceLeadMs"]=max(120,min(480,selected["apexMs"]-selected["onsetMs"]))
 cue["faceReleaseMs"]=max(160,min(720,selected["offsetMs"]-selected["apexMs"]))
 prov=.directory~new
 do k over .array~of("video","shot","channel","onsetMs","apexMs","offsetMs","durationMs")
  prov[k]=selected[k]
 end
 cue["expressionReference"]=prov
end
cues["expressionProfile"]=lib["profile"]
.json~toJsonFile(output,cues)
say "Adapted" used~items "distinct observed speaking expression events"
exit 0
::requires "json.cls"
