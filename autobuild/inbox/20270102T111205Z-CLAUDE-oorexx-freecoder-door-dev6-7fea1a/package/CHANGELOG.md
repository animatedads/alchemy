# Changelog

## 0.1-dev6 (2027-01-02, Claude (Opus 5.6), free-coder chat; architecture Tom Dyer)

- The gate lets the underscore through: plan42_statements dev63 has names of endpoints that hold one.
  Brackets, =, ; and # stay refused, so a text still cannot call anything.

## 0.1-dev5 (2027-01-01, Claude (Opus 5.6), free-coder chat; architecture Tom Dyer)

- SECURITY: the gate is now a list of what is allowed. In dev4 it was a list of five forbidden marks,
  and an essay with "Call it shut(self,q=...):#" went through it and ran as code in plan42_statements
  dev52. The containment kept it in the job folder. Use dev5 in place of dev1 to dev4.
- Engines older than plan42_statements 0.1-dev54 are refused.
- Apostrophes and quotation marks are let through: "Tom's shop" is a title.
- Return code 4 of the engine (it failed itself) is NOT RUN and says that the essay is not to blame.

## 0.1-dev4 (2027-01-01, Claude (Opus 5.6), free-coder chat; architecture Tom Dyer)

- dev1 to dev3 FAILED on Autobuild for one reason, a fault of this package: integration.json put
  /usr/local/lib into LD_LIBRARY_PATH, so the rexx of the PATH loaded an older ooRexx library
  (r13196), which does not find "../src/X.cls". The containment was not the cause.
- integration.json no longer names system library folders, and bin/estate_env.sh puts the library
  folder of the rexx in use first.

## 0.1-dev3 (2027-01-01, Claude (Opus 5.6), free-coder chat; architecture Tom Dyer)

- dev2 FAILED on Autobuild (3 of 70): on that machine the engine does not start inside the containment.
  The reason was not in the log, because the test read the log before it was closed.
- The run has a temporary folder of its own (TMPDIR in the job folder), where ooRexx puts its rxapi socket.
- Any file or folder may stand at the top of the package; dev52 of the engine added one. A thing that
  is neither a file nor a folder, or that lies beside the package, still stops delivery.
- After a failure the test prints what a contained run of the engine says.

## 0.1-dev2 (2027-01-01, Claude (Opus 5.6), free-coder chat; architecture Tom Dyer)

- dev1 FAILED on Autobuild (2 of 70 checks): the containment held, but plan42_statements dev51 built
  nothing from the village hall there, and neither the door nor its test said why.
- When the engine builds nothing, the door now runs the engine's first step alone and logs what it
  wrote. The test prints that log when the village hall is not delivered.

## 0.1-dev1 (2027-01-01, Claude (Opus 5.6), free-coder chat; architecture Tom Dyer)

- First version: FcDoorGate, FcDoor, FcDoorAnswer, bin/contain.sh, door.sh.
- Calls bin/starter.rex of the newest plan42_statements (needs 0.1-dev46 or later; tested on dev51), unchanged.
