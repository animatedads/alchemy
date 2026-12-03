/* Native ooRexx fixture only: no network or GPU allocation.
   Architecture: Tom Dyer. Code: ChatGPT (0.1-dev1); Claude (Opus 5.5) 0.1-dev2:
   the provider/authority section moved to tests/test_provider.rex, fixtures
   moved into src/ColabFixtures.cls, and the byte-exact input and bytes-hex
   output paths are covered below. */
numeric digits 30
count=0
a=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
b=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
ins=.directory~new; ins["A"]=a; ins["B"]=b
task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"NVIDIA_T4",10000000)
transport=.ColabFixtureTransport~new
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
  t=.ColabFixtureTransport~new(mode)
  k2=.ColabKernel~new(t,"negativecase")
  call checkError .array~of(.ColabMatrixOperation,"EXECUTE",k2,task), "fail closed:" mode
  if wordpos(mode,"cpu wrong-model low-vram bad-precision")>0 then call check t~matmuls=0, "reject before matmul:" mode
end
p=.directory~new; p["COMPUTE_PRECISION"]="BF16"
reduced=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,p)
call checkError .array~of(.ColabMatrixOperation,"VALIDATE",reduced), "unsupported arithmetic precision before dispatch"
mismatch=.GpuTask~new("matrix.matmul@1",ins,.array~of("D"),20)
call checkError .array~of(.ColabMatrixOperation,"VALIDATE",mismatch), "wrong output binding before dispatch"
t=.ColabFixtureTransport~new
k3=.ColabKernel~new(t,"thirdnamespace")
ref=k3~module("torch")
t2=.ColabFixtureTransport~new
k4=.ColabKernel~new(t2,"othernamespace")
call checkError .array~of(k4,"ATTRIBUTE",ref,"cuda"), "no cross-runtime reference use"
call checkError .array~of(k3,"MODULE","os"), "module not allowlisted"
call checkError .array~of(ref,"INVOKE","bad);print('x')"), "invalid member cannot inject code"
args=.array~of(.JsonString~new("x');import os;#"))
ref~invoke("safe_member",args)
call check pos("import os",t~commands[t~commands~items])=0, "literal string encoded safely"

t=.ColabFixtureTransport~new
k5=.ColabKernel~new(t,"bytesnamespace")
ev=.ColabMatrixOperation~execute(k5,task)
call check ev["RESULT_BYTES_HEX"]=="00009841"||"0000b041"||"00002c42"||"00004842", "output also returned as the VM's little-endian bytes"
fromBuffer=0
do c over t~commands
  if pos(".frombuffer(bytearray.fromhex('",c)>0 then fromBuffer=fromBuffer+1
end
call check fromBuffer=2, "both inputs sent as exact canonical bytes, not decimal literals"
call check t~commands~makeString("L","|")~pos("0000803F")>0, "A[1]=1 as FLOAT32 bytes 0000803F"
d64=.GpuTensor~new("FLOAT64",.array~of(2,2),.array~of(1,2,3,4))
ins64=.directory~new; ins64["A"]=d64; ins64["B"]=d64
call checkError .array~of(.ColabMatrixOperation,"VALIDATE",.GpuTask~new("matrix.matmul@1",ins64,.array~of("C"),20)), "FLOAT64 refused until its receipt check exists"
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
::requires "ColabFixtures.cls"
