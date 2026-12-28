# Java side — NoSQLServer JDBC bridge v0.1

Architecture: Tom Dyer. Implementation: Muse (Meta), 28 Dec 2026.

Thin `java.sql` driver delegating to the ooRexx front door
(`../src/Jdbc.cls`) through `RexxBridge`, which talks to
**BSF4ooRexx, Rene Flatscher's ooRexx–Java bridge**, by reflection
(Apache BSF `BSFManager`, engine name `rexx`). No BSF4ooRexx jar is
needed to compile; without it at runtime, `connect` throws a named
`SQLException` (08001).

**Not compiled or run where written — no JDK on that box.**
Syntax-checked by eye and brace/paren/string balance only. Witness
against a real JDK + BSF4ooRexx before relying on it.

Compile:

```sh
mkdir -p build
javac -d build $(find src/main/java -name '*.java')
cp -r src/main/resources/* build/
jar --create --file nosql-jdbc-0.1.jar -C build .
```

Run: BSF4ooRexx and ooRexx on the classpath/library path, and this
package's `src/` on `REXX_PATH` so `Jdbc.cls` resolves. The driver
auto-registers via `META-INF/services/java.sql.Driver`; URL form
`jdbc:nosql:db2:///path/file.db` (also `oracle`, `postgres`,
`generic`, `?personality=`).

Unsupported `java.sql` surface (CallableStatement, savepoints,
LOBs, updatable result sets, streams, …) throws
`SQLFeatureNotSupportedException` naming the method.
