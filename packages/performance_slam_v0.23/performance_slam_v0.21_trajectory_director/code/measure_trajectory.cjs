// Architecture: Tom Dyer | Coding: ChatGPT. Independent numerical audit.
const fs=require('fs'),assert=require('assert');
const [beforeFile,afterFile,calFile,reportFile]=process.argv.slice(2),b=JSON.parse(fs.readFileSync(beforeFile)),a=JSON.parse(fs.readFileSync(afterFile)),cal=JSON.parse(fs.readFileSync(calFile)).bones;
const norm=q=>{const n=Math.hypot(...q);return q.map(x=>x/n)},inv=q=>[-q[0],-q[1],-q[2],q[3]],mul=([x,y,z,w],[X,Y,Z,W])=>[w*X+x*W+y*Z-z*Y,w*Y-x*Z+y*W+z*X,w*Z+x*Y-y*X+z*W,w*W-x*X-y*Y-z*Z];
const sub=(a,b)=>a.map((x,i)=>x-b[i]),add=(a,b)=>a.map((x,i)=>x+b[i]),scale=(a,n)=>a.map(x=>x*n),mag=v=>Math.hypot(...v),rot=(q,v)=>mul(mul(q,[...v,0]),inv(q)).slice(0,3);
function turn(a,b){let q=norm(mul(norm(b),inv(norm(a))));if(q[3]<0)q=q.map(x=>-x);let l=mag(q.slice(0,3));return l<1e-12?[0,0,0]:scale(q.slice(0,3),2*Math.atan2(l,q[3])*180/Math.PI/l)}
const names=['Shoulder','Arm','ForeArm','Hand'],joints=['Shoulder','Arm','ForeArm','Hand'].flatMap(x=>['Left','Right'].map(s=>'mixamorig'+s+x));
const map=new Map(cal.map(x=>[x.name,x])),rest=new Map(cal.map(x=>[x.name,x.localQ]));
const stats=v=>{let s=[...v].sort((a,b)=>a-b);return{peak:Math.max(...s),p95:s[Math.floor((s.length-1)*.95)],rms:Math.sqrt(s.reduce((t,x)=>t+x*x,0)/s.length)}};
function fk(track,f){const out=new Map();for(const bone of cal){let q=norm(f.bones[bone.name]||bone.localQ),p=bone.local;if(bone.parent){const par=out.get(bone.parent);p=add(par.p,rot(par.q,p));q=norm(mul(par.q,q));}else p=add(p,f.rootOffset||[0,0,0]);out.set(bone.name,{p,q});}return out;}
function measure(track){
 const rows=track.bodyFrames,fps=track.fps,dt=1/fps,vel={},acc={};for(const k of joints){let v=[];for(let i=1;i<rows.length;i++)v.push(scale(turn(rows[i-1].bones[k]||rest.get(k),rows[i].bones[k]||rest.get(k)),1/dt));vel[k]=v;acc[k]=v.slice(1).map((x,i)=>scale(sub(x,v[i]),1/dt));}
 let grouped={};names.forEach(n=>{let k=['mixamorigLeft'+n,'mixamorigRight'+n];grouped[n]={angularSpeed:stats(k.flatMap(x=>vel[x].map(mag))),angularAcceleration:stats(k.flatMap(x=>acc[x].map(mag)))}});
 const poses=rows.map(f=>fk(track,f));let pos={};for(let joint of ['Arm','ForeArm','Hand']){let v=[];for(const side of ['Left','Right'])for(let i=1;i<poses.length;i++)v.push(mag(sub(poses[i].get('mixamorig'+side+joint).p,poses[i-1].get('mixamorig'+side+joint).p))/dt);pos[joint]=stats(v)}
 return {grouped,worldJointSpeedCmSec:pos,poses}
}
assert.equal(b.frames.length,a.frames.length);
let exact=0;for(let i=0;i<b.frames.length;i++){assert.deepStrictEqual(b.frames[i].headWorldQ,a.frames[i].headWorldQ);assert.deepStrictEqual(b.frames[i].w,a.frames[i].w);exact+=a.frames[i].w.length;for(const key of Object.keys(b.bodyFrames[i].bones))if(!joints.includes(key))assert.deepStrictEqual(b.bodyFrames[i].bones[key],a.bodyFrames[i].bones[key]);}
const m=measure(b),n=measure(a);let wrist=[];for(let i=0;i<m.poses.length;i++)for(const side of ['Left','Right']){let k='mixamorig'+side+'Hand';wrist.push(mag(sub(m.poses[i].get(k).p,n.poses[i].get(k).p)))}
const report={frames:a.frames.length,exactFaceWeightComparisons:exact,headOrientationUnchanged:true,nonArmQuaternionsUnchanged:true,before:{rotations:m.grouped,world:m.worldJointSpeedCmSec},after:{rotations:n.grouped,world:n.worldJointSpeedCmSec},wristDeviationCm:{...stats(wrist),mean:wrist.reduce((s,x)=>s+x,0)/wrist.length}};
fs.writeFileSync(reportFile,JSON.stringify(report,null,2));console.log(JSON.stringify(report,null,2))
