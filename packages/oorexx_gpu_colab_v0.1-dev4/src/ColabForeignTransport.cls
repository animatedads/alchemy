/* Use the installed colab_cli library through Alchemy's resident ForeignPython.
   No python executable, file generation, shell, subprocess or CLI invocation. */
::class ColabForeignTransport public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-03"
::attribute sessionName get
::attribute endpoint get
::method init
  expose runtime common sessionName endpoint timeout closed wire
  use strict arg sessionName, timeout=30
  if \sessionName~isA(.string) | length(sessionName)=0 | length(sessionName)>128 | verify(sessionName,"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-")<>0 then raise syntax 88.900 array("Invalid named Colab session")
  if \datatype(timeout,"W") | timeout<1 then raise syntax 88.900 array("Invalid library timeout")
  /* Auth stays with the configured Colab account/library. Lookup is non-allocating.
     Attach to a lease already issued by the authorised Colab owner. */
  common=.ForeignPython~import("colab_cli.common")
  state=common~get("state")
  s=state~invoke("get_session",.ForeignPython~text(sessionName))
  if s==.nil then raise syntax 88.900 array("No such Colab session")
  endpoint=s~get("endpoint")
  /* The token is passed directly in memory to the trusted Python runtime object;
     never write it to an application ledger, stdout or command line. */
  mod=.ForeignPython~import("colab_cli.runtime")
  kw=.ForeignPython~keywords
  kid=s~get("kernel_id"); sid=s~get("session_id")
  if kid\==.nil then kw~put("kernel_id",.ForeignPython~text(kid))
  if sid\==.nil then kw~put("session_id",.ForeignPython~text(sid))
  runtime=mod~invokeKw("ColabRuntime",.array~of(.ForeignPython~text(s~get("url")),.ForeignPython~text(s~get("token"))),kw)
  wire=.ColabForeignWire~new(runtime,timeout)
  s~close; state~close; mod~close
  closed=.false
::method run
  expose wire closed
  use strict arg code
  if closed then raise syntax 88.900 array("Colab transport closed")
  return wire~run(code)
::method quota
  expose common
  use strict arg
  /* Colab's CCU balance/rate is not GPU-seconds. Preserve units. */
  st=common~get("state"); cli=st~get("client")
  info=cli~invoke("get_consumption_user_info")
  d=.directory~new; d["SOURCE"]="COLAB_CONSUMPTION_CCU"
  d["CCU_BALANCE"]=info~get("paid_compute_units_balance")
  d["CCU_PER_HOUR"]=info~get("consumption_rate_hourly")
  d["ACTIVE_ASSIGNMENTS"]=info~get("assignments_count")
  do k over "LIMIT_SECONDS AVAILABLE_SECONDS RESERVED_SECONDS CONSUMED_SECONDS CHARGED_SECONDS"~makeArray(" ")
    d[k]="UNKNOWN"
  end
  d["OBSERVED_AT"]=.DateTime~new~isoDate  /* .DateTime~now does not exist (Claude, 0.1-dev3) */
  d["PERIOD_START"]="UNKNOWN"; d["PERIOD_END"]="UNKNOWN"
  info~close; cli~close; st~close
  return d
::method close
  expose runtime common closed
  use strict arg
  if closed then return
  /* Disconnect only. Named assignment belongs to the lease authority. */
  runtime~invoke("stop")
  runtime~close; common~close
  closed=.true

::requires "python_foreign.cls"

::class ColabForeignFactory public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-03"
::method executionMode
  return "LIVE"
::method connect
  use strict arg namedSession
  return .ColabForeignTransport~new(namedSession)

::class ColabForeignWire public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-03"
::method init
  expose runtime timeout
  use strict arg runtime,timeout
  if \runtime~isA(.ForeignPythonObject) then raise syntax 88.900 array("Expected resident Python runtime object")
  if \datatype(timeout,"W") | timeout<1 then raise syntax 88.900 array("Invalid timeout")
::method run
  expose runtime timeout
  use strict arg code
  kw=.ForeignPython~keywords
  kw~put("timeout",.ForeignPython~integer(timeout))
  signal on syntax name failed
  return runtime~invokeKw("execute_code",.array~of(.ForeignPython~text(code)),kw)
failed:
  raise syntax 88.900 array("Colab library transport failed; reconcile the named session")
