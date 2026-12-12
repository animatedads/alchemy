/* Mandatory host gate: use the existing Foreign Runtime monotonic provider. */
parse arg bridge fixture
clock = .QueueXtpMonotonicClock~new(bridge)
call (fixture) clock
rc = result
ignore = clock~close
exit rc
::requires 'QueueXtpMonotonicClock.cls'
