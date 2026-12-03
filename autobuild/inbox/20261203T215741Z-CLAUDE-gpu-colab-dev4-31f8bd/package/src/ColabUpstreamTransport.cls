/* Primary resident Python transport: Josep Maria Blasco's upstream bridge.
   Requires ooRexx r13704+; load only in the worker, not in r13196 application.
   No Python script or detached Python process. */
::class ColabUpstreamTransport public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-03"
::attribute endpoint get
::attribute sessionName get
::method init
  expose sessionName endpoint runtime timeout jsonlib closed
  use strict arg sessionName, timeout=30
  if \sessionName~isA(.string) | length(sessionName)=0 | length(sessionName)>128 | verify(sessionName,"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-")<>0 then raise syntax 88.900 array("Invalid named Colab session")
  if \datatype(timeout,"W") | timeout<1 then raise syntax 88.900 array("Invalid library timeout")
  do
    state=.py~import("colab_cli.common")~getattr("state")
    s=state~get_session(sessionName)
    endpoint=s~getattr("endpoint")~string
    /* Keep tokens resident: pass Python object references to the runtime. */
    mod=.py~import("colab_cli.runtime")
    runtime=mod~ColabRuntime(s~getattr("url"),s~getattr("token"),-
        .py~kw("kernel_id",s~getattr("kernel_id"),"session_id",s~getattr("session_id")))
    jsonlib=.py~import("json")
  catch co = any
    raise syntax 88.900 array("Colab named-session attachment failed; reconcile lease")
  end
  closed=.false
::method run
  expose runtime timeout jsonlib closed
  use strict arg code
  if closed then raise syntax 88.900 array("Colab transport closed")
  /* One library call with a typed kernel expression. The kernel owns Python objects. */
  do
    pyOut=runtime~execute_code(.py~str(code),.py~kw("timeout",.py~int(timeout)))
    /* Do not mistake Python str for Rexx string. */
    return .json~new~fromJSON(jsonlib~dumps(pyOut)~string)
    catch co = any
      raise syntax 88.900 array("Colab library transport failed; reconcile the named session")
  end
::method quota
  use strict arg
  /* Actual account consumption is reported in compute units, not seconds. */
  do
    client=.py~import("colab_cli.common")~getattr("state")~getattr("client")
    info=client~get_consumption_user_info
    d=.directory~new
    d["SOURCE"]="COLAB_CONSUMPTION_CCU"
    d["CCU_BALANCE"]=info~getattr("paid_compute_units_balance")~string
    d["CCU_PER_HOUR"]=info~getattr("consumption_rate_hourly")~string
    d["ACTIVE_ASSIGNMENTS"]=info~getattr("assignments_count")~string
    do name over "LIMIT_SECONDS AVAILABLE_SECONDS RESERVED_SECONDS CONSUMED_SECONDS CHARGED_SECONDS"~makeArray(" ")
      d[name]="UNKNOWN"
    end
    d["OBSERVED_AT"]=.DateTime~new~isoDate  /* .DateTime~now does not exist (Claude, 0.1-dev3) */
    d["PERIOD_START"]="UNKNOWN"; d["PERIOD_END"]="UNKNOWN"
    return d
  catch co = any
    raise syntax 88.900 array("Colab quota observation unavailable")
  end
::method close
  expose runtime closed
  use strict arg
  if closed then return
  do
    runtime~stop
    closed=.true
  catch co = any
    raise syntax 88.900 array("Colab disconnect uncertain")
  end

::class ColabUpstreamFactory public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-03"
::method executionMode
  return "LIVE"
::method connect
  use strict arg namedSession
  return .ColabUpstreamTransport~new(namedSession)

::requires "python.cls"
::requires "json.cls"
