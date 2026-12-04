/* Architecture: Tom Dyer | Coding: ChatGPT.
   Renderer calibration in ooRexx: frame-space root translation only.
   Fixed camera and bone lengths; fit observed head/arm positions.
   All directions, face weights and gap labels remain unchanged. */
numeric digits 18
parse arg input output measurements
track=.json~fromJsonFile(input);rows=.json~fromJsonFile(measurements)
cam=.json~fromJsonFile("player/framing.json")["clips"]
report=.json~fromJsonFile("reports/framing_report.json")["clips"]
heads=readRows("data/framing/source_heads.jsonl")
raw=.directory~new
spec=.json~fromJsonFile("spec.json")
do c over spec["clips"]
 do r over readRows(c["raw"]);raw[r["t"]]=r;end
end
offsets=.array~new;bounds=.array~new
do i=1 to rows~items
 row=rows[i];f=track["frames"][row["frame"]+1];id=f["clip"];shot=cam[id]
 /* source full head proxy: calibrated margins from the three manually
    marked silhouettes in this shot, applied to each detected face oval */
 margins=.array~new
 do j=1 to 4
  estimates=.array~new
  do mark over report[id]["manualSilhouetteAnnotations"]
   b=pxBox(heads[mark[1]+1]["face"]["oval"]);span=b[3]-b[1]
   if j//2=0 then span=b[4]-b[2]
   estimates~append((mark[j+1]-b[j])/span)
  end
  estimates~sort; margins~append(estimates[2])
 end
 b=pxBox(heads[row["frame"]+1]["face"]["oval"]);w=b[3]-b[1];h=b[4]-b[2]
 tx=(b[1]+margins[1]*w+b[3]+margins[3]*w)/2
 ty=(b[2]+margins[2]*h+b[4]+margins[4]*h)/2
 actual=row["headBox"];hx=(actual[1]+actual[3])/2;hy=(actual[2]+actual[4])/2
 d=shot["position"][3]
 /* focal in pixels from exact camera configuration: use precomputed
    FOV evaluation via rxmath external library, no Python workload. */
 fl=180/RxCalcTan(shot["fov"]/2)
 k=fl/(d-row["head"][3]);weight=7
 nx=weight*k*(tx-hx);ny=weight*k*(hy-ty);den=weight*k*k+1
 loX=-8;hiX=8;loY=-8;hiY=8;pose=raw[f["sourceMs"]]["pose"]["image"]
 do side over .array~of("Left","Right")
  n=12;if side=="Right" then n=13
  do j=1 to 3
   a=pose[n+2*(j-1)];sx=a[1]*640;sy=a[2]*360
   if sx<0 | sx>640 | sy<0 | sy>360 then iterate
   p=row["armPoints"][side][j];k=fl/(d-p[3])
   x=320+k*(p[1]-shot["position"][1]);y=180-k*(p[2]-shot["position"][2])
   weight=.array~of(.8,1,1.5)[j]
   nx+=weight*k*(sx-x);ny+=weight*k*(y-sy);den+=weight*k*k
   if j=3 then do
    loX=max(loX,-x/k);hiX=min(hiX,(640-x)/k)
    loY=max(loY,(y-360)/k);hiY=min(hiY,y/k)
   end
  end
 end
 offsets~append(.array~of(nx/den,ny/den));bounds~append(.array~of(loX,hiX,loY,hiY))
end
do i=1 to offsets~items
 f=track["bodyFrames"][i];o=offsets[i];x=.6*o[1];y=.6*o[2];sum=.6
 if i>1 then if track["bodyFrames"][i-1]["clip"]==f["clip"] then do;x+=.2*offsets[i-1][1];y+=.2*offsets[i-1][2];sum+=.2;end
 if i<offsets~items then if track["bodyFrames"][i+1]["clip"]==f["clip"] then do;x+=.2*offsets[i+1][1];y+=.2*offsets[i+1][2];sum+=.2;end
 b=bounds[i];x=min(b[2],max(b[1],x/sum));y=min(b[4],max(b[3],y/sum))
 f["rootOffset"]=.array~of(x~format(,6),y~format(,6),0)
end
track["rootAnchor"]="Screen-space head and limb least-squares; same-cut 3-sample smoothing, +/-8cm bound and visible wrist constraints"
.json~toJsonFile(output,track)
say "Frame-space root offset generated for" offsets~items "native samples"
exit 0
readRows: procedure
 use strict arg path
 s=.stream~new(path);s~open("read");a=.array~new
 do while s~lines>0;line=s~linein;if line\=="" then a~append(.json~fromJSON(line));end
 s~close;return a
pxBox: procedure
 use strict arg b
 return .array~of(b[1]*640,b[2]*360,b[3]*640,b[4]*360)
::requires "json.cls"
::routine RxCalcTan external "LIBRARY rxmath RxCalcTan"
