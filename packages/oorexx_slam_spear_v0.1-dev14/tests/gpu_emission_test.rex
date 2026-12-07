/* Explicit fixture, using the real estate Gpu.cls, not a live device. */
numeric digits 25
checks=0; failures=0
base='work/synthetic'
model=.SpearAcousticModel~load(base||'/universal.tsv')
/* Use full exact segment length from fixture manifest, not assumptions. */
r=.SpearCorpus~new~validate(base||'/evaluator.tsv')
s=r['testing']['te01']
f=SpearFeatures(.SpearAudio~slice(s['local_audio_ref'],s['start_ms'],s['end_ms']))
lex=.SpearLexicon~load(base||'/lexicon.tsv')
adapter=.SpearGpuEmission~new
provider=.SpearNumericalFixture~new
gpu=.Gpu~new(provider,.true)
plan=adapter~prepare(f,model,model~phones,5,'ANY',17)
call check plan~items>1,'bounded splitting'
call check plan[1]~task~operation=='matrix.matmul@1','actual registered operation'
call check plan[1]~task~inputs['A']~shape[2]=27,'27 coefficient expansion'
call check plan[1]~task~computePrecision=='EXACT','exact declared precision'
call check denied('implicit',provider,plan,gpu,adapter,f),'fixture requires opt-in'
live=.SpearNumericalFixture~new('live-probe')
call check denied('live',live,plan,.Gpu~new(live),adapter,f) & live~submissions=0,'LIVE forbidden before data zoning admission'
call check denied('gpuonly',provider,plan,gpu,adapter,f),'CPU reference cannot fulfill ANY_GPU'
call check denied('pending',provider,plan,gpu,adapter,f),'unsubmitted costs refused'
do i=1 to plan~items
  batch=plan[i]; job=batch~submit(gpu,'fixture-batch-'||i)
  call check job~state=='SUCCEEDED' & job~evidence['EXECUTION_MODE']=='FIXTURE' & job~evidence['DEVICE_KIND']=='CPU' & job~evidence['GPU_SECONDS']=0,'fixture batch' i
end
call check denied('repeat',provider,plan,gpu,adapter,f),'duplicate submission refused'
recovered=plan[1]~attach(gpu,'fixture-batch-1')
call check recovered~state=='SUCCEEDED','attach, no re-dispatch'
call check provider~submissions=plan~items,'exact submission count after attach'
call check denied('otherid',provider,plan,gpu,adapter,f),'different request ID refused'
call check denied('missing',provider,plan,gpu,adapter,f),'incomplete frame coverage refused'
call check denied('badshape',provider,plan,gpu,adapter,f),'incorrect result shape refused'
call check denied('failed',provider,plan,gpu,adapter,f),'failed result refused'
call check denied('mixed',provider,plan,gpu,adapter,f),'mixed plan refused'
costs=adapter~collect(plan,f~items)
worst=0; tolerable=.true
do phone over model~phones
  ref=model~costs(phone,f)
  do i=1 to f~items
    err=abs(ref[i]-costs[phone][i]); worst=max(worst,err)
    if err>0.005+0.00005*abs(ref[i]) then tolerable=.false
  end
end
say 'FIXTURE_FP32_MAX_ABS_ERROR' worst
call check tolerable,'FP32 fixture vs CPU NLL tolerance'
decoder=.SpearWordDecoder~new
a=decoder~decode(f,model,lex); b=decoder~decode(f,model,lex,costs)
say 'CPU' a[1] 'FIXTURE' b[1]
call check a[1]==b[1] & a[1]\=='','same decoded words'
/* Cross-check all models on all fixture clips; no real device involved. */
do name over .array~of('universal','expert-A','expert-B')
  model=.SpearAcousticModel~load(base||'/'||name||'.tsv')
  do id over r['testing']~allIndexes~sort
    g=r['testing'][id]
    data=SpearFeatures(.SpearAudio~slice(g['local_audio_ref'],g['start_ms'],g['end_ms']))
    batches=adapter~prepare(data,model,model~phones,5,'ANY')
    do i=1 to batches~items
      job=batches[i]~submit(gpu,'regression-'||name||'-'||id||'-'||i)
    end
    c=adapter~collect(batches,data~items)
    a=decoder~decode(data,model,lex); b=decoder~decode(data,model,lex,c)
    call check a[1]==b[1],'FP32 transcript parity' name id
  end
end
say checks 'checks;' failures 'failures'
exit(failures>0)

check: procedure expose checks failures
  use arg ok,label
  checks+=1
  if ok then say 'PASS' label
  else do; failures+=1; say 'FAIL' label; end
  return

denied: procedure
  use arg mode,provider,plan,gpu,adapter,f
  signal on syntax name expected
  select
    when mode=='implicit' then x=.Gpu~new(provider)
    when mode=='gpuonly' then do
      q=adapter~prepare(f,.SpearAcousticModel~load('work/synthetic/universal.tsv'),plan[1]~phones,5,'ANY_GPU',17)
      x=q[1]~submit(.Gpu~new(.SpearNumericalFixture~new,.true),'gpu-only')
    end
    when mode=='live' then do
      x=plan[1]~submit(gpu,'not-dispatched')
    end
    when mode=='pending' then x=plan[1]~costs
    when mode=='repeat' then x=plan[1]~submit(gpu,'fixture-batch-1')
    when mode=='otherid' then x=plan[1]~attach(gpu,'wrong-id')
    when mode=='missing' then x=adapter~collect(.array~of(plan[1]),f~items)
    when mode=='mixed' then do
      q=.SpearGpuEmission~new~prepare(f,.SpearAcousticModel~load('work/synthetic/universal.tsv'),plan[1]~phones,5,'ANY',17)
      x=q[2]~submit(gpu,'mixed-plan')
      x=adapter~collect(.array~of(plan[1],q[2]),f~items)
    end
    when mode=='badshape' | mode=='failed' then do
      q=.SpearGpuEmission~new~prepare(f,.SpearAcousticModel~load('work/synthetic/universal.tsv'),plan[1]~phones,5,'ANY',17)
      other=.SpearNumericalFixture~new(mode)
      x=q[1]~submit(.Gpu~new(other,.true),'invalid-result')
      x=q[1]~costs
    end
    otherwise return .false
  end
  return .false
expected:
  return .true

::class SpearNumericalFixture subclass GpuProvider
::attribute submissions get
::method init
  expose requests submissions mode
  use strict arg mode='ok'
  requests=.directory~new; submissions=0
::method id
  return 'SPEAR-FIXTURE'
::method executionMode
  expose mode
  if mode=='live-probe' then return 'LIVE'
  return 'FIXTURE'
::method capabilities
  d=.directory~new
  d['EXECUTION_MODE']=self~executionMode
  return d
::method quota
  raise syntax 93.900 array('No live quota in fixture')
::method submit
  expose requests submissions mode
  use strict arg task,id
  if requests~hasIndex(id) then raise syntax 93.900 array('Fixture duplicate request')
  if task~operation\=='matrix.matmul@1' then raise syntax 93.900 array('Unsupported fixture operation')
  submissions+=1
  d=.directory~new
  d['ID']=id; d['PROVIDER']=self~id; d['SEQUENCE']=0
  d['EXECUTION_MODE']='FIXTURE'
  if mode=='failed' then d['STATE']='FAILED'
  else do
    input=task~inputs; a=input['A']; b=input['B']; sa=a~shape; sb=b~shape
    started=time('R')
    c=FixtureMatmul(a~payload,b~payload,sa[1],sa[2],sb[2])
    elapsed=time('E')
    res=.directory~new
    if mode=='badshape' then res['C']=.GpuTensor~new('FLOAT32',.array~of(1,c~items),c)
    else res['C']=.GpuTensor~new('FLOAT32',.array~of(sa[1],sb[2]),c)
    d['STATE']='SUCCEEDED'; d['RESULT']=res
    d['DEVICE_KIND']='CPU'; d['DEVICE_NAME']='CPU-only FP32 numerical fixture'
    d['ACTUAL_PRECISION']='EXACT'; d['GPU_SECONDS']='0'; d['CHARGED_SECONDS']='0'
    d['TEST_FALLBACK']='CPU_REFERENCE'; d['CPU_WALL_SECONDS']=elapsed
    d['METER_SOURCE']='CPU_REFERENCE_WALL'; d['RECEIPT']='fixture-not-live'
  end
  requests[id]=.array~of(task,d)
  return d
::method status
  expose requests
  use strict arg id,task,timeout
  if \requests~hasIndex(id) then raise syntax 93.900 array('Unknown fixture request')
  if requests[id][1]\==task then raise syntax 93.900 array('Fixture task mismatch')
  return requests[id][2]
::method cancel
  use strict arg id,task
  raise syntax 93.900 array('Fixture is terminal')

::requires 'lib/gpu_emission.cls'
::requires 'spearacoustic' LIBRARY
::requires 'fixturematmul' LIBRARY
