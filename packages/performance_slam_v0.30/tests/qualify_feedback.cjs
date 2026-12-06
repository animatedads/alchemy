// Actual-player A/B qualification and optional visual proof, with identical assets.
const fs=require('fs'),http=require('http'),path=require('path'),assert=require('assert/strict');
const {chromium}=require('playwright');
const root=path.resolve(process.argv[2]||path.join(__dirname,'../player'));
const out=path.resolve(process.argv[3]||path.join(__dirname,'../report'));
const capture=process.env.CAPTURE==='1';
fs.mkdirSync(out,{recursive:true});
const types={'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.jpg':'image/jpeg','.png':'image/png','.wav':'audio/wav','.glb':'model/gltf-binary'};
const server=http.createServer((req,res)=>{
 const p=path.resolve(root,'.'+new URL(req.url,'http://localhost').pathname);
 const f=fs.existsSync(p)&&fs.statSync(p).isDirectory()?path.join(p,'index.html'):p;
 if(!f.startsWith(root+'/')||!fs.existsSync(f)){res.writeHead(404);return res.end();}
 res.setHeader('Content-Type',types[path.extname(f)]||'application/octet-stream');fs.createReadStream(f).pipe(res);
});
const read=f=>JSON.parse(fs.readFileSync(path.join(root,f),'utf8'));
const mean=a=>a.reduce((s,v)=>s+v,0)/a.length;
const dist2=(a,b)=>a.reduce((s,v,i)=>s+(v-b[i])**2,0);
const delta=(a,b)=>a.map((v,i)=>v-b[i]);
function analyze(rows,track){
 const energies=rows.slice(1).map((r,i)=>['Left','Right'].reduce((s,side)=>s+dist2(delta(r.armPoints[side][2],r.armPoints[side][0]),delta(rows[i].armPoints[side][2],rows[i].armPoints[side][0])),0));
 const timing=track.plan.map(c=>{
  let candidates=energies.map((e,i)=>({t:i*40+20,energy:mean(energies.slice(Math.max(i-1,0),i+2))})).filter(e=>e.t>=c.startMs+c.offsetMs&&e.t<c.startMs+c.offsetMs+c.activeMs);
  candidates.sort((a,b)=>b.energy-a.energy);
  return {cue:c.index,accent:c.accentText,accentMs:c.accentMs,peakMs:candidates[0].t,errorMs:Math.abs(candidates[0].t-c.accentMs),energy:candidates[0].energy};
 });
 return {meanPeakErrorMs:mean(timing.map(t=>t.errorMs)),medianPeakErrorMs:timing.map(t=>t.errorMs).sort((a,b)=>a-b)[Math.floor(timing.length/2)],timing,nearStillIntervals:energies.filter(e=>e<.25).length,phases:track.frames.reduce((a,f)=>(a[f.phase]=(a[f.phase]||0)+1,a),{})};
}
(async()=>{
 const before=read('ph_before.json'),after=read('ph.json'),audio=read('audio_performance.json');
 assert.equal(before.frames.length,735);assert.equal(after.frames.length,735);
 assert.deepEqual(before.names,after.names);
 const allowed=new Set(JSON.parse(fs.readFileSync(process.argv[4],'utf8')).candidates.map(c=>c.clip));
 assert(after.plan.every(c=>allowed.has(c.referenceClip)&&c.expressionReference&&c.faceLeadMs>=120&&c.faceLeadMs<=480&&c.faceReleaseMs>=160&&c.faceReleaseMs<=720));
 assert(after.plan.every(c=>!c.preparationClip||allowed.has(c.preparationClip)));
 assert.equal(new Set(after.plan.map(c=>JSON.stringify(c.expressionReference))).size,after.plan.length);
 const mutable=new Set(['offsetMs','targetMotionAnchorFraction','targetMotionAnchorMs','plannedAccentErrorMs','preparationMs','preparationJoinMs','bodyCrossfadeMs']);
 for(let i=0;i<before.plan.length;i++){
   const clean=o=>Object.fromEntries(Object.entries(o).filter(([k])=>!mutable.has(k)));
   assert.deepEqual(clean(before.plan[i]),clean(after.plan[i]));
   assert.equal(before.plan[i].activeMs,after.plan[i].activeMs);
 }
 assert.deepEqual(after.frames.map(f=>f.w),before.frames.map(f=>f.w));
 assert.deepEqual(after.frames.map(f=>f.expressiveW),before.frames.map(f=>f.expressiveW));
 const protectedIndices=after.names.flatMap((n,i)=>/^(jaw|mouth)/.test(n)&&!/^mouth(Smile|Frown|Dimple)/.test(n)?[i]:[]);
 let expressionChanged=0;
 for(let i=0;i<735;i++){
  for(const k of protectedIndices)assert.equal(after.frames[i].w[k],audio.frames[i*2].plain[k]);
  if(after.frames[i].w.some((v,k)=>Math.abs(v-before.frames[i].w[k])>1e-6))expressionChanged++;
  assert(after.frames[i].w.every(w=>Number.isFinite(w)&&w>=0&&w<=1));
 }
 const plannedOld=before.plan.map(c=>c.plannedAccentErrorMs);
 const plannedNew=after.plan.map(c=>c.plannedAccentErrorMs);
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 let executablePath=process.env.CHROMIUM_PATH||'/usr/bin/chromium',args=['--no-sandbox','--disable-dev-shm-usage'];
 if(process.env.SPARTICUZ_MODULE){const native=(await import(process.env.SPARTICUZ_MODULE)).default;executablePath=await native.executablePath();args=native.args;}
 const browser=await chromium.launch({executablePath,headless:true,args:[...args,'--enable-unsafe-swiftshader','--use-angle=swiftshader']});
 const errors=[],results={};
 try{
  for(const [label,track] of [['before',before],['after',after]]){
   const page=await browser.newPage({viewport:{width:768,height:432}});
   page.on('pageerror',e=>errors.push(e.message));page.on('requestfailed',r=>errors.push(r.url()+' '+r.failure()?.errorText));
   page.on('response',r=>{if(r.status()>=400)errors.push(r.status()+' '+r.url());});
   await page.goto('http://127.0.0.1:'+server.address().port+'/?capture=1&profile=ph'+(label==='before'?'&trial=before':''));
   await page.waitForFunction(()=>window.bodyPerformer?.hairInspection,{},{timeout:45000});
   assert.equal(await page.evaluate(()=>bodyPerformer.frameCount),735);
   let contacts=0,coverage=0,maxHairError=0,rows=[];
   for(let i=0;i<735;i+=75){
    const batch=Array.from({length:Math.min(75,735-i)},(_,j)=>i+j);
    const r=await page.evaluate(batch=>batch.map(i=>({s:bodyPerformer.poseFrame(i),h:bodyPerformer.hairInspection().hair})),batch);
    for(const {s,h} of r){
     assert.equal(s.collisionHits,0);contacts+=s.collisionHits;
     if(s.handPointsInFrame===s.handPointsTotal)coverage++;
     assert(s.rateQualification.peakDegSec.every((x,j)=>Number.isFinite(x)&&x<=s.rateQualification.rateCapsDegSec[j]));
     assert(h.attached&&h.chain.at(-1)==='mixamorigHead'&&h.error<1e-9);maxHairError=Math.max(maxHairError,h.error);
     rows.push(s);
    }
   }
   assert.equal(coverage,735,"Hand coverage must hold in every frame");
   results[label]={frames:rows.length,contacts,fullHandCoverageFrames:coverage,maxHairError,peakDegSec:rows[0].rateQualification.peakDegSec,rateCapsDegSec:rows[0].rateQualification.rateCapsDegSec,...analyze(rows,track)};
   console.log(label,JSON.stringify(results[label]));
   if(capture){
    const dir=path.join(out,label);fs.mkdirSync(dir,{recursive:true});
    const first=Number(process.env.FIRST_FRAME||380),last=Number(process.env.LAST_FRAME||735);
    for(let i=first;i<last;i+=10){
     const batch=Array.from({length:Math.min(10,last-i)},(_,j)=>i+j);
     const rr=await page.evaluate(batch=>batch.map(i=>bodyPerformer.renderFrame(i).image),batch);
     rr.forEach((r,j)=>fs.writeFileSync(path.join(dir,String(batch[j]-first).padStart(4,'0')+'.jpg'),Buffer.from(r,'base64')));
     if(i%50===first%50)console.log('render',label,i);
    }
   }
   await page.close();
  }
  assert.deepEqual(errors,[]);
  const metrics=process.argv[5]?JSON.parse(fs.readFileSync(process.argv[5],'utf8')):null;
 if(metrics){assert.ok(Math.abs(results.after.meanPeakErrorMs-metrics.meanPeakErrorMs)<1e-6)}
 assert.ok(results.after.meanPeakErrorMs<results.before.meanPeakErrorMs);
 const evidence={allFaceWeightsExact:735*after.names.length,sourcePlansIdenticalExceptTiming:true,browser:browser.version(),cueCount:after.plan.length,availableNewClips:allowed.size,expressionReferences:after.plan.length,distinctPrimaryClips:new Set(after.plan.map(c=>c.referenceClip)).size,shapeMatches:after.plan.filter(c=>c.shapeMatch).length,protectedArticulationChannels:protectedIndices.length,exactArticulationValues:735*protectedIndices.length,expressionChangedFrames:expressionChanged,plannedMeanAccentErrorMs:{before:mean(plannedOld),after:mean(plannedNew)},results,errors};
  fs.writeFileSync(path.join(out,'browser_qualification.json'),JSON.stringify(evidence,null,2)+'\n');
  console.log('QUALIFIED',JSON.stringify(evidence));
 }finally{await browser.close();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
