// Architecture: Tom Dyer | Coding: ChatGPT. Test harness; no pose generation.
const fs=require('fs'),path=require('path'),http=require('http'),assert=require('assert'),{chromium}=require('playwright');
const [player,output]=process.argv.slice(2).map(x=>path.resolve(x));
const mime={'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.jpg':'image/jpeg','.png':'image/png'};
const server=http.createServer((req,res)=>{const u=new URL(req.url,'http://127.0.0.1'),f=path.resolve(player,'.'+(u.pathname==='/'?'/index.html':u.pathname));if(!f.startsWith(player+'/'))return res.writeHead(403).end();fs.readFile(f,(e,data)=>{if(e)return res.writeHead(404).end();res.setHeader('Content-Type',mime[path.extname(f)]||'application/octet-stream');res.end(data)})});
(async()=>{
 await new Promise(r=>server.listen(8780,'127.0.0.1',r));
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||'/usr/bin/chromium',headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-angle=swiftshader']});
 try{
 const before=JSON.parse(fs.readFileSync(player+'/an_before.json')),after=JSON.parse(fs.readFileSync(player+'/an.json'));
 assert.deepStrictEqual(before.names,after.names);assert.equal(before.frames.length,after.frames.length);
 const mouth=before.names.map((x,i)=>/^(jaw|mouth)/.test(x)?i:-1).filter(x=>x>=0);let exact=0;
 for(let i=0;i<before.frames.length;i++){
  assert.deepStrictEqual(before.frames[i].headWorldQ,after.frames[i].headWorldQ);
  for(const k of mouth){assert.equal(+before.frames[i].w[k],+after.frames[i].w[k]);exact++}
 }
 const pages={},errors=[];
 for(const label of ['before','after']){
  const page=await browser.newPage({viewport:{width:800,height:450}});pages[label]=page;page.on('pageerror',e=>errors.push(label+': '+e.message));
  await page.goto('http://127.0.0.1:8780/?capture=1&profile=an'+(label==='before'?'&audit=before':''));
  await page.waitForFunction(()=>window.bodyPerformer,{},{timeout:60000});
  fs.mkdirSync(output+'/'+label,{recursive:true});
 }
 const states={before:[],after:[]};let beforeCollision=0,afterCollision=0,armLengthError=0;
 for(let i=0;i<before.frames.length;i++){
  const pair=await Promise.all(['before','after'].map(async p=>{
   const r=await pages[p].evaluate(i=>bodyPerformer.poseFrame(i),i);
   states[p].push(r);return r;
  }));
  beforeCollision+=Number(pair[0].collisionHits>0);afterCollision+=Number(pair[1].collisionHits>0);
  assert.equal(pair[1].collisionHits,0);
  for(const side of ['Left','Right'])for(let j=0;j<2;j++){
   const len=p=>Math.hypot(...p.armPoints[side][j].map((x,k)=>x-p.armPoints[side][j+1][k]));
   armLengthError=Math.max(armLengthError,Math.abs(len(pair[0])-len(pair[1])));
  }
  if(i%50===0)console.log(i,'/',before.frames.length);
 }
 assert.equal(errors.length,0);assert(armLengthError<1e-5);
 const parts={};for(const label of ['before','after'])parts[label]=Object.fromEntries(['upper','fore','palm','finger'].map(k=>[k,states[label].filter(f=>f.collisionParts[k]>0).length]));
 const report={partContactFrames:parts,frames:before.frames.length,articulationChannels:mouth.length,exactArticulationComparisons:exact,headWorldUnchanged:true,renderedCollisionBeforeFrames:beforeCollision,renderedCollisionAfterFrames:afterCollision,maximumArmLengthErrorCm:armLengthError,browserErrors:errors};
 fs.writeFileSync(output+'/report.json',JSON.stringify(report,null,2));fs.writeFileSync(output+'/states.json',JSON.stringify(states));console.log(report);
 }finally{await browser.close();server.close()}
})().catch(e=>{console.error(e);server.close();process.exitCode=1});
