/*
 * NoSQLServer JDBC bridge v0.1 - Java side.
 * Architecture: Tom Dyer.  Implementation: Muse (Meta), 28 Dec 2026.
 * Thin java.sql driver delegating to the ooRexx front door
 * (src/Jdbc.cls) through RexxBridge / BSF4ooRexx (Rene Flatscher).
 * NOT compiled or run where it was written: no JDK on that box.
 */
package org.alchemy.nosql.jdbc;

import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Types;
import java.util.List;

/** java.sql.ResultSetMetaData over bridge column names/type names. */
public final class NoSqlResultSetMetaData implements ResultSetMetaData {
    private final List<String> names;
    private final List<String> types;

    NoSqlResultSetMetaData(List<String> names, List<String> types) {
        this.names = names;
        this.types = types;
    }

    private String typeName(int column) throws SQLException {
        if (column < 1 || column > names.size())
            throw new SQLException("column index out of range: " + column);
        return column - 1 < types.size() ? types.get(column - 1) : "VARCHAR";
    }

    @Override public int getColumnCount() { return names.size(); }
    @Override public boolean isAutoIncrement(int column) { return false; }
    @Override public boolean isCaseSensitive(int column) throws SQLException {
        return getColumnType(column) == Types.VARCHAR;
    }
    @Override public boolean isSearchable(int column) { return true; }
    @Override public boolean isCurrency(int column) { return false; }
    @Override public int isNullable(int column) { return columnNullableUnknown; }
    @Override public boolean isSigned(int column) throws SQLException {
        int t = getColumnType(column);
        return t == Types.INTEGER || t == Types.BIGINT || t == Types.DOUBLE || t == Types.DECIMAL;
    }
    @Override public int getColumnDisplaySize(int column) throws SQLException {
        switch (getColumnType(column)) {
            case Types.INTEGER: return 10;
            case Types.BIGINT: return 19;
            case Types.DATE: return 10;
            case Types.TIMESTAMP: return 26;
            default: return 255;
        }
    }
    @Override public String getColumnLabel(int column) throws SQLException { return getColumnName(column); }
    @Override public String getColumnName(int column) throws SQLException {
        if (column < 1 || column > names.size())
            throw new SQLException("column index out of range: " + column);
        return names.get(column - 1);
    }
    @Override public String getSchemaName(int column) { return ""; }
    @Override public int getPrecision(int column) throws SQLException { return getColumnDisplaySize(column); }
    @Override public int getScale(int column) { return 0; }
    @Override public String getTableName(int column) { return ""; }
    @Override public String getCatalogName(int column) { return ""; }
    @Override public int getColumnType(int column) throws SQLException {
        String t = typeName(column).toUpperCase();
        if (t.contains("TIMESTAMP")) return Types.TIMESTAMP;
        if (t.equals("DATE")) return Types.DATE;
        if (t.contains("TIME")) return Types.TIME;
        if (t.contains("BOOL")) return Types.BOOLEAN;
        if (t.contains("BLOB")) return Types.BLOB;
        if (t.contains("BIGINT") || t.equals("INT8")) return Types.BIGINT;
        if (t.contains("INT")) return Types.INTEGER;
        if (t.contains("DOUBLE") || t.contains("REAL") || t.contains("FLOAT")) return Types.DOUBLE;
        if (t.contains("DECIMAL") || t.contains("NUMERIC") || t.contains("NUMBER")) return Types.DECIMAL;
        return Types.VARCHAR;
    }
    @Override public String getColumnTypeName(int column) throws SQLException { return typeName(column); }
    @Override public boolean isReadOnly(int column) { return false; }
    @Override public boolean isWritable(int column) { return true; }
    @Override public boolean isDefinitelyWritable(int column) { return false; }
    @Override public String getColumnClassName(int column) throws SQLException {
        switch (getColumnType(column)) {
            case Types.INTEGER: return "java.lang.Integer";
            case Types.BIGINT: return "java.lang.Long";
            case Types.DOUBLE: case Types.DECIMAL: return "java.lang.Double";
            case Types.BOOLEAN: return "java.lang.Boolean";
            case Types.DATE: return "java.sql.Date";
            case Types.TIMESTAMP: return "java.sql.Timestamp";
            default: return "java.lang.String";
        }
    }
    @Override public <T> T unwrap(Class<T> iface) throws SQLException {
        if (iface.isInstance(this)) return iface.cast(this);
        throw new SQLException("not a wrapper for " + iface);
    }
    @Override public boolean isWrapperFor(Class<?> iface) { return iface.isInstance(this); }
}
