// Architecture: Tom Dyer | Coding: ChatGPT. WebGL renderer/qualification.
const fs=require('fs'),assert=require('assert'),crypto=require('crypto'),{chromium}=require('playwright');
const [base,current,output,url]=process.argv.slice(2);
(async()=>{
const a=JSON.parse(fs.readFileSync(base)),b=JSON.parse(fs.readFileSync(current));
assert.deepStrictEqual(a.names,b.names);assert.equal(a.frames.length,b.frames.length);
const mouth=a.names.map((n,i)=>/^(mouth|jaw)/.test(n)?i:-1).filter(i=>i>=0);
let equal=0;for(let i=0;i<a.frames.length;i++)for(const k of mouth){assert.equal(+a.frames[i].w[k],+b.frames[i].w[k]);equal++;}
const browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||'/usr/bin/chromium',headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-angle=swiftshader']});
try{
 const page=await browser.newPage({viewport:{width:800,height:450}}),errors=[],hashes=new Set,states=[];
 page.on('pageerror',e=>errors.push(e.message));
 await page.goto(url+'?capture=1&profile=ph');await page.waitForFunction(()=>window.bodyPerformer,{},{timeout:60000});
 for(let i=0;i<b.frames.length;i++){
  const r=await page.evaluate(i=>bodyPerformer.renderFrame(i),i);
  assert(Math.abs(r.state.mouth-Number(b.frames[i].w[b.names.indexOf('jawOpen')]))<1e-6);
  const buf=Buffer.from(r.image,'base64');hashes.add(crypto.createHash('sha256').update(buf).digest('hex'));
  fs.writeFileSync(output+'/new/frame'+String(i).padStart(4,'0')+'.jpg',buf);states.push(r.state);
  if(i%50===0)console.log(i,'/',b.frames.length);
 }
 assert.equal(errors.length,0);assert(hashes.size>1);
 const report={frames:b.frames.length,mouthChannels:mouth.length,exactMouthComparisons:equal,uniqueFrames:hashes.size,renderErrors:errors};
 fs.writeFileSync(output+'/states.json',JSON.stringify(states));fs.writeFileSync(output+'/report.json',JSON.stringify(report,null,2));console.log(report);
}finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1});
