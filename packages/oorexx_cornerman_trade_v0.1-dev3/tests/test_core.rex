/* test_core.rex -- runs tests/run_core.sh in a folder of its own. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
w = "/tmp/tradecore" || SysQueryProcess("PID"); address system "sh tests/run_core.sh" w; r = rc; address system "rm -rf" w; exit r
