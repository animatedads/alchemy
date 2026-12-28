/*
 * NoSQLServer JDBC bridge v0.1 - Java side.
 * Architecture: Tom Dyer.  Implementation: Muse (Meta), 28 Dec 2026.
 *
 * Thin java.sql driver delegating to the ooRexx front door
 * (src/Jdbc.cls) through the RexxBridge seam, which talks to
 * BSF4ooRexx (Rene Flatscher's ooRexx-Java bridge) by reflection.
 * NOT compiled or run where it was written: no JDK on that box.
 * See ../../../../README.md ("Java side") for compile instructions
 * and named limits.
 */
package org.alchemy.nosql.jdbc;

import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Properties;
import java.util.concurrent.atomic.AtomicLong;

/**
 * Seam between the Java JDBC driver and the ooRexx front door.
 *
 * The intended transport is BSF4ooRexx (Rene Flatscher): a Rexx
 * scripting engine registered with Apache BSF, evaluating ooRexx
 * that loads src/Jdbc.cls and keeps one .Connection per handle in
 * a stem.  BSF is reached by reflection only, so this file compiles
 * without the BSF4ooRexx jar; at runtime, if BSF4ooRexx is not on
 * the classpath, every call fails with a named SQLException rather
 * than pretending a connection exists.
 *
 * Wire format between Java and the Rexx snippet: tab-separated
 * fields, one record per line; first line "OK" or
 * "ERR\tSQLSTATE\tCODE\tMESSAGE"; query results then carry
 * "COLS\tname\ttype..." and one "ROW\tvalue..." per row, with
 * the two-character sequence \\0 for SQL NULL.  Values are
 * backslash-escaped (\\, \t, \n, \r) by the Rexx side.
 *
 * Named limit: this seam was written without a JDK or BSF4ooRexx
 * present and has never been compiled or executed.  Treat the
 * Rexx snippets as a specification to witness, not as proven code.
 */
public final class RexxBridge {

    /** Materialised result of one statement. */
    public static final class BridgeResult {
        public final List<String> columnNames = new ArrayList<>();
        public final List<String> columnTypes = new ArrayList<>();
        public final List<List<String>> rows = new ArrayList<>();
        public int updateCount = -1;
        public boolean isQuery = false;
    }

    private static final AtomicLong NEXT_HANDLE = new AtomicLong(1);
    private final long handle;
    private final String url;
    private final String personality;
    private Object bsfManager;   // org.apache.bsf.BSFManager, via reflection
    private boolean closed = false;

    private RexxBridge(long handle, String url, String personality) {
        this.handle = handle;
        this.url = url;
        this.personality = personality;
    }

    public static String personalityOf(String url) {
        String u = url.toLowerCase();
        if (u.startsWith("jdbc:nosql:oracle:")) return "oracle";
        if (u.startsWith("jdbc:nosql:postgres:")) return "postgres";
        if (u.startsWith("jdbc:nosql:generic:")) return "generic";
        int p = u.indexOf("personality=");
        if (p >= 0) {
            String rest = u.substring(p + "personality=".length());
            int amp = rest.indexOf('&');
            return amp >= 0 ? rest.substring(0, amp) : rest;
        }
        return "db2";
    }

    public static RexxBridge open(String url, Properties info) throws SQLException {
        RexxBridge bridge = new RexxBridge(NEXT_HANDLE.getAndIncrement(), url, personalityOf(url));
        bridge.initBsf();
        String user = info == null ? "" : info.getProperty("user", "");
        String reply = bridge.eval(
            "conn = .DriverManager~getConnection(" + rexxString(url) + ", " + rexxString(user) + ")\n"
            + "jdbcConn." + bridge.handle + " = conn\n"
            + "return 'OK' || '09'x || conn~getEngineName");
        checkOk(reply);
        return bridge;
    }

    private void initBsf() throws SQLException {
        try {
            Class<?> managerClass = Class.forName("org.apache.bsf.BSFManager");
            bsfManager = managerClass.getDeclaredConstructor().newInstance();
            // BSF4ooRexx registers itself as the "rexx" engine when
            // its jar is present; register explicitly for clarity.
            try {
                managerClass.getMethod("registerScriptingEngine", String.class, String.class, String[].class)
                    .invoke(bsfManager, "rexx",
                            "org.rexxla.bsf.engines.rexx.RexxEngine",
                            new String[] { "rex", "rexx", "cls" });
            } catch (ReflectiveOperationException alreadyRegistered) {
                // engine may already be registered by BSF4ooRexx setup
            }
        } catch (ClassNotFoundException e) {
            throw new SQLException(
                "BSF4ooRexx (Rene Flatscher's ooRexx-Java bridge) is not on the classpath; "
                + "the Java side of nosql-jdbc cannot reach the ooRexx front door without it",
                "08001", e);
        } catch (ReflectiveOperationException e) {
            throw new SQLException("could not initialise BSF4ooRexx: " + e, "08001", e);
        }
    }

    /** Evaluate ooRexx with src/Jdbc.cls required; returns its string result. */
    synchronized String eval(String rexxBody) throws SQLException {
        if (closed) throw new SQLException("bridge connection is closed", "08003");
        String script = "::requires \"Jdbc.cls\"\n" + rexxBody + "\n";
        try {
            Object result = bsfManager.getClass()
                .getMethod("eval", String.class, String.class, int.class, int.class, Object.class)
                .invoke(bsfManager, "rexx", "nosql-jdbc", 0, 0, script);
            return result == null ? "" : result.toString();
        } catch (ReflectiveOperationException e) {
            throw new SQLException("BSF4ooRexx eval failed: " + e.getCause(), "HY000", e);
        }
    }

    public static String rexxString(String s) {
        return "'" + s.replace("'", "''") + "'";
    }

    static String checkOk(String reply) throws SQLException {
        if (reply == null) throw new SQLException("empty reply from ooRexx bridge", "HY000");
        String[] lines = reply.split("\n", -1);
        if (lines.length > 0 && lines[0].startsWith("ERR\t")) {
            String[] f = lines[0].split("\t", -1);
            String state = f.length > 1 ? f[1] : "HY000";
            int code = 0;
            try { code = f.length > 2 ? Integer.parseInt(f[2]) : 0; } catch (NumberFormatException ignored) { }
            String msg = f.length > 3 ? f[3] : "ooRexx bridge error";
            throw new SQLException(msg, state, code);
        }
        return reply;
    }

    /**
     * Run one statement.  For a prepared statement, rexxSetterCalls
     * holds one ooRexx setter call per parameter, generated by
     * NoSqlPreparedStatement (e.g. "st~setInt(1, 42)"), so binding
     * semantics live in one place (src/Jdbc.cls).  Null means a
     * plain Statement.
     */
    public BridgeResult execute(String sql, List<String> rexxSetterCalls) throws SQLException {
        StringBuilder rex = new StringBuilder();
        rex.append("signal on syntax name jdbcErr\n");
        rex.append("conn = jdbcConn.").append(handle).append("\n");
        if (rexxSetterCalls == null) {
            rex.append("st = conn~createStatement\n");
            rex.append("isQuery = st~execute(").append(rexxString(sql)).append(")\n");
        } else {
            rex.append("st = conn~prepareStatement(").append(rexxString(sql)).append(")\n");
            for (String setter : rexxSetterCalls) {
                rex.append(setter).append("\n");
            }
            rex.append("isQuery = st~execute\n");
        }
        rex.append("if isQuery then do\n");
        rex.append("  rs = st~getResultSet; md = rs~getMetaData\n");
        rex.append("  out = 'OK' || '0a'x || 'COLS'\n");
        rex.append("  do i = 1 to md~getColumnCount; out = out || '09'x || md~getColumnName(i) || '09'x || md~getColumnTypeName(i); end\n");
        rex.append("  do while rs~next\n");
        rex.append("    out = out || '0a'x || 'ROW'\n");
        rex.append("    do i = 1 to md~getColumnCount\n");
        rex.append("      v = rs~getString(i)\n");
        rex.append("      if rs~wasNull then out = out || '09'x || '\\0'\n");
        rex.append("      else out = out || '09'x || changestr('09'x, changestr('0a'x, changestr('\\', v, '\\\\'), '\\n'), '\\t')\n");
        rex.append("    end\n  end\n  return out\nend\n");
        rex.append("return 'OK' || '0a'x || 'COUNT' || '09'x || st~getUpdateCount\n");
        rex.append("jdbcErr:\n");
        rex.append("  ex = condition('O')['ADDITIONAL'][2]\n");
        rex.append("  return 'ERR' || '09'x || ex~getSQLState || '09'x || ex~getErrorCode || '09'x || ex~getMessage\n");
        return parseResult(checkOk(eval(rex.toString())));
    }

    static BridgeResult parseResult(String reply) {
        BridgeResult r = new BridgeResult();
        for (String line : reply.split("\n", -1)) {
            String[] f = line.split("\t", -1);
            if (f.length == 0) continue;
            switch (f[0]) {
                case "COLS":
                    r.isQuery = true;
                    for (int i = 1; i + 1 < f.length; i += 2) {
                        r.columnNames.add(unescape(f[i]));
                        r.columnTypes.add(unescape(f[i + 1]));
                    }
                    break;
                case "ROW":
                    List<String> row = new ArrayList<>();
                    for (int i = 1; i < f.length; i++) {
                        row.add("\\0".equals(f[i]) ? null : unescape(f[i]));
                    }
                    r.rows.add(row);
                    break;
                case "COUNT":
                    if (f.length > 1) {
                        try { r.updateCount = Integer.parseInt(f[1].trim()); }
                        catch (NumberFormatException ignored) { }
                    }
                    break;
                default:
                    break;
            }
        }
        return r;
    }

    static String unescape(String s) {
        StringBuilder out = new StringBuilder();
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c == '\\' && i + 1 < s.length()) {
                char n = s.charAt(++i);
                switch (n) {
                    case 't': out.append('\t'); break;
                    case 'n': out.append('\n'); break;
                    case 'r': out.append('\r'); break;
                    default: out.append(n); break;
                }
            } else {
                out.append(c);
            }
        }
        return out.toString();
    }

    public void setAutoCommit(boolean autoCommit) throws SQLException {
        checkOk(eval("jdbcConn." + handle + "~setAutoCommit(" + (autoCommit ? ".true" : ".false") + ")\nreturn 'OK'"));
    }

    public void commit() throws SQLException {
        checkOk(eval("jdbcConn." + handle + "~commit\nreturn 'OK'"));
    }

    public void rollback() throws SQLException {
        checkOk(eval("jdbcConn." + handle + "~rollback\nreturn 'OK'"));
    }

    public String engineName() throws SQLException {
        String reply = checkOk(eval("return 'OK' || '09'x || jdbcConn." + handle + "~getEngineName"));
        String[] f = reply.split("\t", -1);
        return f.length > 1 ? f[1] : "";
    }

    public void close() {
        if (closed) return;
        try {
            eval("jdbcConn." + handle + "~close\nreturn 'OK'");
        } catch (SQLException ignored) {
            // closing anyway; the Rexx side drops the stem entry
        }
        closed = true;
    }

    public boolean isClosed() { return closed; }
    public long handle() { return handle; }

    /**
     * Evaluate ooRexx that assigns a ResultSet to variable rs, and
     * materialise it in the same wire format as execute().  Used by
     * DatabaseMetaData catalog methods, whose ooRexx implementations
     * already know the personality pretence.
     */
    public BridgeResult evalResultSet(String rexxBodyAssigningRs) throws SQLException {
        StringBuilder rex = new StringBuilder();
        rex.append("signal on syntax name jdbcErr\n");
        rex.append("conn = jdbcConn.").append(handle).append("\n");
        rex.append(rexxBodyAssigningRs).append("\n");
        rex.append("md = rs~getMetaData\n");
        rex.append("out = 'OK' || '0a'x || 'COLS'\n");
        rex.append("do i = 1 to md~getColumnCount; out = out || '09'x || md~getColumnName(i) || '09'x || md~getColumnTypeName(i); end\n");
        rex.append("do while rs~next\n");
        rex.append("  out = out || '0a'x || 'ROW'\n");
        rex.append("  do i = 1 to md~getColumnCount\n");
        rex.append("    v = rs~getString(i)\n");
        rex.append("    if rs~wasNull then out = out || '09'x || '\\0'\n");
        rex.append("    else out = out || '09'x || changestr('09'x, changestr('0a'x, changestr('\\', v, '\\\\'), '\\n'), '\\t')\n");
        rex.append("  end\nend\nreturn out\n");
        rex.append("jdbcErr:\n");
        rex.append("  ex = condition('O')['ADDITIONAL'][2]\n");
        rex.append("  return 'ERR' || '09'x || ex~getSQLState || '09'x || ex~getErrorCode || '09'x || ex~getMessage\n");
        return parseResult(checkOk(eval(rex.toString())));
    }
    public String url() { return url; }
    public String personality() { return personality; }
}
