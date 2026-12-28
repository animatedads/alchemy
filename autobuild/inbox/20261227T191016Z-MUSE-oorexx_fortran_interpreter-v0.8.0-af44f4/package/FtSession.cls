/* FtSession.cls — journal-based stepping for LLM interrogation (cornerman style)
 * Matches the CDebugSession / OcSession pattern: deterministic replay,
 * stop at any step, inspect state, rewind without re-executing from zero
 * once recorded.
 */
::requires "FtEngine.cls"

::class FtSession public

::attribute position get unguarded
::attribute engine get unguarded
::attribute horizon unguarded

::method init unguarded
  expose source position engine horizon recording answer
  use strict arg source
  horizon = 2000
  position = 0
  recording = .nil
  engine = .nil
  answer = .nil

::method result unguarded
  expose answer
  return answer

::method step unguarded
  expose position
  return self~goTo(position + 1)

::method back unguarded
  expose position
  return self~goTo(max(0, position - 1))

::method goTo unguarded
  expose position answer recording horizon source
  use strict arg n
  if n < 0 then n = 0
  self~ensureRecorded(n)
  if recording == .nil then do
    r = .directory~new; r["outcome"] = "ERROR"; r["what"] = "no recording"; return r
  end
  /* replay to n from the journal */
  position = min(n, recording["steps"])
  answer = recording["states"][position]
  if answer == .nil then answer = recording["final"]
  return answer

::method finish unguarded
  expose recording
  self~ensureRecorded(0)
  return recording["final"]

::method ensureRecorded private unguarded
  expose source engine recording horizon
  use strict arg n
  if recording \== .nil then do
    if n == 0 | n <= recording["steps"] then return
  end
  engine = .FtEngine~new
  engine~keepJournal = .true
  if n > 0 then do
    do while horizon < n; horizon = horizon * 2; end
    engine~stopAt = horizon
  end
  r = engine~run(source)
  recording = .directory~new
  recording["steps"] = r["steps"]
  recording["final"] = r
  recording["states"] = engine~journal
  recording["writes"] = engine~writes

::method variables unguarded
  expose answer
  if answer == .nil then return .directory~new
  return answer["vars"]

::method writes unguarded
  expose recording
  use arg name
  if recording == .nil then return .array~new
  out = .array~new
  do w over recording["writes"]
    if name == "" | w[2] == name then out~append(w)
  end
  return out
