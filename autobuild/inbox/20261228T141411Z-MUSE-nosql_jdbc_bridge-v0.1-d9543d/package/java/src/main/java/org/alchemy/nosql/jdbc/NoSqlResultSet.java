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
import java.sql.Ref;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.RowId;
import java.sql.SQLException;
import java.sql.SQLFeatureNotSupportedException;
import java.sql.SQLWarning;
import java.sql.SQLXML;
import java.sql.Statement;
import java.sql.Time;
import java.sql.Timestamp;
import java.util.Calendar;
import java.util.List;
import java.util.Map;

/** Materialised java.sql.ResultSet over a RexxBridge.BridgeResult. */
public final class NoSqlResultSet implements ResultSet {
    private final Statement statement;
    private final RexxBridge.BridgeResult data;
    private int cursor = 0;           // 0 = before first, rows.size()+1 = after last
    private boolean closed = false;
    private boolean lastWasNull = false;
    private int fetchSize = 0;
    private int fetchDirection = FETCH_FORWARD;

    NoSqlResultSet(Statement statement, RexxBridge.BridgeResult data) {
        this.statement = statement;
        this.data = data;
    }

    private void checkOpen() throws SQLException {
        if (closed) throw new SQLException("result set is closed", "08003");
    }
    private String raw(int columnIndex) throws SQLException {
        checkOpen();
        if (cursor < 1 || cursor > data.rows.size())
            throw new SQLException("result set cursor is not on a row (call next first)");
        if (columnIndex < 1 || columnIndex > data.columnNames.size())
            throw new SQLException("column index out of range: " + columnIndex);
        String v = data.rows.get(cursor - 1).get(columnIndex - 1);
        lastWasNull = (v == null);
        return v;
    }
    private String raw(String columnLabel) throws SQLException {
        return raw(findColumn(columnLabel));
    }

    @Override public boolean next() throws SQLException {
        checkOpen();
        if (cursor < data.rows.size()) { cursor++; return true; }
        cursor = data.rows.size() + 1;
        return false;
    }
    @Override public void close() { closed = true; }
    @Override public boolean isClosed() { return closed; }
    @Override public boolean wasNull() { return lastWasNull; }
    @Override public Statement getStatement() { return statement; }
    @Override public ResultSetMetaData getMetaData() throws SQLException {
        checkOpen();
        return new NoSqlResultSetMetaData(data.columnNames, data.columnTypes);
    }
    @Override public int findColumn(String columnLabel) throws SQLException {
        checkOpen();
        for (int i = 0; i < data.columnNames.size(); i++) {
            if (data.columnNames.get(i).equalsIgnoreCase(columnLabel)) return i + 1;
        }
        throw new SQLException("column label not found: " + columnLabel, "42S22");
    }

    @Override public String getString(int i) throws SQLException { return raw(i); }
    @Override public String getString(String l) throws SQLException { return raw(l); }
    @Override public String getNString(int i) throws SQLException { return raw(i); }
    @Override public String getNString(String l) throws SQLException { return raw(l); }
    @Override public boolean getBoolean(int i) throws SQLException {
        String v = raw(i);
        return v != null && (v.equalsIgnoreCase("true") || v.equals("1"));
    }
    @Override public boolean getBoolean(String l) throws SQLException { return getBoolean(findColumn(l)); }
    @Override public byte getByte(int i) throws SQLException { return (byte) getInt(i); }
    @Override public byte getByte(String l) throws SQLException { return (byte) getInt(l); }
    @Override public short getShort(int i) throws SQLException { return (short) getInt(i); }
    @Override public short getShort(String l) throws SQLException { return (short) getInt(l); }
    @Override public int getInt(int i) throws SQLException {
        String v = raw(i);
        if (v == null) return 0;
        try { return (int) Double.parseDouble(v.trim()); }
        catch (NumberFormatException e) { throw new SQLException("cannot convert '" + v + "' to int", "22018", e); }
    }
    @Override public int getInt(String l) throws SQLException { return getInt(findColumn(l)); }
    @Override public long getLong(int i) throws SQLException {
        String v = raw(i);
        if (v == null) return 0;
        try { return (long) Double.parseDouble(v.trim()); }
        catch (NumberFormatException e) { throw new SQLException("cannot convert '" + v + "' to long", "22018", e); }
    }
    @Override public long getLong(String l) throws SQLException { return getLong(findColumn(l)); }
    @Override public float getFloat(int i) throws SQLException { return (float) getDouble(i); }
    @Override public float getFloat(String l) throws SQLException { return (float) getDouble(l); }
    @Override public double getDouble(int i) throws SQLException {
        String v = raw(i);
        if (v == null) return 0;
        try { return Double.parseDouble(v.trim()); }
        catch (NumberFormatException e) { throw new SQLException("cannot convert '" + v + "' to double", "22018", e); }
    }
    @Override public double getDouble(String l) throws SQLException { return getDouble(findColumn(l)); }
    @Override public BigDecimal getBigDecimal(int i, int scale) throws SQLException { return getBigDecimal(i); }
    @Override public BigDecimal getBigDecimal(String l, int scale) throws SQLException { return getBigDecimal(l); }
    @Override public BigDecimal getBigDecimal(int i) throws SQLException {
        String v = raw(i);
        return v == null ? null : new BigDecimal(v.trim());
    }
    @Override public BigDecimal getBigDecimal(String l) throws SQLException { return getBigDecimal(findColumn(l)); }
    @Override public byte[] getBytes(int i) throws SQLException {
        String v = raw(i);
        return v == null ? null : v.getBytes(java.nio.charset.StandardCharsets.UTF_8);
    }
    @Override public byte[] getBytes(String l) throws SQLException { return getBytes(findColumn(l)); }
    @Override public Date getDate(int i) throws SQLException {
        String v = raw(i);
        return v == null ? null : Date.valueOf(v.substring(0, Math.min(10, v.length())));
    }
    @Override public Date getDate(String l) throws SQLException { return getDate(findColumn(l)); }
    @Override public Date getDate(int i, Calendar cal) throws SQLException { return getDate(i); }
    @Override public Date getDate(String l, Calendar cal) throws SQLException { return getDate(l); }
    @Override public Time getTime(int i) throws SQLException {
        String v = raw(i);
        return v == null ? null : Time.valueOf(v.length() > 8 ? v.substring(v.length() - 8) : v);
    }
    @Override public Time getTime(String l) throws SQLException { return getTime(findColumn(l)); }
    @Override public Time getTime(int i, Calendar cal) throws SQLException { return getTime(i); }
    @Override public Time getTime(String l, Calendar cal) throws SQLException { return getTime(l); }
    @Override public Timestamp getTimestamp(int i) throws SQLException {
        String v = raw(i);
        return v == null ? null : Timestamp.valueOf(v);
    }
    @Override public Timestamp getTimestamp(String l) throws SQLException { return getTimestamp(findColumn(l)); }
    @Override public Timestamp getTimestamp(int i, Calendar cal) throws SQLException { return getTimestamp(i); }
    @Override public Timestamp getTimestamp(String l, Calendar cal) throws SQLException { return getTimestamp(l); }
    @Override public Object getObject(int i) throws SQLException { return raw(i); }
    @Override public Object getObject(String l) throws SQLException { return raw(l); }
    @Override public <T> T getObject(int i, Class<T> type) throws SQLException {
        String v = raw(i);
        if (v == null) return null;
        if (type == String.class) return type.cast(v);
        if (type == Integer.class) return type.cast(getInt(i));
        if (type == Long.class) return type.cast(getLong(i));
        if (type == Double.class) return type.cast(getDouble(i));
        if (type == Boolean.class) return type.cast(getBoolean(i));
        throw new SQLFeatureNotSupportedException("getObject as " + type + " not implemented in nosql-jdbc v0.1");
    }
    @Override public <T> T getObject(String l, Class<T> type) throws SQLException {
        return getObject(findColumn(l), type);
    }
    @Override public SQLWarning getWarnings() { return null; }
    @Override public void clearWarnings() { }

    @Override public void beforeFirst() throws SQLException { checkOpen(); cursor = 0; }
    @Override public void afterLast() throws SQLException { checkOpen(); cursor = data.rows.size() + 1; }
    @Override public boolean first() throws SQLException {
        checkOpen();
        if (data.rows.isEmpty()) return false;
        cursor = 1; return true;
    }
    @Override public boolean last() throws SQLException {
        checkOpen();
        if (data.rows.isEmpty()) return false;
        cursor = data.rows.size(); return true;
    }
    @Override public boolean absolute(int row) throws SQLException {
        checkOpen();
        if (row > 0) {
            if (row > data.rows.size()) { cursor = data.rows.size() + 1; return false; }
            cursor = row; return true;
        }
        if (row < 0) {
            int target = data.rows.size() + row + 1;
            if (target < 1) { cursor = 0; return false; }
            cursor = target; return true;
        }
        cursor = 0; return false;
    }
    @Override public boolean relative(int rows) throws SQLException { return absolute(cursor + rows); }
    @Override public boolean previous() throws SQLException {
        checkOpen();
        if (cursor > 1) { cursor--; return true; }
        cursor = 0; return false;
    }
    @Override public int getRow() throws SQLException {
        return (cursor < 1 || cursor > data.rows.size()) ? 0 : cursor;
    }
    @Override public boolean isBeforeFirst() { return cursor == 0 && !data.rows.isEmpty(); }
    @Override public boolean isAfterLast() { return cursor > data.rows.size() && !data.rows.isEmpty(); }
    @Override public boolean isFirst() { return cursor == 1; }
    @Override public boolean isLast() { return cursor == data.rows.size() && !data.rows.isEmpty(); }
    @Override public void setFetchDirection(int direction) { this.fetchDirection = direction; }
    @Override public int getFetchDirection() { return fetchDirection; }
    @Override public void setFetchSize(int rows) { this.fetchSize = rows; }
    @Override public int getFetchSize() { return fetchSize; }
    @Override public int getType() { return TYPE_SCROLL_INSENSITIVE; }
    @Override public int getConcurrency() { return CONCUR_READ_ONLY; }
    @Override public int getHoldability() { return HOLD_CURSORS_OVER_COMMIT; }
    @Override public boolean rowUpdated() { return false; }
    @Override public boolean rowInserted() { return false; }
    @Override public boolean rowDeleted() { return false; }
    @Override public <T> T unwrap(Class<T> iface) throws SQLException {
        if (iface.isInstance(this)) return iface.cast(this);
        throw new SQLException("not a wrapper for " + iface);
    }
    @Override public boolean isWrapperFor(Class<?> iface) { return iface.isInstance(this); }

    @Override public InputStream getAsciiStream(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public InputStream getAsciiStream(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public InputStream getUnicodeStream(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getUnicodeStream not implemented in nosql-jdbc v0.1"); }
    @Override public InputStream getUnicodeStream(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getUnicodeStream not implemented in nosql-jdbc v0.1"); }
    @Override public InputStream getBinaryStream(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public InputStream getBinaryStream(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public Reader getCharacterStream(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public Reader getCharacterStream(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public Reader getNCharacterStream(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getNCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public Reader getNCharacterStream(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getNCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNull(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("updateNull not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNull(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("updateNull not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBoolean(int columnIndex, boolean x) throws SQLException { throw new SQLFeatureNotSupportedException("updateBoolean not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBoolean(String columnLabel, boolean x) throws SQLException { throw new SQLFeatureNotSupportedException("updateBoolean not implemented in nosql-jdbc v0.1"); }
    @Override public void updateByte(int columnIndex, byte x) throws SQLException { throw new SQLFeatureNotSupportedException("updateByte not implemented in nosql-jdbc v0.1"); }
    @Override public void updateByte(String columnLabel, byte x) throws SQLException { throw new SQLFeatureNotSupportedException("updateByte not implemented in nosql-jdbc v0.1"); }
    @Override public void updateShort(int columnIndex, short x) throws SQLException { throw new SQLFeatureNotSupportedException("updateShort not implemented in nosql-jdbc v0.1"); }
    @Override public void updateShort(String columnLabel, short x) throws SQLException { throw new SQLFeatureNotSupportedException("updateShort not implemented in nosql-jdbc v0.1"); }
    @Override public void updateInt(int columnIndex, int x) throws SQLException { throw new SQLFeatureNotSupportedException("updateInt not implemented in nosql-jdbc v0.1"); }
    @Override public void updateInt(String columnLabel, int x) throws SQLException { throw new SQLFeatureNotSupportedException("updateInt not implemented in nosql-jdbc v0.1"); }
    @Override public void updateLong(int columnIndex, long x) throws SQLException { throw new SQLFeatureNotSupportedException("updateLong not implemented in nosql-jdbc v0.1"); }
    @Override public void updateLong(String columnLabel, long x) throws SQLException { throw new SQLFeatureNotSupportedException("updateLong not implemented in nosql-jdbc v0.1"); }
    @Override public void updateFloat(int columnIndex, float x) throws SQLException { throw new SQLFeatureNotSupportedException("updateFloat not implemented in nosql-jdbc v0.1"); }
    @Override public void updateFloat(String columnLabel, float x) throws SQLException { throw new SQLFeatureNotSupportedException("updateFloat not implemented in nosql-jdbc v0.1"); }
    @Override public void updateDouble(int columnIndex, double x) throws SQLException { throw new SQLFeatureNotSupportedException("updateDouble not implemented in nosql-jdbc v0.1"); }
    @Override public void updateDouble(String columnLabel, double x) throws SQLException { throw new SQLFeatureNotSupportedException("updateDouble not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBigDecimal(int columnIndex, BigDecimal x) throws SQLException { throw new SQLFeatureNotSupportedException("updateBigDecimal not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBigDecimal(String columnLabel, BigDecimal x) throws SQLException { throw new SQLFeatureNotSupportedException("updateBigDecimal not implemented in nosql-jdbc v0.1"); }
    @Override public void updateString(int columnIndex, String x) throws SQLException { throw new SQLFeatureNotSupportedException("updateString not implemented in nosql-jdbc v0.1"); }
    @Override public void updateString(String columnLabel, String x) throws SQLException { throw new SQLFeatureNotSupportedException("updateString not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBytes(int columnIndex, byte[] x) throws SQLException { throw new SQLFeatureNotSupportedException("updateBytes not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBytes(String columnLabel, byte[] x) throws SQLException { throw new SQLFeatureNotSupportedException("updateBytes not implemented in nosql-jdbc v0.1"); }
    @Override public void updateDate(int columnIndex, Date x) throws SQLException { throw new SQLFeatureNotSupportedException("updateDate not implemented in nosql-jdbc v0.1"); }
    @Override public void updateDate(String columnLabel, Date x) throws SQLException { throw new SQLFeatureNotSupportedException("updateDate not implemented in nosql-jdbc v0.1"); }
    @Override public void updateTime(int columnIndex, Time x) throws SQLException { throw new SQLFeatureNotSupportedException("updateTime not implemented in nosql-jdbc v0.1"); }
    @Override public void updateTime(String columnLabel, Time x) throws SQLException { throw new SQLFeatureNotSupportedException("updateTime not implemented in nosql-jdbc v0.1"); }
    @Override public void updateTimestamp(int columnIndex, Timestamp x) throws SQLException { throw new SQLFeatureNotSupportedException("updateTimestamp not implemented in nosql-jdbc v0.1"); }
    @Override public void updateTimestamp(String columnLabel, Timestamp x) throws SQLException { throw new SQLFeatureNotSupportedException("updateTimestamp not implemented in nosql-jdbc v0.1"); }
    @Override public void updateAsciiStream(int columnIndex, InputStream x) throws SQLException { throw new SQLFeatureNotSupportedException("updateAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateAsciiStream(String columnLabel, InputStream x) throws SQLException { throw new SQLFeatureNotSupportedException("updateAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBinaryStream(int columnIndex, InputStream x) throws SQLException { throw new SQLFeatureNotSupportedException("updateBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBinaryStream(String columnLabel, InputStream x) throws SQLException { throw new SQLFeatureNotSupportedException("updateBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateCharacterStream(int columnIndex, Reader x) throws SQLException { throw new SQLFeatureNotSupportedException("updateCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateCharacterStream(String columnLabel, Reader x) throws SQLException { throw new SQLFeatureNotSupportedException("updateCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateObject(int columnIndex, Object x) throws SQLException { throw new SQLFeatureNotSupportedException("updateObject not implemented in nosql-jdbc v0.1"); }
    @Override public void updateObject(String columnLabel, Object x) throws SQLException { throw new SQLFeatureNotSupportedException("updateObject not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNString(int columnIndex, String x) throws SQLException { throw new SQLFeatureNotSupportedException("updateNString not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNString(String columnLabel, String x) throws SQLException { throw new SQLFeatureNotSupportedException("updateNString not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNCharacterStream(int columnIndex, Reader x) throws SQLException { throw new SQLFeatureNotSupportedException("updateNCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNCharacterStream(String columnLabel, Reader x) throws SQLException { throw new SQLFeatureNotSupportedException("updateNCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateObject(int columnIndex, Object x, int scaleOrLength) throws SQLException { throw new SQLFeatureNotSupportedException("updateObject not implemented in nosql-jdbc v0.1"); }
    @Override public void updateObject(String columnLabel, Object x, int scaleOrLength) throws SQLException { throw new SQLFeatureNotSupportedException("updateObject not implemented in nosql-jdbc v0.1"); }
    @Override public void updateAsciiStream(int columnIndex, InputStream x, int length) throws SQLException { throw new SQLFeatureNotSupportedException("updateAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateAsciiStream(String columnLabel, InputStream x, int length) throws SQLException { throw new SQLFeatureNotSupportedException("updateAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateAsciiStream(int columnIndex, InputStream x, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateAsciiStream(String columnLabel, InputStream x, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateAsciiStream(int columnIndex, InputStream x) throws SQLException { throw new SQLFeatureNotSupportedException("updateAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateAsciiStream(String columnLabel, InputStream x) throws SQLException { throw new SQLFeatureNotSupportedException("updateAsciiStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBinaryStream(int columnIndex, InputStream x, int length) throws SQLException { throw new SQLFeatureNotSupportedException("updateBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBinaryStream(String columnLabel, InputStream x, int length) throws SQLException { throw new SQLFeatureNotSupportedException("updateBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBinaryStream(int columnIndex, InputStream x, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBinaryStream(String columnLabel, InputStream x, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBinaryStream(int columnIndex, InputStream x) throws SQLException { throw new SQLFeatureNotSupportedException("updateBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBinaryStream(String columnLabel, InputStream x) throws SQLException { throw new SQLFeatureNotSupportedException("updateBinaryStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateCharacterStream(int columnIndex, Reader x, int length) throws SQLException { throw new SQLFeatureNotSupportedException("updateCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateCharacterStream(String columnLabel, Reader x, int length) throws SQLException { throw new SQLFeatureNotSupportedException("updateCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateCharacterStream(int columnIndex, Reader x, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateCharacterStream(String columnLabel, Reader x, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateCharacterStream(int columnIndex, Reader x) throws SQLException { throw new SQLFeatureNotSupportedException("updateCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateCharacterStream(String columnLabel, Reader x) throws SQLException { throw new SQLFeatureNotSupportedException("updateCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNCharacterStream(int columnIndex, Reader x, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateNCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNCharacterStream(String columnLabel, Reader x, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateNCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNCharacterStream(int columnIndex, Reader x) throws SQLException { throw new SQLFeatureNotSupportedException("updateNCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNCharacterStream(String columnLabel, Reader x) throws SQLException { throw new SQLFeatureNotSupportedException("updateNCharacterStream not implemented in nosql-jdbc v0.1"); }
    @Override public void insertRow() throws SQLException { throw new SQLFeatureNotSupportedException("insertRow not implemented in nosql-jdbc v0.1"); }
    @Override public void updateRow() throws SQLException { throw new SQLFeatureNotSupportedException("updateRow not implemented in nosql-jdbc v0.1"); }
    @Override public void deleteRow() throws SQLException { throw new SQLFeatureNotSupportedException("deleteRow not implemented in nosql-jdbc v0.1"); }
    @Override public void refreshRow() throws SQLException { throw new SQLFeatureNotSupportedException("refreshRow not implemented in nosql-jdbc v0.1"); }
    @Override public void cancelRowUpdates() throws SQLException { throw new SQLFeatureNotSupportedException("cancelRowUpdates not implemented in nosql-jdbc v0.1"); }
    @Override public void moveToInsertRow() throws SQLException { throw new SQLFeatureNotSupportedException("moveToInsertRow not implemented in nosql-jdbc v0.1"); }
    @Override public void moveToCurrentRow() throws SQLException { throw new SQLFeatureNotSupportedException("moveToCurrentRow not implemented in nosql-jdbc v0.1"); }
    @Override public String getCursorName() throws SQLException { throw new SQLFeatureNotSupportedException("getCursorName not implemented in nosql-jdbc v0.1"); }
    @Override public Array getArray(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getArray not implemented in nosql-jdbc v0.1"); }
    @Override public Array getArray(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getArray not implemented in nosql-jdbc v0.1"); }
    @Override public Blob getBlob(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getBlob not implemented in nosql-jdbc v0.1"); }
    @Override public Blob getBlob(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getBlob not implemented in nosql-jdbc v0.1"); }
    @Override public Clob getClob(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getClob not implemented in nosql-jdbc v0.1"); }
    @Override public Clob getClob(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getClob not implemented in nosql-jdbc v0.1"); }
    @Override public Ref getRef(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getRef not implemented in nosql-jdbc v0.1"); }
    @Override public Ref getRef(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getRef not implemented in nosql-jdbc v0.1"); }
    @Override public URL getURL(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getURL not implemented in nosql-jdbc v0.1"); }
    @Override public URL getURL(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getURL not implemented in nosql-jdbc v0.1"); }
    @Override public RowId getRowId(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getRowId not implemented in nosql-jdbc v0.1"); }
    @Override public RowId getRowId(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getRowId not implemented in nosql-jdbc v0.1"); }
    @Override public void updateRowId(int columnIndex, RowId x) throws SQLException { throw new SQLFeatureNotSupportedException("updateRowId not implemented in nosql-jdbc v0.1"); }
    @Override public void updateRowId(String columnLabel, RowId x) throws SQLException { throw new SQLFeatureNotSupportedException("updateRowId not implemented in nosql-jdbc v0.1"); }
    @Override public NClob getNClob(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getNClob not implemented in nosql-jdbc v0.1"); }
    @Override public NClob getNClob(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getNClob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNClob(int columnIndex, NClob x) throws SQLException { throw new SQLFeatureNotSupportedException("updateNClob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNClob(String columnLabel, NClob x) throws SQLException { throw new SQLFeatureNotSupportedException("updateNClob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNClob(int columnIndex, Reader reader, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateNClob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNClob(String columnLabel, Reader reader, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateNClob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNClob(int columnIndex, Reader reader) throws SQLException { throw new SQLFeatureNotSupportedException("updateNClob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateNClob(String columnLabel, Reader reader) throws SQLException { throw new SQLFeatureNotSupportedException("updateNClob not implemented in nosql-jdbc v0.1"); }
    @Override public SQLXML getSQLXML(int columnIndex) throws SQLException { throw new SQLFeatureNotSupportedException("getSQLXML not implemented in nosql-jdbc v0.1"); }
    @Override public SQLXML getSQLXML(String columnLabel) throws SQLException { throw new SQLFeatureNotSupportedException("getSQLXML not implemented in nosql-jdbc v0.1"); }
    @Override public void updateSQLXML(int columnIndex, SQLXML xmlObject) throws SQLException { throw new SQLFeatureNotSupportedException("updateSQLXML not implemented in nosql-jdbc v0.1"); }
    @Override public void updateSQLXML(String columnLabel, SQLXML xmlObject) throws SQLException { throw new SQLFeatureNotSupportedException("updateSQLXML not implemented in nosql-jdbc v0.1"); }
    @Override public void updateClob(int columnIndex, Clob x) throws SQLException { throw new SQLFeatureNotSupportedException("updateClob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateClob(String columnLabel, Clob x) throws SQLException { throw new SQLFeatureNotSupportedException("updateClob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateClob(int columnIndex, Reader reader, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateClob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateClob(String columnLabel, Reader reader, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateClob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateClob(int columnIndex, Reader reader) throws SQLException { throw new SQLFeatureNotSupportedException("updateClob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateClob(String columnLabel, Reader reader) throws SQLException { throw new SQLFeatureNotSupportedException("updateClob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBlob(int columnIndex, Blob x) throws SQLException { throw new SQLFeatureNotSupportedException("updateBlob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBlob(String columnLabel, Blob x) throws SQLException { throw new SQLFeatureNotSupportedException("updateBlob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBlob(int columnIndex, InputStream inputStream, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateBlob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBlob(String columnLabel, InputStream inputStream, long length) throws SQLException { throw new SQLFeatureNotSupportedException("updateBlob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBlob(int columnIndex, InputStream inputStream) throws SQLException { throw new SQLFeatureNotSupportedException("updateBlob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateBlob(String columnLabel, InputStream inputStream) throws SQLException { throw new SQLFeatureNotSupportedException("updateBlob not implemented in nosql-jdbc v0.1"); }
    @Override public void updateArray(int columnIndex, Array x) throws SQLException { throw new SQLFeatureNotSupportedException("updateArray not implemented in nosql-jdbc v0.1"); }
    @Override public void updateArray(String columnLabel, Array x) throws SQLException { throw new SQLFeatureNotSupportedException("updateArray not implemented in nosql-jdbc v0.1"); }
    @Override public void updateRef(int columnIndex, Ref x) throws SQLException { throw new SQLFeatureNotSupportedException("updateRef not implemented in nosql-jdbc v0.1"); }
    @Override public void updateRef(String columnLabel, Ref x) throws SQLException { throw new SQLFeatureNotSupportedException("updateRef not implemented in nosql-jdbc v0.1"); }
    @Override public Object getObject(int columnIndex, Map<String, Class<?>> map) throws SQLException { throw new SQLFeatureNotSupportedException("getObject not implemented in nosql-jdbc v0.1"); }
    @Override public Object getObject(String columnLabel, Map<String, Class<?>> map) throws SQLException { throw new SQLFeatureNotSupportedException("getObject not implemented in nosql-jdbc v0.1"); }
}
