// trial.cs - a real .NET program with Microsoft's own SqlClient against mssqlshim.
// Each step says what it got; a step that fails says the exception and goes on.
// Architecture: Tom Dyer.  Written by Claude (Fable 5.2), lane rexxmas-dotnet, for lane mssql-front.
using System;
using System.Data;
#if MDS
using Microsoft.Data.SqlClient;
#else
using System.Data.SqlClient;
#endif
class Trial
{
    static int n = 0, bad = 0;
    static void Step(string what, Func<string> f)
    {
        n++;
        try { Console.WriteLine(n.ToString("D2") + " ok   " + what + ": " + f()); }
        catch (SqlException e) { bad++; Console.WriteLine(n.ToString("D2") + " FAIL " + what + ": SqlException " + e.Number + " class " + e.Class + " state " + e.State + ": " + e.Message.Replace("\n", " | ")); }
        catch (Exception e) { bad++; string m = e.GetType().Name + ": " + e.Message.Replace("\n", " | "); if (e.InnerException != null) m += " <- " + e.InnerException.GetType().Name + ": " + e.InnerException.Message; Console.WriteLine(n.ToString("D2") + " FAIL " + what + ": " + (m.Length > 400 ? m.Substring(0, 400) : m)); if (Environment.GetEnvironmentVariable("TRIAL_TRACE") != null) { string[] st = (e.StackTrace ?? "").Split('\n'); for (int i = 0; i < st.Length && i < 7; i++) Console.WriteLine("        " + st[i].Trim()); } }
    }
    static string Err(SqlConnection c, string sql)
    {
        try { using (var cmd = new SqlCommand(sql, c)) cmd.ExecuteNonQuery(); return "NO ERROR"; }
        catch (SqlException e) { return e.Number + "/" + e.Class + "/" + e.State + " " + e.Message; }
    }
    static void Main(string[] args)
    {
        string port = args[0];
        string extra = args.Length > 1 ? args[1] : "";
        // the rest of the connection string comes from the command line: the login, and Encrypt=False for Microsoft.Data.SqlClient
        string cs = "Server=127.0.0.1," + port + ";Database=master;Connect Timeout=10;" + extra;
        Console.WriteLine("client: " + typeof(SqlConnection).Assembly.GetName().Name + " " + typeof(SqlConnection).Assembly.GetName().Version + " on .NET " + Environment.Version + "; " + extra);
        SqlConnection c = new SqlConnection(cs);
        Step("Open", () => { c.Open(); return c.State + ", ServerVersion " + c.ServerVersion + ", Database " + c.Database + ", DataSource " + c.DataSource; });
        if (c.State != ConnectionState.Open) { Console.WriteLine("stopped: no connection"); Environment.Exit(2); }
        Step("ExecuteScalar SELECT 1", () => "" + new SqlCommand("SELECT 1", c).ExecuteScalar());
        Step("@@VERSION", () => { string v = (string)new SqlCommand("SELECT @@VERSION", c).ExecuteScalar(); return v.Length > 50 ? v.Substring(0, 50) : v; });
        Step("CREATE DATABASE", () => "" + new SqlCommand("CREATE DATABASE Trial" + port, c).ExecuteNonQuery());
        Step("ChangeDatabase", () => { c.ChangeDatabase("Trial" + port); return c.Database; });
        Step("CREATE TABLE", () => "" + new SqlCommand("CREATE TABLE dbo.Orders (Id INT IDENTITY(1,1) NOT NULL PRIMARY KEY, Name NVARCHAR(50) NOT NULL, Total DECIMAL(10,2) NOT NULL DEFAULT 0, Made DATETIME2 NULL, IsOpen BIT NOT NULL DEFAULT 1, Ref UNIQUEIDENTIFIER NULL, Weight FLOAT NULL, Big BIGINT NULL, Small SMALLINT NULL, Tiny TINYINT NULL, Note NVARCHAR(MAX) NULL, Code VARCHAR(10) NULL, Due DATE NULL, Old DATETIME NULL)", c).ExecuteNonQuery());
        Step("INSERT with AddWithValue", () =>
        {
            var cmd = new SqlCommand("INSERT INTO dbo.Orders (Name, Total, Made, Ref, Weight, Big, Small, Tiny, Note, Code, Due, Old) VALUES (@name, @total, @made, @ref, @weight, @big, @small, @tiny, @note, @code, @due, @old)", c);
            cmd.Parameters.AddWithValue("@name", "Zoë €"); cmd.Parameters.AddWithValue("@total", 10.50m); cmd.Parameters.AddWithValue("@made", new DateTime(2026, 12, 31, 4, 5, 6, 123));
            cmd.Parameters.AddWithValue("@ref", new Guid("a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11")); cmd.Parameters.AddWithValue("@weight", 1.5); cmd.Parameters.AddWithValue("@big", 9000000000L);
            cmd.Parameters.AddWithValue("@small", (short)-7); cmd.Parameters.AddWithValue("@tiny", (byte)200); cmd.Parameters.AddWithValue("@note", new string('x', 5000)); cmd.Parameters.AddWithValue("@code", "abc");
            cmd.Parameters.AddWithValue("@due", new DateTime(2026, 2, 28)); cmd.Parameters.AddWithValue("@old", new DateTime(2001, 2, 3, 4, 5, 6));
            return "rows " + cmd.ExecuteNonQuery();
        });
        Step("INSERT with typed Add and DBNull", () =>
        {
            var cmd = new SqlCommand("INSERT INTO Orders (Name, Total, Made, Weight, IsOpen) VALUES (@name, @total, @made, @weight, @open); SELECT SCOPE_IDENTITY();", c);
            cmd.Parameters.Add("@name", SqlDbType.NVarChar, 50).Value = "Bob"; cmd.Parameters.Add("@total", SqlDbType.Decimal).Value = 20m; cmd.Parameters["@total"].Precision = 10; cmd.Parameters["@total"].Scale = 2;
            cmd.Parameters.Add("@made", SqlDbType.DateTime2).Value = DBNull.Value; cmd.Parameters.Add("@weight", SqlDbType.Float).Value = DBNull.Value; cmd.Parameters.Add("@open", SqlDbType.Bit).Value = false;
            object id = cmd.ExecuteScalar(); return "identity " + id + " (" + id.GetType().Name + ")";
        });
        Step("INSERT two rows, no parameters", () => "rows " + new SqlCommand("INSERT INTO Orders (Name, Total) VALUES ('Cy', 30), ('Di', 40.25)", c).ExecuteNonQuery());
        Step("COUNT and SUM", () => { using (var r = new SqlCommand("SELECT COUNT(*), SUM(Total) FROM Orders", c).ExecuteReader()) { r.Read(); return r.GetInt32(0) + " " + r.GetDecimal(1) + " (" + r.GetFieldType(0).Name + ", " + r.GetFieldType(1).Name + ")"; } });
        Step("reader: metadata", () =>
        {
            using (var r = new SqlCommand("SELECT Id, Name, Total, Made, IsOpen, Ref, Weight, Big, Small, Tiny, Code, Due, Old FROM Orders WHERE Id = 1", c).ExecuteReader())
            { string t = r.FieldCount + " columns:"; for (int i = 0; i < r.FieldCount; i++) t += " " + r.GetName(i) + "=" + r.GetDataTypeName(i) + "/" + r.GetFieldType(i).Name; return t; }
        });
        Step("reader: typed values of row 1", () =>
        {
            using (var r = new SqlCommand("SELECT Id, Name, Total, Made, IsOpen, Ref, Weight, Big, Small, Tiny, Code, Due, Old, Note FROM Orders WHERE Id = @id", c) { Parameters = { new SqlParameter("@id", 1) } }.ExecuteReader())
            {
                if (!r.Read()) return "NO ROW";
                return r.GetInt32(0) + "|" + r.GetString(1) + "|" + r.GetDecimal(2) + "|" + r.GetDateTime(3).ToString("yyyy-MM-dd HH:mm:ss.fffffff") + "|" + r.GetBoolean(4) + "|" + r.GetGuid(5) + "|" + r.GetDouble(6) + "|" + r.GetInt64(7) + "|" + r.GetInt16(8) + "|" + r.GetByte(9) + "|" + r.GetString(10) + "|" + r.GetDateTime(11).ToString("yyyy-MM-dd") + "|" + r.GetDateTime(12).ToString("yyyy-MM-dd HH:mm:ss") + "|note " + r.GetString(13).Length + "|more rows: " + r.Read();
            }
        });
        Step("reader: by name, IsDBNull, GetValue", () =>
        {
            using (var r = new SqlCommand("SELECT Name, Made, Weight, IsOpen, Total FROM Orders ORDER BY Id", c).ExecuteReader())
            { string t = ""; while (r.Read()) t += "[" + r["Name"] + " made:" + (r.IsDBNull(1) ? "NULL" : "set") + " weight:" + (r["Weight"] == DBNull.Value ? "NULL" : r["Weight"]) + " open:" + r["IsOpen"] + " total:" + r.GetValue(4) + "] "; return t + "HasRows after: " + r.HasRows; }
        });
        Step("two result sets and NextResult", () =>
        {
            using (var r = new SqlCommand("SELECT 1 AS A; SELECT 'two' AS B, 3 AS C", c).ExecuteReader())
            { r.Read(); string t = r.GetName(0) + "=" + r[0]; bool more = r.NextResult(); r.Read(); return t + "; next " + more + ": " + r.GetName(0) + "=" + r[0] + " " + r.GetName(1) + "=" + r[1] + "; next " + r.NextResult(); }
        });
        Step("TOP, ORDER BY DESC, WHERE with parameter and LIKE", () =>
        {
            var cmd = new SqlCommand("SELECT TOP 2 Name, Total FROM Orders WHERE Total >= @min AND Name LIKE @like ORDER BY Total DESC", c);
            cmd.Parameters.AddWithValue("@min", 20m); cmd.Parameters.AddWithValue("@like", "%");
            using (var r = cmd.ExecuteReader()) { string t = ""; while (r.Read()) t += r.GetString(0) + "=" + r.GetDecimal(1) + " "; return t; }
        });
        Step("UPDATE with parameters", () => { var cmd = new SqlCommand("UPDATE Orders SET Total = Total + @add WHERE Name = @name", c); cmd.Parameters.AddWithValue("@add", 0.25m); cmd.Parameters.AddWithValue("@name", "Bob"); return "rows " + cmd.ExecuteNonQuery() + ", Bob " + new SqlCommand("SELECT Total FROM Orders WHERE Name = 'Bob'", c).ExecuteScalar(); });
        Step("ExecuteScalar of no row, and of NULL", () => { object a = new SqlCommand("SELECT Name FROM Orders WHERE Id = 999", c).ExecuteScalar(); object b = new SqlCommand("SELECT Weight FROM Orders WHERE Name = 'Bob'", c).ExecuteScalar(); return (a == null ? "null" : "" + a) + ", " + (b == DBNull.Value ? "DBNull" : "" + b); });
        Step("error 208 (no such table)", () => Err(c, "SELECT * FROM Nope"));
        Step("error 515 (NULL into NOT NULL)", () => Err(c, "INSERT INTO Orders (Name) VALUES (NULL)"));
        Step("error 2627 or 544 (explicit identity)", () => Err(c, "INSERT INTO Orders (Id, Name) VALUES (1, 'x')"));
        Step("error 102 (syntax)", () => Err(c, "SELEC 1"));
        Step("error 2628/8152 (text too long)", () => Err(c, "INSERT INTO Orders (Name) VALUES ('" + new string('n', 60) + "')"));
        Step("the connection still works after errors", () => c.State + " " + new SqlCommand("SELECT COUNT(*) FROM Orders", c).ExecuteScalar());
        Step("SqlTransaction rollback", () =>
        {
            using (var tx = c.BeginTransaction()) { int d = new SqlCommand("DELETE FROM Orders WHERE Name = 'Cy'", c, tx).ExecuteNonQuery(); tx.Rollback(); return "deleted " + d + ", after rollback " + new SqlCommand("SELECT COUNT(*) FROM Orders", c).ExecuteScalar(); }
        });
        Step("SqlTransaction commit", () =>
        {
            using (var tx = c.BeginTransaction()) { int d = new SqlCommand("DELETE FROM Orders WHERE Name = 'Cy'", c, tx).ExecuteNonQuery(); tx.Commit(); return "deleted " + d + ", after commit " + new SqlCommand("SELECT COUNT(*) FROM Orders", c).ExecuteScalar(); }
        });
        Step("SqlDataAdapter.Fill(DataTable)", () =>
        {
            var t = new DataTable(); new SqlDataAdapter("SELECT Id, Name, Total, IsOpen FROM Orders ORDER BY Id", c).Fill(t);
            string s = t.Rows.Count + " rows, columns"; foreach (DataColumn col in t.Columns) s += " " + col.ColumnName + ":" + col.DataType.Name; return s + ", last " + t.Rows[t.Rows.Count - 1]["Name"];
        });
        Step("GetSchemaTable", () => { using (var r = new SqlCommand("SELECT Id, Name, Total FROM Orders", c).ExecuteReader()) { var s = r.GetSchemaTable(); return s.Rows.Count + " rows; Name: size " + s.Rows[1]["ColumnSize"] + ", allow null " + s.Rows[1]["AllowDBNull"] + "; Total: precision " + s.Rows[2]["NumericPrecision"] + " scale " + s.Rows[2]["NumericScale"]; } });
        Step("Prepare, then run twice", () =>
        {
            var cmd = new SqlCommand("SELECT Name FROM Orders WHERE Id = @id", c); cmd.Parameters.Add("@id", SqlDbType.Int).Value = 1; cmd.Prepare();
            string a = (string)cmd.ExecuteScalar(); cmd.Parameters["@id"].Value = 2; return a + ", " + cmd.ExecuteScalar();
        });
        Step("stored procedure call (CommandType.StoredProcedure)", () => { var cmd = new SqlCommand("sp_who", c) { CommandType = CommandType.StoredProcedure }; return "" + cmd.ExecuteNonQuery(); });
        Step("arithmetic in WHERE (said to be refused)", () => "" + new SqlCommand("SELECT COUNT(*) FROM Orders WHERE Total * 2 > 50", c).ExecuteScalar());
        Step("text comparison without regard to case", () => "" + new SqlCommand("SELECT COUNT(*) FROM Orders WHERE Name = 'bob'", c).ExecuteScalar() + " (SQL Server's default collation gives 1)");
        Step("async: ExecuteReaderAsync", () => { using (var r = new SqlCommand("SELECT Name FROM Orders ORDER BY Id", c).ExecuteReaderAsync().GetAwaiter().GetResult()) { r.ReadAsync().GetAwaiter().GetResult(); return r.GetString(0); } });
        Step("Close", () => { c.Close(); return "" + c.State; });
        Step("the pool: open again, twice (the client asks the server to reset the session)", () =>
        {
            string t = "";
            for (int k = 0; k < 3; k++) using (var p = new SqlConnection(cs)) { p.Open(); t += "opened in " + p.Database; p.ChangeDatabase("Trial" + port); t += ", rows " + new SqlCommand("SELECT COUNT(*) FROM Orders", p).ExecuteScalar() + "; "; }
            return t;
        });
        Step("a second connection while a transaction is open on the first", () =>
        {
            using (var a = new SqlConnection(cs + "Pooling=false;")) using (var b = new SqlConnection(cs + "Pooling=false;Connect Timeout=8;"))
            {
                a.Open(); a.ChangeDatabase("Trial" + port); b.Open(); b.ChangeDatabase("Trial" + port);
                var tx = a.BeginTransaction(); new SqlCommand("UPDATE Orders SET Total = 1 WHERE Name = 'Di'", a, tx).ExecuteNonQuery();
                string seen; var cmd = new SqlCommand("SELECT Total FROM Orders WHERE Name = 'Di'", b) { CommandTimeout = 8 };
                try { seen = "reader sees " + cmd.ExecuteScalar(); } catch (SqlException e) { seen = "reader gets " + e.Number + " " + e.Message; }
                tx.Rollback(); return seen + "; after rollback " + new SqlCommand("SELECT Total FROM Orders WHERE Name = 'Di'", b).ExecuteScalar();
            }
        });
        Step("wrong database in the connection string (4060 is right)", () => { using (var p = new SqlConnection(cs.Replace("Database=master", "Database=NoSuchDb") + "Pooling=false;")) { try { p.Open(); return "OPENED " + p.Database; } catch (SqlException e) { return "refused with " + e.Number + ": " + e.Message.Replace("\n", " | "); } } });
        Step("three-part name in a SELECT", () => { using (var p = new SqlConnection(cs + "Pooling=false;")) { p.Open(); return "" + new SqlCommand("SELECT COUNT(*) FROM Trial" + port + ".dbo.Orders", p).ExecuteScalar(); } });
        Step("SCOPE_IDENTITY() as SQL Server types it (numeric, so a cast to decimal works)", () => { using (var p = new SqlConnection(cs + "Pooling=false;")) { p.Open(); p.ChangeDatabase("Trial" + port); object id = new SqlCommand("INSERT INTO Orders (Name) VALUES ('Ed'); SELECT SCOPE_IDENTITY();", p).ExecuteScalar(); return id.GetType().Name + " " + id + "; (decimal) cast: " + (decimal)id; } });
        Step("INSERT ... OUTPUT INSERTED.Id", () => { using (var p = new SqlConnection(cs + "Pooling=false;")) { p.Open(); p.ChangeDatabase("Trial" + port); object id = new SqlCommand("INSERT INTO Orders (Name) OUTPUT INSERTED.Id VALUES ('Flo')", p).ExecuteScalar(); return id.GetType().Name + " " + id; } });
        Console.WriteLine(n + " steps, " + bad + " failed");
    }
}
