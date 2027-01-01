param($cs)
# session.ps1 -- SqlClient from PowerShell, line by line; what the real one wrote is in session.real. Architecture: Tom Dyer. Code: Claude (Opus 5.6)
'# 1 open'
$c = New-Object System.Data.SqlClient.SqlConnection $cs
"$($c.State)"; $c.Open(); $c.State -eq 'Open'; "$($c.State)"; $c.Database
'# 2 create'
$q = $c.CreateCommand(); $q.CommandText = "CREATE TABLE T (Id INT NOT NULL, Name NVARCHAR(20) NULL, Total DECIMAL(10,2) NULL, Done BIT NULL, At DATETIME NULL, Big BIGINT NULL)"
$n = $q.ExecuteNonQuery(); $n
'# 3 insert with parameters'
$q.CommandText = "INSERT INTO T (Id, Name, Total, Done, At, Big) VALUES (@id, @name, @total, @done, @at, @big)"
[void]$q.Parameters.AddWithValue("@id", 1); [void]$q.Parameters.AddWithValue("@name", "Ann"); $null = $q.Parameters.AddWithValue("@total", 10)
$q.Parameters.AddWithValue("@done", $true) | Out-Null; $q.Parameters.AddWithValue("@at", "2026-12-28 09:00:00") | Out-Null; $q.Parameters.AddWithValue("@big", 12345678912345) | Out-Null
$q.ExecuteNonQuery()
$q.Parameters.Count
$q.Parameters["@id"].Value = 2; $q.Parameters["@name"].Value = [DBNull]::Value; $q.ExecuteNonQuery()
$q.Parameters.Clear(); $q.Parameters.Count
'# 4 scalar'
$q.CommandText = "SELECT COUNT(*) FROM T"; $q.ExecuteScalar(); $q.ExecuteScalar() + 1
$q.CommandText = "SELECT Name FROM T WHERE Id = 99"; $q.ExecuteScalar() -eq $null; $x = $q.ExecuteScalar(); "[$x]"
$q.CommandText = "SELECT Name FROM T WHERE Id = 2"; $x = $q.ExecuteScalar(); "[$x]"; $x -eq $null; $x -eq [DBNull]::Value
'# 5 reader'
$q.CommandText = "SELECT Id, Name, Total, Done, At, Big FROM T ORDER BY Id"
$r = $q.ExecuteReader(); $r.HasRows; $r.FieldCount; $r.GetName(1)
while ($r.Read()) { "$($r['Id']) $($r['Name']) $($r['Total']) $($r['Done']) $($r['At']) $($r['Big'])" }
$r.Close()
$r = $q.ExecuteReader(); [void]$r.Read(); $r[0]; $r["Name"]; $r["Total"]; $r["Done"]; $r["Big"]; $r.GetInt32(0) + 1; $r["Total"] + 1; $r["Total"] * 2; $r["Big"] + 1; $r.IsDBNull(1); $r["At"].Year; $r["At"].ToString("yyyy-MM-dd HH:mm"); $r.Close()
'# 6 errors'
$q.CommandText = "SELECT * FROM Nowhere"
try { $q.ExecuteReader() } catch { $_.Exception.Message; $_.Exception.InnerException.Number; $_.Exception.InnerException.Message }
try { $q.ExecuteReader() } catch [System.Data.SqlClient.SqlException] { "typed $($_.Exception.Number) $($_.Exception.Message)" }
try { $c.Open() } catch { $_.Exception.Message }
try { $c.Database = 'x' } catch { $_.Exception.Message }
'# 7 transaction'
$t = $c.BeginTransaction(); $u = $c.CreateCommand(); $u.Transaction = $t; $u.CommandText = "UPDATE T SET Total = 99"; $u.ExecuteNonQuery(); $t.Rollback()
$q.CommandText = "SELECT SUM(Total) FROM T"; $q.ExecuteScalar()
'# 8 table'
$a = New-Object System.Data.SqlClient.SqlDataAdapter("SELECT Id, Name, Total FROM T ORDER BY Id", $c); $d = New-Object System.Data.DataTable
$a.Fill($d); $d.Rows.Count; $d.Rows[0].Name; $d.Rows[0]["Total"]; $d.Columns.Count; $d.Columns[1].ColumnName
foreach ($row in $d.Rows) { "$($row.Id) [$($row.Name)] $($row['Total'])" }
foreach ($row in $d) { "row $($row.Id)" }
$d.Rows | ForEach-Object { $_.Id * 2 }; $d.Rows | Where-Object { $_.Id -gt 1 } | ForEach-Object { $_.Id }; ($d | Measure-Object).Count
'# 9 close'
$c.Close(); "$($c.State)"; $c.Dispose()
$z = [System.Data.SqlClient.SqlConnection]::new($cs); $z.Open(); $z.Close(); "$($z.State)"
$w = New-Object -TypeName System.Data.SqlClient.SqlCommand -ArgumentList "SELECT 1"; $w.CommandText
$k = New-Object Data.SqlClient.SqlConnection; $k.ConnectionString = $cs; $k.Open(); $k.Close(); 'closed'
if ($c) { 'an object is true' }; if ([DBNull]::Value) { 'dbnull is true' } else { 'dbnull is false' }
"$c"; "$($d.Rows[0])"
'# 10 rows on the console'
$d
$d | Select-Object Name, Total | Format-Table
$d.Rows | Sort-Object Id -Descending | Select-Object -First 1 | ForEach-Object { $_.Id }
$p = $k.CreateCommand(); [void]$p.Parameters.Add("@n", [System.Data.SqlDbType]::NVarChar, 20); $p.Parameters["@n"].Value = "Ann"
$k.Open(); $p.CommandText = "SELECT Id FROM T WHERE Name = @n"; $p.ExecuteScalar()
$p.CommandText = "SELECT At FROM T WHERE Id = 1"; "$($p.ExecuteScalar())"; $p.ExecuteScalar().AddHours(-10).ToString("s")
$k.Close()
$d | Format-List Id, Total
