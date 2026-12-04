/* Architecture: Tom Dyer | Coding: ChatGPT.
   Register exact source fingerprint, native format, and candidate shot cuts.
   SQL and FFmpeg libraries/processes accessed from ooRexx via python.cls. */
numeric digits 18
parse arg config
j=.json~fromJsonFile(config);db=.py~import("sqlite3")~connect(j["database"],.py~kw("timeout",60))
ignore=db~execute("PRAGMA foreign_keys=ON"); ignore=db~executescript(readAll("schema.sql"))
sp=.py~import("subprocess");hash=.py~import("hashlib")
file=.py~open(j["source"],"rb");sha=hash~file_digest(file,"sha256")~hexdigest~string;file~close
if db~execute("SELECT id FROM source WHERE id=? AND scan_status='complete'",.array~of(sha))~fetchone\==.nil then do
 say "Source already registered:" sha;db~close;exit 0
end
r=sp~run(.array~of("ffprobe","-v","error","-show_streams","-show_format","-of","json",j["source"]),.py~kw("capture_output",.true,"check",.true))
v=.json~fromJSON(r~stdout~string);video=.nil
do s over v["streams"];if s["codec_type"]=="video" then do;video=s;leave;end;end
if video==.nil then raise syntax 88.900 array("No video")
d=video["duration"]
if d==.nil | \datatype(d,"N") then do
 /* Matroska may have only a video-stream DURATION tag; the container
    duration can be longer than the picture (e.g. subtitle tail). */
 d=.nil
 tags=video["tags"]
 if tags\==.nil then if tags["DURATION"]\==.nil then do
  parse value tags["DURATION"] with hh ":" mm ":" ss
  if datatype(hh,"N") & datatype(mm,"N") & datatype(ss,"N") then d=hh*3600+mm*60+ss
 end
 if d==.nil then do
  /* Fallback: packet timestamps and packet durations of video stream only. */
  q=sp~run(.array~of("ffprobe","-v","error","-select_streams","v:0","-show_entries","packet=pts_time,duration_time","-of","csv=p=0",j["source"]),.py~kw("capture_output",.true,"check",.true))
  low=.nil;high=.nil
  do line over q~stdout~string~makeArray
   parse var line pts "," delta "," .
   if \datatype(pts,"N") then iterate
   if \datatype(delta,"N") then delta=0
   if low==.nil then do;low=pts;high=pts+delta;end
   low=min(low,pts);high=max(high,pts+delta)
  end
  if low\==.nil then d=high-low
 end
end
if d==.nil | \datatype(d,"N") then raise syntax 88.900 array("No usable video duration")
duration=round(d*1000)
title=j["sourceName"];if title==.nil then title=j["source"]
hint=j["channel"];if hint==.nil then hint=""
uri=j["sourceUri"];if uri==.nil then uri=""
ignore=db~execute("INSERT OR IGNORE INTO source(id,name,channel_hint,source_uri,duration_ms,width,height,fps) VALUES(?,?,?,?,?,?,?,?)",.array~of(sha,title,hint,uri,duration,video["width"],video["height"],video["avg_frame_rate"]))
/* Allow previously collected full native-frame scan logs. Otherwise scan here. */
if j~hasIndex("cutLog") then log=readAll(j["cutLog"])
else do
 r=sp~run(.array~of("ffmpeg","-hide_banner","-nostats","-threads",.py~str("2"),"-i",j["source"],"-an","-sn","-vf","scale=160:160:force_original_aspect_ratio=decrease:force_divisible_by=2,scdet=t=10","-f","null","-"),.py~kw("capture_output",.true,"check",.true))
 log=r~stderr~string
end
cuts=.array~of(.array~of(0,0));last=0
do line over log~makeArray
 if line~pos("lavfi.scd.time:")=0 then iterate
 parse var line "lavfi.scd.score:" score "," "lavfi.scd.time:" t
 if \datatype(t~strip,"N") then iterate
 ms=round(t*1000)
 /* Keep edits at least 320ms apart, retain all other candidates for review.
    The score is an image-change candidate, NOT a verified editorial cut. */
 if ms-last<320 | ms>=duration-200 then iterate
 cuts~append(.array~of(ms,score~strip));last=ms
end
/* Native-rate luminance flash scan. A near-white excursion returning to its
   local baseline is a candidate transition; do not train on edited frames. */
q=sp~run(.array~of("ffmpeg","-v","error","-nostdin","-threads",.py~str("2"),"-i",j["source"],"-an","-sn","-vf","scale=160:160:force_original_aspect_ratio=decrease:force_divisible_by=2,signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-","-f","null","-"),.py~kw("capture_output",.true,"check",.true))
lum=.array~new;t=0
do line over q~stdout~string~makeArray
 if line~pos("pts_time:")>0 then do;parse var line "pts_time:" tm; if datatype(tm~strip,"N") then t=round(tm*1000);end
 if line~pos("lavfi.signalstats.YAVG=")>0 then do
  parse var line "=" y
  if datatype(y~strip,"N") then lum~append(.array~of(t,y~strip))
 end
end
flashes=.array~new;i=1
do while i<=lum~items
 if lum[i][2]<205 then do;i+=1;iterate;end
 a=i;b=i;peak=lum[i][2]
 do while b<lum~items
  if lum[b+1][2]<205 then leave
  b+=1;peak=max(peak,lum[b][2])
 end
 i=b+1
 if lum[b][1]-lum[a][1]>1200 then iterate
 l=a;r=b;leftBase=peak;rightBase=peak
 do while l>1
  if lum[a][1]-lum[l-1][1]>1000 then leave
  l-=1;leftBase=min(leftBase,lum[l][2])
 end
 do while r<lum~items
  if lum[r+1][1]-lum[b][1]>1000 then leave
  r+=1;rightBase=min(rightBase,lum[r][2])
 end
 if peak-max(leftBase,rightBase)<45 then iterate
 l=a;r=b
 do while l>1
  if lum[l-1][2]<=leftBase+10 | lum[a][1]-lum[l-1][1]>1000 then leave
  l-=1
 end
 do while r<lum~items
  if lum[r+1][2]<=rightBase+10 | lum[r+1][1]-lum[b][1]>1000 then leave
  r+=1
 end
 lo=max(0,lum[l][1]-80);hi=min(duration,lum[r][1]+80)
 if hi-lo<120 | hi-lo>2500 then iterate
 flashes~append(.array~of(lo,hi,peak))
 ignore=db~execute("INSERT OR IGNORE INTO scene_transition VALUES(?,?,?,?,?,'candidate')",.array~of(sha,lo,hi,"white-flash",peak))
 say "Candidate white flash" lo hi "peak" peak
end
/* Merge hard cuts and mask boundaries. Mask edges reset landmark tracking. */
merged=.directory~new
do c over cuts;merged[c[1]]=c[2];end
do x over flashes;merged[x[1]]=0;merged[x[2]]=0;end
key=.array~new
do k over merged~allIndexes; if k<duration then key~append(k+0);end
sorted=.py~sorted(key);key=.array~new;do k over sorted;key~append(k~string);end
cuts=.array~new
do k over key;cuts~append(.array~of(k,merged[k]));end
do i=1 to cuts~items
 e=duration;if i<cuts~items then e=cuts[i+1][1]
 review="candidate"
 do x over flashes; if cuts[i][1]>=x[1] & e<=x[2] then review="transition-review";end
 ignore=db~execute("INSERT OR IGNORE INTO shot(source_id,ordinal,start_ms,end_ms,cut_score,review) VALUES(?,?,?,?,?,?)",.array~of(sha,i,cuts[i][1],e,cuts[i][2],review))
end
ignore=db~execute("UPDATE source SET scan_status='complete' WHERE id=?",.array~of(sha));db~commit;db~close
say "Registered" sha duration "ms;" cuts~items "candidate shots"
exit 0
readAll: procedure
 use strict arg path
 s=.stream~new(path);s~open("read");a=s~charin(1,s~chars);s~close;return a
round: procedure
 use strict arg x
 return trunc(x+.5)
::requires "python.cls"
::requires "json.cls"
