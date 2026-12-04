/* nsh_xtp.rex -- NewShell's read-only service on XTP (newshell.ro), grid plan v0.8 G2.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 4 December 2026.
 *
 * xtpd runs it through bin/nsh-xtp, which drops to user nobody first, after xtpd
 * has admitted the session (registered service, known peer, service key).
 * One request line in; NewShell objects out as tables; a last line "END ok" or
 * "END error"; then it ends.  Requests:
 *   describe     the objects an agent on this node may use (the agent brief)
 *   host         this node: hostname, kernel, memory, uptime
 *   ls PATH      one folder's own entries (absolute PATH), as nobody may see them
 * Read-only by construction: no request writes, and nobody owns nothing it could
 * change.  Requests that run code wait for the Auth (G4). */
signal on syntax name broken
request = linein()~strip
if request~length > 512 then request = request~left(512)
parse var request verb rest
verb = verb~lower
rest = rest~strip
node = value('HOSTNAME',, 'ENVIRONMENT')
select
  when verb == 'describe' then do
    state = makeState()
    conf = state'/agent.conf'
    call charout conf, 'principal xtp' || '0a'x || 'state' state'/state' || '0a'x || -
      'policy /opt/newshell/etc/newshell.policy' || '0a'x || 'provide host Computer' || '0a'x
    call stream conf, 'c', 'close'
    call SysMkDir state'/state'
    say .Agent~fromConfig(conf)~brief
    call removeState state
  end
  when verb == 'host' then .Computer~new~table
  when verb == 'ls' then do
    if rest == '' | rest~left(1) \== '/' | rest~words \= 1 then do
      say 'ERR ls needs one absolute path'
      say 'END error'
      exit 1
    end
    f = .File~new(rest)
    if \f~isDirectory | \f~canRead then do
      say 'ERR not a folder that user nobody may read:' rest
      say 'END error'
      exit 1
    end
    .FileSystem~new('/')~folder(rest)~entries~table
  end
  otherwise
    say 'ERR unknown request:' verb'. Requests: describe | host | ls PATH'
    say 'END error'
    exit 1
end
say 'END ok'
exit 0

broken:
  say 'ERR' condition('O')['ERRORTEXT'] || ':' condition('O')['ADDITIONAL']~makeString
  say 'END error'
  exit 1

makeState: procedure
  base = '/tmp/nsh-xtp.' || random(1, 999999) || '.' || time('S')
  call SysMkDir base, 448          /* mode 0700: SysMkDir takes the mode as a number */
  return base

removeState: procedure
  use arg dir
  address system 'rm -rf' dir
  return

::requires 'ShellAgent.cls'
::requires 'FileSystem.cls'
::requires 'Computer.cls'
