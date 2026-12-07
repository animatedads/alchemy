import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
import {spawn} from 'node:child_process';
import path from 'node:path';
const require=createRequire(import.meta.url);
const {chromium}=require('playwright');
const root=path.resolve(process.env.WUIB_BUILDER_ROOT??path.join(import.meta.dirname,'..'));
const host=spawn(process.execPath,[path.join(root,'tools/builder-live-host.mjs'),'--port','0','--json'],{cwd:root,env:process.env,stdio:['ignore','pipe','pipe']});
let buf='',ready,errors='',browser;
host.stdout.on('data',chunk=>{buf+=chunk;const ls=buf.split('\n');buf=ls.pop();for(const l of ls){try{const x=JSON.parse(l);if(x.event==='builder-live-ready')ready=x;}catch{}}});
host.stderr.on('data',chunk=>errors+=chunk);
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
try {
  for(let i=0;i<300&&!ready&&host.exitCode===null;i++)await sleep(100);
  assert.ok(ready,errors||'host did not become ready');
  browser=await chromium.launch({headless:true,executablePath:process.env.WUIB_CHROMIUM,args:['--no-sandbox']});
  const page=await browser.newPage({viewport:{width:1440,height:900}});
  const failures=[];page.on('pageerror',e=>failures.push(e.message));
  page.on('console',m=>{if(m.type()==='error')console.log('BROWSER_ERROR',m.text())});
  await page.goto(ready.url);
  if(process.env.WUIB_EXPECT_INCOMPATIBLE==='1'){
    await page.waitForSelector('#wire-ui-connection[data-state="error"]',{timeout:20000});
    assert.equal(await page.evaluate(()=>Boolean(globalThis.__wireUIBuilder)),false);
    console.log('PASS incompatible renderer refused before session connection');
  }else{
    await page.waitForSelector('#wire-ui-connection[data-state="ready"]',{timeout:30000});
    const state=()=>page.evaluate(()=>{const b=globalThis.__wireUIBuilder, s=document.querySelector('[data-wire-definition="WUIB_SHELL@1"]');return {state:s?.dataset.wireCompositionState,matched:Number(s?.dataset.wireCompositionMatchCount),revision:b.runtime.revision,ready:b.readiness.canEmit(),blocked:b.runtime.actionsBlockedByAuthority}});
    const initial=await state();assert.equal(initial.state,'DESIGN');assert.ok(initial.matched>0&&initial.ready&&!initial.blocked);console.log('DESIGN',initial);
    const nav=page.locator('[data-wire-definition="WUIB_TOOL_NAV@1"] .wui-collection-item');
    await nav.filter({hasText:/^SOURCE$/}).click();
    await page.waitForFunction(()=>document.querySelector('[data-wire-definition="WUIB_SHELL@1"]')?.dataset.wireCompositionState==='SOURCE'&&globalThis.__wireUIBuilder.readiness.canEmit());
    const source=await state();assert.ok(source.matched>0&&source.revision>initial.revision);console.log('SOURCE',source);
    await nav.filter({hasText:/^DESIGN$/}).click();
    await page.waitForFunction(()=>document.querySelector('[data-wire-definition="WUIB_SHELL@1"]')?.dataset.wireCompositionState==='DESIGN'&&globalThis.__wireUIBuilder.readiness.canEmit());
    const design=await state();assert.ok(design.revision>source.revision&&design.matched>0);console.log('RETURN DESIGN',design);
    const flow=page.locator('[data-wire-definition="WUIB_FLOW_MAP@1"] .wui-collection-item').filter({hasText:'SUMMARY'}).first();
    await flow.click();
    await page.waitForFunction(()=>globalThis.__wireUIBuilder.runtime.semanticInstances.get('preview-summary')?.slots?.journeyState==='SUMMARY');
    const before=await page.evaluate(()=>Number(globalThis.__wireUIBuilder.runtime.semanticInstances.get('project').slots.revision));
    const resize=page.locator('[data-wire-definition="WUIB_COMPOSITION_CANVAS@1"] .wui-builder-resize-handle').first();
    await resize.focus();await resize.press('ArrowRight');
    await page.waitForFunction(rev=>Number(globalThis.__wireUIBuilder.runtime.semanticInstances.get('project')?.slots?.revision)===rev+1,before);
    console.log('SEMANTIC RESIZE',before,'->',before+1);
    assert.deepEqual(failures,[]);
    console.log('PASS real Chromium Studio navigation and semantic resize');
  }
}finally{
  await browser?.close();
  host.kill('SIGTERM');await Promise.race([new Promise(r=>host.once('exit',r)),sleep(3000)]);
  if(host.exitCode===null)host.kill('SIGKILL');
}
