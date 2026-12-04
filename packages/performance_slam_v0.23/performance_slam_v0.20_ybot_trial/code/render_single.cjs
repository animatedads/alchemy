// Architecture: Tom Dyer | Coding: ChatGPT. Render only qualified poses.
const fs=require('fs'),path=require('path'),http=require('http'),assert=require('assert'),{chromium}=require('playwright');
const [player,output]=process.argv.slice(2).map(x=>path.resolve(x));
const mime={'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.jpg':'image/jpeg','.png':'image/png'};
const server=http.createServer((req,res)=>{const u=new URL(req.url,'http://127.0.0.1'),f=path.resolve(player,'.'+(u.pathname==='/'?'/index.html':u.pathname));if(!f.startsWith(player+'/'))return res.writeHead(403).end();fs.readFile(f,(e,data)=>{if(e)return res.writeHead(404).end();res.setHeader('Content-Type',mime[path.extname(f)]||'application/octet-stream');res.end(data)})});
(async()=>{
 await new Promise(r=>server.listen(8784,'127.0.0.1',r));
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||'/usr/bin/chromium',headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-angle=swiftshader']});
 try{
 const track=JSON.parse(fs.readFileSync(player+'/ollie.json')),audio=JSON.parse(fs.readFileSync(player+'/audio_performance.json'));let equal=0;
 for(const f of track.frames)for(let k=0;k<track.names.length;k++){
  const a=audio.frames[f.t/20];assert.equal(+f.w[k],+/^(jaw|mouth)/.test(track.names[k])?+a.plain[k]:+a.w[k]);equal++;
 }
 const errors=[],page=await browser.newPage({viewport:{width:800,height:450}});
 page.on('pageerror',e=>errors.push(e.message));await page.goto('http://127.0.0.1:8784/?capture=1&profile=ollie');
 await page.waitForFunction(()=>window.bodyPerformer,{},{timeout:60000});
 fs.mkdirSync(output,{recursive:true});
 const states=[];for(let i=0;i<track.frames.length;i++){
 const r=await page.evaluate(i=>bodyPerformer.renderFrame(i),i);
 assert.equal(r.state.collisionHits,0);states.push(r.state);fs.writeFileSync(output+'/frame'+String(i).padStart(4,'0')+'.jpg',Buffer.from(r.image,'base64'));
 if(i%50===0)console.log(i,'/',track.frames.length);
 }
 assert.equal(errors.length,0);
 const report={frames:track.frames.length,exactAudioControlledFaceWeights:equal,faceChannels:track.names.length,renderedCollisionFrames:0,browserErrors:errors,profile:'ollie',motionClips:[...new Set(track.frames.map(f=>f.referenceClip))]};
 fs.writeFileSync(output+'/report.json',JSON.stringify(report,null,2));console.log(report);
 }finally{await browser.close();server.close()}
})().catch(e=>{console.error(e);server.close();process.exitCode=1});
