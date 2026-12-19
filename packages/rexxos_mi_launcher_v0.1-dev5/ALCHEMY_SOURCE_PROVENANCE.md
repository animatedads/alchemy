# Provenance

Architecture Tom Dyer; coding and local tests ChatGPT. Dev5 is based on Autobuilder-published dev4 commit aef70c1da4a811aed333436ab6f21861b6565f72. It adds `ALCHEMY_REPO_ROOT` fallback to the test wrapper so the standard AlchemyTest order can run the same suite. Local qualification used ooRexx r13938 and the current Git source for Native Providers dev18 and Process dev2.

`sh tests/run_tests.sh` passed 93 assertions with `ALCHEMY_REPO_ROOT` set and `REPO_ROOT` unset: 73 lifecycle and 20 image. The five dev4 lifecycle checks cover interruption during stop, quarantine, retry, reap and capacity release. Tests inject syntax 4.1; no external signal or field namespace test is claimed. No production deployment.
