/* xtp_call.rex -- opens a named service on a peer through the local xtpd,
 * sends one line, prints the answer line.  The client side of the G1 test.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 4 December 2026 (grid plan v0.8, G1).
 *
 * Usage (as root or a user xtpd allows, with the kit's rexx):
 *   kit-rexx xtp_call.rex [--socket PATH] [--all] SERVICE PEER TEXT...
 * Prints:  PASS SERVICE PEER -> ANSWER   (exit 0)
 *     or:  FAIL SERVICE PEER: REASON     (exit 1)
 * --all (dev7, G2): read until the service ends the session, print every line,
 * then PASS SERVICE PEER (N lines) if the last line is "END ok", else FAIL.
 * The session is the one xtpd opened (service key, protection, carrier from
 * peers.txt); this program only holds the connected descriptor xtpd hands it. */
parse arg args
sock = '/run/xtpd/xtpd.sock'; all = .false
do while args~word(1)~left(2) == '--'
  select
    when args~word(1) == '--socket' then do; sock = args~word(2); args = args~subWord(3); end
    when args~word(1) == '--all' then do; all = .true; args = args~subWord(2); end
    otherwise leave
  end
end
parse var args service peer text
text = text~strip
if peer == '' | text == '' then do
  say 'usage: xtp_call.rex [--socket PATH] [--all] SERVICE PEER TEXT...'
  exit 2
end
conn = .UnixSocket~new('SOCK_STREAM')
if conn~connect(.UnixAddress~pathname(sock)) \= 0 then call fail 'cannot reach xtpd at' sock':' conn~errorText
conn~sendAll('OPEN' service peer || '0a'x)
msg = conn~recvMessage(512, 1)
if msg == .nil then call fail 'no answer from xtpd:' conn~errorText
if msg~descriptors~items = 0 then do
  parse value msg~data with answer '0a'x .
  call fail answer
end
conn~close
h = msg~descriptors[1]~transferHandle      /* a UnixDescriptor: take its handle as a socket */
if h == .nil then call fail 'could not take the session descriptor'
s = .UnixSocket~fromHandle(h)
start = time('E')
s~sendAll(text || '0a'x)
answer = ''
if all then do                               /* to the end of the session, at most 4 MB */
  do while answer~length < 4194304
    m = s~recvMessage(65536, 0)
    if m == .nil then leave
    if m~data == '' then leave
    answer = answer || m~data
  end
  s~close
  if answer == '' then call fail 'the session closed with no answer'
  lines = answer~strip('T', '0a'x)~makeArray('0a'x)
  do l over lines; say l; end
  if lines[lines~items] \== 'END ok' then call fail 'the service did not end with END ok'
  say 'PASS' service peer '('lines~items 'lines,' format(time('E') - start, , 3)'s)'
  exit 0
end
do 200 while answer~pos('0a'x) = 0
  m = s~recvMessage(1024, 0)
  if m == .nil then leave
  if m~data == '' then leave
  answer = answer || m~data
end
s~close
parse var answer answer '0a'x .
if answer == '' then call fail 'the session closed with no answer'
say 'PASS' service peer '->' answer '('format(time('E') - start, , 3)'s)'
exit 0

fail:
  parse arg why
  say 'FAIL' service peer':' why
  exit 1
::requires 'unixsocket.cls'
