// Use actual local private inputs; temporary copies only, no source data logged.
const fs=require('fs'),path=require('path'),os=require('os'),cp=require('child_process'),assert=require('assert/strict'),crypto=require('crypto');
const cwd=path.resolve(__dirname,'..'),cfg=JSON.parse(fs.readFileSync(process.argv[2],'utf8')),cohort=path.resolve(process.argv[3]);
const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'pslam-isolation-'));
const json=(p,d)=>fs.writeFileSync(p,JSON.stringify(d));
function fails(script,arg,reason){const r=cp.spawnSync('rexx',[script,arg],{cwd,encoding:'utf8'});assert.notEqual(r.status,0);assert((r.stdout+r.stderr).includes(reason));}
try{
 const x={...cfg,profile:'p-000000000000',outputDir:tmp};let p=path.join(tmp,'bad-profile.json');json(p,x);
 fails('code/adapt_landmarks.rex',p,'Unknown or mismatched opaque profile');
 const identity=JSON.parse(fs.readFileSync(path.join(cfg.work,'identity.json'),'utf8'));
 identity.forgotten[cfg.performer]={at:'test-only'};json(path.join(tmp,'identity.json'),identity);
 p=path.join(tmp,'withdrawn.json');json(p,{...cfg,work:tmp,outputDir:tmp});
 fails('code/adapt_landmarks.rex',p,'Withdrawn performer');
 for(const n of ['motion.json','traits.json'])fs.copyFileSync(path.join(cohort,n),path.join(tmp,n));
 const cues=JSON.parse(fs.readFileSync(path.join(cohort,'cues.json'),'utf8'));cues.expressionProfile='p-000000000000';json(path.join(tmp,'cues.json'),cues);
 const config=path.join(cwd,'work/trial_compose.json'),hash=()=>crypto.createHash('sha256').update(fs.readFileSync(config)).digest('hex'),before=hash();
 fails('code/trial_config.rex',tmp,'Cross-profile motion/expression mix refused');assert.equal(hash(),before);
 console.log('PASS: mismatched profile, withdrawn profile, cross-profile expression mix (3 checks)');
}finally{fs.rmSync(tmp,{recursive:true,force:true})}
