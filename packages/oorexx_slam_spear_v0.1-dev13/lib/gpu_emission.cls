/* SPEAR optional estate accelerator adapter. No provider is created here.
   CPU MFCC/training and semi-Markov traceback remain independent of GPU.
   dev3 dispatch/attach is FIXTURE-ONLY until actual estate zone admission. */
::class SpearGpuEmission public
::method prepare
  use strict arg frames, model, phones, maxGpuSeconds, device="ANY_GPU", maxRows=2427
  numeric digits 25
  if \frames~isA(.array) | \phones~isA(.array) then raise syntax 93.900 array('Expected frame and phone arrays')
  if frames~items=0 | frames~items>6000 | frames~dimension\=1 then raise syntax 93.900 array('Frame count outside envelope')
  n=phones~items
  if n=0 | n>2427 | phones~dimension\=1 then raise syntax 93.900 array('Phone count outside GPU envelope')
  if \datatype(maxRows,'W') | maxRows<1 then raise syntax 93.900 array('Invalid row batch limit')
  maxRows=min(maxRows,65536%27,65536%n)
  seen=.directory~new; params=.array~new
  origin=.array~new(13)
  do k=1 to 13; origin[k]=0; end
  do p over phones
    if seen~hasIndex(p) then raise syntax 93.900 array('Duplicate phone')
    seen[p]=1; a=model~parameters(p); params~append(a)
    do k=1 to 13; origin[k]+=a[1][k]/n; end
  end
  /* A = [(x-o)^2, x-o, 1]; B = [1/v, -2(mu-o)/v, 2*NLL(o)].
     C=A*B = twice the negative log likelihood. Centering reduces
     (but cannot eliminate) finite-precision cancellation. */
  b=.array~new
  do k=1 to 13
    do j=1 to n; b~append(1/params[j][2][k]); end
  end
  do k=1 to 13
    do j=1 to n
      a=params[j]; b~append(-2*(a[1][k]-origin[k])/a[2][k])
    end
  end
  do p over phones
    cost=model~costs(p,.array~of(origin))
    b~append(2*cost[1])
  end
  bt=.GpuTensor~new('FLOAT32',.array~of(27,n),b)
  batches=.array~new; identity=.object~new
  do start=1 to frames~items by maxRows
    m=min(maxRows,frames~items-start+1)
    a=.array~new
    do i=start to start+m-1
      f=frames[i]
      if \f~isA(.array) then raise syntax 93.900 array('Invalid feature row')
      if f~items\=13 | f~dimension\=1 then raise syntax 93.900 array('Invalid feature width')
      do k=1 to 13
        if \datatype(f[k],'N') then raise syntax 93.900 array('Non-numeric feature')
        a~append((f[k]-origin[k])**2)
      end
      do k=1 to 13; a~append(f[k]-origin[k]); end
      a~append(1)
    end
    inputs=.directory~new
    inputs['A']=.GpuTensor~new('FLOAT32',.array~of(m,27),a)
    inputs['B']=bt
    task=.GpuTask~new('matrix.matmul@1',inputs,.array~of('C'),maxGpuSeconds,.directory~new,device)
    batches~append(.SpearGpuBatch~new(task,phones,start,m,identity))
  end
  return batches

::method collect
  use strict arg batches, totalRows
  numeric digits 25
  if \batches~isA(.array) then raise syntax 93.900 array('Expected batch array')
  if batches~items=0 | \datatype(totalRows,'W') | totalRows<1 then raise syntax 93.900 array('Invalid batch coverage')
  if \batches[1]~isA(.SpearGpuBatch) then raise syntax 93.900 array('Invalid batch')
  out=.directory~new; expected=1; order=batches[1]~phones
  identity=batches[1]~planIdentity; seen=.directory~new
  do p over order; out[p]=.array~new; end
  do batch over batches
    if \batch~isA(.SpearGpuBatch) then raise syntax 93.900 array('Invalid batch')
    if batch~planIdentity\==identity then raise syntax 93.900 array('Mixed GPU plans')
    if batch~requestId==.nil then raise syntax 93.900 array('Unbound GPU batch')
    if seen~hasIndex(batch~requestId) then raise syntax 93.900 array('Duplicate request ID')
    seen[batch~requestId]=1
    if batch~start\=expected then raise syntax 93.900 array('Missing, reordered or duplicate batch')
    pp=batch~phones
    if pp~items\=order~items then raise syntax 93.900 array('Inconsistent phone order')
    do j=1 to order~items
      if pp[j]\==order[j] then raise syntax 93.900 array('Inconsistent phone order')
    end
    res=batch~costs
    do p over order
      do v over res[p]; out[p]~append(v); end
    end
    expected+=batch~rows
  end
  if expected\=totalRows+1 then raise syntax 93.900 array('Incomplete GPU coverage')
  return out

::class SpearGpuBatch public
::attribute task get
::attribute start get
::attribute rows get
::attribute requestId get
::attribute planIdentity get
::method init
  expose task order start rows requestId handle planIdentity
  use strict arg task, order, start, rows, planIdentity
  order=order~copy; requestId=.nil; handle=.nil
::method phones
  expose order
  return order~copy
::method submit
  expose task requestId handle
  use strict arg gpu, id
  if \gpu~isA(.Gpu) then raise syntax 93.900 array('Explicit Gpu required')
  self~fixtureOnly(gpu)
  if requestId\==.nil then raise syntax 93.900 array('Already attempted; attach original request')
  /* Caller must persist exact task and ID in estate journal before calling.
     Reserve ID in process before potentially ambiguous submission. */
  requestId=id
  handle=gpu~submit(task,id)
  return handle
::method attach
  expose task requestId handle
  use strict arg gpu,id,timeout=10
  if \gpu~isA(.Gpu) then raise syntax 93.900 array('Explicit Gpu required')
  self~fixtureOnly(gpu)
  if requestId\==.nil & requestId\==id then raise syntax 93.900 array('Original request ID required')
  requestId=id
  handle=gpu~attach(task,id,timeout)
  return handle
/* Do not ship a callable live dispatch path before Security Manager,
   StorageZoneBook, and exact placement/route admission are wired.
   Capability read is not admission. The trusted test composition must
   still bind only local fixtures and synthetic, nonpersonal inputs. */
::method fixtureOnly private
  use strict arg gpu
  cap=gpu~capabilities
  if \cap~isA(.directory) then raise syntax 93.900 array('Provider capability evidence required')
  if cap['EXECUTION_MODE']\=='FIXTURE' then raise syntax 93.900 array('Live dispatch requires estate zoning gate; prototype fixture only')
::method costs
  expose handle order rows requestId
  numeric digits 25
  if handle==.nil then raise syntax 93.900 array('No attached GPU job')
  if handle~id\==requestId | handle~state\=='SUCCEEDED' then raise syntax 93.900 array('GPU result not committed')
  if handle~evidence['EXECUTION_MODE']\=='FIXTURE' then raise syntax 93.900 array('Nonfixture result refused')
  res=handle~result; c=res['C']
  if \c~isA(.GpuTensor) then raise syntax 93.900 array('Expected output tensor')
  shape=c~shape
  if c~dtype\=='FLOAT32' | shape~items\=2 then raise syntax 93.900 array('Wrong output tensor type or rank')
  if shape[1]\=rows | shape[2]\=order~items then raise syntax 93.900 array('Wrong output shape')
  data=c~payload
  if \data~isA(.array) then raise syntax 93.900 array('Storage result must be materialized by admitted fabric boundary')
  out=.directory~new
  do j=1 to order~items
    a=.array~new
    do i=1 to rows; a~append(data[(i-1)*order~items+j]/2); end
    out[order[j]]=a
  end
  return out

::requires 'Gpu.cls'
::requires 'lib/acoustic.cls'
