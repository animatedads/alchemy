/* Architecture: Tom Dyer. Code: ChatGPT.
 * Explicit sandbox conformance backend. Never represents CPU as GPU.
 * Uses Alchemy Maths PURE provider; no Python script, no remote call.
 */
::options digits 320
::class GpuCpuReferenceProvider public subclass GpuProvider
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-07"
::constant executionMode "FIXTURE"
::attribute id get
::method init
  expose id journal maxProducts
  use strict arg root,id="CPU-REFERENCE",maxProducts=4096
  if \datatype(maxProducts,"W") | maxProducts<1 | maxProducts>65536 then raise syntax 88.900 array("Bound CPU test work")
  journal=.GpuPlacementJournal~new(root,id,"FIXTURE")
::method capabilities
  expose maxProducts
  d=.directory~new
  d["PROVIDER"]=self~id; d["EXECUTION_MODE"]="FIXTURE"; d["DEVICE_KIND"]="CPU"
  d["TEST_FALLBACK"]="CPU_REFERENCE"; d["OPERATIONS"]="matrix.matmul@1"
  d["PRECISIONS"]="EXACT"; d["MATHS_PROVIDER"]="PURE"
  d["MAX_PRODUCTS"]=maxProducts
  return d
::method quota
  d=.directory~new
  d["SOURCE"]="CPU_REFERENCE_NO_GPU_ALLOCATION"; d["OBSERVED_AT"]=.GpuKitFiles~stamp
  d["PERIOD_START"]="NOT_APPLICABLE"; d["PERIOD_END"]="NOT_APPLICABLE"
  do key over "LIMIT_SECONDS AVAILABLE_SECONDS RESERVED_SECONDS CONSUMED_SECONDS CHARGED_SECONDS"~makeArray(" ")
    d[key]=0
  end
  return d
::method eligible
  expose maxProducts
  use strict arg task
  if \task~isA(.GpuTask) then return .false
  if task~operation\=="matrix.matmul@1" | task~model\=="ANY" | task~computePrecision\=="EXACT" | task~minVramBytes\=0 then return .false
  params=task~parameters
  do key over params~allIndexes
    if key\=="COMPUTE_PRECISION" then return .false
  end
  inputs=task~inputs; outputs=task~outputs
  if inputs~items\=2 | \inputs~hasIndex("A") | \inputs~hasIndex("B") then return .false
  if outputs~items\=1 | outputs[1]\=="C" then return .false
  a=inputs["A"]; b=inputs["B"]
  do v over .array~of(a,b)
    if \v~isA(.GpuTensor) then return .false
    if v~dtype\=="FLOAT32" | v~shape~items\=2 | v~elements>maxProducts then return .false
    if \v~payload~isA(.array) then return .false
    do dim over v~shape
      if dim<1 then return .false
    end
  end
  if a~shape[2]\=b~shape[1] then return .false
  return a~shape[1]*a~shape[2]*b~shape[2]<=maxProducts
::method submit
  use strict arg task,requestId
  return self~operate("SUBMIT",requestId,task)
::method status
  use strict arg requestId,task,timeoutSeconds
  return self~operate("STATUS",requestId,task)
::method cancel
  use strict arg requestId,task
  /* The bounded reference operation is synchronous. No unverified cancel. */
  return self~operate("STATUS",requestId,task)
::method operate
  expose journal
  use strict arg action,requestId,task
  taskKey=.GpuPlacementTaskKey~encode(task)
  dir=journal~directory(requestId)
  fresh=.false
  if action=="SUBMIT" then fresh=journal~claim(dir)
  else if \SysIsFileDirectory(dir) then raise syntax 88.900 array("Unknown CPU reference request")
  journal~lock(dir)
  signal on syntax name failed
  journal~bindTask(dir,taskKey,fresh)
  if fresh then do
    data=self~compute(task)
    if data["STATE"]=="SUCCEEDED" then do
      bytes=data~remove("BYTES")
      journal~write(dir||"/result.bin",bytes)
      data["SHA256"]=.SHA256~new(bytes)~digest~upper
    end
    journal~write(dir||"/complete.txt",journal~record(data,"STATE ERROR_CODE ROWS COLS CPU_WALL_SECONDS SHA256"))
  end
  answer=self~observe(dir,task,requestId,taskKey)
  signal off syntax
  journal~unlock(dir)
  return answer
failed:
  journal~unlock(dir)
  raise syntax 88.900 array("CPU reference operation unverified; preserve request; never redispatch")
::method compute
  use strict arg task
  d=.directory~new
  d["STATE"]="REJECTED"; d["ERROR_CODE"]="CPU_REFERENCE_UNSUPPORTED"; d["ROWS"]=0; d["COLS"]=0; d["CPU_WALL_SECONDS"]=0; d["SHA256"]=""
  if \self~eligible(task) then return d
  signal on syntax name computeFailed
  call time "R"
  ctx=.MathContext~decimal(300,"PURE")
  inputs=task~inputs
  a=self~matrix(inputs["A"],ctx)
  b=self~matrix(inputs["B"],ctx)
  /* Direct pure provider, not an automatic foreign runtime selection. */
  product=.MathPureProvider~new~matrixMul(a,b,ctx)
  buf=.mutableBuffer~new
  do i=1 to product~rows
    do j=1 to product~cols
      buf~append(.GpuFloat32~encode(product[i,j]))
    end
  end
  d["BYTES"]=buf~string
  d["ROWS"]=product~rows; d["COLS"]=product~cols
  d["STATE"]="SUCCEEDED"; d["ERROR_CODE"]=""
  d["CPU_WALL_SECONDS"]=time("E")
  return d
computeFailed:
  d["STATE"]="FAILED"; d["ERROR_CODE"]="CPU_REFERENCE_COMPUTE_FAILED"
  return d
::method matrix
  use strict arg tensor,ctx
  vals=tensor~payload; shape=tensor~shape
  rows=.array~new
  do i=1 to shape[1]
    row=.array~new
    do j=1 to shape[2]
      /* Round incoming decimal to its declared canonical FLOAT32 first. */
      row~append(self~decode(.GpuFloat32~encode(vals[(i-1)*shape[2]+j])))
    end
    rows~append(row)
  end
  return .MathMatrix~new(rows,ctx)
::method decode
  use strict arg four
  numeric digits 320
  if length(four)\=4 then raise syntax 88.900 array("FLOAT32 bytes required")
  bits=x2d(four~reverse~c2x)
  sign=bits%2147483648
  rest=bits//2147483648
  expn=rest%8388608
  mantissa=rest//8388608
  if expn=255 then raise syntax 88.900 array("Non-finite scalar")
  if expn=0 then v=mantissa*2**-149
  else v=(8388608+mantissa)*2**(expn-150)
  if sign=1 then v=-v
  return v
::method observe
  expose journal
  use strict arg dir,task,requestId,taskKey
  out=.directory~new
  out["ID"]=requestId; out["PROVIDER"]=self~id; out["EXECUTION_MODE"]="FIXTURE"; out["TEST_FALLBACK"]="CPU_REFERENCE"
  out["SEQUENCE"]=0; out["STATE"]="UNCERTAIN"
  if \SysFileExists(dir||"/complete.txt") then return out
  d=journal~readRecord(dir||"/complete.txt","STATE ERROR_CODE ROWS COLS CPU_WALL_SECONDS SHA256")
  out["SEQUENCE"]=1; out["STATE"]=d["STATE"]; out["ERROR_CODE"]=d["ERROR_CODE"]
  if d["STATE"]\=="SUCCEEDED" then do
    if wordpos(d["STATE"],"REJECTED FAILED")=0 then raise syntax 88.900 array("Invalid CPU journal")
    return out
  end
  inputs=task~inputs
  if \self~eligible(task) then raise syntax 88.900 array("CPU success for unsupported task")
  if d["ROWS"]\=inputs["A"]~shape[1] | d["COLS"]\=inputs["B"]~shape[2] then raise syntax 88.900 array("CPU output shape mismatch")
  bytes=.GpuKitFiles~readBytes(dir||"/result.bin")
  if length(bytes)\=4*d["ROWS"]*d["COLS"] then raise syntax 88.900 array("CPU output length mismatch")
  if .SHA256~new(bytes)~digest~upper\==d["SHA256"] then raise syntax 88.900 array("CPU output digest mismatch")
  vals=.array~new
  do posn=1 to length(bytes) by 4
    vals~append(self~decode(substr(bytes,posn,4)))
  end
  out["RESULT"]=.directory~new
  out["RESULT"]["C"]=.GpuTensor~new("FLOAT32",.array~of(d["ROWS"],d["COLS"]),vals)
  out["DEVICE_KIND"]="CPU"; out["DEVICE_NAME"]="Alchemy Maths PURE CPU reference"
  out["GPU_SECONDS"]=0; out["CHARGED_SECONDS"]=0; out["CPU_WALL_SECONDS"]=d["CPU_WALL_SECONDS"]
  out["METER_SOURCE"]="CPU_REFERENCE_WALL"; out["ACTUAL_PRECISION"]="EXACT"
  out["RECEIPT"]="CPU_REFERENCE_SHA256:"||.SHA256~new(.GpuPlacementTaskKey~identity(.array~of(taskKey,d["SHA256"])))~digest~upper
  out["OUTPUT_SHA256"]=d["SHA256"]
  return out

::requires "Gpu.cls"
::requires "GpuPlacement.cls"
::requires "GpuProviderKit.cls"
::requires "Maths.cls"

/* Explicit last-tier fixture candidate in placement dev3. No LIVE admission. */
::class GpuCpuReferenceCandidate public subclass GpuPlacementCandidate
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-07"
::method init
  use strict arg provider,routeKey,rootIdentity
  if \provider~isA(.GpuCpuReferenceProvider) then raise syntax 88.900 array("CPU reference provider required")
  self~init:super(provider,routeKey,"CPU_REFERENCE",rootIdentity)
::method observe
  use strict arg task
  if self~provider~eligible(task) then return self~verdict(.true,"CPU_REFERENCE_FIXTURE")
  return self~verdict(.false,"CPU_REFERENCE_UNSUPPORTED")
