// Architecture: Tom Dyer | Coding: ChatGPT. Render/qualification only.
const fs=require('fs'),path=require('path'),assert=require('assert'),crypto=require('crypto'),{chromium}=require('playwright');
const root=process.argv[2],out=process.argv[3],url=process.argv[4]||'http://127.0.0.1:8765/';
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||'/usr/bin/chromium',headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-angle=swiftshader']});
 try{
  const pages={},tracks={},errors=[],hashes={an:new Set(),ph:new Set()},states={an:[],ph:[]};
  for(const tag of ['an','ph']){
   const p=await browser.newPage({viewport:{width:800,height:450}});pages[tag]=p;p.on('pageerror',e=>errors.push(tag+': '+e.message));
   await p.goto(url+'?capture=1&profile='+tag);await p.waitForFunction(()=>window.bodyPerformer,{},{timeout:60000});
   tracks[tag]=JSON.parse(fs.readFileSync(root+'/'+tag+'.json'));assert.equal(await p.evaluate(()=>bodyPerformer.frameCount),tracks[tag].frames.length);
  }
  const names=tracks.an.names;assert.deepStrictEqual(names,tracks.ph.names);
  const mouth=names.map((n,i)=>n.startsWith('jaw')||n.startsWith('mouth')?i:-1).filter(i=>i>=0);
  let identical=0,diff=0,maxMouth=0;
  for(let i=0;i<tracks.an.frames.length;i++){
   for(const k of mouth){const a=+tracks.an.frames[i].w[k],b=+tracks.ph.frames[i].w[k];maxMouth=Math.max(maxMouth,Math.abs(a-b));assert.equal(a,b);identical++;}
   const rs=await Promise.all(['an','ph'].map(async tag=>{
    const r=await pages[tag].evaluate(i=>bodyPerformer.renderFrame(i),i),f=tracks[tag].frames[i];
    assert(Math.abs(r.state.mouth-Number(f.w[names.indexOf('jawOpen')]))<1e-6);
    const buf=Buffer.from(r.image,'base64');hashes[tag].add(crypto.createHash('sha256').update(buf).digest('hex'));fs.writeFileSync(out+'/'+tag+'/frame'+String(i).padStart(4,'0')+'.jpg',buf);states[tag].push(r.state);return r.state;
   }));
   if(Math.hypot(...rs[0].left.map((x,k)=>x-rs[1].left[k]))>1||Math.hypot(...rs[0].right.map((x,k)=>x-rs[1].right[k]))>1)diff++;
   if(i%50===0)console.log(i,'/',tracks.an.frames.length);
  }
  assert.equal(errors.length,0);assert(diff>0);assert.equal(maxMouth,0);
  const report={framesPerProfile:tracks.an.frames.length,articulationChannels:mouth.length,exactArticulationComparisons:identical,maximumArticulationDifference:maxMouth,bodyDifferentFrames:diff,uniqueFrames:{an:hashes.an.size,ph:hashes.ph.size},renderErrors:errors};
  fs.writeFileSync(out+'/states.json',JSON.stringify(states));fs.writeFileSync(out+'/render_report.json',JSON.stringify(report,null,2));console.log(report);
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1});
