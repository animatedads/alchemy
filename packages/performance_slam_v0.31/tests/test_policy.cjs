/* Synthetic schema and mutation tests only; never embed real profile data. */
const fs=require('node:fs'),os=require('node:os'),path=require('node:path'),assert=require('node:assert/strict'),cp=require('node:child_process');
const root=path.resolve(__dirname,'..'),tmp=fs.mkdtempSync(path.join(os.tmpdir(),'articulation-'));
const names='browInnerUp browDown_L browDown_R browOuterUp_L browOuterUp_R eyeLookUp_L eyeLookUp_R eyeLookDown_L eyeLookDown_R eyeLookIn_L eyeLookIn_R eyeLookOut_L eyeLookOut_R eyeBlink_L eyeBlink_R eyeSquint_L eyeSquint_R eyeWide_L eyeWide_R cheekPuff cheekSquint_L cheekSquint_R noseSneer_L noseSneer_R jawOpen jawForward jawLeft jawRight mouthFunnel mouthPucker mouthLeft mouthRight mouthRollUpper mouthRollLower mouthShrugUpper mouthShrugLower mouthClose mouthSmile_L mouthSmile_R mouthFrown_L mouthFrown_R mouthDimple_L mouthDimple_R mouthUpperUp_L mouthUpperUp_R mouthLowerDown_L mouthLowerDown_R mouthPress_L mouthPress_R mouthStretch_L mouthStretch_R'.split(' ');
const profile='p-000000000000',isMouth=n=>/^(jaw|mouth)/.test(n)&&!/^mouth(Smile|Frown|Dimple)/.test(n),vec=(jaw=0)=>names.map(n=>n==='jawOpen'?jaw:0);
const entry=(count,viseme,base)=>({count,viseme,trajectoryDelta:[0,1,2,3,4].map(i=>vec(base+.02*i))});
const valid={schema:'performance-slam.viseme-library/1',profile,displayName:profile,phoneSource:'forced-aligned phones only',alignedPhones:5000,channelNames:names,trajectoryPoints:[0,.25,.5,.75,1],neutral:vec(.01),coverage:{minSamplesPerPhone:25},phones:{p:entry(5,'PP',.04),aa:entry(50,'aa',.2)},visemes:{PP:entry(100,'PP',.04),aa:entry(80,'aa',.18)},mouthRange:Object.fromEntries(names.filter(isMouth).map(n=>[n,{p01:0,p05:.02,p50:.2,p95:.6,p99:.9}]))};
const metric=(meanR,meanRmse)=>({meanR,meanRmse});
const ev={schema:'performance-slam.articulation-evaluation/1',profile,heldOutFrames:1500,methods:{neutral:metric(0,.2),phone:metric(.3,.14),viseme:metric(.22,.15)}};
const eng={schema:'performance-slam.engine-articulation-evaluation/1',profile,channelCount:14,observedAlignedSpeechFrames:1500,predictionCoveredFrames:1500,trainingAlignedPhones:4000,methods:{neutral:metric(0,.2),'class-centre':metric(.2,.15),'phone-centre':metric(.3,.14),'phone-trajectory':metric(.31,.13)}};
const baseline={durationMs:480,names,bodyFrames:[{t:0,rotations:[1,0,0,0]}],plan:[{index:1}],frames:Array.from({length:12},(_,i)=>({t:i*40,w:names.map((_,j)=>j===24?.25:.2),expressiveW:names.map((_,j)=>j===24?.25:.2),headWorldQ:[0,0,0,1]}))};
const phone=(startMs,endMs,phone,method='aligned')=>({startMs,endMs,phone,method});
const al={schema:'performance-slam.author-alignment/1',method:'transcript-forced',durationMs:480,phones:[phone(0,80,'p'),phone(80,440,'aa'),phone(440,480,'aa','allphone')]};
let n=0;
const write=(prefix,v)=>{let p=path.join(tmp,prefix+'.json');fs.writeFileSync(p,JSON.stringify(v));return p};
function run(l=valid,e=ev,g=eng,a=al,b=baseline,expected=profile){
 const k=n++,out=path.join(tmp,k+'-out.json'),report=path.join(tmp,k+'-evidence.json');
 const p=cp.spawnSync('rexx',[path.join(root,'code/apply_articulation.rex'),write(k+'b',b),write(k+'l',l),write(k+'e',e),write(k+'g',g),write(k+'a',a),expected,'auto','0.65',out,report],{env:{...process.env,REXX_PATH:path.join(root,'code')+':'+(process.env.REXX_PATH||'')},encoding:'utf8'});
 return {status:p.status,stderr:p.stderr,stdout:p.stdout,track:fs.existsSync(out)?JSON.parse(fs.readFileSync(out)):null,report:fs.existsSync(report)?JSON.parse(fs.readFileSync(report)):null};
}
try{
 let x=run();assert.equal(x.status,0,x.stdout+x.stderr);assert.equal(x.report.mode,'phone-trajectory');
 assert.equal(x.report.frameCounts.class,2);assert.equal(x.report.frameCounts.fallback,1);
 assert(x.track.frames[1].w[24]<=.035);assert.deepEqual(x.track.frames[11],baseline.frames[11]);
 assert.deepEqual(x.track.bodyFrames,baseline.bodyFrames);assert.deepEqual(x.track.plan,baseline.plan);
 for(let i=0;i<12;i++)for(let j=0;j<51;j++)if(!isMouth(names[j]))assert.equal(x.track.frames[i].w[j],baseline.frames[i].w[j]);
 for(const [label,mutate] of [
  ['wrong identity',l=>l.profile='p-111111111111'],
  ['all-phone corpus',l=>l.phoneSource='all phones'],
  ['wrong layout',l=>[l.channelNames[0],l.channelNames[1]]=[l.channelNames[1],l.channelNames[0]]],
  ['nonfinite',l=>l.phones.aa.trajectoryDelta[0][24]='nan'],
  ['wrong range',l=>l.mouthRange.jawOpen.p99=.1],
  ['low sample policy',l=>l.coverage.minSamplesPerPhone=2],
 ]){let l=structuredClone(valid);mutate(l);x=run(l);assert.notEqual(x.status,0,label);assert.equal(x.track,null);}
 for(const [label,e,g,a] of [
  ['neutral regression',{...ev,methods:{...ev.methods,phone:metric(0,.21)}},eng,al],
  ['insufficient test',ev,{...eng,observedAlignedSpeechFrames:100},al],
  ['overlap',ev,eng,{...al,phones:[phone(0,100,'p'),phone(80,480,'aa')]}],
  ['never activate guesses',ev,eng,{...al,phones:[phone(0,480,'aa','allphone')]}],
  ['mismatched duration',ev,eng,{...al,durationMs:500}],
 ]){x=run(valid,e,g,a);assert.notEqual(x.status,0,label);assert.equal(x.track,null);}
 x=run(valid,ev,{...eng,methods:{...eng.methods,'phone-trajectory':metric(.21,.15)}});assert.equal(x.status,0);assert.equal(x.report.mode,'phone-centre');
 console.log('PASS: 13 native validation, fallback, holdout, preservation and closure scenarios');
}finally{fs.rmSync(tmp,{recursive:true,force:true})}
