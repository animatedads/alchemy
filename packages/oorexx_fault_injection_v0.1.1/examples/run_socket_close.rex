/* run_socket_close.rex - socket close mid-conversation.
 *
 * Start the echo server first, in another terminal:
 *   python3 echo_server.py 18765
 * Then, from this directory:
 *   rexx run_socket_close.rex [PORT]
 *
 * Both clients are unmodified.  The RxSock client is faulted at the
 * CALL checkpoint; the socket.cls client is faulted underneath, at
 * the SockSend its send method calls (library functions bypass the
 * CALL checkpoint), so the runner marks Socket's methods protected
 * and the METHOD checkpoint sees the send.  In both cases the
 * second send really closes the socket handle, then returns -1, so
 * anything after it fails for real rather than by simulation.
 */
parse arg port
if port = "" then port = 18765
signal on syntax name blewUp

do client over .array~of("socket_client.rex", "socket_client_cls.rex")
  say "=== "client", second send closes the socket ==="
  plan = .FaultPlan~new
  plan~when("socket.send")~onOccurrence(2) ,
      ~fail(.Fault~socketClosed)
  mgr = .FaultSecurityManager~new(plan)
  runner = .FaultRunner~new(mgr)
  options = .Directory~new
  options~protectClasses = .array~of("SOCKET")
  rc = runner~runFile(client, port, options)
  say "rc="rc "injected="mgr~injectedCount ,
      "attachedMethods="runner~lastAttachedCount ,
      "protectedMethods="runner~lastProtectedCount
  do entry over mgr~ledger
    say "  #"entry~seq entry~kind entry~operation entry~target ,
        "occ="entry~occurrence "->" entry~decision entry~message
  end
  say ""
end
exit 0

blewUp:
  say "SYNTAX:" condition("O")~message
  say "(is echo_server.py running on port" port"?)"
  exit 1
::requires "../faultinject.cls"
