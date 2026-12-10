#!/usr/bin/env rexx
/* node.rex - one Estate Jobs node, run by "estate.rex up" under the exact
 * dependency namespace that "estate.rex check" built and verified.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
parse arg root id .
if root == "" | id == "" then do
  say "node.rex is started by: rexx bin/estate.rex up <node id>"
  exit 2
end
signal on syntax name failed
config = .EstateConfig~new(root)
logFile = .EstateFiles~join(config~stateDir, "nodes/" || id~lower || "/node.log")
ignore = .EstateFiles~mkdirs(.EstateFiles~join(config~stateDir, "nodes/" || id~lower))
.EstateLog~setup(logFile)
.EstateLog~progress("RUN", "node" id "starting (Estate Jobs" .EstateNode~module_version || "), log" logFile)
exit .EstateNode~new(config, id)~run

failed:
  co = condition("O")
  .EstateLog~error("RUN", "node" id "failed:" co["MESSAGE"] "(line" co["POSITION"] || ")")
  if co~hasIndex("ADDITIONAL") then do a over co["ADDITIONAL"]
    .EstateLog~error("RUN", "  " a)
  end
  exit 1

::requires "EstateNode.cls"
