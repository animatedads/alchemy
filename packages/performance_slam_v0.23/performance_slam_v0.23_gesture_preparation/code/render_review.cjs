// Architecture: Tom Dyer | Coding: ChatGPT.
const fs=require('fs'),path=require('path'),http=require('http'),assert=require('assert');
const {chromium}=require('playwright');
const root=path.resolve(process.argv[2]),out=path.resolve(process.argv[3]);
const mime={'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.jpg':'image/jpeg','.png':'image/png'};
const server=http.createServer((req,res)=>{let u=new URL(req.url,'http://localhost'),f=path.resolve(root,'.'+(u.pathname==='/'?'/index.html':u.pathname));if(!f.startsWith(root+'/'))return res.writeHead(403).end();fs.readFile(f,(err,data)=>{if(err)return res.writeHead(404).end();res.setHeader('Content-Type',mime[path.extname(f)]||'application/octet-stream');res.end(data)})});
(async()=>{
 await new Promise(r=>server.listen(8784,'127.0.0.1',r));
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||'/usr/bin/chromium',headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-angle=swiftshader']});
 try {
  const old=JSON.parse(fs.readFileSync(root+'/ph_before.json')),now=JSON.parse(fs.readFileSync(root+'/ph.json'));
  assert.equal(old.frames.length,now.frames.length);
  for(let i=0;i<now.frames.length;i++){assert.equal(now.frames[i].t,old.frames[i].t);assert.deepStrictEqual(now.frames[i].w,old.frames[i].w);}
  const specs=[['old-wide','profile=ph&trial=before',450,580],['new-wide','profile=ph',450,580],['an-close','profile=an&shot=close',0,735],['ph-close','profile=ph&shot=close',0,735]];
  const pages={},errors=[],data={};
  for(const [tag,url,start,end] of specs){
   const page=pages[tag]=await browser.newPage({viewport:{width:800,height:450}});page.on('pageerror',e=>errors.push(tag+': '+e.message));
   await page.goto('http://127.0.0.1:8784/?capture=1&'+url);await page.waitForFunction(()=>window.bodyPerformer,{},{timeout:60000});
   fs.mkdirSync(out+'/'+tag,{recursive:true});data[tag]={frames:0,contacts:0,qualification:null,preparationStates:[],allHandsInFrame:0};
  }
  for(let i=0;i<735;i++){
   await Promise.all(specs.filter(([tag,url,start,end])=>i>=start&&i<end).map(async([tag,url,start])=>{
    const r=await pages[tag].evaluate(i=>bodyPerformer.renderFrame(i),i);assert.equal(r.state.collisionHits,0);
    fs.writeFileSync(out+'/'+tag+'/frame'+String(i-start).padStart(4,'0')+'.jpg',Buffer.from(r.image,'base64'));
    const d=data[tag];d.frames++;d.contacts+=r.state.collisionHits;d.qualification=r.state.rateQualification;d.allHandsInFrame+=Number(r.state.handPointsInFrame===r.state.handPointsTotal);
    if(i>=470&&i<522&&tag.endsWith('wide'))d.preparationStates.push({t:i*40,left:r.state.left,right:r.state.right});
   }));
   if(i%100===0)console.log('rendered',i);
  }
  assert.equal(errors.length,0);
  for(let tag of ['old-wide','new-wide']){
   const d=data[tag];let l=0,r=0,still=0;
   for(let i=1;i<d.preparationStates.length;i++){
    let a=d.preparationStates[i-1],b=d.preparationStates[i],dl=Math.hypot(...b.left.map((x,j)=>x-a.left[j])),dr=Math.hypot(...b.right.map((x,j)=>x-a.right[j]));
    l+=dl;r+=dr;if(Math.max(dl,dr)<.5)still++;
   }
   Object.assign(d,{leftWristTravelCm:l,rightWristTravelCm:r,nearStationaryStepCount:still,preparationStepCount:d.preparationStates.length-1});delete d.preparationStates;
  }
  for(let tag of ['an-close','ph-close'])delete data[tag].preparationStates;
  fs.writeFileSync(out+'/report.json',JSON.stringify({data,unchangedFaceWeights:now.frames.length*now.names.length,browserErrors:errors},null,2));console.log(data);
 }finally{await browser.close();server.close()}
})().catch(e=>{console.error(e);server.close();process.exitCode=1})
