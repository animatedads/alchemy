// Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2).
// Renderer-only calibration; motion track is read-only. Coordinates 640x360.
const fs=require('fs'),path=require('path');
const root=path.resolve(process.argv[2]||path.join(__dirname,'..')),rawroot=process.argv[3]||path.join(root,'data'),dataRoot=path.join(root,'data/framing');
const track=JSON.parse(fs.readFileSync(root+'/player/body_motion.json')),world=JSON.parse(fs.readFileSync(dataRoot+'/world.json')),heads=fs.readFileSync(dataRoot+'/source_heads.jsonl','utf8').trim().split('\n').map(JSON.parse);
const raw=new Map();for(let i=0;i<4;i++)for(const line of fs.readFileSync(rawroot+'/'+i+'-raw.jsonl','utf8').trim().split('\n')){const r=JSON.parse(line);raw.set(r.t,r)}
// Visually marked full silhouette including hair and ears at 3 frames per cut.
const annotations=[[0,292,43,384,194],[27,242,45,350,185],[53,254,28,354,157],[54,278,29,375,161],[77,279,28,374,160],[99,261,39,359,161],[100,246,19,352,164],[123,226,26,340,166],[145,238,16,350,170],[146,259,31,355,161],[171,260,26,353,155],[195,287,26,379,151]];
const median=a=>{const b=a.slice().sort((a,b)=>a-b);return (b[Math.floor(b.length/2)]+b[Math.floor((b.length-1)/2)])/2},mean=a=>a.reduce((s,x)=>s+x,0)/a.length;
const size=b=>[b[2]-b[0],b[3]-b[1]],center=b=>[(b[0]+b[2])/2,(b[1]+b[3])/2],pix=p=>[p[0]*640,p[1]*360],oval=i=>heads[i].face.oval.map((x,j)=>x*(j%2?360:640)),box=a=>[Math.min(...a.map(p=>p[0])),Math.min(...a.map(p=>p[1])),Math.max(...a.map(p=>p[0])),Math.max(...a.map(p=>p[1]))];
const project=(p,c)=>[320+c.f*(p[0]-c.cx)/(c.d-p[2]),180-c.f*(p[1]-c.cy)/(c.d-p[2])],db=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
const old={cx:0,cy:139,d:183,f:180/Math.tan(16*Math.PI/180)},clipIds=[...new Set(track.frames.map(f=>f.clip))],result={},reports={};
let geometry={scale:1,chin:157},bestGlobal=null;
function solveAll(geometry,step=10,details=false){
 let total=0;const configs={},stats={};
for(const id of clipIds){
 const frames=track.frames.map((f,i)=>({...f,i})).filter(f=>f.clip===id),rows=world.filter(r=>track.frames[r.frame].clip===id),original=rows.find(r=>r.vertices).vertices;
 const extrema=[0,1,2].map(j=>[Math.min(...original.map(a=>a[j])),Math.max(...original.map(a=>a[j]))]);
 const subset=details?original:original.filter((p,i)=>i%5===0||[0,1,2].some(j=>extrema[j].includes(p[j])));
 const verts=subset.map(p=>[p[0]*geometry.scale,geometry.chin+(p[1]-157)*geometry.scale,p[2]*geometry.scale]);
 const marks=annotations.filter(a=>track.frames[a[0]].clip===id);
 // Use the detected oval every frame, expanded by the per-cut median of
 // the manually marked silhouette margins relative to oval width/height.
 const margins=[0,1,2,3].map(j=>median(marks.map(a=>{const b=oval(a[0]);return (a[j+1]-b[j])/size(b)[j%2]})));
 const sourceBoxes=frames.map(({i})=>{const b=oval(i);return b.map((v,j)=>v+margins[j]*size(b)[j%2])});
 const targetC=[0,1].map(j=>median(sourceBoxes.map(b=>center(b)[j]))),targetH=median(sourceBoxes.map(b=>size(b)[1])),targetW=median(sourceBoxes.map(b=>size(b)[0]));
 const sourceBox=[targetC[0]-targetW/2,targetC[1]-targetH/2,targetC[0]+targetW/2,targetC[1]+targetH/2];
 const z=mean(verts.map(p=>p[2]));
 function measure(c){
  const hb=box(verts.map(p=>project(p,c))),armErrors=[],wrists=[],elbows=[],shoulders=[],fingerErrors=[];
  let visibleWrists=0,insideWrists=0,visibleTips=0,insideTips=0,penalty=0;
  for(const row of rows){const r=raw.get(track.frames[row.frame].sourceMs),pose=r.pose.image;for(const [side,n] of [['Left',11],['Right',12]]){
   for(let k=0;k<3;k++){const s=pix(pose[n+2*k]),p=project(row.armPoints[side][k],c),e=db(s,p),w=[.6,1,2][k];const inFrame=s[0]>=0&&s[0]<=640&&s[1]>=0&&s[1]<=360;
     if(inFrame){armErrors.push(e*e*w);[shoulders,elbows,wrists][k].push(e);if(k===2){visibleWrists++;if(p[0]>=0&&p[0]<=640&&p[1]>=0&&p[1]<=360)insideWrists++;else penalty+=25*(Math.max(0,-p[0],p[0]-640)**2+Math.max(0,-p[1],p[1]-360)**2);}}
   }
   const h=r.hands.find(h=>h.matchedSide===side.toLowerCase());if(h&&row.fingertips[side].length===5){for(let k=0;k<5;k++){const s=pix(h.image[4+k*4]),p=project(row.fingertips[side][k],c);if(s[0]>=0&&s[0]<=640&&s[1]>=0&&s[1]<=360){visibleTips++;fingerErrors.push(db(s,p));if(p[0]>=0&&p[0]<=640&&p[1]>=0&&p[1]<=360)insideTips++;else penalty+=15*(Math.max(0,-p[0],p[0]-640)**2+Math.max(0,-p[1],p[1]-360)**2);}}}
  }}
  return {headBox:hb,headHeight:size(hb)[1],headCenterError:db(center(hb),targetC),armScore:Math.sqrt((armErrors.reduce((a,b)=>a+b,0)+penalty)/armErrors.length),shoulderMeanError:mean(shoulders),elbowMeanError:mean(elbows),wristMeanError:mean(wrists),visibleWrists,insideWrists,visibleTips,insideTips,fingertipMeanError:mean(fingerErrors)};
 }
 function fit(d){
  const c={d,f:targetH*(d-z)/(Math.max(...verts.map(p=>p[1]))-Math.min(...verts.map(p=>p[1]))),cx:0,cy:167};
  for(let i=0;i<12;i++){const hb=box(verts.map(p=>project(p,c))),cc=center(hb);c.f*=targetH/size(hb)[1];c.cx+=(cc[0]-targetC[0])*(d-z)/c.f;c.cy+=(targetC[1]-cc[1])*(d-z)/c.f}
  return c;
 }
 let best=null;
 for(let d=90;d<=450;d+=step){const c=fit(d),fov=2*Math.atan(180/c.f)*180/Math.PI;if(fov<18||fov>58)continue;const m=measure(c);if(!best||m.armScore<best.m.armScore)best={c,m,fov};}
 total+=best.m.armScore**2*rows.length;configs[id]={position:[best.c.cx,best.c.cy,best.c.d],fov:best.fov,referenceHeadBox:sourceBox};
 stats[id]={sourceBox,manualSilhouetteAnnotations:marks,sourceHeadHeight:targetH,sourceHeadWidth:targetW,sourceHeadCenter:targetC,old:details?oldMetrics[id]:undefined,matched:best.m,camera:configs[id]};
}
return {total,configs,stats};
}
const originalReport=JSON.parse(fs.readFileSync(dataRoot+'/framing_report_camera_only.json'));
const oldMetrics=Object.fromEntries(Object.entries(originalReport.clips).map(([id,r])=>[id,r.old]));
// One rig size and chin height, no frame-dependent geometry.
for(let scale=1.55;scale<=2.01;scale+=.1)for(let chin=150;chin<=156;chin+=2){
 const geom={scale,chin}, r=solveAll(geom,30);if(!bestGlobal||r.total<bestGlobal.total)bestGlobal={...r,geometry:geom};
}
const coarse=bestGlobal.geometry;for(let scale=coarse.scale-.08;scale<=coarse.scale+.081;scale+=.04)for(let chin=Math.max(150,coarse.chin-1);chin<=coarse.chin+1;chin+=1){
 const geom={scale,chin},r=solveAll(geom,10);if(r.total<bestGlobal.total)bestGlobal={...r,geometry:geom};
}
const best=solveAll(bestGlobal.geometry,5,true);Object.assign(result,best.configs);Object.assign(reports,best.stats);
const report={rig:bestGlobal.geometry,resolution:[640,360],method:'static head mount scale and chin adjustment with fixed perspective per existing cut; source full-head estimate from tracked oval and 3 manual silhouette boxes per cut; constrained head-height and center match, distance chosen by source 2D visible shoulder/elbow/wrist error and fingertip/wrist clipping penalty',clips:reports};
fs.writeFileSync(root+'/player/framing.json',JSON.stringify({version:'0.13',rig:bestGlobal.geometry,mode:'fixed-per-cut',resolution:[640,360],clips:result},null,2));fs.writeFileSync(root+'/reports/framing_report.json',JSON.stringify(report,null,2));console.log(JSON.stringify(report,null,2));
