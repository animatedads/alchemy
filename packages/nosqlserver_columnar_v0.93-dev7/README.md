# NoSQLServer columnar v0.93-dev7

Additive SQLPort qualification over the accepted v0.93-dev6 package. The base
NoSQLServer implementation is resolved from that package. This package supplies
the updated columnar class and persistent FILE-engine tests.

The SQLPort rejects a relation with no columns before publication. The FILE
qualification writes two generations, checks retained segments and conditional
stale updates, injects an incomplete next generation, and reopens the files in
a separate ooRexx process. The runner also executes the dev6 estate and Grid
suite before the new checks.

Local qualification used the supplied ooRexx 5.3.0 r13938 with real NoSQLServer
and Alchemy Objects. The FILE smoke and separate-process reopen passed.
Autobuilder must execute the full inherited suite and new tests on the estate.

The FILE engine exercise does not certify multi-process concurrent writers,
crash recovery at every write boundary, SQLPort WAL integration or reader-aware
garbage collection. Failed staging can leave orphan segments. No deployment or
production migration is included.
