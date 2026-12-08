#!/usr/bin/env rexx
/* estate.rex - the Estate Jobs framework.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  7-8 Dec 2026.
 *
 * Usage (from the package root, after . ./env.sh):
 *   rexx bin/estate.rex check           every estate component found, hashed,
 *                                       resolved, materialised into an exact
 *                                       namespace and loaded in a clean process
 *   rexx bin/estate.rex up <node>       run one node (the decider, or an MI
 *                                       by its id) in the foreground
 *   rexx bin/estate.rex down <node|all> ask a node to drain and stop
 *   rexx bin/estate.rex status [node]   what each running node last wrote
 *   rexx bin/estate.rex ping <mi>       decider -> MI -> decider over the
 *                                       Queue Fabric topics, and wait
 *   rexx bin/estate.rex assign-test <mi> the same through the ASSIGN topic
 *
 * Nodes and addresses are in config/estate.json. Next stage: submit, units
 * and leases (docs/DESIGN.md).
 */
parse source . . me
root = filespec("drive", me) || filespec("path", me)
root = root~strip("T", "/")
root = root~left(root~lastPos("/") - 1)
parse arg command rest

config = .EstateConfig~new(root)
.EstateLog~setup(.EstateFiles~join(config~stateDir, "estate.log"))
.EstateLog~progress("RUN", "estate.rex" command rest "- root" root)

signal on syntax name failed
select
  when command == "check" then do
    ok = .EstateCheck~new(config)~run
    if ok then .EstateLog~progress("RUN", "check passed")
    else .EstateLog~error("RUN", "check failed; see the lines above")
    exit \ok
  end
  when command == "up" then do
    parse var rest node .
    if node == "" then call usage
    if .EstateTopology~new(config)~node(node) == .nil then do
      .EstateLog~error("RUN", "no node called" node "in config/estate.json")
      exit 2
    end
    /* A node runs only on a namespace that matches the repository and
       this package as they are now, so check runs first every time. It
       reuses the native libraries, so it costs seconds, not a rebuild. */
    ns = .EstateNamespace~new(config)
    chk = .EstateCheck~new(config)
    if \chk~run then do
      .EstateLog~error("RUN", "check failed; node" node "not started")
      exit 1
    end
    if \chk~transportOk then do
      .EstateLog~error("RUN", "node" node "not started: the Queue Fabric transport cannot carry work on this machine (" || chk~transportDetail || ")")
      exit 1
    end
    exit ns~launchForeground(.EstateFiles~join(root, "bin/node.rex"), .EstateCommand~quote(root) node)
  end
  when command == "down" then do
    parse var rest node .
    if node == "" then call usage
    exit \.EstateControl~new(config)~down(node)
  end
  when command == "status" then do
    parse var rest node .
    exit \.EstateControl~new(config)~status(node)
  end
  when command == "ping" | command == "assign-test" then do
    parse var rest mi .
    if mi == "" then call usage
    exit \.EstateControl~new(config)~roundTrip(command, mi)
  end
  otherwise call usage
end
exit 0

usage:
  say "usage: rexx bin/estate.rex check | up <node> | down <node|all> | status [node] | ping <mi> | assign-test <mi>"
  exit 2

failed:
  co = condition("O")
  .EstateLog~error("RUN", "failed:" co["MESSAGE"] "(line" co["POSITION"] || ")")
  exit 1

::requires "EstateKit.cls"
::requires "EstateLog.cls"
::requires "EstateControl.cls"
