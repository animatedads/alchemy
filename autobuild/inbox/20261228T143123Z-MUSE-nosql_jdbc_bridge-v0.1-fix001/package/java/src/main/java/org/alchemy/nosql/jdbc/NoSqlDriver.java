/*
 * NoSQLServer JDBC bridge v0.1 - Java side.
 * Architecture: Tom Dyer.  Implementation: Muse (Meta), 28 Dec 2026.
 * Thin java.sql driver delegating to the ooRexx front door
 * (src/Jdbc.cls) through RexxBridge / BSF4ooRexx (Rene Flatscher).
 * NOT compiled or run where it was written: no JDK on that box.
 */
package org.alchemy.nosql.jdbc;

import java.sql.Connection;
import java.sql.Driver;
import java.sql.DriverManager;
import java.sql.DriverPropertyInfo;
import java.sql.SQLException;
import java.sql.SQLFeatureNotSupportedException;
import java.util.Properties;
import java.util.logging.Logger;

/** java.sql.Driver for jdbc:nosql: URLs. */
public final class NoSqlDriver implements Driver {
    static {
        try {
            DriverManager.registerDriver(new NoSqlDriver());
        } catch (SQLException e) {
            throw new ExceptionInInitializerError(e);
        }
    }

    @Override public Connection connect(String url, Properties info) throws SQLException {
        if (!acceptsURL(url)) return null;
        return new NoSqlConnection(RexxBridge.open(url, info));
    }

    @Override public boolean acceptsURL(String url) {
        return url != null && url.toLowerCase().startsWith("jdbc:nosql:");
    }

    @Override public DriverPropertyInfo[] getPropertyInfo(String url, Properties info) {
        String[] names = { "personality", "user", "schema", "catalog", "mode", "engine", "autocommit" };
        DriverPropertyInfo[] out = new DriverPropertyInfo[names.length];
        for (int i = 0; i < names.length; i++) {
            out[i] = new DriverPropertyInfo(names[i], info == null ? null : info.getProperty(names[i]));
        }
        return out;
    }

    @Override public int getMajorVersion() { return 0; }
    @Override public int getMinorVersion() { return 1; }
    @Override public boolean jdbcCompliant() { return false; }

    @Override public Logger getParentLogger() throws SQLFeatureNotSupportedException {
        throw new SQLFeatureNotSupportedException("getParentLogger not implemented in nosql-jdbc v0.1");
    }
}
