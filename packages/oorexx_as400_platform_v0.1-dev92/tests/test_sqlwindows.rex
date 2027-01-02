/* test_sqlwindows.rex - window functions, whole numbers, GROUP BY of what is worked out, expressions around sums (v0.1-dev92).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
root = "/tmp/as400_sqlwindows_"random(100000, 999999); .local~checks = 0; .local~failed = 0
s = .As400System~new(root); j = s~newJob("H", "QSECOFR"); do c over .array~of("CRTLIB X", "CHGCURLIB X"); o = j~do(c); end; .local~q = .As400SqlSession~new(j)
call run "CREATE TABLE A (ID INT, N INT, T VARCHAR(10), D DEC(7,2), P DEC(7,0))"; call run "CREATE TABLE B (ID INT, K INT)"
call run "INSERT INTO A VALUES (1, 3, 'x y', 1.50, 7), (2, 5, NULL, -2.25, 8), (3, NULL, 'Yz', 10.00, 9), (4, 5, '', 0, 10)"; call run "INSERT INTO B VALUES (1, 7), (2, 9), (2, 1)"
say "integers by integers: the remainder is lost (IBM: rbafz2intoper, rbafzcolavg)"
call is "select 7 / 2, -7 / 2, 20 / 2 / 5, 3 * 5 / 2 from b where k = 7", "3,-3,2,7", "constants"; call is "select n / 2, id / n from a where n is not null order by id", "1,0;2,0;2,0", "columns"
call is "select id from a where n / 2 = 2 order by id", "2;4", "in WHERE"; call is "select avg(n), avg(id), sum(n) / count(n), sum(n) / 2 from a", "4,2,4,6", "AVG and sums"; call is "select id, k / 2 from b where id in (select id / 2 from a) order by k", "2,0;1,3;2,4", "in a subquery"
call is "select (select avg(k) from b) from a where id = 1", "5", "AVG in a subquery: 17 by 3"
say "anything else has decimals"
call is "select p / 2 + 0 from a where id = 1", "3.5", "a packed number without decimals is no integer for SQL"; call is "select 7.0 / 2 from b where k = 7", "3.5", "a constant with a point"; call is "select n * 1.0 / 2 from a where id = 1", "1.5", "a product with one"
call run "UPDATE A SET N = N / 2 * 2 WHERE ID = 1"; call is "select n from a where id = 1", "2", "UPDATE"; call run "UPDATE A SET N = 3 WHERE ID = 1"; call refuses "select n / 0 from a", "-802"; call is "select count(*) from x/a", "4", "the stroke of a library is no division"; call is "select count(*) from x/a, x/b where a.id = b.id", "3", "nor behind a comma"
say "GROUP BY of what is worked out: before, the text N + 1 came back"
call is "select n + 1, sum(id) from a group by n + 1 order by 2", "4,1;NULL,3;6,6", "a sum"; call is "select id + 1 as p, count(*) from a group by id + 1 order by p", "2,1;3,1;4,1;5,1", "with a name"; call is "select n, n + 1, count(*) from a group by n order by 3, 1", "3,4,1;NULL,NULL,1;5,6,2", "beside the column"
call is "select case when n = 5 then 'f' else 'o' end as p, count(*) from a group by case when n = 5 then 'f' else 'o' end order by p", "f,2;o,2", "CASE"; call is "select id / 2, count(*) from a group by id / 2 order by 1", "0,1;1,2;2,1", "a division"
say "expressions around sums"
call is "select 5 + count(*), count(*) * 2 from a where id > 99", "5,0", "a constant first"; call is "select min(t) || max(t) from a where t > ''", "Yzx y", "texts"; call is "select n, count(*) from a group by n having count(*) in (2, 3)", "5,2", "HAVING with IN"; call is "select n from a group by n having sum(id) between 2 and 5 order by n", "NULL", "HAVING with BETWEEN"
say "window functions"
call is "select id, row_number() over (order by n desc, id) from a order by id", "1,4;2,2;3,1;4,3", "ROW_NUMBER: NULL is the highest"; call is "select id, rank() over (order by n), dense_rank() over (order by n) from a order by id", "1,1,1;2,2,2;3,4,3;4,2,2", "RANK, DENSE_RANK"; call is "select ntile(3) over (order by id), id from a order by id", "1,1;1,2;2,3;3,4", "NTILE"
call is "select id, sum(n) over (partition by n) from a order by id", "1,3;2,10;3,NULL;4,10", "PARTITION BY"; call is "select id, sum(id) over (order by id) as s, count(*) over () as c from a where id > 1 order by id desc", "4,9,3;3,5,3;2,2,3", "a running sum; WHERE first"; call is "select n, sum(id) over (order by n) from a order by id", "3,1;5,7;NULL,10;5,7", "equals count together"
call is "select id, lag(id) over (order by id), lead(id, 2, 0) over (order by id desc) from a order by id", "1,NULL,0;2,1,0;3,2,1;4,3,2", "LAG, LEAD"; call is "select id, sum(id) over (order by id rows between 1 preceding and 1 following) from a order by id", "1,3;2,6;3,9;4,7", "a frame"; call is "select id, avg(n) over (order by id rows unbounded preceding) from a order by id", "1,3;2,4;3,4;4,4", "AVG of integers"
call is "select id, first_value(t) over (order by id), last_value(id) over (order by id rows between unbounded preceding and unbounded following) from a order by id", "1,x y,4;2,x y,4;3,x y,4;4,x y,4", "FIRST_VALUE, LAST_VALUE"; call is "select q.id from (select id, row_number() over (order by id) as r from a) q where q.r between 2 and 3 order by q.id", "2;3", "a page of rows"
call is "select a.id, b.k, row_number() over (partition by a.id order by b.k desc) as r from a join b on a.id = b.id order by a.id, r", "1,7,1;2,9,1;2,1,2", "over a join"; call is "select id * 2 + row_number() over (order by id) from a order by row_number() over (order by id) desc", "12;9;6;3", "within an expression, and in ORDER BY"; call is "select count(*) from (select id, row_number() over (order by id) as r from a where id > 99) q", "0", "no rows"
call refuses "select median(n) over () from a", "-84"; call refuses "select n, row_number() over (order by n) from a group by n", "-84"; call refuses "select rank() over () from a", "-441"; call refuses "select sum(nosuch) over () from a", "-206"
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
