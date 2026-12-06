// Small self-contained policy regression, using genuine ooRexx subprocesses.
const assert=require('node:assert/strict'),fs=require('node:fs'),os=require('node:os'),path=require('node:path'),cp=require('node:child_process');
const dir=fs.mkdtempSync(path.join(os.tmpdir(),'feedback-policy-'));
const code=path.resolve(__dirname,'../code');
function put(p,d){fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,JSON.stringify(d));}
function run(file,args){const r=cp.spawnSync('rexx',[path.join(code,file),...args],{encoding:'utf8'});if(r.status!==0)throw Error(r.stdout+r.stderr);return r.stdout;}
try{
 const mk=(error,whole,travel)=>({frames:10,cueCount:1,meanPeakErrorMs:error,meanSlotPeakErrorMs:whole,totalTravelCm:travel,timing:[{cue:1,accentMs:400,peakMs:400+error,errorMs:error,slotErrorMs:whole,travelCm:travel}]});
 const base=path.join(dir,'base.json'),out=path.join(dir,'out.json');
 put(base,mk(300,400,100));
 for(const [key,data] of [['good',mk(200,380,97)],['flat',mk(10,10,40)],['slot',mk(5,900,99)],['worse',mk(350,400,100)]])put(path.join(dir,key,'measure.json'),data);
 run('select_candidate.rex',[base,out,...['flat','slot','worse','good'].map(x=>path.join(dir,x))]);
 const o=JSON.parse(fs.readFileSync(out));assert.equal(path.basename(o.winner),'good');assert.deepEqual(o.variants.map(x=>x.accepted),[0,0,0,1]);
 const cue={index:1,referenceClip:'fixture',startMs:0,endMs:1000,activeMs:800,offsetMs:120,accentMs:800,sourceMotionAnchorFraction:.5,targetMotionAnchorFraction:.5,preparationMs:0};
 const plan=path.join(dir,'plan.json'),m=path.join(dir,'measure.json'),s=path.join(dir,'schedule.json');
 put(plan,[cue]);put(m,{timing:[{cue:1,accentMs:800,peakMs:200}]});
 run('retime_plan.rex',[plan,plan,m,'transition','1',s]);
 const chosen=JSON.parse(fs.readFileSync(s))[0];
 assert.equal(chosen.referenceClip,'fixture');assert.equal(chosen.activeMs,800);
 assert.ok(chosen.offsetMs+chosen.activeMs<=1000&&chosen.targetFraction<=1-(1-.5)/1.5+1e-10);
 assert.ok(chosen.bodyCrossfadeMs>=280&&chosen.bodyCrossfadeMs<=960);
 console.log('PASS: rejects weak movement, worsening whole-slot peaks and baseline regressions; bounds scheduling');
}finally{fs.rmSync(dir,{recursive:true,force:true})}
