using System;
using System.Data;
using System.Data.SqlClient;
class P {
    static string S(object o) { if (o == null) return "null"; if (o is DBNull) return "-"; if (o is bool) return ((bool)o) ? "Y" : "n"; return "" + o; }
    static void Show(SqlConnection c, string q) { using (var r = new SqlCommand(q, c).ExecuteReader()) { var a = r.GetSchemaTable(); Console.WriteLine(q); foreach (DataRow w in a.Rows) { string s = " "; foreach (DataColumn x in a.Columns) s += " " + S(w[x]); Console.WriteLine(s); } } }
    static void Main(string[] args) {
        using (var c = new SqlConnection(args[0])) {
            c.Open();
            new SqlCommand("CREATE TABLE Kinds (Id INT IDENTITY(1,1) NOT NULL PRIMARY KEY, A BIGINT, B SMALLINT NOT NULL, C TINYINT, D BIT, E DECIMAL(10,2), F DECIMAL(19,4) NOT NULL, G DECIMAL(28,0), H DECIMAL(38,10), I MONEY, J FLOAT, K NVARCHAR(50), L NVARCHAR(MAX), M VARCHAR(10) NOT NULL, N VARCHAR(MAX), O NCHAR(5), P CHAR(6), Q DATETIME, R DATETIME2, S DATE NOT NULL, U UNIQUEIDENTIFIER)", c).ExecuteNonQuery();
            Show(c, "SELECT * FROM Kinds");
            new SqlCommand("INSERT INTO Kinds (B, F, M, S) VALUES (1, 2, 'x', '2026-01-02')", c).ExecuteNonQuery();
            Show(c, "SELECT * FROM Kinds");
            Show(c, "SELECT 1 AS a, 'abc' AS b, 2.50 AS c, NULL AS d, 'x' + 'y' AS e, LEN('abc') AS f, 5000000000 AS g, -1.5 AS h, '' AS i");
            Show(c, "SELECT Id AS renamed, K, B, B FROM Kinds");
            foreach (string q in new[] { "SELECT CAST(B AS NVARCHAR(7)) AS cast7 FROM Kinds", "SELECT CAST(B AS BIGINT) AS big FROM Kinds", "SELECT B * 2 AS twice FROM Kinds", "SELECT COUNT(*), MAX(F) AS top1 FROM Kinds", "SELECT DB_NAME() AS db, @@ROWCOUNT AS n", "SELECT I AS money FROM Kinds", "SELECT CAST(5 AS MONEY) AS m", "SELECT SCOPE_IDENTITY() AS si", "SELECT k.Id, s.Id, s.Name FROM Kinds k LEFT JOIN Staff s ON s.Id = 99" }) try { Show(c, q); } catch (SqlException e) { Console.WriteLine(q + " " + e.Number); }
            { var a = new DataTable(); using (var r = new SqlCommand("SELECT * FROM Kinds", c).ExecuteReader()) a.Load(r); string s = ""; foreach (DataColumn x in a.Columns) s += " " + x.ColumnName + ":" + x.DataType.Name + ":" + x.AllowDBNull + ":" + x.AutoIncrement + ":" + x.ReadOnly + ":" + x.MaxLength + ":" + x.Unique; Console.WriteLine(s); }
        }
    }
}
