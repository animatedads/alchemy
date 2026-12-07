#!/usr/bin/env rexx
/* estate.rex - the Estate Jobs framework.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  7 Dec 2026.
 *
 * Usage (from the package root, after . ./env.sh):
 *   rexx bin/estate.rex check     every estate component found, hashed,
 *                                 resolved, materialised into an exact
 *                                 namespace and loaded in a clean process
 *
 * Coming in the next stages (docs/DESIGN.md):
 *   up --role decider | --role mi, status, submit, down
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
  otherwise do
    say "usage: rexx bin/estate.rex check"
    exit 2
  end
end
exit 0

failed:
  co = condition("O")
  .EstateLog~error("RUN", "failed:" co["MESSAGE"] "(line" co["POSITION"] || ")")
  exit 1

::requires "EstateKit.cls"
::requires "EstateLog.cls"
