import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
import {spawn} from 'node:child_process';
import path from 'node:path';
const require=createRequire(import.meta.url);
const {chromium}=require('playwright');
const root=path.resolve(process.env.WUIB_BUILDER_ROOT??path.join(import.meta.dirname,'..'));
const host=spawn(process.execPath,[path.join(root,'tools/builder-live-host.mjs'),'--port','0','--json'],{cwd:root,env:process.env,stdio:['ignore','pipe','pipe']});
let buf='',ready,errors='',browser,page;
host.stdout.on('data',chunk=>{buf+=chunk;const ls=buf.split('\n');buf=ls.pop();for(const l of ls){try{const x=JSON.parse(l);if(x.event==='builder-live-ready')ready=x;}catch{}}});
host.stderr.on('data',chunk=>errors+=chunk);
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
const shell='[data-wire-definition="WUIB_SHELL@1"]';
try {
  for(let i=0;i<300&&!ready&&host.exitCode===null;i++)await sleep(100);
  assert.ok(ready,errors||'host did not become ready');
  // Restricted sandboxes can opt in to single-process headless testing only.
  const args=['--no-sandbox'];
  if(process.env.WUIB_CHROMIUM_SINGLE_PROCESS==='1')args.push('--disable-gpu','--disable-dev-shm-usage','--no-zygote','--single-process');
  browser=await chromium.launch({headless:true,executablePath:process.env.WUIB_CHROMIUM,args});
  console.log('BROWSER',browser.version());
  page=await browser.newPage({viewport:{width:1440,height:900}});
  const failures=[];page.on('pageerror',e=>failures.push(e.message));
  page.on('console',m=>{if(m.type()==='error')console.log('BROWSER_ERROR',m.text())});
  // Exact authoritative state is sampled after each user action.
  await page.addInitScript(()=>{
    globalThis.__builderReadinessStates=[];
    const observe=()=>{const s=document.getElementById('wire-ui-connection');if(!s)return;const state=s.dataset.state;if(state&&globalThis.__builderReadinessStates.at(-1)!==state)globalThis.__builderReadinessStates.push(state);};
    new MutationObserver(observe).observe(document,{attributes:true,attributeFilter:['data-state'],childList:true,subtree:true});
  });
  await page.goto(ready.url);
  if(process.env.WUIB_EXPECT_INCOMPATIBLE==='1'){
    await page.waitForSelector('#wire-ui-connection[data-state="error"]',{timeout:20000});
    assert.equal(await page.evaluate(()=>Boolean(globalThis.__wireUIBuilder)),false);
    console.log('PASS incompatible renderer refused before session connection');
  }else{
    await page.waitForSelector('#wire-ui-connection[data-state="ready"]',{timeout:30000});
    const state=()=>page.evaluate(()=>{const b=globalThis.__wireUIBuilder,s=document.querySelector('[data-wire-definition="WUIB_SHELL@1"]');return {plan:b.journey.getPlan()?.planId,state:s?.dataset.wireCompositionState,matched:Number(s?.dataset.wireCompositionMatchCount),revision:b.runtime.revision,ready:b.readiness.canEmit(),blocked:b.runtime.actionsBlockedByAuthority,manifest:b.runtime.hasActiveManifest};});
    const waitReady=(expected)=>page.waitForFunction(expected=>document.querySelector('[data-wire-definition="WUIB_SHELL@1"]')?.dataset.wireCompositionState===expected&&globalThis.__wireUIBuilder?.readiness.canEmit(),expected);
    const exactMatches={DESIGN:9,SOURCE:5,COMPONENTS:6,MATERIALS:5,FLOW:9,PUBLISH:5};
    const checkState=async(expected,previous=-1)=>{
      await waitReady(expected);const s=await state();assert.equal(s.state,expected);assert.equal(s.matched,exactMatches[expected]);assert.ok(s.ready&&!s.blocked&&s.manifest&&s.revision>previous);assert.ok(s.plan.includes(':'+expected+':'));
      assert.ok(await page.locator(shell).isVisible());console.log('PERSPECTIVE',JSON.stringify(s));return s;
    };
    let current=await checkState('DESIGN');
    const nav=page.locator('[data-wire-definition="WUIB_TOOL_NAV@1"] .wui-collection-item');
    const navigate=async(expected)=>{const previous=current.revision;await nav.filter({hasText:new RegExp('^'+expected+'$')}).click();current=await checkState(expected,previous);};
    await navigate('SOURCE');
    const rows=page.locator('[data-wire-definition="WUIB_SOURCE_ROW@1"]:visible');
    assert.ok(await rows.count()>0);
    const firstPath=(await rows.first().innerText()).trim();
    assert.ok(firstPath);await rows.first().click();
    await page.waitForFunction(p=>globalThis.__wireUIBuilder.runtime.semanticInstances.get('source-detail')?.slots?.path===p&&globalThis.__wireUIBuilder.readiness.canEmit(),firstPath);
    console.log('SOURCE_SELECTED',firstPath);
    // Exact field and submit controls, not synthetic semantic API.
    const form=page.locator('[data-wire-definition="WUIB_SOURCE_WINDOW_CONTROL@1"]');
    const filter=firstPath.split('/').at(-1);
    const sourceBefore=await page.evaluate(()=>Number(globalThis.__wireUIBuilder.runtime.semanticInstances.get('source-files').slots.windowRevision));
    await form.locator('[name="filter"]').fill(filter);
    await form.locator('button[type="submit"]').click();
    await page.waitForFunction(({filter,sourceBefore})=>{const b=globalThis.__wireUIBuilder,c=b.runtime.semanticInstances.get('source-window-control')?.slots,w=b.runtime.semanticInstances.get('source-files')?.slots;return c?.filter===filter&&Number(w?.windowRevision)>sourceBefore&&Number(w?.windowTotalCount)>0&&b.readiness.canEmit()},{filter,sourceBefore});
    assert.ok((await rows.allTextContents()).every(x=>x.toLowerCase().includes(filter.toLowerCase())));
    console.log('SOURCE_FILTER',filter,'ROWS',await rows.count());
    for(const expected of ['DESIGN','COMPONENTS','MATERIALS','FLOW','PUBLISH','DESIGN'])await navigate(expected);
    // Select the exact journey state label: merely matching SUMMARY anywhere
    // also selects a SEARCH card whose outgoing transition mentions SUMMARY.
    const flow=page.locator('[data-wire-definition="WUIB_FLOW_MAP@1"] .wui-collection-item').filter({has:page.locator('.wui-builder-flow-state',{hasText:/^SUMMARY$/})});
    assert.equal(await flow.count(),1);
    await flow.click();
    await page.waitForFunction(()=>globalThis.__wireUIBuilder.runtime.semanticInstances.get('preview-summary')?.slots?.journeyState==='SUMMARY'&&globalThis.__wireUIBuilder.readiness.canEmit());
    console.log('FLOW SELECT SUMMARY');
    const placement=await page.evaluate(()=>{const b=globalThis.__wireUIBuilder;const p=b.runtime.semanticInstances.get('composition-canvas').slots.items.find(x=>Number(x.span)<12);return {id:p.id,span:Number(p.span),revision:Number(b.runtime.semanticInstances.get('project').slots.revision)};});
    const cards=page.locator('[data-wire-definition="WUIB_COMPOSITION_CANVAS@1"] .wui-collection-item');
    const index=await cards.evaluateAll((cards,id)=>cards.findIndex(el=>el.__wireActionDetail?.id===id),placement.id);
    assert.ok(index>=0);const resize=cards.nth(index).locator('.wui-builder-resize-handle');
    await resize.focus();assert.equal(await resize.evaluate(el=>el===document.activeElement),true);
    await resize.press('ArrowRight');
    await page.waitForFunction(({id,revision,span})=>{const b=globalThis.__wireUIBuilder;return Number(b.runtime.semanticInstances.get('project')?.slots?.revision)===revision+1&&b.runtime.semanticInstances.get('composition-canvas')?.slots?.items?.some(x=>x.id===id&&Number(x.span)===span+1)&&b.readiness.canEmit()},placement);
    console.log('SEMANTIC RESIZE',placement.span,'->',placement.span+1,'TARGET',placement.revision,'->',placement.revision+1);
    const transitions=await page.evaluate(()=>globalThis.__builderReadinessStates);console.log('READINESS',transitions.join(' -> '));
    assert.ok(transitions.includes('ready'));assert.deepEqual(failures,[]);
    if(process.env.WUIB_BROWSER_SCREENSHOT)await page.screenshot({path:process.env.WUIB_BROWSER_SCREENSHOT,fullPage:true});
    console.log('PASS real Chromium all six Studio perspectives, SOURCE row/filter, exact FLOW selection and semantic keyboard resize');
  }
}catch(error){
  if(page&&!page.isClosed())console.log('FAILED CURRENT',await page.evaluate(()=>({status:document.getElementById('wire-ui-connection')?.dataset.state,plan:globalThis.__wireUIBuilder?.journey.getPlan()?.planId,revision:globalThis.__wireUIBuilder?.runtime.revision,preview:globalThis.__wireUIBuilder?.runtime.semanticInstances.get('preview-summary')?.slots?.journeyState})).catch(()=>null));
  throw error;
}finally{
  await browser?.close();
  host.kill('SIGTERM');await Promise.race([new Promise(r=>host.once('exit',r)),sleep(3000)]);
  if(host.exitCode===null)host.kill('SIGKILL');
}
