signal on syntax
.Probe~run('proof-queue', 4)
say 'ERR MISSING'
exit 5
syntax:
  say 'SYNTAX' condition('o')~code
  exit 0
::class Probe
::method run class external 'LIBRARY gate gate_run'
