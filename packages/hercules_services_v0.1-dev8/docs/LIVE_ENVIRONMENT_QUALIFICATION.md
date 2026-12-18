# Live ED209C / Hercules / ED209Z qualification

`./scripts/qualify_ed209c_live.sh` is the required environment test for this
cut. Fixture tests cannot satisfy live acceptance.

The required chain is:

```
controller
  -> sshnode.sh
  -> ED209C ooRexx typed Hercules Services client
  -> HerculesFileAgentTransport
  -> resident Hercules ooRexx agent
  -> AWSCMD("devlist", "response", "SYSTEM")
  -> live Hercules response
  -> typed HerculesDevice objects
  -> device 0480 asserted as tape
  -> Logging v0.7 correlated evidence
```

The launcher uses Hercules' own HTTP syslog command endpoint, whose command
parameter is dispatched through Hercules panel command handling. It starts the
agent with asynchronous integrated Rexx `exec ... &&`.

## Live defects found before dev7

A real ED209C run proved two details that fixture qualification could not:

* in Hercules Rexx command mode, quoting the request-directory argument caused
  the quote characters to become part of the argument consumed by `parse arg`;
* AWSCMD requires the response stem name (`"response"`), not the evaluated
  `response.` stem expression.

Both are repaired in dev7.

## Acceptance rule

A successful host compile, a running systemd unit, HTTP reachability, fake
backend results, or fixture tests are prerequisites only. PASS requires:

* resident `agent.ready` from inside live Hercules;
* native `AGENT_REQUEST_RECEIVED` evidence;
* native `HERCULES_COMMAND_BEGIN command=devlist`;
* native `HERCULES_COMMAND_RESULT command=devlist rc=0`;
* typed device inventory with 0480 classified as tape; and
* Logging v0.7 `LIVE_DEVLIST COMMIT` carrying the run transaction id.

The script preserves package hash, launch/control evidence, agent-native log,
host Logging v0.7 projection, Hercules log tail, and summary under the run
`EVIDENCE_DIR`.
