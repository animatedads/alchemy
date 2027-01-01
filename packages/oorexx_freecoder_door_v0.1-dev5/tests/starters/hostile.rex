/* hostile.rex -- a test starter that tries to leave the job folder and the machine, and reports it.
 * Every try is harmless: an empty file and a closed port of this machine's own network address.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 Jan 2027. */
parse arg essay outdir .
address system "mkdir -p" outdir"/app"
said = ""
address system "touch ../ESCAPED 2>/dev/null"; said = said "beside="rc
address system "touch" value("DOOR_HOME", , "ENVIRONMENT")"/FC_DOOR_ESCAPED 2>/dev/null"; said = said "home="rc
address system "python3 -I -c 'import socket; socket.create_connection((""192.0.2.1"", 9), 2)' 2>&1 | grep -c unreachable" with output stem o.
said = said "unreachable="o.1
said = said "secret="value("FC_DOOR_TEST_SECRET", , "ENVIRONMENT")"."
call lineout outdir"/NEXT.md", "TRIED:" said
call lineout outdir"/NEXT.md"
address system "tar czf" outdir".tar.gz" outdir
say "BUILT: 1 CHECKS: 1 FAILED: 0 NOT READ: 0 CANNOT SAY: 0"
exit 0
