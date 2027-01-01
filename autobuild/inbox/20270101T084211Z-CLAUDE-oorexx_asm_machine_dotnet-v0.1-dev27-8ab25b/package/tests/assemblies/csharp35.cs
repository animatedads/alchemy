using System;
using System.Data;
using System.Data.SqlClient;
class P {
    static int n;
    static void T(Func<string> f) { n++; try { Console.WriteLine(n + " " + f()); } catch (Exception e) { Console.WriteLine(n + " " + e.GetType().Name + " " + e.Message.Replace("\n", " | ")); } }
    static string S(object o) { if (o == null) return "null"; if (o is DBNull) return "DBNull"; return o.GetType().Name + ":" + o; }
    static string Show(DataTable t) { string s = "[" + t.TableName + "] " + t.Columns.Count + "x" + t.Rows.Count; foreach (DataColumn c in t.Columns) s += " " + c.Ordinal + ":" + c.ColumnName + ":" + c.DataType.Name + ":" + c.AllowDBNull; foreach (DataRow r in t.Rows) { s += " ("; for (int i = 0; i < t.Columns.Count; i++) s += (i > 0 ? "," : "") + S(r[i]); s += ")"; } return s; }
    static void Main(string[] args) {
        DataTable t = null; DataRow w = null; DataColumn k = null;
        T(() => { t = new DataTable(); return Show(t) + " [" + t + "]"; });
        T(() => { t = new DataTable("People"); k = t.Columns.Add("Id", typeof(int)); t.Columns.Add("Name"); t.Columns.Add("Pay", typeof(decimal)); return Show(t) + " " + t + " " + k + " " + (k.Table == t); });
        T(() => { t.Rows.Add(1, "ann", 2.5m); t.Rows.Add(2, null, DBNull.Value); t.Rows.Add(new object[] { 3 }); return Show(t); });
        T(() => { w = t.NewRow(); w["Id"] = 4; w[1] = "cy"; w[t.Columns[2]] = 7m; string s = t.Rows.Count + ""; t.Rows.Add(w); return s + " " + Show(t) + " " + (t.Rows[3] == w) + " " + (w.Table == t); });
        T(() => { w["NAME"] = "Cyd"; return S(w["name"]) + " " + S(w[0]) + " " + w.IsNull("Pay") + " " + t.Rows[1].IsNull(2) + " " + t.Rows[1].IsNull("Name") + " " + w.ItemArray.Length + " " + S(w.ItemArray[1]); });
        T(() => S(w["Nope"])); T(() => S(w[9])); T(() => S(w[-1])); T(() => t.Columns["Nope"] == null ? "null" : "?"); T(() => t.Columns[9].ColumnName); T(() => S(t.Rows[9])); T(() => S(t.Rows[-1]));
        T(() => t.Columns.Contains("ID") + " " + t.Columns.Contains("x") + " " + t.Columns.IndexOf("pay") + " " + t.Columns.IndexOf("x") + " " + t.Columns["id"].ColumnName);
        T(() => { w["Id"] = "12"; return S(w["Id"]); }); T(() => { w["Id"] = "abc"; return S(w["Id"]); }); T(() => { w["Id"] = 5L; return S(w["Id"]); }); T(() => { w["Name"] = 77; return S(w["Name"]); }); T(() => { w["Id"] = null; return S(w["Id"]); }); T(() => { w["Name"] = null; return S(w["Name"]); }); T(() => { w["Pay"] = 3; return S(w["Pay"]); }); T(() => { w["Pay"] = 1.5; return S(w["Pay"]); });
        T(() => { t.Rows.Add(1, 2, 3, 4); return "?"; }); T(() => { t.Columns.Add("ID"); return "?"; }); T(() => { t.Rows.Add(w); return "?"; });
        T(() => { var c = t.Columns.Add(); var d = t.Columns.Add("", typeof(bool)); return c.ColumnName + " " + d.ColumnName + " " + c.DataType + " " + S(t.Rows[0][c]); });
        T(() => { t.Rows[0].Delete(); return t.Rows.Count + " " + t.Rows[0].RowState; }); T(() => { t.Rows.RemoveAt(1); return "" + t.Rows.Count; }); T(() => { t.Clear(); return t.Rows.Count + " " + t.Columns.Count; });
        using (var c = new SqlConnection(args[0])) {
            T(() => { var a = new DataTable(); int x = new SqlDataAdapter("SELECT Id, Name, Department FROM Staff ORDER BY Id", c).Fill(a); return x + " " + Show(a) + " " + c.State; });
            c.Open();
            T(() => { var a = new DataTable("own"); var q = new SqlCommand("SELECT p.Id, p.Amount, p.Paid FROM Pay p WHERE p.Id > @i ORDER BY p.Id", c); q.Parameters.AddWithValue("@i", 1); using (var d = new SqlDataAdapter(q)) { int x = d.Fill(a); return x + " " + Show(a) + " " + c.State; } });
            T(() => { var a = new DataTable(); var d = new SqlDataAdapter("SELECT 1 AS a, 2 AS A, 3, 4", c); d.Fill(a); d.Fill(a); return Show(a); });
            T(() => { var a = new DataTable(); a.Columns.Add("Name"); a.Columns.Add("Own", typeof(int)); new SqlDataAdapter("SELECT Id, Name FROM Staff ORDER BY Id", c).Fill(a); return Show(a); });
            T(() => { var a = new DataSet(); int x = new SqlDataAdapter("SELECT Id FROM Staff; SELECT 'x' AS t", c).Fill(a); string s = x + " " + a.Tables.Count + " " + a.DataSetName; foreach (DataTable b in a.Tables) s += " " + Show(b); return s + " " + a.Tables["TABLE1"].Rows[0][0]; });
            T(() => { var a = new DataSet("D"); new SqlDataAdapter("SELECT Id FROM Staff; SELECT 'x' AS t", c).Fill(a, "Staff"); return a.DataSetName + " " + a.Tables[0].TableName + " " + a.Tables[1].TableName + " " + (a.Tables["nope"] == null); });
            T(() => { var a = new DataTable(); new SqlDataAdapter("SELECT * FROM Nope", c).Fill(a); return "?"; });
            T(() => { var a = new DataTable(); return new SqlDataAdapter("UPDATE Staff SET Name = Name", c).Fill(a) + " " + Show(a); });
            T(() => { var a = new DataTable(); using (var r = new SqlCommand("SELECT Id, Name FROM Staff ORDER BY Id; SELECT 5 AS five", c).ExecuteReader()) { a.Load(r); return Show(a) + " " + r.IsClosed + " " + r.FieldCount; } });
            T(() => { using (var r = new SqlCommand("SELECT s.Id, s.Name, p.Amount, p.Paid FROM Staff s JOIN Pay p ON p.Id = s.Id", c).ExecuteReader()) { var a = r.GetSchemaTable(); string s = "[" + a.TableName + "] " + a.Rows.Count; foreach (DataColumn x in a.Columns) s += " " + x.ColumnName + ":" + x.DataType.Name; return s; } });
            T(() => { using (var r = new SqlCommand("SELECT Id, Name, Department FROM Staff", c).ExecuteReader()) { var a = r.GetSchemaTable(); string s = ""; foreach (DataRow q in a.Rows) { s += " |"; foreach (DataColumn x in a.Columns) s += " " + x.ColumnName + "=" + S(q[x]); } return s; } });
            T(() => { using (var r = new SqlCommand("SELECT Id, Amount, Paid, Amount * 2 AS twice, COUNT(*) AS n FROM Pay GROUP BY Id, Amount, Paid", c).ExecuteReader()) { var a = r.GetSchemaTable(); string s = ""; foreach (DataRow q in a.Rows) { s += " |"; foreach (DataColumn x in a.Columns) s += " " + S(q[x]); } return s; } });
            T(() => { using (var r = new SqlCommand("UPDATE Staff SET Name = Name", c).ExecuteReader()) return r.GetSchemaTable() == null ? "null" : "?"; });
            More.Go(c);
        }
        Console.WriteLine("end");
    }
}
class More {
    static void T(string w, Func<string> f) { try { Console.WriteLine(w + " " + f()); } catch (Exception e) { Console.WriteLine(w + " " + e.GetType().Name + " " + e.Message.Replace("\n", " | ")); } }
    static string S(object o) { if (o == null) return "null"; if (o is DBNull) return "DBNull"; return o.GetType().Name + ":" + o; }
    public static void Go(SqlConnection c) {
        T("load closes", () => { var a = new DataTable(); var r = new SqlCommand("SELECT Id FROM Staff ORDER BY Id", c).ExecuteReader(); r.Read(); a.Load(r); return a.Rows.Count + " " + r.IsClosed; });
        T("states", () => { var a = new DataTable(); new SqlDataAdapter("SELECT Id, Name FROM Staff ORDER BY Id", c).Fill(a); var r = a.Rows[0]; string s = "" + r.RowState; r["Name"] = "x"; s += " " + r.RowState; var q = a.NewRow(); s += " " + q.RowState; a.Rows.Add(q); s += " " + q.RowState; q["Name"] = "y"; s += " " + q.RowState; a.Rows.Remove(q); return s + " " + q.RowState + " " + a.Rows.Count; });
        T("fill type", () => { var a = new DataTable(); a.Columns.Add("Id", typeof(string)); new SqlDataAdapter("SELECT Id FROM Staff ORDER BY Id", c).Fill(a); return S(a.Rows[0][0]); });
        T("no command", () => "" + new SqlDataAdapter().Fill(new DataTable()));
        T("no connection", () => "" + new SqlDataAdapter(new SqlCommand("SELECT 1")).Fill(new DataTable()));
        T("no text", () => "" + new SqlDataAdapter("", c).Fill(new DataTable()));
        T("select command", () => { var d = new SqlDataAdapter("SELECT 1", c); d.SelectCommand.CommandText = "SELECT 2 AS two"; var a = new DataTable(); d.Fill(a); return S(a.Rows[0]["two"]); });
        T("dup", () => { var a = new DataTable(); a.Columns.Add("x"); a.Columns.Add("x"); return "?"; });
        T("ambiguous", () => { var a = new DataTable(); a.Columns.Add("x"); a.Columns.Add("X"); a.Rows.Add("1", "2"); return S(a.Rows[0]["x"]) + S(a.Rows[0]["X"]) + a.Columns.IndexOf("X"); });
        T("ambiguous 2", () => { var a = new DataTable(); a.Columns.Add("xx"); a.Columns.Add("XX"); a.Rows.Add("1", "2"); return S(a.Rows[0]["Xx"]); });
        T("convert", () => { var a = new DataTable(); a.Columns.Add("b", typeof(bool)); a.Columns.Add("d", typeof(DateTime)); a.Columns.Add("f", typeof(double)); a.Columns.Add("l", typeof(long)); a.Columns.Add("o", typeof(object)); a.Rows.Add(true, new DateTime(2026, 1, 2), 2.5, 7, 8); return S(a.Rows[0][0]) + " " + S(a.Rows[0][1]) + " " + S(a.Rows[0][2]) + " " + S(a.Rows[0][3]) + " " + S(a.Rows[0][4]); });
        T("overflow", () => { var a = new DataTable(); a.Columns.Add("i", typeof(int)); a.Rows.Add(5000000000L); return "?"; });
        T("adding a column", () => { var a = new DataTable(); a.Columns.Add("i", typeof(int)); a.Rows.Add(1); a.Columns.Add("j", typeof(string)); return S(a.Rows[0]["j"]) + " " + a.Rows[0].ItemArray.Length; });
        T("other table", () => { var a = new DataTable(); a.Columns.Add("i"); var b = new DataTable(); b.Columns.Add("i"); b.Rows.Add(a.NewRow()); return "?"; });
        T("remove at", () => { new DataTable().Rows.RemoveAt(0); return "?"; });
        T("dispose", () => { var d = new DataTable("z"); d.Columns.Add("i"); d.Dispose(); return d.TableName + d.Columns.Count; });
        T("rename", () => { var d = new DataTable(); d.TableName = "q"; var k = new DataColumn("k", typeof(int)); d.Columns.Add(k); k.ColumnName = "m"; return d + " " + d.Columns[0] + " " + d.Columns.IndexOf(k) + " " + new DataColumn().ColumnName + " " + new DataColumn("u").DataType.Name; });
        T("not null", () => { var d = new DataTable(); var k = d.Columns.Add("k", typeof(int)); k.AllowDBNull = false; d.Rows.Add(new object[] { null }); return "?"; });
    }
}
