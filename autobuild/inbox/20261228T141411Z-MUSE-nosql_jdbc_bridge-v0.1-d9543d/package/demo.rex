/* demo.rex - nosql-jdbc v0.1 in one page
 * Architecture: Tom Dyer.  Implementation: Muse (Meta), 28 Dec 2026.
 * Run:  REXX_PATH=src:$REXX_PATH rexx demo.rex [dbfile]
 */
parse arg dbFile
if dbFile = "" then dbFile = "/tmp/nosql-jdbc-demo.db"
address system "rm -f" dbFile

signal on syntax name sqlError

/* DB2 personality (the default) */
conn = .DriverManager~getConnection("jdbc:nosql:db2://" || dbFile)
say "engine:      " conn~getEngineName
if conn~getWarnings \== .nil then say "warning:     " conn~getWarnings
md = conn~getMetaData
say "pretending:  " md~getDatabaseProductName md~getDatabaseProductVersion ,
    "user" md~getUserName

st = conn~createStatement
st~executeUpdate("CREATE TABLE SHOP (ID INTEGER NOT NULL, NAME VARCHAR(20), QTY INTEGER, PRIMARY KEY (ID))")

ps = conn~prepareStatement("INSERT INTO SHOP VALUES (?, ?, ?)")
do row over .Array~of(.Array~of(1, "APPLES", 10), .Array~of(2, "PEARS", 7), .Array~of(3, "PLUMS", 7))
  ps~setInt(1, row[1]); ps~setString(2, row[2]); ps~setInt(3, row[3])
  ps~addBatch
end
say "batch counts:" ps~executeBatch~makeString("L", ",")

rs = st~executeQuery("SELECT ID, NAME, QTY FROM SHOP WHERE QTY = 7 ORDER BY ID FETCH FIRST 1 ROWS ONLY")
do while rs~next
  say "row:" rs~getInt("ID") rs~getString("NAME") rs~getInt("QTY")
end

rs = st~executeQuery("SELECT TABNAME FROM SYSCAT.TABLES")
do while rs~next
  say "SYSCAT.TABLES:" rs~getString(1)
end

conn~setAutoCommit(.false)
st~executeUpdate("INSERT INTO SHOP VALUES (4, 'FIGS', 3)")
conn~rollback
rs = st~executeQuery("SELECT COUNT(*) AS C FROM SHOP")
rs~next
say "rows after rollback:" rs~getInt(1)
conn~setAutoCommit(.true)
conn~close

/* Same file, Oracle personality: different dialect, metadata, errors */
conn = .DriverManager~getConnection("jdbc:nosql:oracle://" || dbFile, "SCOTT", "tiger")
say "pretending:  " conn~getMetaData~getDatabaseProductVersion
rs = conn~createStatement~executeQuery("SELECT USER AS U, SYSDATE AS D FROM DUAL")
rs~next
say "DUAL says:   " rs~getString("U") rs~getString("D")
conn~close

/* And Postgres */
conn = .DriverManager~getConnection("jdbc:nosql:postgres://" || dbFile)
say "pretending:  " conn~getMetaData~getDatabaseProductName ,
    conn~getMetaData~getDatabaseProductVersion
rs = conn~createStatement~executeQuery("SELECT name FROM shop WHERE name ILIKE 'apples'")
rs~next
say "ILIKE found: " rs~getString(1)
conn~close

say "demo done, database at" dbFile
exit 0

sqlError:
  ex = condition("O")["ADDITIONAL"][2]
  say "SQLException" ex~getErrorCode ex~getSQLState ex~getMessage
  exit 1

::requires "Jdbc.cls"
