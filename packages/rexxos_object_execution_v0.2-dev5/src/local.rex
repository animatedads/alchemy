/* local.rex script -- run a cluster job script in one process (the reference)
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5). */
parse arg script scriptArgs
.ClusterRuntime~install(.LocalRuntime~new)
call (script) scriptArgs
::requires 'Cluster.cls'
