// Architecture: Tom Dyer | Coding: ChatGPT.
// Offline audit only; never changes the ooRexx engine, captures or libraries.
import fs from 'node:fs';
import path from 'node:path';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import assert from 'node:assert/strict';
const pref=/^p-[0-9a-f]{12}$/;
const vref=/^v-[0-9a-f]{10}$/;
const read=p=>JSON.parse(fs.readFileSync(p,'utf8'));
const num=(v,label)=>{
 assert((typeof v==='number'||typeof v==='string'&&v.trim()!==''&&/^[+-]?(?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?$/i.test(v))&&Number.isFinite(Number(v)),label);
 return Number(v);
};
const integer=(v,label)=>{v=num(v,label);assert(Number.isInteger(v)&&v>=0,label);return v;};
const rate=(v,label)=>{v=num(v,label);assert(v>=0&&v<=1,label);return v;};
const same=(v,e,msg)=>assert.equal(v,e,msg);
function checkHeader(value,kind,profile,display=true){
 same(value.schema,'performance-slam.'+kind+'/1','unexpected schema');
 same(value.profile,profile,'profile mismatch');
 if(display)same(value.displayName,profile,'identity leak or displayName mismatch');
}
function present(root,f){
 const p=path.join(root,f);if(!fs.existsSync(p))return false;
 assert(fs.lstatSync(p).isFile(),'not a regular library file');return true;
}
function countPlan(plan,capacity){
 const used=new Set();let repeats=0,adjacent=0,shapeMatches=0;
 for(let i=0;i<plan.length;i++){
  const p=plan[i];assert(typeof p.referenceClip==='string'&&p.referenceClip);
  if(used.has(p.referenceClip))repeats++;used.add(p.referenceClip);
  if(i&&p.referenceClip===plan[i-1].referenceClip)adjacent++;
  if(num(p.shapeMatch,'shapeMatch')===1)shapeMatches++;
 }
 const durationMs=num(plan.at(-1).endMs,'endMs')-num(plan[0].startMs,'startMs');
 assert(durationMs>0);
 return {candidatePool:capacity,phrases:plan.length,distinctPrimaryGestures:used.size,repeatSelections:repeats,adjacentRepeatSelections:adjacent,repeatSelectionsPerMinute:Math.round(repeats*6000000/durationMs)/100,shapeMatchCount:shapeMatches,durationMs};
}
export function auditLegacy(root){
 const sem=path.join(root,'performance_slam_v0.22_semantic_performer');
 const prep=path.join(root,'performance_slam_v0.23_gesture_preparation');
 return {kind:'legacy-engine-baseline',pools:[
  countPlan(read(path.join(sem,'report/an_plan.json')),read(path.join(sem,'reference/an_traits.json')).candidates.length),
  countPlan(read(path.join(prep,'report/ph_plan.json')),read(path.join(sem,'reference/ph_traits.json')).candidates.length)
 ]};
}
function inventoryOne(dir,id,rigNames){
 const summary=read(path.join(dir,'learn_summary.json'));checkHeader(summary,'learner-summary',id);
 const sourceRefs=new Set();
 assert(Array.isArray(summary.sources),'sources missing');
 for(const s of summary.sources){assert(vref.test(s.source),'nonanonymous source');assert(Object.keys(s).every(k=>k==='source'||k==='crop'),'unexpected source metadata');sourceRefs.add(s.source);}
 // Summary is the last file written by the learner. Reject a partial
 // transfer that omits any component claimed by that summary.
 for(const [key,file] of [['visemeCoverage','viseme_library.json'],['expressionEvents','expression_library.json'],['heldOutMeanR','articulation_evaluation.json'],['gestureCandidates','gesture_candidates.json']]){
  if(Object.hasOwn(summary,key))assert(present(dir,file),'missing component claimed by learner summary');
 }
 const report={reference:id,status:'export-present',distinctReportedSources:sourceRefs.size,
  articulation:null,expressions:null,gestures:null,rendererQualifiedCandidates:0};
 if(present(dir,'viseme_library.json')){
  const v=read(path.join(dir,'viseme_library.json'));checkHeader(v,'viseme-library',id);
  assert.deepEqual(v.channelNames,rigNames,'Face Cap channel order mismatch');
  assert(Array.isArray(v.neutral)&&v.neutral.length===51);v.neutral.forEach(x=>rate(x,'neutral'));
  const points=v.trajectoryPoints.map(x=>num(x,'trajectory point'));assert.deepEqual(points,[0,.25,.5,.75,1]);
  for(const pool of [v.phones,v.visemes]){
   assert(pool&&typeof pool==='object');
   for(const item of Object.values(pool)){assert(integer(item.count,'samples')>0);assert(Array.isArray(item.trajectoryDelta)&&item.trajectoryDelta.length===5);
    for(const vector of item.trajectoryDelta){assert(Array.isArray(vector)&&vector.length===51);vector.forEach(x=>num(x,'trajectory weight'));}
   }
  }
  const c=v.coverage;const phonesSeen=integer(c.phonesSeen,'phones seen'),phonesInSet=integer(c.phonesInSet,'phone set');
  assert(phonesSeen<=phonesInSet);assert.equal(phonesSeen,Object.keys(v.phones).filter(x=>x!=='sil').length);
  report.articulation={phonesSeen,phonesInSet,thinPhones:c.thin.length,visemeClasses:Object.keys(v.visemes).length,
   alignedPhones:integer(v.alignedPhones,'aligned phones'),allPhones:integer(v.allPhones,'all phones'),heldOut:null};
  assert(report.articulation.alignedPhones<=report.articulation.allPhones);
 }
 if(present(dir,'articulation_evaluation.json')){
  const e=read(path.join(dir,'articulation_evaluation.json'));checkHeader(e,'articulation-evaluation',id,false);
  assert(report.articulation,'evaluation without viseme library');
  const methods=e.methods,neutral=num(methods.neutral.meanRmse,'neutral rmse'),phone=num(methods.phone.meanRmse,'phone rmse'),viseme=num(methods.viseme.meanRmse,'viseme rmse');
  assert(neutral>=0&&phone>=0&&viseme>=0);
  report.articulation.heldOut={frames:integer(e.heldOutFrames,'held-out frames'),neutralRmse:neutral,phoneRmse:phone,visemeRmse:viseme,phoneImprovesOnNeutral:phone<neutral};
 }
 if(present(dir,'expression_library.json')){
  const e=read(path.join(dir,'expression_library.json'));checkHeader(e,'expression-library',id);
  assert(Array.isArray(e.channelNames)&&e.channelNames.length===21&&new Set(e.channelNames).size===21&&e.channelNames.every(x=>rigNames.includes(x)));
  assert(Array.isArray(e.events));let listeningEvents=0;
  for(const v of e.events){assert(vref.test(v.video)&&sourceRefs.has(v.video),'unknown event source');assert(e.channelNames.includes(v.channel));
   const a=integer(v.onsetMs,'onset'),b=integer(v.apexMs,'apex'),c=integer(v.offsetMs,'offset');assert(a<=b&&b<=c);same(integer(v.durationMs,'event duration'),c-a,'event duration mismatch');
   assert(v.coactivation.length===21);v.coactivation.forEach(x=>num(x,'coactivation'));
   assert([0,1,true,false,'0','1'].includes(v.listening),'invalid listening flag');if(v.listening===true||v.listening===1||v.listening==='1')listeningEvents++;
  }
  same(integer(summary.expressionEvents,'summary expressions'),e.events.length,'expression count mismatch');
  const faceMinutes=num(e.faceMinutes,'face minutes'),listeningMinutes=num(e.listening.minutes,'listening minutes');assert(faceMinutes>=0&&listeningMinutes>=0&&listeningMinutes<=faceMinutes+.01);
  report.expressions={events:e.events.length,faceMinutes,listeningMinutes,listeningEvents,blinksPerMinute:e.blinksPerMinute===null?null:num(e.blinksPerMinute,'blink rate')};
 }
 if(present(dir,'gesture_candidates.json')){
  const g=read(path.join(dir,'gesture_candidates.json'));checkHeader(g,'gesture-candidates',id);
  assert(Array.isArray(g.candidates));same(g.motionFile,'gesture_motion.npz','unexpected motion file');
  const ids=new Set(),clips=new Set(),shapes=Object.create(null);let duration=0,coverage=0;
  for(const c of g.candidates){
   assert(vref.test(c.video)&&sourceRefs.has(c.video),'unknown gesture source');
   assert(!Object.hasOwn(c,'sourceUrl')&&!Object.hasOwn(c,'sourceSha256'),'private provenance in gesture export');
   const gid=integer(c.gestureId,'gesture id');assert(gid>0&&!ids.has(gid));ids.add(gid);
   assert(c.clip===id+'-'+c.video+'-s'+c.shotId+'-g'+gid&&!clips.has(c.clip),'invalid or duplicate anonymous clip');clips.add(c.clip);
   const start=integer(c.sourceStartMs,'start'),end=integer(c.sourceEndMs,'end'),ms=integer(c.durationMs,'duration');assert(end>start&&ms===end-start);
   const n=integer(c.poseRows,'pose rows');assert(n>=2);duration+=ms;
   coverage+=rate(c.handCoverage,'hand coverage');assert(num(c.sourceWristSpeed,'wrist speed')>=0);num(c.sourceMeanHeight,'wrist height');
   for(const k of ['sourceAsymmetry','sourceHighFraction','sourceNearFaceFraction'])rate(c[k],k);
   assert(['mixed','open','point','closed-or-curled','unseen'].includes(c.handShape));shapes[c.handShape]=(shapes[c.handShape]||0)+1;
  }
  same(integer(summary.gestureCandidates,'summary gestures'),ids.size,'candidate count mismatch');
  let npzEntries=0;
  if(ids.size){
   assert(present(dir,'gesture_motion.npz'),'missing motion NPZ');
   const names=execFileSync('unzip',['-Z','-1',path.join(dir,'gesture_motion.npz')],{encoding:'utf8',maxBuffer:64*1024*1024}).trim().split(/\r?\n/);
   const expected=new Set([...ids].flatMap(n=>['_t','_arms','_handL','_handR'].map(k=>'g'+n+k+'.npy')));
   assert(names.length===expected.size&&new Set(names).size===names.length&&names.every(x=>expected.has(x)),'candidate NPZ key mismatch');
   npzEntries=names.length;
  }
  report.gestures={observedCandidates:ids.size,totalMotionSeconds:duration/1000,meanFrameWithAnyHandCoverage:ids.size?coverage/ids.size:null,handShapes:shapes,npzEntries,retargetStatus:'requires calibrated retarget and physical qualification'};
 }
 return report;
}
export function auditLibraries(root,rigFile,profile){
 const rig=read(rigFile).names;assert(Array.isArray(rig)&&rig.length===51&&new Set(rig).size===51,'invalid reference rig');
 if(profile)assert(pref.test(profile),'expected anonymous profile reference');
 if(!fs.existsSync(root))return {kind:'learner-inventory',status:'export-not-present',profiles:[]};
 assert(fs.lstatSync(root).isDirectory(),'library root must be a directory');
 const dirs=fs.readdirSync(root,{withFileTypes:true});
 const ids=profile?[profile]:dirs.filter(d=>d.isDirectory()&&pref.test(d.name)).map(d=>d.name).sort();
 const profiles=[];
 for(const id of ids){
  const dir=path.join(root,id);
  if(!fs.existsSync(dir)){profiles.push({reference:id,status:'withdrawn'});continue;}
  assert(fs.lstatSync(dir).isDirectory(),'profile must be a regular directory');
  if(!present(dir,'learn_summary.json')){profiles.push({reference:id,status:'incomplete-export'});continue;}
  try{profiles.push(inventoryOne(dir,id,rig));}
  catch(e){profiles.push({reference:id,status:'invalid-export',reason:e.code==='ERR_ASSERTION'?'contract or consistency check failed':'library file could not be read'});}
 }
 return {kind:'learner-inventory',status:'scanned',profiles,ignoredNonAnonymousDirectories:dirs.filter(d=>d.isDirectory()&&!pref.test(d.name)).length};
}
if(process.argv[1]&&fileURLToPath(import.meta.url)===path.resolve(process.argv[1])){
 const [mode,root,rig,profile]=process.argv.slice(2);
 if(!root||!['--legacy','--libraries'].includes(mode)||mode==='--libraries'&&!rig)throw Error('Usage: --legacy v0.23-dir OR --libraries libraries-dir rig-audio_performance.json [p-reference]');
 const out=mode==='--legacy'?auditLegacy(root):auditLibraries(root,rig,profile);
 console.log(JSON.stringify(out,null,2));
 if(out.profiles?.some(p=>p.status==='invalid-export'||p.status==='incomplete-export'))process.exitCode=1;
}
