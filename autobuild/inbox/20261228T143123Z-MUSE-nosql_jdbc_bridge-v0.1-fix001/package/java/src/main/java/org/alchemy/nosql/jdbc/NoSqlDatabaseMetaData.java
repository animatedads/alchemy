/*
 * NoSQLServer JDBC bridge v0.1 - Java side.
 * Architecture: Tom Dyer.  Implementation: Muse (Meta), 28 Dec 2026.
 * Thin java.sql driver delegating to the ooRexx front door
 * (src/Jdbc.cls) through RexxBridge / BSF4ooRexx (Rene Flatscher).
 * NOT compiled or run where it was written: no JDK on that box.
 */
package org.alchemy.nosql.jdbc;

import java.sql.Connection;
import java.sql.DatabaseMetaData;
import java.sql.ResultSet;
import java.sql.RowIdLifetime;
import java.sql.SQLException;
import java.sql.SQLFeatureNotSupportedException;

/**
 * java.sql.DatabaseMetaData.  Product pretence mirrors
 * src/Jdbc.cls; catalog result sets are produced by the ooRexx
 * DatabaseMetaData through RexxBridge.evalResultSet, so the two
 * sides cannot drift on table/column listing.  The truth about
 * the engine is RexxBridge.engineName(), not the product name.
 */
public final class NoSqlDatabaseMetaData implements DatabaseMetaData {
    private final NoSqlConnection connection;

    NoSqlDatabaseMetaData(NoSqlConnection connection) { this.connection = connection; }

    private String personality() { return connection.bridge().personality(); }

    @Override public String getURL() { return connection.bridge().url(); }
    @Override public String getUserName() {
        switch (personality()) {
            case "oracle": return "SYSTEM";
            case "postgres": return "postgres";
            case "generic": return "NOSQL";
            default: return "DB2INST1";
        }
    }
    @Override public String getDatabaseProductName() {
        switch (personality()) {
            case "oracle": return "Oracle";
            case "postgres": return "PostgreSQL";
            case "generic": return "NoSQLServer";
            default: return "DB2/LINUXX8664";
        }
    }
    @Override public String getDatabaseProductVersion() {
        switch (personality()) {
            case "oracle": return "Oracle Database 19c Enterprise Edition Release 19.0.0.0.0 - Production";
            case "postgres": return "16.2";
            case "generic": return "0.94-dev5 (nosql-jdbc bridge 0.1)";
            default: return "SQL110570";
        }
    }
    @Override public String getDriverName() { return "NoSQLServer JDBC Bridge (Java/BSF4ooRexx)"; }
    @Override public String getDriverVersion() { return "0.1"; }
    @Override public String getIdentifierQuoteString() { return "\""; }
    @Override public String getSQLKeywords() {
        switch (personality()) {
            case "oracle": return "CONNECT,DUAL,LEVEL,MINUS,ROWNUM,START,SYSDATE";
            case "postgres": return "ILIKE,RETURNING,SERIAL,VACUUM";
            case "generic": return "";
            default: return "CURRENT,FETCH,FIRST,ONLY,OPTIMIZE,ROW,ROWS,SYSDUMMY1,UR,CS,RS,RR";
        }
    }
    @Override public String getNumericFunctions() { return "ABS,CEILING,FLOOR,MOD,ROUND,SQRT"; }
    @Override public String getStringFunctions() { return "CONCAT,LENGTH,LOWER,UPPER,SUBSTR,TRIM"; }
    @Override public String getSystemFunctions() { return "USER"; }
    @Override public String getTimeDateFunctions() { return "CURRENT_DATE,CURRENT_TIME,CURRENT_TIMESTAMP"; }
    @Override public String getSearchStringEscape() { return "\\"; }
    @Override public String getExtraNameCharacters() { return "_$#"; }
    @Override public String getSchemaTerm() { return personality().equals("postgres") ? "schema" : "SCHEMA"; }
    @Override public String getProcedureTerm() { return "PROCEDURE"; }
    @Override public String getCatalogTerm() {
        switch (personality()) {
            case "oracle": return "";
            case "postgres": return "database";
            default: return "DATABASE";
        }
    }
    @Override public String getCatalogSeparator() { return "."; }
    @Override public Connection getConnection() { return connection; }
    @Override public RowIdLifetime getRowIdLifetime() { return RowIdLifetime.ROWID_UNSUPPORTED; }
    @Override public long getMaxLogicalLobSize() { return 0; }

    private ResultSet catalogResult(String rexxCall) throws SQLException {
        RexxBridge.BridgeResult r = connection.bridge().evalResultSet(
            "md = conn~getMetaData\nrs = " + rexxCall);
        return new NoSqlResultSet(null, r);
    }
    private static String rexxArg(String s) {
        return s == null ? ".nil" : RexxBridge.rexxString(s);
    }

    @Override public ResultSet getTables(String catalog, String schemaPattern,
                                         String tableNamePattern, String[] types) throws SQLException {
        String typesArg = ".nil";
        if (types != null) {
            StringBuilder sb = new StringBuilder(".array~of(");
            for (int i = 0; i < types.length; i++) {
                if (i > 0) sb.append(", ");
                sb.append(RexxBridge.rexxString(types[i]));
            }
            typesArg = sb.append(")").toString();
        }
        return catalogResult("md~getTables(" + rexxArg(catalog) + ", " + rexxArg(schemaPattern)
            + ", " + rexxArg(tableNamePattern) + ", " + typesArg + ")");
    }
    @Override public ResultSet getColumns(String catalog, String schemaPattern,
                                          String tableNamePattern, String columnNamePattern) throws SQLException {
        return catalogResult("md~getColumns(" + rexxArg(catalog) + ", " + rexxArg(schemaPattern)
            + ", " + rexxArg(tableNamePattern) + ", " + rexxArg(columnNamePattern) + ")");
    }
    @Override public ResultSet getPrimaryKeys(String catalog, String schema, String table) throws SQLException {
        return catalogResult("md~getPrimaryKeys(" + rexxArg(catalog) + ", " + rexxArg(schema)
            + ", " + rexxArg(table) + ")");
    }
    @Override public ResultSet getSchemas() throws SQLException {
        return catalogResult("md~getSchemas");
    }
    @Override public ResultSet getSchemas(String catalog, String schemaPattern) throws SQLException {
        return catalogResult("md~getSchemas");
    }
    @Override public ResultSet getCatalogs() throws SQLException {
        return catalogResult("md~getCatalogs");
    }
    @Override public ResultSet getTableTypes() throws SQLException {
        return catalogResult("md~getTableTypes");
    }
    @Override public ResultSet getTypeInfo() throws SQLException {
        return catalogResult("md~getTypeInfo");
    }
    @Override public <T> T unwrap(Class<T> iface) throws SQLException {
        if (iface.isInstance(this)) return iface.cast(this);
        throw new SQLException("not a wrapper for " + iface);
    }
    @Override public boolean isWrapperFor(Class<?> iface) { return iface.isInstance(this); }

    @Override public boolean allProceduresAreCallable() throws SQLException { return false; }
    @Override public boolean allTablesAreSelectable() throws SQLException { return true; }
    @Override public boolean isReadOnly() throws SQLException { return connection.isReadOnly(); }
    @Override public boolean nullsAreSortedHigh() throws SQLException { return personality().equals("oracle") || personality().equals("postgres"); }
    @Override public boolean nullsAreSortedLow() throws SQLException { return personality().equals("db2"); }
    @Override public boolean nullsAreSortedAtStart() throws SQLException { return false; }
    @Override public boolean nullsAreSortedAtEnd() throws SQLException { return false; }
    @Override public boolean usesLocalFiles() throws SQLException { return true; }
    @Override public boolean usesLocalFilePerTable() throws SQLException { return false; }
    @Override public boolean supportsMixedCaseIdentifiers() throws SQLException { return true; }
    @Override public boolean storesUpperCaseIdentifiers() throws SQLException { return personality().equals("db2") || personality().equals("oracle"); }
    @Override public boolean storesLowerCaseIdentifiers() throws SQLException { return personality().equals("postgres"); }
    @Override public boolean storesMixedCaseIdentifiers() throws SQLException { return personality().equals("generic"); }
    @Override public boolean supportsMixedCaseQuotedIdentifiers() throws SQLException { return false; }
    @Override public boolean storesUpperCaseQuotedIdentifiers() throws SQLException { return false; }
    @Override public boolean storesLowerCaseQuotedIdentifiers() throws SQLException { return false; }
    @Override public boolean storesMixedCaseQuotedIdentifiers() throws SQLException { return false; }
    @Override public boolean supportsAlterTableWithAddColumn() throws SQLException { return true; }
    @Override public boolean supportsAlterTableWithDropColumn() throws SQLException { return true; }
    @Override public boolean supportsColumnAliasing() throws SQLException { return true; }
    @Override public boolean nullPlusNonNullIsNull() throws SQLException { return true; }
    @Override public boolean supportsTableCorrelationNames() throws SQLException { return true; }
    @Override public boolean supportsDifferentTableCorrelationNames() throws SQLException { return true; }
    @Override public boolean supportsExpressionsInOrderBy() throws SQLException { return true; }
    @Override public boolean supportsOrderByUnrelated() throws SQLException { return true; }
    @Override public boolean supportsGroupBy() throws SQLException { return true; }
    @Override public boolean supportsGroupByUnrelated() throws SQLException { return true; }
    @Override public boolean supportsGroupByBeyondSelect() throws SQLException { return true; }
    @Override public boolean supportsLikeEscapeClause() throws SQLException { return true; }
    @Override public boolean supportsMultipleResultSets() throws SQLException { return false; }
    @Override public boolean supportsMultipleTransactions() throws SQLException { return true; }
    @Override public boolean supportsNonNullableColumns() throws SQLException { return true; }
    @Override public boolean supportsMinimumSQLGrammar() throws SQLException { return true; }
    @Override public boolean supportsCoreSQLGrammar() throws SQLException { return true; }
    @Override public boolean supportsExtendedSQLGrammar() throws SQLException { return false; }
    @Override public boolean supportsANSI92EntryLevelSQL() throws SQLException { return true; }
    @Override public boolean supportsANSI92IntermediateSQL() throws SQLException { return false; }
    @Override public boolean supportsANSI92FullSQL() throws SQLException { return false; }
    @Override public boolean supportsIntegrityEnhancementFacility() throws SQLException { return true; }
    @Override public boolean supportsOuterJoins() throws SQLException { return true; }
    @Override public boolean supportsFullOuterJoins() throws SQLException { return true; }
    @Override public boolean supportsLimitedOuterJoins() throws SQLException { return true; }
    @Override public boolean isCatalogAtStart() throws SQLException { return true; }
    @Override public boolean supportsSchemasInDataManipulation() throws SQLException { return true; }
    @Override public boolean supportsSchemasInProcedureCalls() throws SQLException { return false; }
    @Override public boolean supportsSchemasInTableDefinitions() throws SQLException { return false; }
    @Override public boolean supportsSchemasInIndexDefinitions() throws SQLException { return false; }
    @Override public boolean supportsSchemasInPrivilegeDefinitions() throws SQLException { return false; }
    @Override public boolean supportsCatalogsInDataManipulation() throws SQLException { return false; }
    @Override public boolean supportsCatalogsInProcedureCalls() throws SQLException { return false; }
    @Override public boolean supportsCatalogsInTableDefinitions() throws SQLException { return false; }
    @Override public boolean supportsCatalogsInIndexDefinitions() throws SQLException { return false; }
    @Override public boolean supportsCatalogsInPrivilegeDefinitions() throws SQLException { return false; }
    @Override public boolean supportsPositionedDelete() throws SQLException { return true; }
    @Override public boolean supportsPositionedUpdate() throws SQLException { return true; }
    @Override public boolean supportsSelectForUpdate() throws SQLException { return true; }
    @Override public boolean supportsStoredProcedures() throws SQLException { return false; }
    @Override public boolean supportsSubqueriesInComparisons() throws SQLException { return true; }
    @Override public boolean supportsSubqueriesInExists() throws SQLException { return true; }
    @Override public boolean supportsSubqueriesInIns() throws SQLException { return true; }
    @Override public boolean supportsSubqueriesInQuantifieds() throws SQLException { return true; }
    @Override public boolean supportsCorrelatedSubqueries() throws SQLException { return true; }
    @Override public boolean supportsUnion() throws SQLException { return true; }
    @Override public boolean supportsUnionAll() throws SQLException { return true; }
    @Override public boolean supportsOpenCursorsAcrossCommit() throws SQLException { return true; }
    @Override public boolean supportsOpenCursorsAcrossRollback() throws SQLException { return true; }
    @Override public boolean supportsOpenStatementsAcrossCommit() throws SQLException { return true; }
    @Override public boolean supportsOpenStatementsAcrossRollback() throws SQLException { return true; }
    @Override public boolean doesMaxRowSizeIncludeBlobs() throws SQLException { return false; }
    @Override public boolean supportsTransactions() throws SQLException { return true; }
    @Override public boolean supportsDataDefinitionAndDataManipulationTransactions() throws SQLException { return true; }
    @Override public boolean supportsDataManipulationTransactionsOnly() throws SQLException { return false; }
    @Override public boolean dataDefinitionCausesTransactionCommit() throws SQLException { return false; }
    @Override public boolean dataDefinitionIgnoredInTransactions() throws SQLException { return false; }
    @Override public boolean ownUpdatesAreVisible() throws SQLException { return false; }
    @Override public boolean ownDeletesAreVisible() throws SQLException { return false; }
    @Override public boolean ownInsertsAreVisible() throws SQLException { return false; }
    @Override public boolean othersUpdatesAreVisible() throws SQLException { return false; }
    @Override public boolean othersDeletesAreVisible() throws SQLException { return false; }
    @Override public boolean othersInsertsAreVisible() throws SQLException { return false; }
    @Override public boolean updatesAreDetected() throws SQLException { return false; }
    @Override public boolean deletesAreDetected() throws SQLException { return false; }
    @Override public boolean insertsAreDetected() throws SQLException { return false; }
    @Override public boolean supportsBatchUpdates() throws SQLException { return true; }
    @Override public boolean supportsSavepoints() throws SQLException { return false; }
    @Override public boolean supportsNamedParameters() throws SQLException { return false; }
    @Override public boolean supportsMultipleOpenResults() throws SQLException { return true; }
    @Override public boolean supportsGetGeneratedKeys() throws SQLException { return true; }
    @Override public boolean locatorsUpdateCopy() throws SQLException { return false; }
    @Override public boolean supportsStatementPooling() throws SQLException { return false; }
    @Override public boolean supportsStoredFunctionsUsingCallSyntax() throws SQLException { return false; }
    @Override public boolean autoCommitFailureClosesAllResultSets() throws SQLException { return false; }
    @Override public boolean generatedKeyAlwaysReturned() throws SQLException { return false; }
    @Override public boolean supportsRefCursors() throws SQLException { return false; }
    @Override public int getDriverMajorVersion() throws SQLException { return 0; }
    @Override public int getDriverMinorVersion() throws SQLException { return 1; }
    @Override public int getMaxBinaryLiteralLength() throws SQLException { return 0; }
    @Override public int getMaxCharLiteralLength() throws SQLException { return 0; }
    @Override public int getMaxColumnNameLength() throws SQLException { return personality().equals("postgres") ? 63 : 128; }
    @Override public int getMaxColumnsInGroupBy() throws SQLException { return 0; }
    @Override public int getMaxColumnsInIndex() throws SQLException { return 0; }
    @Override public int getMaxColumnsInOrderBy() throws SQLException { return 0; }
    @Override public int getMaxColumnsInSelect() throws SQLException { return 0; }
    @Override public int getMaxColumnsInTable() throws SQLException { return 2000; }
    @Override public int getMaxConnections() throws SQLException { return 0; }
    @Override public int getMaxCursorNameLength() throws SQLException { return 0; }
    @Override public int getMaxIndexLength() throws SQLException { return 0; }
    @Override public int getMaxSchemaNameLength() throws SQLException { return 0; }
    @Override public int getMaxProcedureNameLength() throws SQLException { return 0; }
    @Override public int getMaxCatalogNameLength() throws SQLException { return 0; }
    @Override public int getMaxRowSize() throws SQLException { return 0; }
    @Override public int getMaxStatementLength() throws SQLException { return 0; }
    @Override public int getMaxStatements() throws SQLException { return 0; }
    @Override public int getMaxTableNameLength() throws SQLException { return personality().equals("postgres") ? 63 : 128; }
    @Override public int getMaxTablesInSelect() throws SQLException { return 0; }
    @Override public int getMaxUserNameLength() throws SQLException { return 0; }
    @Override public int getDefaultTransactionIsolation() throws SQLException { return Connection.TRANSACTION_READ_COMMITTED; }
    @Override public int getDatabaseMajorVersion() throws SQLException { switch (personality()) { case "db2": return 11; case "oracle": return 19; case "postgres": return 16; default: return 0; } }
    @Override public int getDatabaseMinorVersion() throws SQLException { switch (personality()) { case "db2": return 5; case "postgres": return 2; case "generic": return 94; default: return 0; } }
    @Override public int getJDBCMajorVersion() throws SQLException { return 4; }
    @Override public int getJDBCMinorVersion() throws SQLException { return 2; }
    @Override public int getSQLStateType() throws SQLException { return sqlStateSQL; }
    @Override public int getResultSetHoldability() throws SQLException { return ResultSet.HOLD_CURSORS_OVER_COMMIT; }
    @Override public boolean supportsConvert() throws SQLException { return false; }
    @Override public boolean supportsConvert(int fromType, int toType) throws SQLException { return false; }
    @Override public boolean supportsTransactionIsolationLevel(int level) throws SQLException { return level == Connection.TRANSACTION_READ_UNCOMMITTED || level == Connection.TRANSACTION_READ_COMMITTED || level == Connection.TRANSACTION_REPEATABLE_READ || level == Connection.TRANSACTION_SERIALIZABLE; }
    @Override public boolean supportsResultSetType(int type) throws SQLException { return type == ResultSet.TYPE_FORWARD_ONLY || type == ResultSet.TYPE_SCROLL_INSENSITIVE || type == ResultSet.TYPE_SCROLL_SENSITIVE; }
    @Override public boolean supportsResultSetConcurrency(int type, int concurrency) throws SQLException { return concurrency == ResultSet.CONCUR_READ_ONLY; }
    @Override public boolean supportsResultSetHoldability(int holdability) throws SQLException { return holdability == ResultSet.HOLD_CURSORS_OVER_COMMIT; }
    @Override public ResultSet getProcedures(String catalog, String schemaPattern, String procedureNamePattern) throws SQLException { throw new SQLFeatureNotSupportedException("getProcedures not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getProcedureColumns(String catalog, String schemaPattern, String procedureNamePattern, String columnNamePattern) throws SQLException { throw new SQLFeatureNotSupportedException("getProcedureColumns not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getColumnPrivileges(String catalog, String schema, String table, String columnNamePattern) throws SQLException { throw new SQLFeatureNotSupportedException("getColumnPrivileges not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getTablePrivileges(String catalog, String schemaPattern, String tableNamePattern) throws SQLException { throw new SQLFeatureNotSupportedException("getTablePrivileges not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getBestRowIdentifier(String catalog, String schema, String table, int scope, boolean nullable) throws SQLException { throw new SQLFeatureNotSupportedException("getBestRowIdentifier not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getVersionColumns(String catalog, String schema, String table) throws SQLException { throw new SQLFeatureNotSupportedException("getVersionColumns not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getImportedKeys(String catalog, String schema, String table) throws SQLException { throw new SQLFeatureNotSupportedException("getImportedKeys not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getExportedKeys(String catalog, String schema, String table) throws SQLException { throw new SQLFeatureNotSupportedException("getExportedKeys not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getCrossReference(String parentCatalog, String parentSchema, String parentTable, String foreignCatalog, String foreignSchema, String foreignTable) throws SQLException { throw new SQLFeatureNotSupportedException("getCrossReference not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getIndexInfo(String catalog, String schema, String table, boolean unique, boolean approximate) throws SQLException { throw new SQLFeatureNotSupportedException("getIndexInfo not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getUDTs(String catalog, String schemaPattern, String typeNamePattern, int[] types) throws SQLException { throw new SQLFeatureNotSupportedException("getUDTs not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getSuperTypes(String catalog, String schemaPattern, String typeNamePattern) throws SQLException { throw new SQLFeatureNotSupportedException("getSuperTypes not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getSuperTables(String catalog, String schemaPattern, String tableNamePattern) throws SQLException { throw new SQLFeatureNotSupportedException("getSuperTables not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getAttributes(String catalog, String schemaPattern, String typeNamePattern, String attributeNamePattern) throws SQLException { throw new SQLFeatureNotSupportedException("getAttributes not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getClientInfoProperties() throws SQLException { throw new SQLFeatureNotSupportedException("getClientInfoProperties not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getFunctions(String catalog, String schemaPattern, String functionNamePattern) throws SQLException { throw new SQLFeatureNotSupportedException("getFunctions not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getFunctionColumns(String catalog, String schemaPattern, String functionNamePattern, String columnNamePattern) throws SQLException { throw new SQLFeatureNotSupportedException("getFunctionColumns not implemented in nosql-jdbc v0.1"); }
    @Override public ResultSet getPseudoColumns(String catalog, String schemaPattern, String tableNamePattern, String columnNamePattern) throws SQLException { throw new SQLFeatureNotSupportedException("getPseudoColumns not implemented in nosql-jdbc v0.1"); }
}
