/* Actual player checks, private authorised fixture only. The original
   continuous speaking track and the role-composed track share audio/rig. */
const fs=require('node:fs'),http=require('node:http'),path=require('node:path'),assert=require('node:assert/strict');
const {chromium}=require('playwright');
const root=path.resolve(process.argv[2]),out=path.resolve(process.argv[3]);
const read=f=>JSON.parse(fs.readFileSync(path.join(root,f),'utf8')),before=read('ph_before.json'),after=read('ph.json');
const art=n=>/^(jaw|mouth)/.test(n)&&!/^mouth(Smile|Frown|Dimple)/.test(n);
const indices=before.names.flatMap((n,i)=>art(n)?[i]:[]);
assert.equal(indices.length,21);assert.deepEqual(before.names,after.names);
assert.equal(before.frames.length,after.frames.length);
assert.deepEqual(before.plan,after.plan);
assert.equal(after.collisionReport.collisionAfterFrames,0);
const own=r=>r==='self'||r==='overlap';
const timeline=after.conversationTurns;
const expected=t=>timeline.find(s=>s.startMs<=t&&t<s.endMs).role;
const restIndex=Number(process.env.REST_INDEX);
assert(Number.isInteger(restIndex)&&restIndex>=0);
const rest=before.frames[restIndex];let ownFrames=0,quietFrames=0,settled=0,checked=0,maxStep=0,ownExact=0;const settledIndices=[];
const near=(a,b)=>Math.abs(a-b)<1e-9;
for(let i=0;i<after.frames.length;i++){
 const b=before.frames[i],a=after.frames[i],role=expected(a.t);
 assert.equal(a.t,b.t);assert.equal(a.conversationRole,role);assert.equal(+a.conversationSpeech,+own(role));
 const s=timeline.find(s=>s.startMs<=a.t&&a.t<s.endMs);
 for(const key of ['w','expressiveW']){
  assert.equal(a[key].length,51);
  for(let j=0;j<51;j++){assert(Number.isFinite(a[key][j])&&a[key][j]>=0&&a[key][j]<=1);if(i&&key==='expressiveW')maxStep=Math.max(maxStep,Math.abs(a[key][j]-after.frames[i-1][key][j]));}
  if(own(role)){for(const j of indices){assert.equal(a[key][j],b[key][j]);ownExact++}}
  else {
   assert.equal(a.semanticCue,0);assert.equal(a.semanticAccentPulse,0);assert.equal(a.semanticEnvelope,0);
   if(a.t-s.startMs>=160)for(const j of indices){assert(near(a[key][j],rest[key][j]));checked++}
  }
 }
 if(own(role))ownFrames++;else quietFrames++;
 if(!own(role)&&a.t-s.startMs>=1000&&s.endMs-a.t>=600){
  settled++;settledIndices.push(i);
  for(let j=0;j<4;j++)assert(near(a.headWorldQ[j],rest.headWorldQ[j]));
 }
}
assert(ownFrames>0&&quietFrames>0&&settled>0);
const mime={'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.jpg':'image/jpeg','.png':'image/png','.wav':'audio/wav','.glb':'model/gltf-binary'};
const server=http.createServer((req,res)=>{let f=path.resolve(root,'.'+new URL(req.url,'http://localhost').pathname);if(fs.existsSync(f)&&fs.statSync(f).isDirectory())f+='/index.html';if(!f.startsWith(root+'/')||!fs.existsSync(f)){res.writeHead(404);res.end();return}res.setHeader('Content-Type',mime[path.extname(f)]||'application/octet-stream');fs.createReadStream(f).pipe(res)});
(async()=>{
 fs.mkdirSync(out,{recursive:true});await new Promise(r=>server.listen(0,'127.0.0.1',r));
 let executablePath=process.env.CHROMIUM_PATH||'/usr/bin/chromium',args=['--no-sandbox','--disable-dev-shm-usage'];
 if(process.env.SPARTICUZ_MODULE){const native=(await import(process.env.SPARTICUZ_MODULE)).default;executablePath=await native.executablePath();args=native.args;}
 const browser=await chromium.launch({executablePath,headless:true,args:[...args,'--enable-unsafe-swiftshader','--use-angle=swiftshader']});
 const results={},states={},errors=[];
 try{
  for(const [label,track] of [['before',before],['after',after]]){
   const page=await browser.newPage({viewport:{width:768,height:432}});
   page.on('pageerror',e=>errors.push(e.message));page.on('requestfailed',r=>errors.push(r.url()));page.on('response',r=>{if(r.status()>=400)errors.push(r.url())});
   const url='http://127.0.0.1:'+server.address().port+'/?capture=1&profile=ph'+(label==='before'?'&trial=before':'');
   await page.goto(url);await page.waitForFunction(()=>window.bodyPerformer?.hairInspection,{},{timeout:45000});
   assert.equal(await page.evaluate(()=>bodyPerformer.frameCount),track.frames.length);
   let contacts=0,coverage=0,maxHairError=0,maxJawError=0;const rows=[];
   for(let i=0;i<track.frames.length;i+=60){
    const ids=Array.from({length:Math.min(60,track.frames.length-i)},(_,j)=>i+j);
    for(const {s,h} of await page.evaluate(ids=>ids.map(i=>({s:bodyPerformer.poseFrame(i),h:bodyPerformer.hairInspection().hair})),ids)){
     assert.equal(s.collisionHits,0);contacts+=s.collisionHits;
     if(s.handPointsInFrame===s.handPointsTotal)coverage++;
     assert(s.rateQualification.peakDegSec.every((x,j)=>Number.isFinite(x)&&x<=s.rateQualification.rateCapsDegSec[j]));
     assert(h.attached&&h.chain.at(-1)==='mixamorigHead'&&h.error<1e-9);maxHairError=Math.max(maxHairError,h.error);
     maxJawError=Math.max(maxJawError,Math.abs(s.mouth-track.frames[s.frame].expressiveW[24]));rows.push(s)
    }
   }
   assert.equal(coverage,track.frames.length);assert(maxJawError<1e-8);
   let travel=0,settledTravel=0,quietJawSum=0,maxHeadStep=0,quietCount=0;
   for(let i=1;i<rows.length;i++){
    const a=rows[i],b=rows[i-1],d=Math.hypot(...a.left.map((v,j)=>v-b.left[j]))+Math.hypot(...a.right.map((v,j)=>v-b.right[j]));
    travel+=d;if(settledIndices.includes(i)&&settledIndices.includes(i-1))settledTravel+=d;
    const dot=Math.min(1,Math.abs(a.headWorldQ.reduce((s,x,j)=>s+x*b.headWorldQ[j],0)));maxHeadStep=Math.max(maxHeadStep,2*Math.acos(dot)*180/Math.PI);
    if(!own(expected(track.frames[i].t))){quietJawSum+=a.mouth;quietCount++}
   }
   results[label]={frames:rows.length,contacts,fullHandCoverageFrames:coverage,maxHairError,maxJawWeightError:maxJawError,settledWristTravelCm:settledTravel,totalWristTravelCm:travel,nonSpeechJawMean:quietJawSum/quietCount,maxHeadStepDeg:maxHeadStep,peakDegSec:rows[0].rateQualification.peakDegSec};states[label]=rows;
   console.log(label,JSON.stringify(results[label]));
   if(process.env.CAPTURE==='1'&&(label==='after'||process.env.CAPTURE_AFTER_ONLY!=='1')){
    const dir=path.join(out,label);fs.mkdirSync(dir,{recursive:true});
    const last=Number(process.env.LAST_FRAME||365);
    for(let i=0;i<last;i+=10){const ids=Array.from({length:Math.min(10,last-i)},(_,j)=>i+j);const rendered=await page.evaluate(ids=>ids.map(i=>bodyPerformer.renderFrame(i).image),ids);rendered.forEach((r,j)=>fs.writeFileSync(path.join(dir,String(ids[j]).padStart(4,'0')+'.jpg'),Buffer.from(r,'base64')));}
   }
   await page.close();
  }
  assert.deepEqual(errors,[]);
  assert(results.after.nonSpeechJawMean<results.before.nonSpeechJawMean*.5,'non-own jaw suppression');
  assert(results.after.settledWristTravelCm<results.before.settledWristTravelCm*.15,'rested wrist travel');
  assert(results.after.maxHeadStepDeg<=Math.max(8,results.before.maxHeadStepDeg+.01),'bounded head turn');
  const evidence={frames:before.frames.length,ownFrames,nonSpeechFrames:quietFrames,settledFrames:settled,exactOwnArticulationValues:ownExact,exactSettledMouthValues:checked,maxFaceChannelStep:maxStep,browser:browser.version(),results,errors};
  fs.writeFileSync(path.join(out,'browser_qualification.json'),JSON.stringify(evidence,null,2)+'\n');console.log('QUALIFIED',JSON.stringify(evidence));
 }finally{await browser.close();server.close()}
})().catch(e=>{console.error(e);server.close();process.exitCode=1});
