// Independent numerical verification of ooRexx output; no motion generation.
const fs=require('fs'),assert=require('assert'),root=process.argv[2];
const load=p=>JSON.parse(fs.readFileSync(p)),tr=load(root+'/player/body_motion.json'),s=load(root+'/spec.json'),cal=load(s.calibration),map=load(s.mapping).target_to_source;const byName=new Map(cal.bones.map(b=>[b.name,b]));
const read=p=>fs.readFileSync(p,'utf8').trim().split('\n').map(JSON.parse),face=new Map(),raw=new Map();
for(const c of s.clips){for(const r of read(c.face))face.set(r.t,r);for(const r of read(c.raw))raw.set(r.t,r);}
const mul=(a,b)=>[a[3]*b[0]+a[0]*b[3]+a[1]*b[2]-a[2]*b[1],a[3]*b[1]-a[0]*b[2]+a[1]*b[3]+a[2]*b[0],a[3]*b[2]+a[0]*b[1]-a[1]*b[0]+a[2]*b[3],a[3]*b[3]-a[0]*b[0]-a[1]*b[1]-a[2]*b[2]],inv=q=>[-q[0],-q[1],-q[2],q[3]],rot=(q,v)=>mul(mul(q,[...v,0]),inv(q)).slice(0,3),norm=a=>a.map(x=>x/Math.hypot(...a)),sub=(a,b)=>a.map((x,i)=>x-b[i]),dot=(a,b)=>a.reduce((n,x,i)=>n+x*b[i],0);
let weights=0,segments=0,minDot=1,palm=0,minPalm=1;
for(const f of tr.frames){assert.equal(f.w.length,51);for(let i=0;i<51;i++){assert.equal(f.w[i],face.get(f.sourceMs).face.blendshapes[map[tr.names[i]]]);weights++;}}
for(const f of tr.bodyFrames){const memo=new Map();const world=n=>{if(memo.has(n))return memo.get(n);let b=byName.get(n),q=f.bones[n]?norm(mul(world(b.parent),f.bones[n])):b.parent?norm(mul(world(b.parent),b.localQ)):b.quaternion;memo.set(n,q);return q};
 for(const side of ['Left','Right']){if(f.valid[side.toLowerCase()]!=='observed hand')continue;
 const hw=raw.get(f.sourceMs).hands.find(h=>h.matchedSide===side.toLowerCase()).world,pr='mixamorig'+side+'Hand',q=world(pr),d=norm(sub(byName.get(pr+'Middle1').position,byName.get(pr).position)),rest=byName.get(pr).quaternion,worldD=norm(rot(q,rot(inv(rest),d))),target=norm([hw[9][0]-hw[0][0],hw[0][1]-hw[9][1],hw[0][2]-hw[9][2]]),d0=dot(worldD,target);
 if(d0<.99999)throw Error('Palm mismatch '+f.sourceMs+' '+side+' '+d0);minPalm=Math.min(minPalm,d0);palm++;
 for(const [k,fn] of ['Thumb','Index','Middle','Ring','Pinky'].entries())for(let j=1;j<=3;j++){const n=pr+fn+j,c=pr+fn+(j+1),v=norm(rot(world(n),byName.get(c).local)),a=hw[1+4*k+j-1],b=hw[1+4*k+j],t=norm([b[0]-a[0],a[1]-b[1],a[2]-b[2]]),d=dot(v,t);if(d<.99999)throw Error('Finger mismatch '+f.sourceMs+' '+side+' '+fn+j+' '+d);minDot=Math.min(minDot,d);segments++;}
 }}
const report={exactFaceWeights:weights,handPalmDirections:palm,minimumPalmDirectionDot:minPalm,fingerSegments:segments,minimumFingerDirectionDot:minDot,passed:true};
console.log(report);fs.writeFileSync(root+'/retarget_integrity.json',JSON.stringify(report,null,2));
