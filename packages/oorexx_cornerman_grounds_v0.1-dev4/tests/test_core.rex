/* test_core.rex -- runs tests/run_core.sh in a folder of its own. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. */
w = "/tmp/groundscore" || SysQueryProcess("PID"); address system "sh tests/run_core.sh" w; r = rc; address system "rm -rf" w; exit r
