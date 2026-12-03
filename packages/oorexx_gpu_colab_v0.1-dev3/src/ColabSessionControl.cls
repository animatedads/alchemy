/* ColabSessionControl.cls - Colab session allocation and confirmed release, in ooRexx.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_colab 0.1-dev3.
   This is the rework of the estate Colab runner (oorexx_colab_job): no generated
   Python files, no CLI subprocess. It calls google-colab-cli's own library
   functions through Josep Maria Blasco's ooRexx/Python bridge, so a session is
   created and stopped exactly as `colab new` / `colab stop` do it. Load only
   in an ooRexx r13704+ process (the bridge needs it).

   What it adds over the CLI:
     - release is CONFIRMED: after `stop`, the assignment list must no longer
       hold the endpoint. If it does (the CLI's stop drops its local record
       even when unassign did not take, and does nothing at all if the local
       record is missing), it unassigns the recorded endpoint directly and
       checks again;
     - assignments() and usage() for the reaper and the quota report.

   The FIXTURE stand-in (no network) is ColabFixtureControl in ColabFixtures.cls.
*/

::class ColabSessionControl public
::method module_version class
  return "0.1-dev3"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-03"
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose state commands
  use strict arg
  state = .py~import("colab_cli.common")~getattr("state")
  commands = .py~import("colab_cli.commands.session")

::method mode
  use strict arg
  return "LIVE"

::method allocate
  /* `colab new -s NAME --gpu GPU`, as the library does it. Returns a Directory
     with NAME, ENDPOINT, ACCELERATOR, or raises (refused, no entitlement, ...). */
  expose state commands
  use strict arg name, gpu
  ignore = commands~invoke("new", .py~kw("session", name, "gpu", gpu))
  s = state~invoke("get_session", name, .py~kw("ignore_missing_session", .py~eval("True")))
  /* The bridge gives Python's None as .nil (seen in 0.1-dev3 testing). */
  if s == .nil then raise syntax 88.900 array("Colab reported no session" name "after allocation")
  answer = .directory~new
  answer["NAME"] = name
  answer["ENDPOINT"] = s~getattr("endpoint")~string
  answer["ACCELERATOR"] = s~getattr("accelerator")~string
  return answer

::method recordedEndpoint
  /* The endpoint google-colab-cli's own session store holds for NAME, or "". */
  expose state
  use strict arg name
  s = state~invoke("get_session", name, .py~kw("ignore_missing_session", .py~eval("True")))
  /* The bridge gives Python's None as .nil (seen in 0.1-dev3 testing). */
  if s == .nil then return ""
  return s~getattr("endpoint")~string

::method endpoints
  /* Every endpoint the account has assigned now (server side, not the local store). */
  expose state
  use strict arg
  found = .array~new
  do a over state~getattr("client")~invoke("list_assignments")
    found~append(a~getattr("endpoint")~string)
  end
  return found

::method release
  /* Stop NAME and confirm ENDPOINT is gone from the account's assignments.
     Returns a Directory: CONFIRMED (.true/.false), ATTEMPTS, DETAIL. */
  expose state commands
  use strict arg name, endpoint, attempts = 3
  answer = .directory~new
  answer["CONFIRMED"] = .false
  answer["DETAIL"] = ""
  do attempt = 1 to attempts
    answer["ATTEMPTS"] = attempt
    note = self~tryStop(name)
    if endpoint == "" then do
      /* No endpoint was ever recorded: the library's own stop is all we can do. */
      answer["CONFIRMED"] = note == "OK"
      answer["DETAIL"] = "stop by name:" note "(no endpoint recorded to confirm against)"
      return answer
    end
    if self~endpoints~hasItem(endpoint) then do
      direct = self~tryUnassign(endpoint)
      answer["DETAIL"] = "attempt" attempt": stop" note || "; endpoint still assigned; direct unassign" direct
    end
    else answer["DETAIL"] = "attempt" attempt": stop" note
    if \self~endpoints~hasItem(endpoint) then do
      answer["CONFIRMED"] = .true
      return answer
    end
    call SysSleep 2 * attempt
  end
  return answer

::method tryStop
  expose commands
  use strict arg name
  signal on syntax name stopFailed
  ignore = commands~invoke("stop", .py~kw("session", name))
  return "OK"
stopFailed:
  co = condition("O")
  say "ColabSessionControl: stop" name "raised rc=" || rc "line" sigl condition("C") condition("D")
  if co \== .nil then return "RAISED" co~message
  return "RAISED"

::method tryUnassign
  expose state
  use strict arg endpoint
  signal on syntax name unassignFailed
  ignore = state~getattr("client")~invoke("unassign", endpoint)
  return "OK"
unassignFailed:
  co = condition("O")
  say "ColabSessionControl: unassign raised rc=" || rc "line" sigl condition("C") condition("D")
  if co \== .nil then return "RAISED" co~message
  return "RAISED"

::method usage
  /* Compute units: balance, hourly rate, assignment count. */
  expose state
  use strict arg
  info = state~getattr("client")~invoke("get_consumption_user_info")
  u = .directory~new
  u["BALANCE"] = info~getattr("paid_compute_units_balance")~string
  u["RATE"] = info~getattr("consumption_rate_hourly")~string
  u["ASSIGNMENTS"] = info~getattr("assignments_count")~string
  return u

::requires "python.cls"
