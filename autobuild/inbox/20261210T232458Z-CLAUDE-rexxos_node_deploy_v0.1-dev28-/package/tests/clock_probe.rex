/* clock_probe.rex STEP: isolates the dev25 Autobuild segfault (r13762 host).  Claude (Opus 5.5), 10 Dec 2026.
 * STEP foreign: load ChatGPT's monotonic bridge alone; STEP clock: QueueXtpClock; STEP wire: the XTP transport classes. */
parse arg step bridge
select
  when step = 'foreign' then do
    c = .QueueXtpMonotonicClock~new(bridge)
    say 'PROBE foreign ok nanos='c~monotonicNanos
  end
  when step = 'clock' then do
    call value 'X', 0
    interpret "say 'PROBE clock ok ms=' || .QueueXtpClock~elapsedMs"
  end
  otherwise say 'PROBE' step 'unknown'
end
exit 0
::requires 'QueueXtpMonotonicClock.cls'
::requires 'QueueXtpSessionWire.cls'
