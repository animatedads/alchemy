const fs=require('fs'),path=require('path'),http=require('http'),crypto=require('crypto'),assert=require('assert/strict');
const {chromium}=require('playwright');
const root=path.resolve(process.argv[2]||path.join(__dirname,'../player'));
const bytes=fs.readFileSync(path.join(root,'ph.json')),sha=crypto.createHash('sha256').update(bytes).digest('hex');
const types={'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.jpg':'image/jpeg','.png':'image/png','.glb':'model/gltf-binary'};
let manifest;
const server=http.createServer((req,res)=>{
 const url=new URL(req.url,'http://localhost');
 if(url.pathname==='/scene_desk.json'){res.setHeader('Content-Type','application/json');return res.end(JSON.stringify(manifest));}
 const p=path.resolve(root,'.'+url.pathname),f=fs.existsSync(p)&&fs.statSync(p).isDirectory()?path.join(p,'index.html'):p;
 if(!f.startsWith(root+'/')||!fs.existsSync(f)){res.writeHead(404);return res.end();}
 res.setHeader('Content-Type',types[path.extname(f)]||'application/octet-stream');fs.createReadStream(f).pipe(res);
});
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 let executablePath=process.env.CHROMIUM_PATH||'/usr/bin/chromium',args=['--no-sandbox','--disable-dev-shm-usage'];
 if(process.env.SPARTICUZ_MODULE){const native=(await import(process.env.SPARTICUZ_MODULE)).default;executablePath=await native.executablePath();args=native.args;}
 const browser=await chromium.launch({executablePath,headless:true,args:[...args,'--enable-unsafe-swiftshader','--use-angle=swiftshader']});
 const results={},errors=[];
 const valid={schema:'performance-slam.scene-desk/1',units:'cm',source:'author-calibrated',trackSha256:sha,min:[-60,90,65],max:[60,93,95]};
 let baseline;
 try{
  for(const [label,query,m] of [['off','',valid],['wrong-track','&desk=1',{...valid,trackSha256:'0'.repeat(64)}],['intersection','&desk=1',{...valid,min:[-60,130,-20],max:[60,134,20]}],['clear','&desk=1',valid]]){
   manifest=m;
   const page=await browser.newPage({viewport:{width:768,height:432}});
   page.on('pageerror',e=>errors.push(e.message));page.on('response',r=>{if(r.status()>=400)errors.push(r.status()+' '+r.url());});
   await page.goto('http://127.0.0.1:'+server.address().port+'/?capture=1&profile=ph'+query);
   await page.waitForFunction(()=>window.bodyPerformer?.deskInspection,{},{timeout:180000});
   const info=await page.evaluate(()=>bodyPerformer.deskInspection()),n=await page.evaluate(()=>bodyPerformer.frameCount);
   // Compare every actual displayed pose, not just original JSON bytes.
   const row=[];
   for(let i=0;i<n;i+=100){
    const batch=Array.from({length:Math.min(100,n-i)},(_,j)=>i+j);
    row.push(...await page.evaluate(batch=>batch.map(i=>bodyPerformer.poseFrame(i)),batch));
   }
   if(label==='off')baseline=row;else assert.deepEqual(row,baseline);
   assert.equal(info.enabled,label==='clear');
   if(label==='intersection')assert.equal(info.reason,'Desktop intersects posed geometry');
   if(label==='clear')assert.equal(info.checkedFrames,n);
   results[label]={...info,comparedFrames:n,allPoseMeasurementsIdentical:true};
   console.log(label,JSON.stringify(results[label]));
   await page.close();
  }
  assert.deepEqual(errors,[]);assert.equal(crypto.createHash('sha256').update(fs.readFileSync(path.join(root,'ph.json'))).digest('hex'),sha);
  console.log('QUALIFIED',JSON.stringify({fixture:'frozen v0.23 guarded track; test coordinates only, not a production desk calibration',browser:browser.version(),results,errors}));
 }finally{await browser.close(); server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
