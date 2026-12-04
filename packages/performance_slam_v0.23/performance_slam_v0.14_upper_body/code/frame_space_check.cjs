// Architecture: Tom Dyer | Coding: ChatGPT; projection measurements only.
const fs=require('fs'),assert=require('assert'),t=require('../player/body_motion.json'),cam=require('../player/framing.json'),rows=JSON.parse(fs.readFileSync(process.argv[2]||'measurements_v14.json')),raw=new Map();
for(const c of require('../spec.json').clips)for(const l of fs.readFileSync(c.raw,'utf8').trim().split('\n')){const r=JSON.parse(l);raw.set(r.t,r)}
const total={count:0,visible:0,err:0,sourceVisibleFingertips:0,visibleFingertips:0};
const per={};for(const r of rows){const f=t.frames[r.frame],c=cam.clips[f.clip],row=raw.get(f.sourceMs),[cx,cy,d]=c.position,fl=180/Math.tan(c.fov*Math.PI/360);const project=p=>[320+fl*(p[0]-cx)/(d-p[2]),180-fl*(p[1]-cy)/(d-p[2])],inside=p=>p[0]>=0&&p[0]<=640&&p[1]>=0&&p[1]<=360,pix=a=>[a[0]*640,a[1]*360];let s=per[f.clip]||={count:0,visible:0,err:0,sourceVisibleFingertips:0,visibleFingertips:0,headHeights:[],headCenterErrors:[]};
s.headHeights.push(r.headBox[3]-r.headBox[1]);s.headCenterErrors.push(Math.hypot((r.headBox[0]+r.headBox[2]-c.referenceHeadBox[0]-c.referenceHeadBox[2])/2,(r.headBox[1]+r.headBox[3]-c.referenceHeadBox[1]-c.referenceHeadBox[3])/2));
for(const [side,n] of [['Left',15],['Right',16]]){const a=pix(row.pose.image[n]),p=project(r.armPoints[side][2]);if(inside(a)){s.count++;s.err+=Math.hypot(p[0]-a[0],p[1]-a[1]);if(inside(p))s.visible++}
const hand=row.hands.find(h=>h.matchedSide===side.toLowerCase());if(hand)for(let k=0;k<5;k++){if(inside(pix(hand.image[4+k*4]))){s.sourceVisibleFingertips++;if(inside(project(r.fingertips[side][k])))s.visibleFingertips++;}}}}
const mean=a=>a.reduce((x,y)=>x+y,0)/a.length;
for(const s of Object.values(per)){for(const k of Object.keys(total))total[k]+=s[k];s.meanErrorPx=s.err/s.count;delete s.err;s.meanHeadHeightPx=mean(s.headHeights);s.meanHeadCenterDisplacementFromStaticTargetPx=mean(s.headCenterErrors);delete s.headHeights;delete s.headCenterErrors;}
total.meanErrorPx=total.err/total.count;delete total.err;
assert.equal(total.count,196);assert.equal(total.visible,196);
const report={...total,per};console.log(report);fs.writeFileSync('reports/frame_space_v14.json',JSON.stringify(report,null,2));
