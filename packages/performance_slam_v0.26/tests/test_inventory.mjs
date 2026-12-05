// Fixture-only checks of the audit; no synthetic data is eligible for playback.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {auditLegacy,auditLibraries} from '../tools/learner_inventory.mjs';
const base=process.argv[2];
assert(base,'v0.23 package path required');
const rig=path.resolve(base,'performance_slam_v0.22_semantic_performer/audio/audio_performance.json');
const names=JSON.parse(fs.readFileSync(rig,'utf8')).names;
const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'slam-inventory-'));
const root=path.join(tmp,'libraries'),id='p-0123456789ab',video='v-0123456789',dir=path.join(root,id);
let passes=0;
const check=(label,fn)=>{fn();console.log('PASS '+label);passes++;};
function write(name,value){fs.writeFileSync(path.join(dir,name),JSON.stringify(value));}
const header=kind=>({schema:'performance-slam.'+kind+'/1',profile:id,displayName:id});
const vector=Array(51).fill(.05),trajectoryDelta=Array.from({length:5},()=>Array(51).fill(.01));
const source={source:video,crop:[0,0,1,1]};
const summary={...header('learner-summary'),sources:[source],expressionEvents:1,gestureCandidates:1};
const gesture={clip:id+'-'+video+'-s1-g1',gestureId:1,video,shotId:1,sourceStartMs:100,sourceEndMs:500,durationMs:400,poseRows:11,handShape:'open',handCoverage:'0.800',sourceWristSpeed:'0.600',sourceMeanHeight:'-0.200',sourceAsymmetry:0.4,sourceHighFraction:0.3,sourceNearFaceFraction:0.1};
const gestureFile={...header('gesture-candidates'),motionFile:'gesture_motion.npz',candidates:[gesture]};
const expression={...header('expression-library'),channelNames:names.slice(0,21),faceMinutes:'1.50',blinksPerMinute:'12.0',listening:{minutes:'0.50'},events:[{channel:names[0],video,shot:1,onsetMs:100,apexMs:300,offsetMs:400,durationMs:300,coactivation:Array(21).fill(0),words:'private fixture token',speaking:0,listening:1}]};
const vis={...header('viseme-library'),channelNames:names,neutral:vector,trajectoryPoints:[0,.25,.5,.75,1],phones:{aa:{count:40,trajectoryDelta}},visemes:{aa:{count:40,trajectoryDelta}},coverage:{phonesSeen:1,phonesInSet:39,thin:[]},alignedPhones:40,allPhones:50};
const ev={...header('articulation-evaluation'),heldOutFrames:50,methods:{neutral:{meanRmse:.02},phone:{meanRmse:.01},viseme:{meanRmse:.012}}};
const one=()=>auditLibraries(root,rig).profiles[0];
try{
 check('frozen 4/100 pools and actual repeat/shape metrics',()=>{const a=auditLegacy(base).pools;assert.deepEqual(a.map(x=>[x.candidatePool,x.distinctPrimaryGestures,x.repeatSelections,x.shapeMatchCount]),[[4,4,10,10],[100,13,1,14]]);});
 check('missing export not mistaken for zero learned motions',()=>assert.equal(auditLibraries(root,rig).status,'export-not-present'));
 fs.mkdirSync(dir,{recursive:true});
 check('missing selected reference treated as withdrawn',()=>assert.equal(auditLibraries(root,rig,'p-000000000000').profiles[0].status,'withdrawn'));
 check('uncompleted profile not counted',()=>assert.equal(one().status,'incomplete-export'));
 fs.mkdirSync(path.join(root,'legacy-name'));
 write('learn_summary.json',summary);write('viseme_library.json',vis);write('articulation_evaluation.json',ev);write('expression_library.json',expression);write('gesture_candidates.json',gestureFile);
 check('candidate metadata alone not counted as export',()=>assert.equal(one().status,'invalid-export'));
 // The inventory checks the NPZ directory, not NPY contents; create entry-name
 // stubs here deliberately. The actual retargeter must validate/parse arrays.
 const zipDir=path.join(tmp,'npz');fs.mkdirSync(zipDir);
 const keys=['g1_t.npy','g1_arms.npy','g1_handL.npy','g1_handR.npy'];
 for(const k of keys)fs.writeFileSync(path.join(zipDir,k),'test stub');
 execFileSync('zip',['-q',path.join(dir,'gesture_motion.npz'),...keys],{cwd:zipDir});
 check('opaque complete fixture counted; no fictitious render-qualified motions',()=>{const a=one();assert.equal(a.status,'export-present');assert.equal(a.gestures.observedCandidates,1);assert.equal(a.rendererQualifiedCandidates,0);assert.equal(a.expressions.listeningEvents,1);assert.equal(a.expressions.listeningMinutes,.5);assert.equal(a.articulation.heldOut.phoneImprovesOnNeutral,true);});
 check('legacy named directory ignored and private text not echoed',()=>{const a=auditLibraries(root,rig),s=JSON.stringify(a);assert.equal(a.ignoredNonAnonymousDirectories,1);assert(!s.includes('legacy-name')&&!s.includes('private fixture token')&&!s.includes(video));});
 check('identity leak in display name rejected',()=>{write('learn_summary.json',{...summary,displayName:'name'});assert.equal(one().status,'invalid-export');write('learn_summary.json',summary);});
 check('raw source URL rejected',()=>{write('gesture_candidates.json',{...gestureFile,candidates:[{...gesture,sourceUrl:'private'}]});assert.equal(one().status,'invalid-export');write('gesture_candidates.json',gestureFile);});
 check('wrong rig channel order rejected',()=>{write('viseme_library.json',{...vis,channelNames:[...names].reverse()});assert.equal(one().status,'invalid-export');write('viseme_library.json',vis);});
 check('summary cannot claim missing component',()=>{fs.unlinkSync(path.join(dir,'expression_library.json'));assert.equal(one().status,'invalid-export');write('expression_library.json',expression);});
 check('summary counts must be consistent',()=>{write('learn_summary.json',{...summary,gestureCandidates:2});assert.equal(one().status,'invalid-export');write('learn_summary.json',summary);});
 check('failed held-out articulation flagged, not fabricated',()=>{write('articulation_evaluation.json',{...ev,methods:{...ev.methods,phone:{meanRmse:.03}}});assert.equal(one().articulation.heldOut.phoneImprovesOnNeutral,false);});
 console.log(passes+' checks passed');
}finally{fs.rmSync(tmp,{recursive:true,force:true});}
