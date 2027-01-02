/* test_sqlrows.rex - subqueries that need the row around them, NOT IN over what is worked out, and the star (v0.1-dev90).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
root = "/tmp/as400_sqlrows_"random(100000, 999999); .local~checks = 0; .local~failed = 0
s = .As400System~new(root); j = s~newJob("H", "QSECOFR"); do c over .array~of("CRTLIB X", "CHGCURLIB X"); o = j~do(c); end; .local~q = .As400SqlSession~new(j)
call run "CREATE TABLE A (ID INT, N INT, T VARCHAR(5))"; call run "CREATE TABLE B (ID INT, K INT)"
call run "INSERT INTO A VALUES (1, 3, 'x'), (2, 5, NULL), (3, NULL, 'y')"; call run "INSERT INTO B VALUES (1, 7), (2, 9), (2, 1), (5, -4)"
say "a value from the row around it"
call is "select id from a where n < (select sum(k) from b where b.id = a.id) order by id", "1;2", "in a comparison"
call is "select id from a where (select count(*) from b where b.id = a.id) = 2", "2", "on the left"
call is "select id from a p where n = (select max(n) from a q where q.id <= p.id) order by id", "1;2", "the same file within and without"
call is "select id, n from a where coalesce((select max(k * 2) from b where b.id = a.id), 0) > 15", "2,5", "in COALESCE, a sum of an expression"
call is "select id from a where id > (select count(*) from b where b.id = a.id) order by id", "3", "no record gives 0"
call is "select id from a order by (select count(*) from b where b.id = a.id) desc, id", "2;1;3", "in ORDER BY"
call is "select id, count(*) from b group by id having count(*) > (select count(*) from a where a.id = b.id) order by id", "2,2;5,1", "in HAVING"
call refuses "select id from a where n = (select k from b where b.id = a.id)", "-811"
say "IN, EXISTS, ANY, ALL"
call is "select id from a where n in (select k - 4 from b where b.id = a.id) order by id", "1;2", "IN"
call is "select id from a where n not in (select k from b where b.id = a.id) order by id", "1;2;3", "NOT IN: NULL is not in an empty list"
call is "select id from a where exists (select 1 from b where b.id = a.id and b.k > a.n) or t = 'y' order by id", "1;2;3", "EXISTS beside OR"
call is "select id from a where exists (select 1 from b where b.k > n + 4)", "1", "a column of the outer file without its name"
call is "select id from a where exists (select 1 from b where b.id = a.id and k > (select max(n) from a q where q.id = a.id) + 3) order by id", "1;2", "one in the other"
call is "select id from a where n > all (select k from b where b.id = a.id and k < 4) order by id", "1;2;3", "ALL of nothing is true"
call is "select id from a where n >= all (select n from a)", "", "ALL with a null is unknown"
call is "select id from a where n >= all (select n from a where n is not null)", "2", "ALL"
call is "select id from a where n < any (select k from b) order by id", "1;2", "ANY"
call is "select id from a where n = some (select k - 4 from b) order by id", "1;2", "SOME"
call is "select id from a where not (n <> all (select k - 4 from b)) order by id", "1;2", "NOT of it"
say "a join, DISTINCT, GROUP BY, WITH"
call is "select p.*, b.k from a p join b on b.id = p.id where n < (select max(k) from b c where c.id = p.id) order by id, k", "1,3,x,7;2,5,NULL,1;2,5,NULL,9", "a join, a star, ORDER BY"
call is "select t, count(*) from a where n > (select count(*) from b where b.id = a.id) group by t order by t", "x,1;NULL,1", "GROUP BY"
call is "with q as (select id, n from a where n > (select count(*) from b where b.id = a.id)) select count(*) from q", "2", "WITH"
say "changes"
call run "CREATE TABLE C (ID INT, N INT)"
call changes "insert into c select id, n from a where n < (select sum(k) from b where b.id = a.id)", 2
call changes "update c set n = (select min(k) from b where b.id = c.id) where n < (select max(k) from b where b.id = c.id)", 2
call is "select id, n from c order by id", "1,7;2,1", "UPDATE"
call changes "delete from c where not exists (select 1 from b where b.id = c.id and k = 7)", 1
call changes "delete from c where n = (select max(k) from b where b.id = c.id)", 1
call is "select count(*) from c", "0", "DELETE"
say "NOT IN (values) over what is worked out: the opposite before v0.1-dev90"
call is "select t from a where upper(t) not in ('X')", "y", "UPPER"; call is "select k from b where (k) not in (7, 9) order by k", "-4;1", "brackets"; call is "select k from b where k + 0 not in (7, 9) order by k", "-4;1", "a sum"
call is "select k from b where coalesce(k, 0) in (7, 9) order by k", "7;9", "IN itself"; call is "select k from b where not abs(k) not in (7, 4) order by k", "-4;7", "NOT twice"; call is "select k, case when (k) not in (7, 9) then 'a' else 'b' end from b order by k", "-4,a;1,a;7,b;9,b", "in CASE"
call changes "delete from b where (k) not in (7, 9)", 2; call is "select k from b order by k", "7;9", "DELETE takes the right ones"
say "a change in one library that reads another"
o = j~do("CRTLIB Y"); call run "CREATE TABLE Y.P (ID INT, P INT)"; call run "INSERT INTO Y.P VALUES (2, 20), (9, 90)"; call run "INSERT INTO C VALUES (1, 1), (2, 2)"
call changes "update c set n = (select p from y.p where p.id = c.id) where id in (select id from y.p)", 1; call changes "delete from c where id not in (select id from y.p)", 1; call is "select * from c", "2,20", "the right records"
say "the star, CASE in CASE, the catalogue, messages"
call is "select * from a where exists (select 1 from b where b.id = a.id) order by id", "1,3,x;2,5,NULL", "not the columns of the subquery"; call is "select * from a where id in (select id from b) and n = 3", "1,3,x", "nor with IN"
call is "select y.*, x.n from a x, a y where x.id = y.id and y.n = 3", "1,3,x,3", "one file twice"; call is "select p.* from a p where n = 3", "1,3,x", "the star of an alias"
call is "select id, case when case when n > 3 then 1 else 0 end = 1 then 'a' else 'b' end from a order by id", "1,b;2,a;3,b", "CASE in the condition of a CASE"
call is "select id from a where case when case when case when id = 2 then 5 else 0 end = 5 then 7 else 8 end = 7 then 1 else 0 end = 1", "2", "three of them, in WHERE"
call run "CREATE VIEW V (X, S) AS SELECT ID, SUM(K) FROM B GROUP BY ID"
call is "select table_name, table_type, column_count from qsys2.systables where table_schema = 'X' and table_name = 'V'", "V,V,2", "SYSTABLES has views"; call is "select column_name, ordinal_position from qsys2.syscolumns where table_name = 'V' order by ordinal_position", "X,1;S,2", "SYSCOLUMNS too"; call is "select count(*) from qsys2.sysviews where table_name = 'V'", "1", "SYSVIEWS"
call refuses "select id from a cross join", "-104"; call refuses "select * from a, lateral (select k from b where b.id = a.id) q", "-84"; call refuses "select id from a where n > (select max(k) from b where b.nosuch = a.id)", "-206"
say "misspelt columns, before v0.1-dev91 NULL or a text without an error"
do t over .array~of("select sum(nosuch) from a group by id", "select id, sum(nosuch + 1) from a group by id", "select id from a group by id having sum(nosuch) > 1", "select id, nosuch from a group by id", "select nosuch, count(*) from a group by nosuch", "select max(nosuch) from a", "select a.id, sum(b.nosuch) from a join b on a.id = b.id group by a.id"); call refuses t, "-206"; end
call is "select upper(t), count(*), max(case when n = 3 then 'Nosuch' else 'b' end) from a where t is not null group by upper(t) order by 1", "X,1,Nosuch;Y,1,b", "words in quotes and functions are no columns"
o = j~do("DSPLIB QTEMP"); call check "nothing stays in QTEMP", j~temporary~objects("*FILE")~items, 0
s~powerDown; address system "rm -rf" root; say .checks "checks," .failed "failed"; exit .failed > 0
run: procedure
  use arg t; signal on syntax name no1; a = .q~execute(t); return
no1: c = condition("O"); call check "SETUP" t, c~additional[1]~string, "ok"; return
is: procedure
  use arg t, want, what; signal on syntax name no2; a = .q~execute(t); w = ""
  do r over a~rows; l = ""; do i = 1 to a~columns~items; v = r[i]; if v == .nil then v = "NULL"; l = l","v~strip("T"); end; w = w";"l~substr(2); end; call check what, w~substr(2), want; return
no2: c = condition("O"); m = c~additional[1]; call check what, m~string, want; return
changes: procedure
  use arg t, n; signal on syntax name no3; a = .q~execute(t); call check t, a~updateCount, n; return
no3: c = condition("O"); m = c~additional[1]; call check t, m~string, n; return
refuses: procedure
  use arg t, code; signal on syntax name no4; a = .q~execute(t); call check t, "done", code; return
no4: c = condition("O"); m = c~additional[1]; call check t, "-"m~id~substr(4)~strip("L", "0"), code; return
check: procedure
  use arg what, got, want; .local~checks = .checks + 1; if got == want then return; .local~failed = .failed + 1; say "FAILED" what; say "       got:" got "(wanted" want")"; return
::requires "As400System.cls"
