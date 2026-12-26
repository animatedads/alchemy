/* test_stop.rex DIR -- dev4: much data both ways at once; and an xtpd with an open session ends at SIGTERM, and the other end knows at once.  XTP over UDP on loopback; no root.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 26 December 2026. */
parse arg dir .
call SysMkDir dir; port = 41000 + random(0, 8000); root = filespec('location', .context~package~name)'../'
call write 'services', 'echo.a management none exec /bin/cat'
call write 'peers', 'me 4 udp 127.0.0.1:9'
call write 'conf', 'socket' dir'/sock', 'services' dir'/services', 'peers' dir'/peers', 'routes' dir'/routes', 'log' dir'/log', 'listen 4 udp 127.0.0.1:'port
address system '"$REXX_BIN" "'root'bin/xtpd.rex" "'dir'/conf" > "'dir'/out" 2>&1 & echo $! > "'dir'/pid"'
do 100 until t~pos('running:') > 0; call SysSleep .1; t = ''; if SysFileExists(dir'/log') then t = text('log'); end
pid = text('pid')~makeArray('0a'x)~firstItem
r = .stream~new(dir'/myroutes'); r~open('write replace'); tb = '09'x
r~lineout('#peer'tb'layer'tb'carrier'tb'destination'tb'interface'tb'metric'tb'enabled'tb'wire_filters'tb'multicast'); r~lineout('d'tb'4'tb'udp'tb'127.0.0.1:'port||tb||tb'100'tb'1'tb||tb'0'); r~close
call value 'XTP_ROUTE_FILE', dir'/myroutes', 'ENVIRONMENT'
s = .XtpSession~open('d', 'echo.a', 3000); big = 0; s~start('write', copies('x', 2000000))
do while big < 2000000; x = s~read(65536, 5000); if s~lastFlag == 'TIMEOUT' | s~lastFlag == 'END' then leave; big = big + x~length; end
if big = 2000000 then say 'PASS 2 MB out and back at the same time'; else say 'FAIL much data in both directions at once stands still after' big
address system 'kill' pid; t0 = time('E'); known = -1; signal on syntax name ended
x = s~read(100, 10000); known = time('E')
if s~lastFlag == 'TIMEOUT' then known = -1
signal counted
ended: known = time('E')
counted: signal off syntax
do 60 until rc \= 0; address system 'kill -0' pid '2>/dev/null'; if rc \= 0 then leave; call SysSleep .1; end
gone = rc \= 0; took = time('E')
if \gone then address system 'kill -9' pid
if big = 2000000 & gone & known >= 0 & known < 5 then do; say 'PASS stop with an open session: the other end knew after' format(known,,1)'s, the daemon had ended after' format(took,,1)'s'; exit 0; end
say 'FAIL stop with an open session: gone' gone 'known' known; exit 1
text: procedure expose dir
  parse arg f; f = dir'/'f; t = charin(f, 1, chars(f)); call stream f, 'c', 'close'; return t
write: procedure expose dir
  use arg f; s = .stream~new(dir'/'f); s~open('write replace'); do i = 2 to arg(); s~lineout(arg(i)); end; s~close; return
::requires 'XtpSession.cls'
