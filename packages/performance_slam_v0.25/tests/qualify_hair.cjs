// Offline actual-player Chromium qualification; no remote site or test data.
const fs=require('fs'),http=require('http'),path=require('path'),assert=require('assert/strict'),crypto=require('crypto');
const {chromium}=require('playwright');
const root=path.resolve(process.argv[2]||path.join(__dirname,'../player'));
const out=path.resolve(process.argv[3]||'hair-test-output');
fs.mkdirSync(out,{recursive:true});
const types={'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.jpg':'image/jpeg','.png':'image/png','.wav':'audio/wav','.glb':'model/gltf-binary'};
const server=http.createServer((req,res)=>{
 const p=path.resolve(root,'.'+new URL(req.url,'http://localhost').pathname);
 const f=fs.existsSync(p)&&fs.statSync(p).isDirectory()?path.join(p,'index.html'):p;
 if(!f.startsWith(root+'/')||!fs.existsSync(f)){res.writeHead(404);return res.end();}
 res.setHeader('Content-Type',types[path.extname(f)]||'application/octet-stream');
 fs.createReadStream(f).pipe(res);
});
const angle=(a,b)=>2*Math.acos(Math.min(1,Math.abs(a.reduce((s,v,i)=>s+v*b[i],0))))*180/Math.PI;
function verify(h){
 assert(h.attached);assert.equal(h.chain[0],'PhoebeShortHair');assert.equal(h.chain[1],'grp_transform');assert.equal(h.chain.at(-1),'mixamorigHead');
 assert.deepEqual(h.localPosition,[0,0,0]);assert.deepEqual(h.localQuaternion,[0,0,0,1]);assert.deepEqual(h.localScale,[1,1,1]);
 assert(h.error<1e-9);assert(h.vertices>0&&h.triangles>0);assert(h.worldPosition.every(Number.isFinite));
}
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 let executablePath=process.env.CHROMIUM_PATH||'/usr/bin/chromium',args=['--no-sandbox','--disable-dev-shm-usage'];
 if(process.env.SPARTICUZ_MODULE){const native=(await import(process.env.SPARTICUZ_MODULE)).default;executablePath=await native.executablePath();args=native.args;}
 const browser=await chromium.launch({executablePath,headless:true,args:[...args,'--enable-unsafe-swiftshader','--use-angle=swiftshader']});
 const errors=[],urls=[],summaries={},turns=[];
 try{
  const url='http://127.0.0.1:'+server.address().port+'/?capture=1';
  async function open(query){
   const page=await browser.newPage({viewport:{width:960,height:540}});
   page.on('pageerror',e=>errors.push(e.message));page.on('requestfailed',r=>errors.push(r.url()+' '+r.failure()?.errorText));
   page.on('response',r=>{if(r.status()>=400)errors.push(r.status()+' '+r.url());});
   page.on('request',r=>{if(r.url().includes('phoebe_short_hair_undercut_albedo'))urls.push(query);});
   await page.goto(url+'&'+query);await page.waitForFunction(()=>window.bodyPerformer?.hairInspection,{},{timeout:45000});return page;
  }
  async function take(page,name,expected,all=true){
   const n=await page.evaluate(()=>bodyPerformer.frameCount);assert.equal(n,735);
   const hash=crypto.createHash('sha256');let maxError=0,headRange=0,initial=null,mesh=null,contacts=0,coverage=0;
   const frames=all?Array.from({length:n},(_,i)=>i):[0,100,300,470,510,530,734];
   for(let i=0;i<frames.length;i+=75){
    const batch=frames.slice(i,i+75);
    const rows=await page.evaluate(batch=>batch.map(i=>{const s=bodyPerformer.poseFrame(i),d=bodyPerformer.hairInspection();return {s,d}}),batch);
    for(const {s,d} of rows){
     assert.equal(s.collisionHits,0);contacts+=s.collisionHits;
     assert(s.rateQualification.peakDegSec.every((x,j)=>Number.isFinite(x)&&x<=s.rateQualification.rateCapsDegSec[j]));
     if(s.handPointsInFrame===s.handPointsTotal)coverage++;
     hash.update(JSON.stringify([s,d.weights]));
     if(expected){const h=d.hair;verify(h);mesh??={chain:h.chain,vertices:h.vertices,triangles:h.triangles};maxError=Math.max(maxError,h.error);initial??=h.headWorldQ;headRange=Math.max(headRange,angle(initial,h.headWorldQ));}
     else assert.equal(d.hair,null);
    }
   }
   summaries[name]={frames:frames.length,contacts,fullHandCoverageFrames:coverage,stateAndAllFaceWeightsSHA256:hash.digest('hex'),mesh,maxRelativeMatrixError:maxError,maxHeadRotationFromFirstFrameDeg:headRange};
  }
  const on=await open('profile=ph');
  await take(on,'phoebeHair',true);
  for(const angles of [[0,0,0],[45,0,0],[-45,0,0],[90,0,0],[-90,0,0],[0,35,0],[0,-35,0],[0,0,30],[0,0,-30],[60,25,-20],[-60,-25,20],[180,0,0]]){
   const r=await on.evaluate(a=>bodyPerformer.hairTurn(0,...a),angles);
   verify(r.inspection);const error=angle(r.inspection.headWorldQ,r.requestedHeadQ);
   assert(error<.0001);turns.push({angles,relativeMatrixError:r.inspection.error,requestedRotationErrorDeg:error});
   fs.writeFileSync(path.join(out,'turn-'+angles.join('_')+'.jpg'),Buffer.from(r.image,'base64'));
  }
  for(const i of [0,100,300,470,510,530,734]){
   const r=await on.evaluate(i=>bodyPerformer.renderFrame(i),i);assert.equal(r.state.collisionHits,0);
   fs.writeFileSync(path.join(out,'recorded-'+i+'.jpg'),Buffer.from(r.image,'base64'));
  }
  await on.close();
  const off=await open('profile=ph&hair=none');await take(off,'phoebeNoHair',false);await off.close();
  const other=await open('profile=an');await take(other,'adventuresAndNaps',false,false);await other.close();
  assert.equal(summaries.phoebeHair.stateAndAllFaceWeightsSHA256,summaries.phoebeNoHair.stateAndAllFaceWeightsSHA256);
  assert.deepEqual(urls,['profile=ph']);assert.deepEqual(errors,[]);
  const evidence={test:'Performance SLAM 0.25: captured frames + synthetic head turns',browser:browser.version(),summaries,turns,textureRequests:urls,errors};
  fs.writeFileSync(path.join(out,'qualification.json'),JSON.stringify(evidence,null,2)+'\n');
  console.log(JSON.stringify(evidence,null,2));
 }finally{await browser.close();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
