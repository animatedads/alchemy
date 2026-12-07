/* Test real, unmodified estate Placement + Maths CPU provider (FIXTURE).
   No network, public cloud, GPU allocation or real person data. */
numeric digits 18
use strict arg root
if root=='' then exit 2
base='work/routing'
p=.SpearRoutePolicy~load(base||'/frozen_policy.tsv')
u=.SpearAcousticModel~load(base||'/universal.tsv')
e=.directory~new
e['ref-A']=.SpearAcousticModel~load(base||'/expert-A.tsv')
e['ref-B']=.SpearAcousticModel~load(base||'/expert-B.tsv')
lex=.SpearLexicon~load(base||'/lexicon.tsv')
router=.SpearProfileRouter~new(u,e,lex,p)
r=.SpearCorpus~new~validate(base||'/evaluator.tsv')
row=r['testing']['ht01']
frames=SpearFeatures(.SpearAudio~slice(row['local_audio_ref'],row['start_ms'],row['end_ms']))
route=router~route(frames)
say 'SELECTED_PROFILE' route['PROFILE']
if route['PROFILE']\=='ref-A' then exit 1
say 'PASS routing selection'
model=router~selectedModel(route['PROFILE'])
/* Small subset to respect actual Maths reference operation bound. */
f=.array~new
do i=1 to 8; f~append(frames[i]); end
cpu=.GpuCpuReferenceProvider~new(root||'/cpu','SPEAR-CPU')
fallback=.GpuCpuReferenceCandidate~new(cpu,'cpu','sandbox-only')
placement=.GpuPlacement~new(root||'/placement','SPEAR-FIXTURE','FIXTURE',.array~of(fallback))
gpu=.Gpu~new(placement,.true)
adapter=.SpearGpuEmission~new
plan=adapter~prepare(f,model,model~phones,5,'ANY',8)
if plan~items\=1 then exit 1
job=plan[1]~submit(gpu,'spear-reference-001')
if job~state\=='SUCCEEDED' then do; say 'FAIL job state' job~state; say job~evidence~allIndexes~toString('L',' '); exit 1; end
ev=job~evidence
if ev['DEVICE_KIND']\=='CPU' | ev['EXECUTION_MODE']\=='FIXTURE' | ev['TEST_FALLBACK']\=='CPU_REFERENCE' | ev['GPU_SECONDS']\=0 | ev['CHARGED_SECONDS']\=0 then exit 1
say 'PASS estate provider reports CPU_REFERENCE, zero GPU seconds and zero charge'
say 'CPU_WALL_SECONDS' ev['CPU_WALL_SECONDS']
costs=adapter~collect(plan,f~items)
maxError=0
do ph over model~phones
  reference=model~costs(ph,f)
  do i=1 to f~items
    err=abs(reference[i]-costs[ph][i]); maxError=max(maxError,err)
    if err>0.005+0.00005*abs(reference[i]) then exit 1
  end
end
say 'PASS real Maths PURE cost parity; max absolute error' maxError
/* Reopen authorities at precisely the same persistent roots and identities. */
cpu2=.GpuCpuReferenceProvider~new(root||'/cpu','SPEAR-CPU')
fallback2=.GpuCpuReferenceCandidate~new(cpu2,'cpu','sandbox-only')
placement2=.GpuPlacement~new(root||'/placement','SPEAR-FIXTURE','FIXTURE',.array~of(fallback2))
gpu2=.Gpu~new(placement2,.true)
again=plan[1]~attach(gpu2,'spear-reference-001')
if again~state\=='SUCCEEDED' then exit 1
if again~evidence['RECEIPT']\==ev['RECEIPT'] then exit 1
say 'PASS durable attach gives same verified receipt'
no=adapter~prepare(f,model,model~phones,5,'ANY_GPU',8)
rejected=no[1]~submit(gpu2,'spear-gpu-only-001')
if rejected~state\=='REJECTED' then exit 1
say 'PASS estate placement refuses CPU for GPU-only task'
say '5 checks; 0 failures'
exit 0
::requires 'lib/profile.cls'
::requires 'lib/gpu_emission.cls'
::requires 'GpuCpuReference.cls'
::requires 'spearacoustic' LIBRARY
