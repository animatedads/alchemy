/* xtp_echo.rex -- the xtp.echo hook: answers one line with "ECHO NODE LINE", then ends.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 4 December 2026 (grid plan v0.8, G1).
 *
 * xtpd runs it with one end of a socketpair as stdin and stdout, after it has
 * admitted the session (registered service, known peerage, right protection).
 * In services.txt:
 *   xtp.echo management authenticate exec KIT/bin/kit-rexx KIT/bin/xtp_echo.rex NODE
 * One line of at most 512 bytes in, one line out: a test service, not a pipe.
 * It ends after answering, as the role hooks do, so the answer is flushed by exit. */
parse arg node .
if node == '' then node = 'unknown'
line = linein()
if line~length > 512 then line = line~left(512)
call lineout , 'ECHO' node line
exit 0
