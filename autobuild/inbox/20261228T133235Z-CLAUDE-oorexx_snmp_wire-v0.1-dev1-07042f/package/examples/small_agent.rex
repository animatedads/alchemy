/* small_agent.rex PORT - an agent of 30 lines at 127.0.0.1; ask it with snmpwalk -v2c -c alchemy 127.0.0.1:PORT .1.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
port = 1161; if .syscargs~items > 0 then port = .syscargs[1]
t = .SnmpTable~new; t~put("1.3.6.1.2.1.1.1.0", "OCTETS", "a small agent in ooRexx"); t~put("1.3.6.1.2.1.1.5.0", "OCTETS", "SMALL"); t~put("1.3.6.1.2.1.2.1.0", "INTEGER", 0)
agent = .SnmpAgentWire~new(t, .Door~new); s = .Socket~new("AF_INET", "SOCK_DGRAM")
if s~bind(.InetAddress~new("127.0.0.1", port)) \== 0 then do; say "Port" port "cannot be had."; exit 1; end; say "It hears at 127.0.0.1:"port"; Ctrl-C ends it."
do forever
  if s~select(.array~of(s), .array~new, .array~new, 1) < 1 then iterate; who = .InetAddress~new("0.0.0.0", 0); b = s~recvFrom(4096, who); if b == .nil then iterate
  a = agent~answer(b, who~address); if a \== .nil then do; to. = who~makeStem; ignore = SockSendTo(s~string, a, "to.!"); end
end
::class Door
::method rights
  use strict arg community, from
  if community == "alchemy" then return "READ"; return .nil
::method refused
  use strict arg community, from
  say "refused:" from
::requires "SnmpTable.cls"
::requires "socket.cls"
