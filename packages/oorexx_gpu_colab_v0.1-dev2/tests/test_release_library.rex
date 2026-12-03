/* test_release_library.rex - ColabSessionControl~release against the REAL
   google-colab-cli `stop` code, with only Google's network client replaced.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_colab 0.1-dev2.
   Needs ooRexx r13704+ with Josep Maria Blasco's ooRexx/Python bridge, and
   google-colab-cli importable in the bridge's Python. Writes only to a
   temporary session store; never contacts Colab.

   The stand-in client is built from standard-library objects: a dict of
   assignments, list_assignments = list(dict.values()), unassign = dict.pop.
   Cases:
     A  normal:  stop by name unassigns; release confirmed
     B  the local session record is missing: the CLI's own stop does nothing
        ("not found"); release must still unassign the recorded endpoint and confirm
     C  unassign never takes: release must report CONFIRMED = false, not pretend
*/
signal on syntax name broken
pass = 0
fail = 0
builtins = .py~import("builtins")
types = .py~import("types")
functools = .py~import("functools")
datetime = .py~import("datetime")
stateModule = .py~import("colab_cli.state")
state = .py~import("colab_cli.common")~getattr("state")
tmp = "/tmp/colab-release-test-" || date("S") || time("S")~changeStr(":", "")
address system "mkdir -p" tmp
/* A private session store: the real one (~/.config/colab-cli) is never touched. */
ignore = state~setattr("_store", stateModule~invoke("StateStore", tmp || "/sessions.json"))
ignore = state~setattr("_history", .py~import("unittest.mock")~getattr("MagicMock")~invoke(.nil))
assigned = builtins~invoke("dict")
far = datetime~getattr("datetime")~invoke(.nil, 2099, 1, 1, .py~kw("tzinfo", datetime~getattr("timezone")~getattr("utc")))
expiresAt = functools~invoke("partial", datetime~getattr("datetime"), 2099, 1, 1, .py~kw("tzinfo", datetime~getattr("timezone")~getattr("utc")))
client = types~invoke("SimpleNamespace", .py~kw("list_assignments", functools~invoke("partial", builtins~getattr("list"), assigned~invoke("values")), "unassign", assigned~getattr("pop")))
ignore = state~setattr("_client", client)
control = .ColabSessionControl~new

/* A: a recorded, assigned session */
call addAssignment "ep-a"
call addSession "case-a", "ep-a"
answer = control~release("case-a", "ep-a", 1)
call check answer["CONFIRMED"] == .true, "A: stop by name, release confirmed (" || answer["DETAIL"] || ")"
call check \control~endpoints~hasItem("ep-a"), "A: endpoint gone from the assignments"

/* B: assigned, but the local record is gone: the CLI's stop would leave it running */
call addAssignment "ep-b"
answer = control~release("case-b", "ep-b", 1)
call check answer["CONFIRMED"] == .true, "B: no local record, still released (" || answer["DETAIL"] || ")"
call check answer["DETAIL"]~pos("direct unassign") > 0, "B: by unassigning the recorded endpoint directly"

/* C: unassign does nothing: no false confirmation */
noop = types~invoke("SimpleNamespace", .py~kw("list_assignments", functools~invoke("partial", builtins~getattr("list"), assigned~invoke("values")), "unassign", builtins~getattr("len")))
ignore = state~setattr("_client", noop)
call addAssignment "ep-c"
call addSession "case-c", "ep-c"
answer = control~release("case-c", "ep-c", 2)
call check answer["CONFIRMED"] == .false, "C: an unassign that never takes is reported unconfirmed (" || answer["DETAIL"] || ")"
call check answer["ATTEMPTS"] = 2, "C: after the attempts asked for"

address system "rm -rf" tmp
say "RESULT" pass "PASS," fail "FAIL"
if fail > 0 then exit 1
exit 0

broken:
  say "test_release_library: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  co = condition("O")
  if co \== .nil then say "  " co~message
  exit 3

check:
  use strict arg ok, label
  if ok then do
    pass = pass + 1
    say "PASS:" label
  end
  else do
    fail = fail + 1
    say "FAIL:" label
  end
  return

addAssignment:
  use strict arg endpoint
  proxy = types~invoke("SimpleNamespace", .py~kw("token", "t", "url", "https://example.invalid", "expires_at", expiresAt))
  assigned[endpoint] = types~invoke("SimpleNamespace", .py~kw("endpoint", endpoint, "runtime_proxy_info", proxy))
  return

addSession:
  use strict arg name, endpoint
  session = stateModule~invoke("SessionState", .py~kw("name", name, "token", "t", "url", "https://example.invalid", "endpoint", endpoint, "token_expires_at", far, "variant", "GPU", "accelerator", "T4", "machine_shape", "STANDARD"))
  ignore = state~getattr("store")~invoke("add", session)
  return

::requires "ColabSessionControl.cls"
::requires "python.cls"
