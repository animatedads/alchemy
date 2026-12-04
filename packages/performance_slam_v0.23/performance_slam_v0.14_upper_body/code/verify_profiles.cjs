// Architecture: Tom Dyer | Coding: ChatGPT.
// Read-only qualification: original face channels, orientation and gap labels.
const fs=require('fs'),assert=require('assert'),t=require('../player/body_motion.json');
const spec=require('../spec.json'),base=require('../data/body_calibration.json');
const read=p=>fs.readFileSync(p,'utf8').trim().split('\n').map(JSON.parse),face=new Map();
for(const c of spec.clips)for(const f of read(c.face))face.set(f.t,f.face);
const norm=a=>{let h=Math.hypot(...a);return a.map(x=>x/h)},dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0),mul=(a,b)=>[a[3]*b[0]+a[0]*b[3]+a[1]*b[2]-a[2]*b[1],a[3]*b[1]-a[0]*b[2]+a[1]*b[3]+a[2]*b[0],a[3]*b[2]+a[0]*b[1]-a[1]*b[0]+a[2]*b[3],a[3]*b[3]-a[0]*b[0]-a[1]*b[1]-a[2]*b[2]],inv=q=>[-q[0],-q[1],-q[2],q[3]],rot=(q,v)=>mul(mul(q,[...v,0]),inv(q)).slice(0,3);
const bind=base.bones.find(b=>b.name==='mixamorigHead').quaternion;
let headAxisError=0,headPitchMax=0,changes=0,browChanges=0,smileChanges=0;
for(const frame of t.frames){const m=face.get(frame.sourceMs).transform,q=norm(mul(frame.headWorldQ,inv(bind)));const a=norm([m[0][2],m[1][2],m[2][2]]),b=rot(q,[0,0,1]);const e=Math.acos(Math.max(-1,Math.min(1,dot(a,b))))*180/Math.PI;headAxisError=Math.max(headAxisError,e);assert(e<10);headPitchMax=Math.max(headPitchMax,Math.acos(Math.max(-1,Math.min(1,b[2])))*180/Math.PI);
 for(let i=0;i<t.names.length;i++){const w=frame.expressiveW[i],original=frame.w[i],n=t.names[i];assert(w>=0&&w<=1);if(w!==original){assert(/^browInnerUp$|^browOuterUp_|^mouthSmile_/.test(n));assert(w>=original);changes++;if(n.startsWith('brow'))browChanges++;else smileChanges++;}}}
let modes={},gaps=0;
for(const [i,fr] of t.bodyFrames.entries())for(const side of ['left','right']){const m=fr.valid[side];modes[m]=(modes[m]||0)+1;if(m.startsWith('bridged')){const before=t.bodyFrames.slice(0,i).reverse().find(f=>f.clip===fr.clip&&f.valid[side]==='observed hand'),after=t.bodyFrames.slice(i+1).find(f=>f.clip===fr.clip&&f.valid[side]==='observed hand');assert(before&&after);assert(after.t-before.t<=400);gaps++;}if(m.startsWith('nearby'))assert(t.bodyFrames.some(f=>f.clip===fr.clip&&f.valid[side]==='observed hand'&&Math.abs(f.t-fr.t)<=240));}
assert.equal(Object.values(modes).reduce((a,b)=>a+b,0),196);assert.equal(gaps,19);
const r={headAxisMaximumDeviationDegrees:headAxisError,headAxisMaximumTiltDegrees:headPitchMax,expressionChangedChannels:changes,browChanges,smileChanges,handModes:modes,passed:true};console.log(r);fs.writeFileSync('reports/profile_integrity.json',JSON.stringify(r,null,2));
