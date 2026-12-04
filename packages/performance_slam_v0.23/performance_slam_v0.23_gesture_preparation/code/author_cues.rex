/* Architecture: Tom Dyer. Coding: ChatGPT.
   The author declares rhetorical intent, not rig rotations.
   Transport-neutral JSON Lines, one complete phrase per event.
   Validate against aligned acoustic words; extract only text for TTS.
   Offline entry point: no claim of streaming transport qualification. */
numeric digits 18
parse arg eventPath presetPath alignedPath cuePath textPath
presets=.json~fromJsonFile(presetPath)["presets"]
aligned=.nil
if alignedPath\=="-" then aligned=.json~fromJsonFile(alignedPath)["words"]
if aligned\==.nil then do
 previous=0
 do a over aligned
  if \a["startMs"]~datatype("W") | \a["endMs"]~datatype("W") then call invalid "Invalid acoustic time"
  if a["startMs"]<previous | a["endMs"]<=a["startMs"] then call invalid "Non-monotonic acoustic time"
  previous=a["endMs"]
 end
end
input=.stream~new(eventPath);input~open("read")
cues=.array~new;text="";count=0;seq=1;ended=0
do while input~lines>0
 line=input~linein
 if line~strip=="" then iterate
 if ended then call invalid "Event after end"
 e=.json~fromJson(line)
 if e["seq"]\==seq then call invalid "Missing, duplicate or out-of-order sequence"
 seq+=1
 if e["type"]=="end" then do;ended=1;iterate;end
 if e["type"]\=="phrase" then call invalid "Unexpected event type"
 phrase=e["text"];d=e["delivery"]
 if phrase==.nil | d==.nil then call invalid "Missing phrase or delivery"
 /* No author markup is admitted into TTS. Normalized ASCII word
    matching is explicit for this English pilot; Unicode/other
    tokenizer contracts must be versioned with the alignment backend. */
 normal=phrase~translate("       ","0a0d092c2e3a3b"x)~lower
 normal=normal~translate("      ","!?()-")
 if normal~strip=="" then call invalid "Empty phrase"
 if verify(normal,"abcdefghijklmnopqrstuvwxyz' ")<>0 then call invalid "Unsupported text/markup for English tokenizer"
 if text\=="" then if verify(text~right(1)~lower,"abcdefghijklmnopqrstuvwxyz'")==0 & verify(phrase~left(1)~lower,"abcdefghijklmnopqrstuvwxyz'")==0 then call invalid "Missing word boundary between phrases"
 n=normal~words
 if aligned\==.nil then do
  if count+n>aligned~items then call invalid "Text exceeds alignment"
  do j=1 to n
   if normal~word(j)\==aligned[count+j]["word"] then call invalid "Spoken text differs from aligned word" seq-1 j
  end
 end
 acc=d["accentWord"]
 if \acc~datatype("W") then call invalid "Nonintegral accentWord"
 if acc<1 | acc>n then call invalid "Accent outside phrase"
 shape=d["shape"]
 if .array~of("open","point","mixed","closed-or-curled")~hasItem(shape)==0 then call invalid "Unknown gesture category"
 energy=d["energy"]
 if \energy~datatype("N") then call invalid "Non-numeric energy"
 if energy<0 | energy>1 then call invalid "Energy outside 0..1"
 if \presets~hasIndex(d["affect"]) then call invalid "Unknown affect preset"
 if d["intent"]==.nil | d["intent"]~strip=="" then call invalid "Intent missing"
 p=presets[d["affect"]]
 cue=.directory~new;cue["firstWord"]=count+1;cue["lastWord"]=count+n;cue["accentWord"]=count+acc;cue["intent"]=d["intent"];cue["affect"]=p["label"];cue["shape"]=shape;cue["energy"]=energy+0;cue["height"]=p["height"];cue["asymmetry"]=p["asymmetry"];cue["face"]=p["face"]
 cues~append(cue);count+=n;text=text||phrase
end
input~close
if \ended then call invalid "Truncated event stream"
if aligned\==.nil then if count<>aligned~items then call invalid "Truncated alignment"
out=.directory~new;out["method"]="Author-declared phrase events, anchored to aligned words. Affect-to-rig mapping owned by Performer.";out["cues"]=cues
.json~toJsonFile(cuePath,out)
s=.stream~new(textPath);s~open("write replace");s~charout(text);s~close
if aligned==.nil then say "Validated" cues~items "author phrases and" count "text words; awaiting TTS timings"
else say "Validated" cues~items "author phrases and" count "aligned spoken words"
exit 0
invalid:
 parse arg msg
 say "REJECTED:" msg
 exit 2
::requires "json.cls"
