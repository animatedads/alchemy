/* ColabFixtures.cls - TEST FIXTURES for oorexx_gpu_colab. Nothing here talks to
   Colab or a GPU; a job run with them reports EXECUTION_MODE FIXTURE.

   Architecture: Tom Dyer.
   ColabFixtureTransport / ColabFixtureFactory: ChatGPT (from oorexx_gpu_colab
     0.1-dev1 tests), moved into the package by Claude (Opus 5.5) so the
     detached worker can use them, and extended for byte-exact inputs and the
     bytes-hex output check.
   ColabFixtureControl: Claude (Opus 5.5).
*/
/* FIXTURE: the same calls against a file of fake assignments. No network,
   no GPU. A job run with it reports EXECUTION_MODE FIXTURE, never LIVE. */
::class ColabFixtureControl public
::method module_version class
  return "0.1-dev3"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-03"
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose ledger behaviour
  use strict arg ledger, behaviour = "normal"

::method mode
  use strict arg
  return "FIXTURE"

::method allocate
  expose ledger behaviour
  use strict arg name, gpu
  if behaviour == "refuse" then raise syntax 88.900 array("fixture: Allocation refused (precondition failed)")
  if behaviour == "orphan" then do
    /* Google assigned a VM, then the session record failed on our side. */
    self~note("ASSIGN fixture-orphan-" || name "-" gpu)
    raise syntax 88.900 array("fixture: session store write failed after assignment")
  end
  endpoint = "fixture-" || name
  self~note("ASSIGN" endpoint name gpu)
  answer = .directory~new
  answer["NAME"] = name
  answer["ENDPOINT"] = endpoint
  answer["ACCELERATOR"] = gpu
  return answer

::method recordedEndpoint
  /* The endpoint still assigned under NAME, or "" (the fixture's session store). */
  expose ledger
  use strict arg name
  found = ""
  live = self~endpoints
  if \SysFileExists(ledger) then return ""
  s = .stream~new(ledger)
  ignore = s~open("READ")
  do line over s~arrayIn
    parse var line verb endpoint owner .
    if verb == "ASSIGN" & owner == name & live~hasItem(endpoint) then found = endpoint
  end
  s~close
  return found

::method endpoints
  expose ledger
  use strict arg
  live = .array~new
  if \SysFileExists(ledger) then return live
  s = .stream~new(ledger)
  ignore = s~open("READ")
  do line over s~arrayIn
    parse var line verb endpoint .
    if verb == "ASSIGN" then if \live~hasItem(endpoint) then live~append(endpoint)
    if verb == "UNASSIGN" then live~removeItem(endpoint)
  end
  s~close
  return live

::method release
  expose behaviour
  use strict arg name, endpoint, attempts = 3
  answer = .directory~new
  answer["ATTEMPTS"] = 1
  if behaviour == "stuck" then do
    answer["CONFIRMED"] = .false
    answer["DETAIL"] = "fixture: endpoint stays assigned"
    return answer
  end
  self~note("UNASSIGN" endpoint name)
  answer["CONFIRMED"] = \self~endpoints~hasItem(endpoint)
  answer["DETAIL"] = "fixture: unassigned"
  return answer

::method usage
  use strict arg
  u = .directory~new
  u["BALANCE"] = "98.50"
  u["RATE"] = "1.76"
  u["ASSIGNMENTS"] = self~endpoints~items
  return u

::method note
  expose ledger
  use strict arg text
  s = .stream~new(ledger)
  ignore = s~open("WRITE APPEND")
  ignore = s~lineOut(text)
  s~close

::class ColabFixtureTransport public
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
    when right(expression,6)==".hex()" then do
      /* C = 19 22 43 50 as little-endian FLOAT32 bytes */
      v='"00009841'||'0000b041'||'00002c42'||'00004842"'
      if mode=="bad-bytes" then v='"00009841'||'0000b041'||'00002c42'||'00004942"'
    end
    otherwise nop
  end
  valuesBySymbol[symbol]=v
  return .array~new

::class ColabFixtureFactory public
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
  opens+=1; last=.ColabFixtureTransport~new(mode)
  return last


::requires "json.cls"
