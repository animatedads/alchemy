// Architecture: Tom Dyer | Coding: ChatGPT.
// Recovered player smoke test, not a full playback or audio latency test.
const fs=require('fs'),assert=require('assert'),{chromium}=require('playwright');
(async()=>{
  const [url,output]=process.argv.slice(2);
  assert(url && /^http:\/\/127\.0\.0\.1:\d+\//.test(url) && output,'loopback URL and output required');
  let executablePath=process.env.CHROMIUM_PATH||'/usr/bin/chromium';
  let args=['--no-sandbox','--disable-dev-shm-usage'];
  if(process.env.SPARTICUZ_MODULE){
    const native=(await import(process.env.SPARTICUZ_MODULE)).default;
    executablePath=await native.executablePath();args=native.args;
  }
  const browser=await chromium.launch({executablePath,headless:true,args:[...args,'--enable-unsafe-swiftshader','--use-angle=swiftshader']});
  try{
    const page=await browser.newPage({viewport:{width:800,height:450}}),errors=[],data=[];
    page.on('pageerror',e=>errors.push(e.message));
    await page.goto(url+'?capture=1&profile=ph');
    await page.waitForFunction(()=>window.bodyPerformer,{},{timeout:30000});
    for(const i of [0,100,300,470,510,530,734]){
      const r=await page.evaluate(i=>window.bodyPerformer.renderFrame(i),i);
      const rate=r.state.rateQualification;
      assert.equal(rate.frames,735);
      assert(rate.peakDegSec.every((x,j)=>Number.isFinite(x)&&x<=rate.rateCapsDegSec[j]));
      data.push({i,collision:r.state.collisionHits,rate,handCoverage:r.state.handPointsInFrame===r.state.handPointsTotal});
    }
    fs.writeFileSync(output,JSON.stringify({errors,data},null,2)+'\n');
    assert.equal(errors.length,0);
    assert(data.every(x=>x.collision===0&&x.handCoverage));
    console.log('PASS: seven sampled wide-shot frames; visible hands; zero proxy contacts; 735-frame rate qualification');
  }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
