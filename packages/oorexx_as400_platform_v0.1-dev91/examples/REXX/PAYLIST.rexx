/* PAYLIST - who earns more than the limit?  SQL and CL in one procedure.  Claude (Opus 5.6), for AlchemyOS4 */
parse arg limit .
if limit = '' then do
  say 'More than how much?'
  parse pull limit .
end

'CHKOBJ OBJ(STAFF) OBJTYPE(*FILE)'                    /* is the file there?  If not, make it */
if rc \= 0 then call setup

address '*EXECSQL'
signal on error
stmt = 'SELECT NAME, PAY FROM STAFF WHERE PAY > ? ORDER BY PAY DESC'
'PREPARE S1 FROM :STMT'
'DECLARE C1 CURSOR FOR S1'
'OPEN C1 USING :LIMIT'
total = 0; n = 0
do forever
  'FETCH C1 INTO :ROW.NAME, :ROW.PAY'
  if sqlcode = 100 then leave
  n = n + 1; total = total + row.pay
  say left(row.name, 12) format(row.pay, 6, 2)
end
'CLOSE C1'
say n 'people, together' total

address '*COMMAND' 'RTVSYSVAL SYSVAL(QTIME) RTNVAR(&T)'
say 'at' substr(t, 1, 2)':'substr(t, 3, 2)
exit 0

setup:
  address '*COMMAND' "RUNSQL SQL('CREATE TABLE STAFF (NAME CHAR(10), PAY DEC(7,2))')"
  address '*COMMAND' "RUNSQL SQL('INSERT INTO STAFF VALUES(''ANN'', 120.50), (''BOB'', 99), (''CY'', 310)')"
  return

error:
  say 'SQL said' sqlcode sqlerrmc 'in line' sigl
  exit 1
