// Architecture: Tom Dyer | Coding: ChatGPT. Independent render qualification.
const fs=require('fs'),path=require('path'),http=require('http'),assert=require('assert'),{chromium}=require('playwright');
const root=path.resolve(process.argv[2]),out=path.resolve(process.argv[3]),mime={'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.jpg':'image/jpeg','.png':'image/png'};
const server=http.createServer((req,res)=>{const u=new URL(req.url,'http://localhost'),file=path.resolve(root,'.'+u.pathname);if(!file.startsWith(root+'/'))return res.writeHead(403).end();fs.readFile(file,(err,data)=>{if(err)return res.writeHead(404).end();res.setHeader('Content-Type',mime[path.extname(file)]||'application/octet-stream');res.end(data)})});
(async()=>{
 await new Promise(r=>server.listen(8784,'127.0.0.1',r));const b=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||'/usr/bin/chromium',headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-angle=swiftshader']});
 try{
 const reports=[],errors=[],pages={};
 for(const [name,body,directed] of [['fixed','ybot',false],['directed','ybot',true],['xbot','xbot',false]]){
  const page=await b.newPage({viewport:{width:800,height:450}});pages[name]=page;
  page.on('pageerror',e=>errors.push(name+': '+e.message));await page.goto('http://127.0.0.1:8784/'+body+'-player/index.html?capture=1&profile=ollie'+(directed?'&director=1':''));
  await page.waitForFunction(()=>window.bodyPerformer,{},{timeout:60000});
  if(name!=='xbot')fs.mkdirSync(out+'/'+name,{recursive:true});
 }
 const shots=[],fixed=[],directed=[];let cameraInvariant=0,noClip=0,minPoints=999;
 for(let i=0;i<300;i++){
  const rs=await Promise.all(['fixed','directed'].map(async name=>{const r=await pages[name].evaluate(i=>bodyPerformer.renderFrame(i),i);fs.writeFileSync(out+'/'+name+'/frame'+String(i).padStart(4,'0')+'.jpg',Buffer.from(r.image,'base64'));return r.state;}));
  const [a,c]=rs;assert.equal(a.collisionHits,0);assert.equal(c.collisionHits,0);
  for(const name of ['head','headWorldQ','mouth','left','right','armPoints'])assert.deepStrictEqual(a[name],c[name]);
  cameraInvariant++;if(!shots.length||shots.at(-1).id!==c.shotId)shots.push({frame:i,ms:i*40,id:c.shotId});
  minPoints=Math.min(minPoints,c.handPointsInFrame);if(c.handPointsInFrame===c.handPointsTotal)noClip++;
  fixed.push(a);directed.push(c);
  if(i%50===0)console.log('rendered',i);
 }
 const x=await pages.xbot.evaluate(()=>{const s=[];for(let i=0;i<bodyPerformer.frameCount;i++)s.push(bodyPerformer.poseFrame(i));return {frames:s.length,contacts:s.reduce((a,b)=>a+b.collisionHits,0),qualification:s[0].rateQualification}});
 assert.equal(x.contacts,0);assert.equal(x.frames,300);assert.equal(errors.length,0);
 const bad=JSON.parse(fs.readFileSync(root+'/ybot-player/ollie.json'));
 bad.bodyFrames[80].bones.mixamorigLeftArm=[1,0,0,0];
 let error='';
 const p=await b.newPage({viewport:{width:800,height:450}});p.on('pageerror',e=>error=e.message);
 await p.route('**/ollie.json',route=>route.fulfill({contentType:'application/json',body:JSON.stringify(bad)}));
 await p.goto('http://127.0.0.1:8784/ybot-player/index.html?capture=1&profile=ollie');
 // Guard must halt before exposing bodyPerformer.
 await p.waitForTimeout(4000);
 assert(error.includes('Trajectory rate guard rejected'),error||'Negative test was not rejected');
 const report={ybot:{frames:fixed.length,contacts:0,qualification:fixed[0].rateQualification},xbot:x,cutPlan:shots,cameraOnlyInvariantFrames:cameraInvariant,directedHandPointFullyInFrameCount:noClip,directedMinimumVisibleHandPoints:minPoints,trackedHandPoints:directed[0].handPointsTotal,browserErrors:errors,tamperedRateRejected:error};
 fs.writeFileSync(out+'/browser_report.json',JSON.stringify(report,null,2));console.log(report);
 }finally{await b.close();server.close()}
})().catch(e=>{console.error(e);server.close();process.exitCode=1});
