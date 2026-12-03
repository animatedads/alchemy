/* Native ooRexx fixture only: no network or GPU allocation. */
numeric digits 30
count=0
a=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
b=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
ins=.directory~new; ins["A"]=a; ins["B"]=b
task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"NVIDIA_T4",10000000)
transport=.FixtureTransport~new
k=.ColabKernel~new(transport,"testnamespace")
ev=.ColabMatrixOperation~execute(k,task)
call check ev["DEVICE_KIND"]=="GPU" & ev["DEVICE_NAME"]=="Tesla T4", "remote observed CUDA device"
call check ev["ACTUAL_PRECISION"]=="EXACT" & ev["GPU_SECONDS"]=0.0002, "explicit precision and event milliseconds converted"
call check ev["CHARGED_SECONDS"]=="UNKNOWN", "no invented provider charge"
out=ev["RESULT"]["C"]
call check out~payload[1]=19 & out~payload[4]=50 & out~dtype=="FLOAT32", "native typed result"
call check transport~matmuls=1, "one timed CUDA library call"
call check transport~timedCode~pos(".record(), ")>0 & transport~timedCode~pos(".synchronize())[1]")>0, "events bracket operation within one request"
call check transport~commands~items>15, "resident library objects used"
before=transport~commands~items
k~releaseAll
call check transport~commands~items=before+1, "objective namespace cleanup in one request"
call checkError .array~of(k,"MODULE","torch"), "released namespace cannot be reused"

do mode over .array~of("cpu","wrong-model","low-vram","bad-precision","cpu-output","bad-dtype","over-budget","bad-shape","kernel-error","bad-marker")
  t=.FixtureTransport~new(mode)
  k2=.ColabKernel~new(t,"negativecase")
  call checkError .array~of(.ColabMatrixOperation,"EXECUTE",k2,task), "fail closed:" mode
  if wordpos(mode,"cpu wrong-model low-vram bad-precision")>0 then call check t~matmuls=0, "reject before matmul:" mode
end
p=.directory~new; p["COMPUTE_PRECISION"]="BF16"
reduced=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,p)
call checkError .array~of(.ColabMatrixOperation,"VALIDATE",reduced), "unsupported arithmetic precision before dispatch"
mismatch=.GpuTask~new("matrix.matmul@1",ins,.array~of("D"),20)
call checkError .array~of(.ColabMatrixOperation,"VALIDATE",mismatch), "wrong output binding before dispatch"
t=.FixtureTransport~new
k3=.ColabKernel~new(t,"thirdnamespace")
ref=k3~module("torch")
t2=.FixtureTransport~new
k4=.ColabKernel~new(t2,"othernamespace")
call checkError .array~of(k4,"ATTRIBUTE",ref,"cuda"), "no cross-runtime reference use"
call checkError .array~of(k3,"MODULE","os"), "module not allowlisted"
call checkError .array~of(ref,"INVOKE","bad);print('x')"), "invalid member cannot inject code"
args=.array~of(.JsonString~new("x');import os;#"))
ref~invoke("safe_member",args)
call check pos("import os",t~commands[t~commands~items])=0, "literal string encoded safely"

auth=.FixtureAuthority~new
factory=.FixtureFactory~new
gpu=.Gpu~new(.ColabGpuProvider~new(factory,auth),.true)
job=gpu~submit(task,"job-001")
call check job~state=="SUCCEEDED" & job~result["C"]~payload[2]=22, "complete .Gpu -> provider -> kernel -> verified fixture receipt"
call check factory~opens=1 & auth~dispatches=1, "one session connection"
again=gpu~submit(task,"job-001")
call check again~state=="SUCCEEDED" & factory~opens=1, "same ID existing result, no reconnection"
attached=gpu~attach(task,"job-001")
call check attached~state=="SUCCEEDED" & factory~opens=1, "attach uses authority only"
call checkError .array~of(gpu,"SUBMIT",reduced,"job-002"), "invalid operation before authority"
call check auth~dispatches=1, "invalid task causes no admission"
badAuth=.FixtureAuthority~new("no-budget")
badFactory=.FixtureFactory~new
badGpu=.Gpu~new(.ColabGpuProvider~new(badFactory,badAuth),.true)
badJob=badGpu~submit(task,"no-budget")
call check badJob~state=="UNCERTAIN" & badFactory~opens=0, "non-enforceable budget prevents connection"
errAuth=.FixtureAuthority~new
errFactory=.FixtureFactory~new("kernel-error")
errGpu=.Gpu~new(.ColabGpuProvider~new(errFactory,errAuth),.true)
errJob=errGpu~submit(task,"failed-kernel")
call check errJob~state=="UNCERTAIN" & \errJob~terminal, "ambiguous execution no fabricated terminal result"
call check errFactory~last~closed, "transport disconnected after error"
errAgain=errGpu~submit(task,"failed-kernel")
call check errAgain~state=="UNCERTAIN" & errFactory~opens=1, "no retry after possible effect"
say "PASS" count "Colab adapter assertions (FIXTURE; zero live GPU execution)"
exit 0

check:
  use arg passed,label
  if passed\=1 then do
    say "FAIL:" label
    exit 1
  end
  count+=1
  say "PASS:" label
  return
checkError:
  use arg args,label
  signal on syntax name expected
  rec=args[1]; methodName=args[2]
  rec~sendWith(methodName,args~section(3))
  signal off syntax
  say "FAIL accepted invalid case:" label
  exit 1
expected:
  signal off syntax
  if rc\=88 then do
    say "FAIL unexpected error:" label rc condition("D")
    exit 1
  end
  count+=1
  say "PASS:" label
  return

::requires "ColabGpu.cls"

::class FixtureTransport
::attribute commands get
::attribute matmuls get
::attribute timedCode get
::attribute closed get
::method init
  expose commands matmuls valuesBySymbol mode timedCode closed
  use arg mode="normal"
  commands=.array~new; matmuls=0; valuesBySymbol=.directory~new; timedCode=""; closed=.false
::method endpoint
  return "fixture-endpoint"
::method close
  expose closed
  closed=.true
::method run
  expose commands matmuls valuesBySymbol mode timedCode
  use strict arg code
  commands~append(code)
  if left(code,6)=="print(" then do
    parse var code . ".dumps(" expr ",allow_nan=False))"
    if left(expr,4)=="str(" then expr=substr(expr,5,length(expr)-5)
    val=valuesBySymbol[expr]
    if val==.nil then raise syntax 88.900 array("Fixture missing symbol")
    row=.directory~new; row["output_type"]="stream"; row["name"]="stdout"
    row["text"]="REXX_GPU_VALUE:"||val||"0a"x
    if mode=="bad-marker" then row["text"]="unexpected"
    return .array~of(row)
  end
  if left(code,1)=="[" then return .array~new
  parse var code symbol " = " expression
  v='null'
  select
    when pos(".is_available()",expression)>0 then do
      v='true'; if mode=="cpu" then v='false'
    end
    when pos(".get_device_name(",expression)>0 then do
      v='"Tesla T4"'; if mode=="wrong-model" then v='"NVIDIA L4"'
    end
    when pos(".total_memory",expression)>0 then do
      v='16106127360'; if mode=="low-vram" then v='1'
    end
    when pos(".get_float32_matmul_precision()",expression)>0 then do
      v='"highest"'; if mode=="bad-precision" then v='"medium"'
    end
    when pos(".matmul(",expression)>0 then do
      matmuls+=1; timedCode=code
      if mode=="kernel-error" then do
        e=.directory~new; e["output_type"]="error"; return .array~of(e)
      end
    end
    when right(expression,8)==".is_cuda" then do
      v='true'; if mode=="cpu-output" & matmuls>0 then v='false'
    end
    when right(expression,6)==".dtype" then do
      v='"torch.float32"'; if mode=="bad-dtype" then v='"torch.float64"'
    end
    when right(expression,6)==".shape" then do
      v='[2,2]'; if mode=="bad-shape" then v='[1,4]'
    end
    when pos(".elapsed_time(",expression)>0 then do
      v='0.2'; if mode=="over-budget" then v='30000'
    end
    when pos(".tolist()",expression)>0 then v='[19,22,43,50]'
    otherwise nop
  end
  valuesBySymbol[symbol]=v
  return .array~new

::class FixtureFactory
::attribute opens get
::attribute last get
::method init
  expose opens mode last
  use arg mode="normal"
  opens=0; last=.nil
::method executionMode
  return "FIXTURE"
::method connect
  expose opens mode last
  use arg name
  opens+=1; last=.FixtureTransport~new(mode)
  return last

::class FixtureAuthority
::attribute dispatches get
::method init
  expose dispatches savedTask savedId snapshot mode
  use arg mode="normal"
  dispatches=0; savedTask=.nil; savedId=""; snapshot=.nil
::method begin
  expose dispatches savedTask savedId snapshot mode
  use strict arg task,id
  permit=.directory~new
  if savedTask\==.nil then do
    if savedTask\==task | savedId\==id then raise syntax 88.900 array("Conflicting fixture ID")
    permit["DISPOSITION"]="EXISTING"; permit["SNAPSHOT"]=snapshot
    return permit
  end
  savedTask=task; savedId=id; dispatches+=1
  permit["DISPOSITION"]="DISPATCH"; permit["SESSION"]="fixture"; permit["NAMESPACE"]="providerfixture"
  permit["HARD_BUDGET_BOUND"]="YES"
  if mode=="no-budget" then permit["HARD_BUDGET_BOUND"]="NO"
  snapshot=self~base("SUBMITTING",0)
  return permit
::method base
  expose savedId
  use arg state,seq
  d=.directory~new
  d["ID"]=savedId; d["PROVIDER"]="colab"; d["SEQUENCE"]=seq; d["STATE"]=state; d["EXECUTION_MODE"]="FIXTURE"
  return d
::method launch
  use strict arg task,id,permit,factory
  ev=.ColabGpuWorker~execute(factory,task,permit)
  return self~complete(task,id,ev)
::method complete
  expose snapshot
  use arg task,id,ev
  snapshot=self~base("SUCCEEDED",1)
  do ix over ev~allIndexes; snapshot[ix]=ev[ix]; end
  snapshot["RECEIPT"]="fixture-verified-not-live"
  return snapshot
::method uncertain
  expose snapshot
  use arg task,id,code
  if snapshot["STATE"]=="SUCCEEDED" then return snapshot
  snapshot=self~base("UNCERTAIN",1); snapshot["ERROR_CODE"]=code
  return snapshot
::method lookup
  expose snapshot savedTask savedId
  use arg task,id,timeout
  if savedTask\==task | savedId\==id then raise syntax 88.900 array("Unknown fixture ID")
  return snapshot
::method cancel
  expose snapshot
  use arg task,id
  return snapshot
::method quota
  d=.directory~new; d["SOURCE"]="FIXTURE"
  d["OBSERVED_AT"]="2026-12-03"; d["PERIOD_START"]="UNKNOWN"; d["PERIOD_END"]="UNKNOWN"
  do name over "LIMIT_SECONDS AVAILABLE_SECONDS RESERVED_SECONDS CONSUMED_SECONDS CHARGED_SECONDS"~makeArray(" ")
    d[name]="UNKNOWN"
  end
  return d
