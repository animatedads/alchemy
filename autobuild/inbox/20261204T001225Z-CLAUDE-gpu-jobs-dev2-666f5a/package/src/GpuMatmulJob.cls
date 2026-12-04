/* GpuMatmulJob.cls - a real matrix multiply, run as an ordinary ooRexx job
   on whichever accelerator provider it is given, and checked value by value
   against ooRexx's own arithmetic.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_jobs 0.1-dev2.
   Contract: ChatGPT's oorexx_gpu (Gpu.cls). Providers: oorexx_gpu_intel,
   oorexx_gpu_colab (Claude; Colab transport, kernel and operation ChatGPT's).

   The job builds A (M x K) and B (K x N) from a fixed rule, so every run can
   be repeated. Every element is a multiple of 1/4 between -2 and 2, so every
   product is a multiple of 1/16 and, for K <= 32, every element of C is a
   multiple of 1/16 no larger than 96 in magnitude. Such numbers are exact in
   FLOAT32, in FP16 and in the BF16-input/FP32-accumulate matrix engines. So
   the device's answer must equal ooRexx's answer exactly, whatever precision
   the job asked for: one wrong value is a failure, not a rounding question.

   Runs on ooRexx r13196 (the providers start their own r13704+ workers).
*/

::class GpuMatmulJob public
::method module_version class
  return "0.1-dev2"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-04"
::method module_lastChanged
  return self~class~module_lastChanged

::attribute m get
::attribute k get
::attribute n get

::method init
  expose m k n
  use strict arg m = 32, k = 24, n = 16
  do v over .array~of(m, k, n)
    if \datatype(v, "W") then raise syntax 88.900 array("matrix sizes must be whole numbers:" m k n)
    if v < 1 then raise syntax 88.900 array("matrix sizes must be at least 1:" m k n)
  end
  if k > 32 then raise syntax 88.900 array("K is" k || "; at most 32, so that every result stays exact in FP16")
  if m * k > 65536 | k * n > 65536 | m * n > 65536 then raise syntax 88.900 array("at most 65,536 elements per matrix (inline tensors)")

::method a
  /* A(i,j), row-major: ((7i + 3j) mod 17 - 8) / 4, in [-2, 2]. */
  expose m k
  use strict arg
  values = .array~new
  do i = 1 to m
    do j = 1 to k
      values~append(((7 * i + 3 * j) // 17 - 8) / 4)
    end
  end
  return .GpuTensor~new("FLOAT32", .array~of(m, k), values)

::method b
  /* B(j,l), row-major: ((5j + 11l) mod 13 - 6) / 4, in [-1.5, 1.5]. */
  expose k n
  use strict arg
  values = .array~new
  do j = 1 to k
    do l = 1 to n
      values~append(((5 * j + 11 * l) // 13 - 6) / 4)
    end
  end
  return .GpuTensor~new("FLOAT32", .array~of(k, n), values)

::method reference
  /* C = A x B in ooRexx decimal arithmetic: exact for these inputs. */
  expose m k n
  use strict arg
  a = self~a~payload
  b = self~b~payload
  c = .array~new
  do i = 0 to m - 1
    do l = 0 to n - 1
      sum = 0
      do j = 0 to k - 1
        sum = sum + a[i * k + j + 1] * b[j * n + l + 1]
      end
      c~append(sum)
    end
  end
  return c

::method task
  use strict arg precision, model, maxSeconds
  inputs = .directory~new
  inputs["A"] = self~a
  inputs["B"] = self~b
  params = .directory~new
  params["COMPUTE_PRECISION"] = precision
  return .GpuTask~new("matrix.matmul@1", inputs, .array~of("C"), maxSeconds, params, model)

::method verify
  /* Every value of C against the reference. Returns a Directory:
     OK (.true/.false), COUNT, MISMATCHES, FIRST (text of up to 5). */
  expose m n
  use strict arg tensor
  answer = .directory~new
  answer["OK"] = .false
  answer["COUNT"] = 0
  answer["MISMATCHES"] = 0
  answer["FIRST"] = ""
  if \tensor~isA(.GpuTensor) then do
    answer["FIRST"] = "result C is not a GpuTensor"
    return answer
  end
  shape = tensor~shape
  if shape[1] \= m | shape[2] \= n then do
    answer["FIRST"] = "C is" shape[1] || "x" || shape[2] || ", expected" m || "x" || n
    return answer
  end
  want = self~reference
  got = tensor~payload
  answer["COUNT"] = want~items
  bad = 0
  first = ""
  do i = 1 to want~items
    if got[i] = want[i] then iterate
    bad = bad + 1
    if bad <= 5 then first = first "C(" || (i - 1) % n + 1 || "," || (i - 1) // n + 1 || ")=" || got[i] "expected" want[i] || ";"
  end
  answer["MISMATCHES"] = bad
  answer["FIRST"] = first~strip
  answer["OK"] = bad = 0
  return answer

::method providerFor class
  /* Load a provider by kind, from the packages on REXX_PATH. "auto" is
     GpuPlacement (oorexx_gpu_placement) over a providers file: the job then
     names no provider at all. 0.1-dev2. */
  use strict arg kind, configPath
  select
    when kind == "auto" then do
      p = .context~package~loadPackage("GpuPlacement.cls")
      return p~findClass("GpuPlacement")~fromFile(configPath)
    end
    when kind == "huggingface" then do
      p = .context~package~loadPackage("HFGpuProvider.cls")
      return p~findClass("HFGpuProvider")~new(p~findClass("HFGpuConfig")~new(configPath))
    end
    when kind == "intel" then do
      p = .context~package~loadPackage("IntelAccelerator.cls")
      return p~findClass("IntelAcceleratorProvider")~new(p~findClass("IntelAccelConfig")~new(configPath))
    end
    when kind == "colab" then do
      p = .context~package~loadPackage("ColabGpuProvider.cls")
      return p~findClass("ColabGpuProvider")~new(p~findClass("ColabGpuConfig")~new(configPath))
    end
    otherwise raise syntax 88.900 array("provider" kind "is not known here: auto, intel, colab or huggingface")
  end

::method storeFor class
  /* ChatGPT's Storage Fabric completion (oorexx_gpu_storage) from a plain file:
       authority_root PATH   object_root PATH   node NAME   vendor NAME
       site NAME             safety SAFE
     Returns Array(the wrapped provider, the store). 0.1-dev2. */
  use strict arg provider, storeConfigPath
  d = .directory~new
  do line over .GpuKitFiles~lines(storeConfigPath)
    parse var line key value
    if key \== "" & key~left(1) \== "#" then d[key~lower] = value~strip
  end
  do key over .array~of("authority_root", "object_root", "node", "vendor", "site", "safety")
    if \d~hasIndex(key) then raise syntax 88.900 array("store config" storeConfigPath "has no" key)
  end
  p = .context~package~loadPackage("GpuStorage.cls")
  store = p~findClass("GpuFabricOutputAuthority")~new(d["authority_root"], d["object_root"], d["node"], d["vendor"], d["site"], d["safety"], provider~executionMode)
  return .array~of(p~findClass("GpuStorageProvider")~new(provider, store), store)

::requires "Gpu.cls"
::requires "GpuProviderKit.cls"
