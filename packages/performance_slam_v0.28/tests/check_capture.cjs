// Verify admitted rows, not just NPZ keys. No source data is committed.
const fs=require('fs'),path=require('path'),assert=require('assert/strict');
const d=path.resolve(process.argv[2]);const read=n=>JSON.parse(fs.readFileSync(path.join(d,n),'utf8'));
const {clips}=read('spec.json'),a=read('admission.json'),t=read('traits.json'),m=read('motion.json');
assert.equal(a.admitted,clips.length);assert.equal(clips.length,t.candidates.length);assert.equal(m.clips.length,clips.length);
const rows=p=>fs.readFileSync(p,'utf8').trim().split('\n').map(JSON.parse);
let faceRows=0,bodyRows=0,observedSides=0,maxError=0;
let offset=0;
for(let i=0;i<clips.length;i++){
 const c=clips[i],b=t.candidates[i],mclip=m.clips[i],check=a.checks.find(x=>x.clip===c.id);
 assert.equal(c.id,b.clip);assert.equal(c.id,mclip.id);assert.equal(mclip.timelineStartMs,offset);
 assert.equal(check.decision,'admitted capture rows');assert(b.traits.handCoverage>=.22);
 const f=rows(c.face),r=rows(c.raw),g=rows(c.gesture);
 assert.equal(f.length,r.length*2);assert.equal(g.length,r.length);assert.equal(f.length*40,c.endMs-c.startMs);
 assert(r.length>=5);
 let last=-Infinity;
 for(const [j,x] of f.entries()){
  assert.equal(x.t,c.startMs+j*40);assert(x.observedMs>last);last=x.observedMs;
  assert(x.observedMs>=b.learnerStartMs&&x.observedMs<=b.learnerEndMs);
  maxError=Math.max(maxError,Math.abs(x.t-x.observedMs));assert(Math.abs(x.t-x.observedMs)<=34);
  assert(Object.values(x.face.blendshapes).every(v=>Number.isFinite(v)&&v>=0&&v<=1));
  assert.equal(x.face.transform.length,4);
  assert.deepEqual(check.timestampPairs[j],[x.t,x.observedMs]);
  const out=m.frames[offset/40+j];assert.equal(out.clip,c.id);assert.equal(out.t,offset+j*40);assert.equal(out.w.length,51);assert(out.w.every(v=>Number.isFinite(v)&&v>=0&&v<=1));
 }
 let hands=0;
 for(const [j,x] of r.entries()){
  assert.equal(x.t,f[j*2].t);assert.equal(x.observedMs,f[j*2].observedMs);
  assert.equal(x.pose.world.length,33);assert(x.pose.world.slice(11,17).every(p=>p[3]>=.55));
  assert(x.hands.length<=2);
  const sides=new Set(x.hands.map(h=>h.matchedSide));assert.equal(x.hands.length,sides.size);
  for(const h of x.hands){assert.equal(h.world.length,21);assert(h.world.flat().every(Number.isFinite));assert.deepEqual(g[j][h.matchedSide].hand,h.world)}
  hands+=x.hands.length;
  const out=m.bodyFrames[offset/80+j];assert.equal(out.clip,c.id);
  for(const q of Object.values(out.bones)){assert.equal(q.length,4);assert(q.every(Number.isFinite));assert(Math.abs(q.reduce((s,x)=>s+x*x,0)-1)<1e-5)}
 }
 assert.equal(hands,b.observedHandSides);assert(Math.abs(b.traits.handCoverage-hands/(2*r.length))<1e-8);
 assert.equal(b.traits.observedSides,hands);
 faceRows+=f.length;bodyRows+=r.length;observedSides+=hands;offset+=c.endMs-c.startMs;
}
assert.equal(m.durationMs,offset);assert.equal(m.frames.length,faceRows);assert.equal(m.bodyFrames.length,bodyRows);
console.log(JSON.stringify({passed:true,inputCandidates:a.inputCandidates,admitted:clips.length,faceRows,bodyRows,observedSides,maxSampleErrorMs:maxError}));
