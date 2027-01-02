/* test_sqlscalar.rex - scalar functions of Db2 for i, arithmetic of dates, LATERAL (v0.1-dev93).  Measure: IBM's SQL reference.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
root = "/tmp/as400_sqlscalar_"random(100000, 999999); .local~checks = 0; .local~failed = 0
s = .As400System~new(root); j = s~newJob("H", "QSECOFR"); do c over .array~of("CRTLIB X", "CHGCURLIB X"); o = j~do(c); end; .local~q = .As400SqlSession~new(j)
call run "CREATE TABLE A (ID INT, N INT, T VARCHAR(10), D DEC(7,2), C CHAR(5), DT CHAR(10), S SMALLINT, Z NUMERIC(5,0))"; call run "CREATE TABLE B (ID INT, K INT)"; call run "CREATE TABLE ONE (I INT)"; call run "INSERT INTO ONE VALUES (1)"
call run "INSERT INTO A VALUES (1, 3, 'x y', 1.50, 'ab', '2026-01-31', 7, 42), (2, -12, NULL, -0.25, '', '12/25/2026', -1, 0)"; call run "INSERT INTO B VALUES (1, 7), (2, 9), (2, 1)"
say "texts"
call v "ucase('aB'), lcase('aB'), replace('abcb', 'b', 'XX'), replace('abcb', 'b'), repeat('ab', 2), '[' || space(2) || ']'", "AB,ab,aXXcXX,ac,abab,[  ]"; call v "locate('b', 'abcb'), locate('b', 'abcb', 3), posstr('abcb', 'c'), position('b' in 'ab'), locate('z', 'abc')", "2,4,3,2,0"
call v "insert('abc', 2, 1, 'XY'), lpad('7', 3, '0'), rpad('7', 3, '*'), lpad('abcd', 2), translate('a.b', ',', '.'), translate('ab')", "aXYc,007,7**,ab,a,b,AB"; call v "strip('xxaxx', b, 'x'), strip('xxaxx', leading, 'x'), trim(leading '0' from '00120'), trim(both from ' a ') || '|', strip(' a ') || '|'", "a,axx,120,a|,a|"
call v "substring('abcd', 2, 2), substring('abcd' from 2 for 2), substring('abcd' from 3), concat('a', 'b'), 'a' concat ('b' concat 'c')", "bc,bc,cd,ab,abc"; call v "ifnull(cast(null as int), 4), value(cast(null as char(1)), 'n'), greatest(3, 9, 5), least('b', 'a'), max(1, 2), min(1, 2)", "4,n,9,a,2,1"
call is "select case when ucase(t) = 'X Y' then 'yes' else ifnull(t, '-') end from a order by id", "yes;-", "in CASE"; call is "select ucase(t), count(*), max(length(t)) from a group by ucase(t) having max(length(t)) > 1", "X Y,1,3", "GROUP BY and HAVING"; call is "select id from a where n > 0 and max(n, 4) = 4", "1", "MAX of two in WHERE: did not end in v0.1-dev92"; call refuses "select hex(t) from a", "-84"
say "numbers and CAST"
call v "round(1.55, 1), round(-1.55, 1), round(155, -1), truncate(-1.59, 1), round(2.5, 0), trunc(7.9, 0)", "1.60,-1.60,160,-1.50,3.0,7.0"; call v "cast(1234567890.12 as dec(12,1)), cast(12345678901 as bigint), cast('  7 ' as smallint), decimal(7, 5, 2), dec('3.14159', 5, 2), int(-7.9)", "1234567890.1,12345678901,7,7.00,3.14,-7"
call v "'[' || cast(3 as char(4)) || ']', '[' || cast('abc' as char(5)) || ']', cast('abcdef' as varchar(3)), '[' || char(3) || ']'", "[3   ],[abc  ],abc,[3          ]"; call v "'[' || char(0.50) || ']', varchar(-0.50), varchar(12.00)", "[.50 ],-.50,12.00"; call v "ln(2.718281828459045), log10(1000), exp(0), power(2, 40)", "1,3,1,1099511627776"
call is "select digits(n), digits(d), digits(s), digits(z) from a order by id", "0000000003,0000150,00007,00042;0000000012,0000025,00001,00000", "DIGITS by the type"; call is "select length(n), length(d), length(c), length(t), length(s), length(z) from a where id = 1", "4,4,5,3,2,5", "LENGTH of a number is its storage"; call is "select hex(n), hex(d), hex(s) from a order by id", "00000003,0000150F,0007;FFFFFFF4,0000025D,FFFF", "HEX of numbers"
call is "select int(d) / 2, cast(d as int) / 2, decimal(n, 5, 1) / 2, year(dt) / 1000 from a where id = 1", "0,0,1.5,2", "what is an integer, and what is not"
call refuses "select cast('abc' as int) from a", "-420"; call refuses "select cast(100000 as smallint) from a", "-802"; call refuses "select cast(12345 as char(3)) from a", "-433"; call refuses "select cast(n as blob) from a", "-84"; call refuses "select cast(n int) from a", "-104"; call refuses "select ln(0) from a", "-802"
say "dates"
call v "year('2026-05-06'), month('05/06/2026'), day('06.05.2026'), quarter('2026-05-06'), dayofyear('2026-12-31'), dayofweek('2026-05-06'), dayofweek_iso('2026-05-10'), days('0001-01-01')", "2026,5,6,2,365,4,7,1"; call v "week('2026-01-01'), week_iso('2026-01-01'), week_iso('2027-01-01'), dayname('2026-05-06'), monthname('2026-05-06'), last_day('2028-02-01')", "1,1,53,Wednesday,May,2028-02-29"
call v "date('2026-12-31') + 1 day - 1 month, date('2024-02-29') + 1 year, date('2026-03-31') - 1 month, add_months('2026-02-28', 1), date(1)", "2026-12-01,2025-02-28,2026-02-28,2026-03-31,0001-01-01"; call v "timestamp('2026-01-31-23.59.59.999999') + 1 second, timestamp('2026-01-31', '10:00:00') - 11 hours, time('23:30:00') + 45 minutes", "2026-02-01-00.00.00.999999,2026-01-30-23.00.00.000000,00:15:00"
call v "char(date('2026-05-06'), usa), char(date('2026-05-06'), eur), varchar_format('2026-05-06-14.03.02.000000', 'DD.MM.YY HH12:MI AM'), extract(month from '2026-05-06'), hour('14:03:02'), midnight_seconds('00:02:01')", "05/06/2026,06.05.2026,06.05.26 02:03 PM,5,14,121"
call is "select date('2026-05-06') + k days, date('2026-05-06') + (k + 1) days from b order by k", "2026-05-07,2026-05-08;2026-05-13,2026-05-14;2026-05-15,2026-05-16", "a column of days"; call is "select id from a where date(dt) + 1 year > '2027-06-01'", "2", "in WHERE"; call is "select month(dt), count(*) from a group by month(dt) order by 1", "1,1;12,1", "in GROUP BY"
a = .q~execute("select current timestamp, current time, current date, id, now() from a where id = 1")~rows[1]; call check "the registers come in their order", a[1]~translate("0000000000", "123456789") a[2]~translate("0000000000", "123456789") a[3]~translate("0000000000", "123456789") a[4] (a[5] == a[1]), "0000-00-00-00.00.00.000000 00:00:00 0000-00-00 1 1"
call refuses "select date('2026-02-30') from a", "-181"; call refuses "select date('soon') from a", "-180"; call refuses "select date('2026-01-01') + 1 hour from a", "-182"; call refuses "select varchar_format(7, '999') from a", "-84"
say "in changes, in views, and columns with such names"
call changes "update a set t = replace(ucase(coalesce(t, 'zz')), 'Z', 'Q'), d = round(d * 1.05, 1)", 2; call is "select t, d from a order by id", "X Y,1.60;QQ,-0.30", "UPDATE"; call changes "delete from a where days(date(dt)) - days('2026-01-01') > 300", 1; call changes "insert into a (id, t, dt) values (5, ucase('abc'), char(date('2026-05-06') - 1 day))", 1; call is "select t, dt from a where id = 5", "ABC,2026-05-05", "INSERT"
call run "CREATE VIEW V AS SELECT ID, LCASE(T) AS U FROM A"; call is "select * from v order by id", "1,x y;5,abc", "a view"; call run "CREATE TABLE C (ID INT, YEAR INT, DATE CHAR(10))"; call run "INSERT INTO C (ID, YEAR, DATE) VALUES (1, 2026, '2026-01-01')"; call is "select year, date, year(date) from c where year = year(date)", "2026,2026-01-01,2026", "columns YEAR and DATE"; call is "select id from a where t = 'YEAR(DATE)' or id = 5", "5", "a text stays a text"
say "LATERAL, and a subquery's value beside sums"
call run "DELETE FROM A WHERE ID = 5"; call run "INSERT INTO A (ID, N) VALUES (2, 5), (3, 6)"
call is "select a.id, q.k from a, lateral (select k from b where b.id = a.id) q order by a.id, q.k", "1,7;2,1;2,9", "behind a comma"; call is "select x.id, q.k from a x left join lateral (select k from b where b.id = x.id and k > 7) q on 1 = 1 order by x.id", "1,NULL;2,9;3,NULL", "LEFT JOIN"; call is "select x.id, q.k from a x join lateral (select k from b where b.id = x.id) q on q.k > 5 where x.id < 9 or x.id > 9 order by x.id", "1,7;2,9", "JOIN ... ON beside OR"
call is "select x.id, q.c, q.s from a x cross join lateral (select count(*), sum(k) from b where b.id = x.id) q (c, s) where q.c > 0 order by 1", "1,1,7;2,2,10", "names for its columns"; call is "select x.id, r.p from a x, lateral (select sum(k) as s from b where b.id = x.id) q, lateral (select q.s + x.id as p from sysibm.sysdummy1) r where r.p > 0 order by x.id", "1,8;2,12", "one that reads the other"
call is "select (select max(k) from b), count(*), count(*) + (select min(k) from b) from a", "9,3,4", "beside sums"; call refuses "select a.id from a, lateral (select k from b where b.id = a.id)", "-104"; call refuses "select a.id from a right join lateral (select k from b where b.id = a.id) q on 1 = 1", "-84"
say "numbers of two types (v0.1-dev94)"
call run "CREATE TABLE M (ID INT, N INT, D DEC(9,2), F DEC(9,4))"; call run "INSERT INTO M VALUES (1, 2, 1, NULL), (2, 1, 1.5, 2), (3, 7, NULL, 2.5)"
call is "select d from m where d is not null union select n from m order by 1", "1.00;1.50;2;7", "1.00 and 1 are one value in UNION"; call is "select n from m intersect select f from m", "2", "in INTERSECT"; call is "select n from m except select d from m order by 1", "2;7", "in EXCEPT"
call is "select case when n > 1 then n else id end / 2 from m order by id", "1;1;3", "CASE ... END / 2 of integers is an integer"; call is "select 7 / case when n > 1 then 2 else 3 end from m order by id", "3;2;3", "and below the stroke"; call is "select case when n > 1 then d else 3 end / 2 from m where id = 1", "0.5", "a packed number in it: decimals"
call is "select varchar(coalesce(d, 10)), varchar(d + 1), varchar(d * f) from m order by id", "1.00,2.00,NULL;1.50,2.50,3.000000;10.00,NULL,NULL", "a number as text has the decimals of its type"; call is "select varchar(case when id = 1 then d else 5 end) from m order by id", "1.00;5.00;5.00", "CASE"
say "'ab' and 'ab ' are equal (v0.1-dev95)"
call run "CREATE TABLE P (ID INT, V VARCHAR(5), D INT)"; call run "INSERT INTO P VALUES (1, 'ab', 1), (2, 'ab ', 1), (3, 'c', 1), (4, 'AB', 1), (5, NULL, 1)"
call is "select v, count(*) from p where v is not null group by v order by v", "AB,1;ab,2;c,1", "GROUP BY"; call is "select count(distinct v) from p", "3", "COUNT(DISTINCT)"; call is "select count(*) from (select distinct v from p) q", "4", "DISTINCT, NULL is one more"; call is "select v from p group by v having count(*) > 1", "ab", "HAVING"; call is "select d, count(distinct v) from p group by d", "1,3", "in groups"
call is "select a.v, count(*) from p a join one on a.d = one.i group by a.v having count(*) > 1", "ab,2", "a join"; call is "select p.v, sum(p.d) from p group by p.v having sum(p.d) > 1", "ab,2", "with the name of the file"; call is "select length(v) from p where id = 2", "3", "the file keeps its blanks"; call is "select count(*) from p group by v || 'x' having count(*) > 1", "", "'ab ' || 'x' is another text"
o = j~do("DSPLIB QTEMP"); call check "nothing stays in QTEMP", j~temporary~objects("*FILE")~items, 0
s~powerDown; address system "rm -rf" root; say .checks "checks," .failed "failed"; exit .failed > 0
v: procedure                               /* expressions over one record */
  use arg list, want
  call is "select" list "from one", want, list; return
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
