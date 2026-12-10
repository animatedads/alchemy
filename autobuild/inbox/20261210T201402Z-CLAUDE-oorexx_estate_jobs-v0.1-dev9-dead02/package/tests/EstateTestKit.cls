/* EstateTestKit.cls - shared by the real-node stages (3 and 4).
 *
 * knownHang(work, ports): "" unless the scratch estate shows Queue Fabric's
 * broker deadlock (REQ-00009503, root cause REQ-00009867): QueueBrokerService
 * ~pumpCycle holds the service guard across a blocking receive, and the
 * listener needs that guard, so two brokers that dial each other wait for
 * ever.  Both signs are needed, so a failure of Estate Jobs' own is never
 * taken for it:
 *   - a node logged "stuck: a status read has waited", and
 *   - one of the estate's listen ports has connections nobody accepts
 *     (an accept backlog in /proc/net/tcp).
 * A stage that fails with both signs reports KNOWN DEFECT REPRODUCED and
 * exits 3; tests/run.sh does not count that as a pass.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  10 Dec 2026.
 */
::routine knownHang public
  use strict arg work, ports
  stuck = ""
  if \SysIsFileDirectory(work || "/state/nodes") then return ""
  do n over SysGetdirlist(work || "/state/nodes")
    log = work || "/state/nodes/" || n || "/node.log"
    if \SysFileExists(log) then iterate
    s = .stream~new(log)
    do l over s~arrayIn
      if l~pos("stuck: a status read has waited") > 0 then do
        stuck = stuck n
        leave
      end
    end
    s~close
  end
  if stuck == "" then return ""
  backlog = ""
  s = .stream~new("/proc/net/tcp")
  lines = s~arrayIn
  s~close
  do l over lines
    parse var l . local . state queues .
    if state \== "0A" then iterate
    port = x2d(local~substr(local~pos(":") + 1))
    if wordPos(port, ports) = 0 then iterate
    waiting = x2d(queues~substr(queues~pos(":") + 1))
    if waiting > 0 then backlog = backlog port || "(" || waiting || ")"
  end
  if backlog == "" then return ""
  return "stuck brokers:" stuck~strip || "; listen ports with unaccepted connections:" backlog~strip

::requires "rxunixsys" LIBRARY
