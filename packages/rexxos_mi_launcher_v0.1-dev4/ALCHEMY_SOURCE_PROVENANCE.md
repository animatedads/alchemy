# Provenance

Architecture Tom Dyer; coding and local tests ChatGPT. Dev4 is based on Autobuilder-published dev3 commit c3ea97c96569ccc6c3f0e3ea235944769aff869f. Source was fetched from Git main and edited in this workspace. Local qualification used ooRexx r13938 and the current Git source for Native Providers dev18 and Process dev2.

`sh tests/run_tests.sh` passed 93 assertions: 73 lifecycle and 20 image. The five added lifecycle checks cover interruption during stop, quarantine, retry, reap and capacity release. Tests inject syntax 4.1; no external signal or field namespace test is claimed. No production deployment.
