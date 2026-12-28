/*
 * NoSQLServer JDBC bridge v0.1 - Java side.
 * Architecture: Tom Dyer.  Implementation: Muse (Meta), 28 Dec 2026.
 * Thin java.sql driver delegating to the ooRexx front door
 * (src/Jdbc.cls) through RexxBridge / BSF4ooRexx (Rene Flatscher).
 * NOT compiled or run where it was written: no JDK on that box.
 */
package org.alchemy.nosql.jdbc;

import java.io.InputStream;
import java.io.Reader;
import java.math.BigDecimal;
import java.net.URL;
import java.sql.Array;
import java.sql.Blob;
import java.sql.Clob;
import java.sql.Date;
import java.sql.NClob;
import java.sql.ParameterMetaData;
import java.sql.PreparedStatement;
import java.sql.Ref;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.RowId;
import java.sql.SQLException;
import java.sql.SQLFeatureNotSupportedException;
import java.sql.SQLXML;
import java.sql.Time;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.List;
import java.util.TreeMap;

/**
 * java.sql.PreparedStatement.  Setters record ooRexx setter calls;
 * execution hands them to RexxBridge, which drives the real
 * ooRexx PreparedStatement in src/Jdbc.cls.
 */
public final class NoSqlPreparedStatement extends NoSqlStatement implements PreparedStatement {
    private final String sql;
    private final TreeMap<Integer, String> setters = new TreeMap<>();
    private final List<List<String>> batchSetters = new ArrayList<>();

    NoSqlPreparedStatement(NoSqlConnection connection, String sql) {
        super(connection);
        this.sql = sql;
    }

    private List<String> setterList() { return new ArrayList<>(setters.values()); }

    @Override public ResultSet executeQuery() throws SQLException {
        if (!executeInternal(sql, setterList()))
            throw new SQLException("executeQuery called with a statement that does not produce a result set");
        return currentResultSet;
    }
    @Override public int executeUpdate() throws SQLException {
        if (executeInternal(sql, setterList()))
            throw new SQLException("executeUpdate called with a statement that produces a result set");
        return currentUpdateCount;
    }
    @Override public boolean execute() throws SQLException {
        return executeInternal(sql, setterList());
    }
    @Override public long executeLargeUpdate() throws SQLException { return executeUpdate(); }
    @Override public void addBatch() throws SQLException {
        checkOpen();
        batchSetters.add(setterList());
    }
    @Override public void clearBatch() { super.clearBatch(); batchSetters.clear(); }
    @Override public int[] executeBatch() throws SQLException {
        checkOpen();
        List<List<String>> todo = new ArrayList<>(batchSetters);
        batchSetters.clear();
        int[] counts = new int[todo.size()];
        for (int i = 0; i < todo.size(); i++) {
            executeInternal(sql, todo.get(i));
            counts[i] = currentUpdateCount;
        }
        return counts;
    }
    @Override public long[] executeLargeBatch() throws SQLException {
        int[] counts = executeBatch();
        long[] out = new long[counts.length];
        for (int i = 0; i < counts.length; i++) out[i] = counts[i];
        return out;
    }
    @Override public void clearParameters() { setters.clear(); }

    private void set(int index, String rexxCall) { setters.put(index, rexxCall); }

    @Override public void setNull(int parameterIndex, int sqlType) {
        set(parameterIndex, "st~setNull(" + parameterIndex + ", " + sqlType + ")");
    }
    @Override public void setNull(int parameterIndex, int sqlType, String typeName) {
        setNull(parameterIndex, sqlType);
    }
    @Override public void setBoolean(int parameterIndex, boolean x) {
        set(parameterIndex, "st~setBoolean(" + parameterIndex + ", " + (x ? ".true" : ".false") + ")");
    }
    @Override public void setByte(int parameterIndex, byte x) { setInt(parameterIndex, x); }
    @Override public void setShort(int parameterIndex, short x) { setInt(parameterIndex, x); }
    @Override public void setInt(int parameterIndex, int x) {
        set(parameterIndex, "st~setInt(" + parameterIndex + ", " + x + ")");
    }
    @Override public void setLong(int parameterIndex, long x) {
        set(parameterIndex, "st~setLong(" + parameterIndex + ", " + x + ")");
    }
    @Override public void setFloat(int parameterIndex, float x) { setDouble(parameterIndex, x); }
    @Override public void setDouble(int parameterIndex, double x) {
        set(parameterIndex, "st~setDouble(" + parameterIndex + ", " + x + ")");
    }
    @Override public void setBigDecimal(int parameterIndex, BigDecimal x) {
        if (x == null) setNull(parameterIndex, java.sql.Types.DECIMAL);
        else set(parameterIndex, "st~setDouble(" + parameterIndex + ", " + x.toPlainString() + ")");
    }
    @Override public void setString(int parameterIndex, String x) {
        if (x == null) setNull(parameterIndex, java.sql.Types.VARCHAR);
        else set(parameterIndex, "st~setString(" + parameterIndex + ", " + RexxBridge.rexxString(x) + ")");
    }
    @Override public void setNString(int parameterIndex, String value) { setString(parameterIndex, value); }
    @Override public void setDate(int parameterIndex, Date x) {
        if (x == null) setNull(parameterIndex, java.sql.Types.DATE);
        else set(parameterIndex, "st~setDate(" + parameterIndex + ", " + RexxBridge.rexxString(x.toString()) + ")");
    }
    @Override public void setDate(int parameterIndex, Date x, Calendar cal) { setDate(parameterIndex, x); }
    @Override public void setTime(int parameterIndex, Time x) {
        if (x == null) setNull(parameterIndex, java.sql.Types.TIME);
        else set(parameterIndex, "st~setTime(" + parameterIndex + ", " + RexxBridge.rexxString(x.toString()) + ")");
    }
    @Override public void setTime(int parameterIndex, Time x, Calendar cal) { setTime(parameterIndex, x); }
    @Override public void setTimestamp(int parameterIndex, Timestamp x) {
        if (x == null) setNull(parameterIndex, java.sql.Types.TIMESTAMP);
        else set(parameterIndex, "st~setTimestamp(" + parameterIndex + ", " + RexxBridge.rexxString(x.toString()) + ")");
    }
    @Override public void setTimestamp(int parameterIndex, Timestamp x, Calendar cal) { setTimestamp(parameterIndex, x); }
    @Override public void setObject(int parameterIndex, Object x, int targetSqlType) throws SQLException {
        setObject(parameterIndex, x);
    }
    @Override public void setObject(int parameterIndex, Object x, int targetSqlType, int scaleOrLength) throws SQLException {
        setObject(parameterIndex, x);
    }
    @Override public void setObject(int parameterIndex, Object x) throws SQLException {
        if (x == null) setNull(parameterIndex, java.sql.Types.OTHER);
        else if (x instanceof Number) setDouble(parameterIndex, ((Number) x).doubleValue());
        else if (x instanceof Boolean) setBoolean(parameterIndex, (Boolean) x);
        else setString(parameterIndex, x.toString());
    }

    @Override public void setAsciiStream(int parameterIndex, InputStream x, int length) throws SQLException { throw new SQLFeatureNotSupportedException("setAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public void setAsciiStream(int parameterIndex, InputStream x, long length) throws SQLException { throw new SQLFeatureNotSupportedException("setAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public void setAsciiStream(int parameterIndex, InputStream x) throws SQLException { throw new SQLFeatureNotSupportedException("setAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public void setUnicodeStream(int parameterIndex, InputStream x, int length) throws SQLException { throw new SQLFeatureNotSupportedException("setUnicodeStream not implemented in nosql-jdbc v0.1"); }
    @Override public void setBinaryStream(int parameterIndex, InputStream x, int length) throws SQLException { throw new SQLFeatureNotSupportedException("setBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public void setBinaryStream(int parameterIndex, InputStream x, long length) throws SQLException { throw new SQLFeatureNotSupportedException("setBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public void setBinaryStream(int parameterIndex, InputStream x) throws SQLException { throw new SQLFeatureNotSupportedException("setBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public void setCharacterStream(int parameterIndex, Reader reader, int length) throws SQLException { throw new SQLFeatureNotSupportedException("setCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void setCharacterStream(int parameterIndex, Reader reader, long length) throws SQLException { throw new SQLFeatureNotSupportedException("setCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void setCharacterStream(int parameterIndex, Reader reader) throws SQLException { throw new SQLFeatureNotSupportedException("setCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void setNCharacterStream(int parameterIndex, Reader value, long length) throws SQLException { throw new SQLFeatureNotSupportedException("setNCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void setNCharacterStream(int parameterIndex, Reader value) throws SQLException { throw new SQLFeatureNotSupportedException("setNCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void setRef(int parameterIndex, Ref x) throws SQLException { throw new SQLFeatureNotSupportedException("setRef not implemented in nosql-jdbc v0.1"); }
    @Override public void setBlob(int parameterIndex, Blob x) throws SQLException { throw new SQLFeatureNotSupportedException("setBlob not implemented in nosql-jdbc v0.1"); }
    @Override public void setBlob(int parameterIndex, InputStream inputStream, long length) throws SQLException { throw new SQLFeatureNotSupportedException("setBlob not implemented in nosql-jdbc v0.1"); }
    @Override public void setBlob(int parameterIndex, InputStream inputStream) throws SQLException { throw new SQLFeatureNotSupportedException("setBlob not implemented in nosql-jdbc v0.1"); }
    @Override public void setClob(int parameterIndex, Clob x) throws SQLException { throw new SQLFeatureNotSupportedException("setClob not implemented in nosql-jdbc v0.1"); }
    @Override public void setClob(int parameterIndex, Reader reader, long length) throws SQLException { throw new SQLFeatureNotSupportedException("setClob not implemented in nosql-jdbc v0.1"); }
    @Override public void setClob(int parameterIndex, Reader reader) throws SQLException { throw new SQLFeatureNotSupportedException("setClob not implemented in nosql-jdbc v0.1"); }
    @Override public void setNClob(int parameterIndex, NClob value) throws SQLException { throw new SQLFeatureNotSupportedException("setNClob not implemented in nosql-jdbc v0.1"); }
    @Override public void setNClob(int parameterIndex, Reader reader, long length) throws SQLException { throw new SQLFeatureNotSupportedException("setNClob not implemented in nosql-jdbc v0.1"); }
    @Override public void setNClob(int parameterIndex, Reader reader) throws SQLException { throw new SQLFeatureNotSupportedException("setNClob not implemented in nosql-jdbc v0.1"); }
    @Override public void setArray(int parameterIndex, Array x) throws SQLException { throw new SQLFeatureNotSupportedException("setArray not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSetMetaData getMetaData() throws SQLException { throw new SQLFeatureNotSupportedException("getMetaData not implemented in nosql-jdbc v0.1"); }
    @Override public void setURL(int parameterIndex, URL x) throws SQLException { throw new SQLFeatureNotSupportedException("setURL not implemented in nosql-jdbc v0.1"); }
    @Override public ParameterMetaData getParameterMetaData() throws SQLException { throw new SQLFeatureNotSupportedException("getParameterMetaData not implemented in nosql-jdbc v0.1"); }
    @Override public void setRowId(int parameterIndex, RowId x) throws SQLException { throw new SQLFeatureNotSupportedException("setRowId not implemented in nosql-jdbc v0.1"); }
    @Override public void setSQLXML(int parameterIndex, SQLXML xmlObject) throws SQLException { throw new SQLFeatureNotSupportedException("setSQLXML not implemented in nosql-jdbc v0.1"); }
    @Override public void setBytes(int parameterIndex, byte[] x) throws SQLException { throw new SQLFeatureNotSupportedException("setBytes not implemented in nosql-jdbc v0.1"); }
}
