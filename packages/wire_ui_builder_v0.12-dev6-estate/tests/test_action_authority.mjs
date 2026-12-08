import assert from 'node:assert/strict';
import {pathToFileURL} from 'node:url';
import path from 'node:path';
import {BuilderSessionReadiness,requireBuilderRuntime,bindBuilderActionGate,BUILDER_DEFINITION_CACHE_PREFIX} from '../web/session-readiness.js';
const src=process.env.WIRE_UI_JS_SRC;
if(!src)throw new Error('WIRE_UI_JS_SRC required');
const {Comms,CaptureTransport,DefinitionRegistry,MemoryRenderer,WireUIRuntime,LocalStorageDefinitionCache,MessageKind,makeEnvelope}=await import(pathToFileURL(path.join(src,'index.js')).href);
const transport=new CaptureTransport();
const comms=new Comms({transport,source:'browser',destination:'server'});
const definitions=new DefinitionRegistry();
const renderer=new MemoryRenderer({definitions});
const runtime=new WireUIRuntime({comms,definitions,renderer});
if(process.env.WUIB_EXPECT_INCOMPATIBLE==='1'){
  assert.throws(()=>requireBuilderRuntime(runtime,renderer),/BUILDER_RUNTIME_AUTHORITY_REQUIRED/);
  assert.equal(transport.sent.length,0);
  console.log('PASS incompatible Web runtime rejected before connection');
  process.exit(0);
}
requireBuilderRuntime(runtime,renderer);
// Previously cached server-truncated hints may have the same opaque content
// address. A Builder-only cache prefix isolates the corrected wire projection.
const store=new Map(),storage={getItem:k=>store.get(k)??null,setItem:(k,v)=>store.set(k,v),removeItem:k=>store.delete(k)};
const ref={siteId:'WIRE_UI_BUILDER_STUDIO',profileId:'WEB',contentAddress:'opaque'};
const oldCache=new LocalStorageDefinitionCache({storage}),newCache=new LocalStorageDefinitionCache({storage,prefix:BUILDER_DEFINITION_CACHE_PREFIX});
await oldCache.put(ref,{metadata:{}});assert.equal(await newCache.get(ref),null);
await newCache.put(ref,{metadata:{compositionHints:[{stateId:'DESIGN'}]}});
assert.equal((await newCache.get(ref)).metadata.compositionHints[0].stateId,'DESIGN');
assert.deepEqual(await oldCache.get(ref),{metadata:{}});
const shell={dataset:{wireCompositionMatchCount:'1'}};
const readiness=new BuilderSessionReadiness({status:()=>{},mount:{querySelector:()=>shell},runtime,composition:{stateId:'DESIGN',apply(){}}});
const dispatch=bindBuilderActionGate(renderer,readiness);
readiness.bind(comms,MessageKind);
await comms.connect({});
const actions=()=>transport.sent.filter(m=>m.kind===MessageKind.UI_ACTION);
dispatch('TEST',{instanceId:1});renderer.emitAction(1,'TEST');assert.equal(actions().length,0);
let sequence=0;async function send(kind,payload){
  transport.inject(makeEnvelope({kind,payload,sequence:++sequence,source:'server',destination:'browser',messageId:'server:'+sequence}));
  for(let i=0;i<100&&comms.processing;i++) await new Promise(r=>setTimeout(r,1));
  assert.equal(comms.processing,false);
}
const def={id:'WUIB_SHELL',version:1,profileId:'*',contentAddress:'fixture-address',root:'root',nodes:[{key:'root',primitive:'container'}],slots:[],actions:[]};
const context={workspaceRef:'STUDIO',selectionRevision:8,windowRevision:3};
await send(MessageKind.UI_RENDER_PROFILE,{profileId:'WEB',manifestId:'m1',definitions:[{id:def.id,version:1,contentAddress:def.contentAddress}]});
await send(MessageKind.UI_VIEW_SNAPSHOT,{viewRef:'studio',revision:5,rootInstanceId:1,instances:[{instanceId:1,definitionId:def.id,definitionVersion:1,slots:{ariaLabel:'Builder Studio: DESIGN',workspaceRef:'STUDIO',workspaceContext:context}}]});
dispatch('TEST',{instanceId:1});assert.equal(actions().length,0);
await send(MessageKind.UI_DEFINITION,{definition:def});
assert.equal(readiness.canEmit(),true);
dispatch('TEST',{instanceId:1,detail:{id:'placement'}});await new Promise(r=>setTimeout(r,10));
assert.equal(actions().length,1);
assert.equal(actions()[0].payload.renderedRevision,5);
assert.deepEqual(actions()[0].payload.detail.workspaceContext,context);
assert.equal(actions()[0].payload.elementInstance,1);
dispatch('TEST',{instanceId:999});await new Promise(r=>setTimeout(r,10));assert.equal(actions().length,1);
await send(MessageKind.UI_DEFINITION_MANIFEST,{profileId:'WEB',manifestId:'m2',definitions:[]});
assert.equal(readiness.canEmit(),false);
dispatch('TEST',{instanceId:1});renderer.emitAction(1,'TEST');assert.equal(actions().length,1);
await comms.close();dispatch('TEST',{instanceId:1});assert.equal(actions().length,1);
console.log('PASS renderer action gate: cold snapshot, current instance, authoritative workspace context, exact revision, revocation and disconnect');
