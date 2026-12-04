// Architecture: Tom Dyer | Coding: ChatGPT. Actual display-transform
// qualification of every generated character pose, plus fail-closed probes.
const fs=require('fs'),path=require('path'),http=require('http'),assert=require('assert'),{chromium}=require('playwright');
const [player,output]=process.argv.slice(2).map(x=>path.resolve(x));
const mime={'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.jpg':'image/jpeg','.png':'image/png'};
const server=http.createServer((req,res)=>{const u=new URL(req.url,'http://127.0.0.1'),f=path.resolve(player,'.'+(u.pathname==='/'?'/index.html':u.pathname));if(!f.startsWith(player+'/'))return res.writeHead(403).end();fs.readFile(f,(e,data)=>{if(e)return res.writeHead(404).end();res.setHeader('Content-Type',mime[path.extname(f)]||'application/octet-stream');res.end(data)})});
(async()=>{await new Promise(r=>server.listen(8782,'127.0.0.1',r));const browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||'/usr/bin/chromium',headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-angle=swiftshader']});
try{
 const reports=[];for(const id of ['influencer','tv-star','model','announcer','news-presenter','shock-jock','lawyer','reactor']){
  const p=await browser.newPage({viewport:{width:800,height:450}}),errors=[];p.on('pageerror',e=>errors.push(e.message));await p.goto('http://127.0.0.1:8782/?capture=1&profile='+id);await p.waitForFunction(()=>window.bodyPerformer,{},{timeout:60000});
  const n=await p.evaluate(()=>bodyPerformer.frameCount);assert.equal(n,300);
  const data=await p.evaluate(()=>{let hits=0;for(let i=0;i<bodyPerformer.frameCount;i++)hits+=bodyPerformer.poseFrame(i).collisionHits;return hits});assert.equal(data,0);assert.equal(errors.length,0);
  reports.push({id,frames:n,collisionHits:data,browserErrors:errors});console.log(id,n,'safe');await p.close();
 }
 // Positive proof of guard refusal when a colliding pose is hidden behind an
 // otherwise-valid track header. This diagnostic track is never published.
 const bad=JSON.parse(fs.readFileSync(player+'/an.json')),orig=JSON.parse(fs.readFileSync(player+'/an_before.json'));bad.bodyFrames[0].bones=orig.bodyFrames[0].bones;
 const page=await browser.newPage({viewport:{width:800,height:450}});let blocked='';
 page.on('pageerror',e=>{blocked=e.message});
 await page.route('**/an.json',route=>route.fulfill({contentType:'application/json',body:JSON.stringify(bad)}));
 await page.goto('http://127.0.0.1:8782/?capture=1&profile=an');
 await page.waitForFunction(()=>window.bodyPerformer,{},{timeout:60000});
 let result=await page.evaluate(()=>{try{bodyPerformer.poseFrame(0);return 'NOT BLOCKED'}catch(e){return e.message}});
 assert(result.includes('Display blocked by body collision guard'));console.log('Tampered pose rejected:',result);
 fs.writeFileSync(output,JSON.stringify({profiles:reports,frames:reports.reduce((s,x)=>s+x.frames,0),tamperedPoseRejected:true,reason:result},null,2));await page.close();
}finally{await browser.close();server.close()}})().catch(e=>{console.error(e);server.close();process.exitCode=1});
