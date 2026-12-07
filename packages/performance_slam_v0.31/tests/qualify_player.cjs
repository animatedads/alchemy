/* Compare identical scene and body tracks; only admitted articulation is mutable. */
const fs=require('node:fs'),http=require('node:http'),path=require('node:path'),assert=require('node:assert/strict');
const {chromium}=require('playwright');
const root=path.resolve(process.argv[2]||path.join(__dirname,'../player')),out=path.resolve(process.argv[3]||path.join(__dirname,'../report'));
const read=f=>JSON.parse(fs.readFileSync(path.join(root,f),'utf8')),before=read('ph_before.json'),after=read('ph.json');
const valid=n=>/^(jaw|mouth)/.test(n)&&!/^mouth(Smile|Frown|Dimple)/.test(n);
const changes=before.names.flatMap((n,i)=>valid(n)?[i]:[]);
assert.equal(changes.length,21);assert.deepEqual(before.names,after.names);
const stripTrack=t=>Object.fromEntries(Object.entries(t).filter(([k])=>!['frames','articulationRevision','articulationMode'].includes(k)));
assert.deepEqual(stripTrack(before),stripTrack(after));
assert.equal(before.frames.length,after.frames.length);
let changed=0,maxStep={before:0,after:0};
for(let i=0;i<before.frames.length;i++){
 const a=before.frames[i],b=after.frames[i],strip=f=>Object.fromEntries(Object.entries(f).filter(([k])=>!['w','expressiveW','plain'].includes(k)));
 assert.deepEqual(strip(a),strip(b));
 for(const key of ['w','expressiveW','plain'])if(a[key]){
  for(let k=0;k<51;k++){
   assert(Number.isFinite(b[key][k])&&b[key][k]>=0&&b[key][k]<=1);
   if(!changes.includes(k))assert.equal(a[key][k],b[key][k]);
   else if(key==='w'){
    if(Math.abs(a[key][k]-b[key][k])>1e-8)changed++;
    if(i){maxStep.before=Math.max(maxStep.before,Math.abs(a[key][k]-before.frames[i-1][key][k]));maxStep.after=Math.max(maxStep.after,Math.abs(b[key][k]-after.frames[i-1][key][k]));}
   }
  }
 }
}
assert(changed>0);
const types={'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.jpg':'image/jpeg','.png':'image/png','.wav':'audio/wav','.glb':'model/gltf-binary'};
const server=http.createServer((req,res)=>{
 const p=path.resolve(root,'.'+new URL(req.url,'http://localhost').pathname),f=fs.existsSync(p)&&fs.statSync(p).isDirectory()?path.join(p,'index.html'):p;
 if(!f.startsWith(root+'/')||!fs.existsSync(f)){res.writeHead(404);return res.end();}
 res.setHeader('Content-Type',types[path.extname(f)]||'application/octet-stream');fs.createReadStream(f).pipe(res);
});
(async()=>{
 fs.mkdirSync(out,{recursive:true});
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 let executablePath=process.env.CHROMIUM_PATH||'/usr/bin/chromium',args=['--no-sandbox','--disable-dev-shm-usage'];
 if(process.env.SPARTICUZ_MODULE){const native=(await import(process.env.SPARTICUZ_MODULE)).default;executablePath=await native.executablePath();args=native.args;}
 const browser=await chromium.launch({executablePath,headless:true,args:[...args,'--enable-unsafe-swiftshader','--use-angle=swiftshader']});
 const errors=[],results={},states={};
 try{
  for(const [label,track] of [['before',before],['after',after]]){
   const page=await browser.newPage({viewport:{width:768,height:432}});
   page.on('pageerror',e=>errors.push(e.message));page.on('requestfailed',r=>errors.push(r.url()+' '+r.failure()?.errorText));page.on('response',r=>{if(r.status()>=400)errors.push(r.status()+' '+r.url());});
   const url='http://127.0.0.1:'+server.address().port+'/?capture=1&profile=ph'+(label==='before'?'&trial=before':'');
   await page.goto(url);await page.waitForFunction(()=>window.bodyPerformer?.hairInspection,{},{timeout:45000});
   assert.equal(await page.evaluate(()=>bodyPerformer.frameCount),track.frames.length);
   let contacts=0,coverage=0,maxHairError=0,maxJawError=0,rows=[];
   for(let i=0;i<track.frames.length;i+=60){
    const batch=Array.from({length:Math.min(60,track.frames.length-i)},(_,j)=>i+j);
    for(const {s,h} of await page.evaluate(batch=>batch.map(i=>({s:bodyPerformer.poseFrame(i),h:bodyPerformer.hairInspection().hair})),batch)){
      assert.equal(s.collisionHits,0);contacts+=s.collisionHits;
      if(s.handPointsInFrame===s.handPointsTotal)coverage++;
      assert(s.rateQualification.peakDegSec.every((x,j)=>Number.isFinite(x)&&x<=s.rateQualification.rateCapsDegSec[j]));
      assert(h.attached&&h.chain.at(-1)==='mixamorigHead'&&h.error<1e-9);maxHairError=Math.max(maxHairError,h.error);
      maxJawError=Math.max(maxJawError,Math.abs(s.mouth-track.frames[s.frame].expressiveW[24]));
      rows.push({head:s.headWorldQ,left:s.left,right:s.right,mouth:s.mouth});
    }
   }
   assert.equal(coverage,track.frames.length);assert(maxJawError<1e-8);
   states[label]=rows;
   results[label]={frames:rows.length,contacts,fullHandCoverageFrames:coverage,maxHairError,maxJawWeightError:maxJawError,jawMax:Math.max(...rows.map(s=>s.mouth)),jawMean:rows.reduce((v,s)=>v+s.mouth,0)/rows.length};
   console.log(label,JSON.stringify(results[label]));
   if(process.env.CAPTURE==='1'){
    // Close-up deliberately after full-body qualification: same rig, camera only.
    await page.goto(url+'&shot=close');await page.waitForFunction(()=>window.bodyPerformer?.hairInspection,{},{timeout:45000});
    const dir=path.join(out,label);fs.mkdirSync(dir,{recursive:true});
    const first=Number(process.env.FIRST_FRAME||0),last=Number(process.env.LAST_FRAME||300);
    for(let i=first;i<last;i+=10){
      const ids=Array.from({length:Math.min(10,last-i)},(_,j)=>i+j);
      const rr=await page.evaluate(ids=>ids.map(i=>bodyPerformer.renderFrame(i).image),ids);
      rr.forEach((r,j)=>fs.writeFileSync(path.join(dir,String(ids[j]-first).padStart(4,'0')+'.jpg'),Buffer.from(r,'base64')));
    }
   }
   await page.close();
  }
  for(let i=0;i<states.before.length;i++)for(const k of ['head','left','right'])assert.deepEqual(states.before[i][k],states.after[i][k]);
  assert.deepEqual(errors,[]);
  const e={frames:before.frames.length,articulationChannels:changes.length,exactNonArticulationWeights:(51-changes.length)*before.frames.length,changedArticulationWeights:changed,bodyHeadAndPlanExact:true,mouthWeightMaxFrameStep:maxStep,mode:after.articulationMode,browser:browser.version(),results,errors};
  fs.writeFileSync(path.join(out,'browser_qualification.json'),JSON.stringify(e,null,2)+'\n');console.log('QUALIFIED',JSON.stringify(e));
 }finally{await browser.close();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
