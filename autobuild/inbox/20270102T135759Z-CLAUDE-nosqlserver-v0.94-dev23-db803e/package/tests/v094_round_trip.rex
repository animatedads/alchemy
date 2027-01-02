/* v094_round_trip.rex KIND ROOT SEED COUNT - dev23: any text that is stored comes back, also after other rows change and the database is opened again.
   KIND: plain, db2 or lite (a SQLite file).  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg kind root seed count; call SysMkDir root; call random 1, 2, seed
if kind == "lite" then ignore = .SQLiteWritableDatabaseEngine~create(root"/t.sqlite")
db = open(kind, root); r = db~execute("CREATE TABLE R (ID INTEGER NOT NULL PRIMARY KEY, V VARCHAR(30), T VARCHAR(30))"); if r~status \== .Error~SUCCESS then do; say "SETUP" r~message; exit 1; end
bits = .array~of('"', '"', "'", ",", "0A"x, "0D"x, "1B"x, "09"x, " ", " ", "1", "0", "a", "B", "\", "\N", "-", ".", "E", "00"x, "FF"x, "C3A9"x, ";", "%", "FD"x, "{", ":"); want = .directory~new; bad = 0; n = 0
do i = 1 to count
  k = random(1, 12); v = text(bits); t = text(bits); a = random(1, 10)
  if a < 6 & \want~hasIndex(k) then do; q = "INSERT INTO R VALUES ("k"," lit(v)"," lit(t)")"; want[k] = .array~of(v, t); end
  else if a < 9 then do; q = "UPDATE R SET V =" lit(v) "WHERE ID =" k; if want~hasIndex(k) then want[k] = .array~of(v, want[k][2]); end
  else do; q = "DELETE FROM R WHERE ID =" k; want~remove(k); end
  r = db~execute(q); if r~status \== .Error~SUCCESS then do; say "REFUSED" c2x(q) q r~message; bad += 1; leave; end
  if random(1, 6) = 1 then db = open(kind, root)
  r = db~execute("SELECT * FROM R"); if r~status \== .Error~SUCCESS then do; say "READ" r~message "after" q; bad += 1; leave; end; n += 1
  if r~rows~items \= want~items then do; say "ROWS" r~rows~items "not" want~items "after" c2x(q); bad += 1; leave; end
  do x over r~rows; w = want[x["ID"]]; if w == .nil then do; say "ROW" x["ID"]; bad += 1; iterate; end
    if \(x["V"] == w[1]) | \(x["T"] == w[2]) then do; say "WRONG wanted" show(w[1]) show(w[2]) "came" show(x["V"]) show(x["T"]) "after" left(q, 30); bad += 1; leave i; end; end
  if random(1, 3) = 1 & want~items > 0 then do; k = want~allIndexes[1]; if want[k][1] \== .nil then do; r = db~execute("SELECT ID FROM R WHERE V =" lit(want[k][1]) "AND ID =" k); if r~rows~items \= 1 then do; say "NOT FOUND" show(want[k][1]) r~message; bad += 1; leave; end; end; end
end
say kind seed "checked" n "wrong" bad; exit bad > 0
open: procedure; use arg kind, root
  if kind == "plain" then return .NoSQLServerSQL~new(.FileDatabaseEngine~new(root)); if kind == "db2" then return .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(root), "ANN", "S", "S"); return .NoSQLServerDB2Personality~new(.SQLiteWritableDatabaseEngine~new(root"/t.sqlite"), "ANN", "S", "S")
text: procedure; use arg bits
  if random(1, 12) = 1 then return .nil; t = ""; do random(0, 6); t ||= bits[random(1, bits~items)]; end; return t
lit: procedure; use arg v; if v == .nil then return "NULL"; return "'" || v~changeStr("'", "''") || "'"
show: procedure; use arg v; if v == .nil then return "NULL"; return "["c2x(v)"]"
::requires "NoSQLServer.cls"
::requires "NoSQLServerDB2Personality.cls"
::requires "NoSQLServerSQLiteWritable.cls"
