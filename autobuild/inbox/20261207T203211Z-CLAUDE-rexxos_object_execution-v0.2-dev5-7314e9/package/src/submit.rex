/* submit.rex fabricRoot script -- run a cluster job script against the runners
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5). */
parse arg root script scriptArgs
if root = '' | script = '' then exit 2
f = .LocalFabric~new(root)
expected = f~read(root'/topology')
if expected == .nil then exit 2
.ClusterRuntime~install(.ManagerRuntime~new(.ExecutionManager~new(f, expected, script)))
signal on syntax name failed
call (script) scriptArgs
f~publish(root'/stop', 'STOP')
exit 0
failed:
  msg = condition('O')~message
  say 'MANAGER FAILED' msg
  f~publish(root'/failed', msg)
  f~publish(root'/stop', 'STOP')
  exit 1
::requires 'Manager.cls'
