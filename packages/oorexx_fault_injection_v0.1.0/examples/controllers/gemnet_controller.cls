/* gemnet_controller.cls - a loadable fault controller for gemnet.rex.
 *
 * Loaded by file, with a scenario argument:
 *   ctl = mgr~loadController("controllers/gemnet_controller.cls", ,
 *                            .nil, .array~of("send-closes"))
 * or by bare name (controllers/gemnet_controller.cls):
 *   ctl = mgr~loadController("gemnet", .nil, .array~of("bind-fails"))
 *
 * Scenarios are arbitrary ooRexx logic in onEvent: inspect the
 * payload, count events, keep state.  That is the difference
 * between a controller and a fixed plan.
 */
::class GemnetController subclass FaultController public
::method init
  expose scenario recvSeen
  use arg scenario = "none"
  recvSeen = 0
  forward class (super) continue
::attribute scenario get
::method onEvent
  expose scenario recvSeen
  use arg event
  select case scenario
    when "none" then return .nil
    when "bind-fails" then do
      if event~alias = "socket.bind" then ,
        return .Fault~returnValue(-1)
    end
    when "connect-fails" then do
      /* Worker cannot connect, and accept finds nobody: both, or
       * the main thread parks in accept forever.  A controller
       * that knows the program's shape avoids hanging the test. */
      if event~alias = "socket.connect" then ,
        return .Fault~returnValue(-1)
      if event~alias = "socket.accept" then ,
        return .Fault~returnValue(.nil)
    end
    when "send-closes" then do
      /* Only the worker's ping, identified by its payload.  The
       * socket is really closed; the worker then recvs on a closed
       * socket, gets .nil, and concatenates it.  Watch what
       * gemnet does with that. */
      if event~alias = "socket.send", \event~data~isNil, ,
         event~data~pos("ping") > 0 then ,
        return .Fault~socketClosed
    end
    when "recv-nil" then do
      /* First recv event wins the fault.  In practice that is the
       * worker's: it sends, then parks in recv while main is still
       * waking from accept.  Either way one thread gets .nil and
       * gemnet concatenates it into its status line.  A controller
       * author who needs a specific thread must identify it, by
       * payload or by tracking objects, not by counting races. */
      if event~alias = "socket.recv" then do
        recvSeen = recvSeen + 1
        if recvSeen = 1 then return .Fault~returnValue(.nil)
      end
    end
    when "accept-delay" then do
      if event~alias = "socket.accept" then ,
        return .Fault~delay(500)
    end
    otherwise do
      msg = "Unknown gemnet scenario:" scenario
      raise syntax 98.948 array (msg)
    end
  end
  return .nil
::requires "../../faultinject.cls"
