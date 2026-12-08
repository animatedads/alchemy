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
 *   rexx bin/estate.rex put <file> [name] a file into this machine's
 *                                       material store; prints its object id
 *   rexx bin/estate.rex submit <app> <request.json> [--wait [seconds]]
 *                                       plan a request and run its units
 *   rexx bin/estate.rex plans [planId]  every plan's state, or one plan's
 *
 * Nodes, addresses, units and applications are in config/estate.json;
 * the design is docs/DESIGN.md.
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
  when command == "put" then do
    parse var rest file name .
    if file == "" then call usage
    if file~left(1) \== "/" then file = directory() || "/" || file
    ns = .EstateNamespace~new(config)
    if \SysIsFileDirectory(ns~dir) then do
      .EstateLog~error("PUT", "no namespace yet: rexx bin/estate.rex check")
      exit 1
    end
    r = ns~launch(.EstateFiles~join(root, "bin/material.rex"), .EstateCommand~quote(root) "put" .EstateCommand~quote(file) .EstateCommand~quote(name), 3600)
    do line over r["out"]
      say line
    end
    do line over r["err"]
      say line
    end
    exit \r["ok"]
  end
  when command == "submit" then do
    parse var rest app request flag seconds .
    if app == "" | request == "" then call usage
    if request~left(1) \== "/" then request = directory() || "/" || request
    control = .EstateControl~new(config)
    planId = control~submit(app, request)
    say "PLAN" planId
    if flag \== "--wait" then exit 0
    if \datatype(seconds, "W") then seconds = 3600
    final = control~waitPlan(planId, seconds)
    t = control~planRecord(planId)
    if t \== .nil then say control~planLine(t)
    exit final \== "COMMITTED"
  end
  when command == "plans" then do
    parse var rest which .
    exit \.EstateControl~new(config)~plans(which)
  end
  otherwise call usage
end
exit 0

usage:
  say "usage: rexx bin/estate.rex check | up <node> | down <node|all> | status [node] | ping <mi> | assign-test <mi>"
  say "       rexx bin/estate.rex put <file> [name] | submit <app> <request.json> [--wait [seconds]] | plans [planId]"
  exit 2

failed:
  co = condition("O")
  .EstateLog~error("RUN", "failed:" co["MESSAGE"] "(line" co["POSITION"] || ")")
  if co~hasIndex("ADDITIONAL") then do a over co["ADDITIONAL"]
    .EstateLog~error("RUN", "  " a)
  end
  exit 1

::requires "EstateKit.cls"
::requires "EstateLog.cls"
::requires "EstateControl.cls"
