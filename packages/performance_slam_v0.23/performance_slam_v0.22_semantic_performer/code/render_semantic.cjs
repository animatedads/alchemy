// Architecture: Tom Dyer | Coding: ChatGPT. Independent final-display audit.
const fs=require('fs'),path=require('path'),http=require('http'),assert=require('assert'),{chromium}=require('playwright');
const root=path.resolve(process.argv[2]),out=path.resolve(process.argv[3]);
const mime={'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.jpg':'image/jpeg','.png':'image/png'};
const server=http.createServer((req,res)=>{let u=new URL(req.url,'http://localhost'),f=path.resolve(root,'.'+(u.pathname==='/'?'/index.html':u.pathname));if(!f.startsWith(root+'/'))return res.writeHead(403).end();fs.readFile(f,(err,data)=>{if(err)return res.writeHead(404).end();res.setHeader('Content-Type',mime[path.extname(f)]||'application/octet-stream');res.end(data)})});
(async()=>{
 await new Promise(r=>server.listen(8784,'127.0.0.1',r));
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||'/usr/bin/chromium',headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-angle=swiftshader']});
 try{
 const audio=JSON.parse(fs.readFileSync(root+'/audio_performance.json')),tracks={},pages={},errors=[],stats={},exact={};
 for(const tag of ['an','ph']){
  const j=tracks[tag]=JSON.parse(fs.readFileSync(root+'/'+tag+'.json'));assert.equal(j.frames.length,735);let compared=0,changed=0;for(const f of j.frames)for(let k=0;k<j.names.length;k++){const n=j.names[k],a=audio.frames[f.t/20];if(/^(jaw|mouth)/.test(n)&&!/^mouth(Smile|Frown|Dimple)/.test(n)){assert.equal(+f.w[k],+a.plain[k]);compared++;}else if(+f.w[k]!==+(n.startsWith('mouth')?a.plain[k]:a.w[k]))changed++}
  exact[tag]={articulationComparisons:compared,otherWeightsChangedBySemantics:changed};
  const page=pages[tag]=await browser.newPage({viewport:{width:800,height:450}});page.on('pageerror',e=>errors.push(tag+': '+e.message));await page.goto('http://127.0.0.1:8784/?capture=1&profile='+tag);await page.waitForFunction(()=>window.bodyPerformer,{},{timeout:60000});fs.mkdirSync(out+'/'+tag,{recursive:true});stats[tag]={frames:0,contacts:0,visiblePointFrames:0,qualification:null};
 }
 let diff=0,facialDiff=0;for(let i=0;i<735;i++){
  const result=await Promise.all(['an','ph'].map(async tag=>{const r=await pages[tag].evaluate(i=>bodyPerformer.renderFrame(i),i);assert.equal(r.state.collisionHits,0);fs.writeFileSync(out+'/'+tag+'/frame'+String(i).padStart(4,'0')+'.jpg',Buffer.from(r.image,'base64'));const s=stats[tag];s.frames++;s.contacts+=r.state.collisionHits;s.qualification=r.state.rateQualification;s.visiblePointFrames+=Number(r.state.handPointsInFrame===r.state.handPointsTotal);return r.state;}));
  if(result.some((r,k)=>k&&Math.max(...['left','right'].map(key=>Math.hypot(...r[key].map((v,j)=>v-result[0][key][j]))))>1))diff++;
  if(tracks.an.frames[i].w.some((w,k)=>+w!==+tracks.ph.frames[i].w[k]))facialDiff++;
  if(i%100===0)console.log('rendered',i);
 }
 assert.equal(errors.length,0);
 const report={durationMs:audio.durationMs,stats,exact,framesWithDifferentWristPositionsGt1cm:diff,framesWithDistinctFaceWeights:facialDiff,browserErrors:errors};
 fs.writeFileSync(out+'/report.json',JSON.stringify(report,null,2));console.log(report)
 }finally{await browser.close();server.close()}
})().catch(e=>{console.error(e);server.close();process.exitCode=1});
