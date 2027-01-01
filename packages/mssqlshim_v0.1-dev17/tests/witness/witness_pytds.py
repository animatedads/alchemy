# A witness that is not ours: python-tds 1.17.1, a TDS client by a third party, against mssqlshim.
import sys, datetime, decimal, uuid, pytds
port = int(sys.argv[1])
import atexit
atexit.register(lambda: print('\n'.join(out)))
out = []
def show(label, value): out.append(f"{label}: {value!r}")
with pytds.connect('127.0.0.1', 'master', 'sa', 'pw', port=port, autocommit=True, login_timeout=10, timeout=20) as conn:
    cur = conn.cursor()
    show("version", conn.product_version if hasattr(conn, 'product_version') else None)
    cur.execute("SELECT @@VERSION"); show("@@version", cur.fetchone()[0][:40])
    cur.execute("CREATE DATABASE Witness"); cur.execute("USE Witness")
    cur.execute("SELECT DB_NAME()"); show("db", cur.fetchone())
    cur.execute("""CREATE TABLE dbo.Orders (
        Id INT IDENTITY(1,1) NOT NULL PRIMARY KEY, Name NVARCHAR(50) NOT NULL, Total DECIMAL(10,2) NOT NULL DEFAULT 0,
        Made DATETIME2 NULL, IsOpen BIT NOT NULL DEFAULT 1, Ref UNIQUEIDENTIFIER NULL, Weight FLOAT NULL, Due DATE NULL, Big BIGINT NULL, Note NVARCHAR(MAX) NULL)""")
    cur.execute("INSERT INTO dbo.Orders (Name, Total, Made, Ref, Weight, Due, Big, Note) VALUES (%s, %s, %s, %s, %s, %s, %s, %s)",
                ('Zoë €', decimal.Decimal('10.50'), datetime.datetime(2026, 12, 31, 4, 5, 6, 123456), uuid.UUID('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11'), 1.5, datetime.date(2026, 2, 28), 9000000000, 'x' * 5000))
    show("rowcount insert", cur.rowcount)
    cur.execute("INSERT INTO Orders (Name, Total) VALUES ('Bob', 20), ('Cy', 30)"); show("rowcount 2", cur.rowcount)
    cur.execute("SELECT SCOPE_IDENTITY()"); show("identity", cur.fetchone())
    cur.execute("SELECT Id, Name, Total, Made, IsOpen, Ref, Weight, Due, Big, LEN(Note) AS NoteLen FROM Orders WHERE Id = %s", (1,))
    show("columns", [(d[0], d[1]) for d in cur.description])
    show("row", cur.fetchone())
    cur.execute("SELECT Note FROM Orders WHERE Id = 1"); show("note length", len(cur.fetchone()[0]))
    cur.execute("SELECT TOP 2 Name, Total * 2 AS Twice FROM Orders ORDER BY Id DESC"); show("top", cur.fetchall())
    cur.execute("SELECT COUNT(*), SUM(Total) FROM Orders WHERE IsOpen = 1"); show("agg", cur.fetchone())
    cur.execute("UPDATE Orders SET Total = Total + %s WHERE Name = %s", (decimal.Decimal('0.25'), 'Bob')); show("rowcount update", cur.rowcount)
    cur.execute("SELECT Total FROM Orders WHERE Name = 'Bob'"); show("bob", cur.fetchone())
    for bad in ("SELECT * FROM Nope", "INSERT INTO Orders (Name) VALUES (NULL)", "INSERT INTO Orders (Id, Name) VALUES (1, 'x')", "SELEC 1", "INSERT INTO Orders (Name) VALUES ('" + "n" * 60 + "')"):
        try:
            cur.execute(bad); show("no error", bad)
        except pytds.Error as e:
            show("error", (type(e).__name__, getattr(e, 'number', None), getattr(e, 'severity', None), str(e)[:110]))
    cur.execute("SELECT 1 AS A; SELECT 'two' AS B")
    show("set 1", cur.fetchall()); show("nextset", cur.nextset()); show("set 2", cur.fetchall())
    cur.execute("SELECT Made, NULL AS Nothing FROM Orders WHERE Id = 2"); show("nulls", cur.fetchone())
    cur.execute("SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES"); show("tables", cur.fetchall())
# a transaction through the client's own requests
with pytds.connect('127.0.0.1', 'Witness', 'sa', 'pw', port=port, autocommit=False, login_timeout=10, timeout=20) as conn:
    cur = conn.cursor()
    cur.execute("DELETE FROM Orders WHERE Name = 'Cy'"); show("deleted in tx", cur.rowcount)
    conn.rollback()
    cur.execute("SELECT COUNT(*) FROM Orders"); show("after rollback", cur.fetchone())
    cur.execute("DELETE FROM Orders WHERE Name = 'Cy'")
    conn.commit()
    cur.execute("SELECT COUNT(*) FROM Orders"); show("after commit", cur.fetchone())
    conn.commit()

