/* jt400.rex - ooRexx asks an AS/400 by IBM's own JDBC driver, over Rene G. Flatscher's BSF4ooRexx.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *   CLASSPATH: jt400.jar (JTOpen, IBM Public License) and the jar of BSF4ooRexx
 *   rexx jt400.rex HOST USER         the password: environment AS400_PASSWORD
 * Against AlchemyOS4: rexx as400.rex FOLDER serve; at a 5250 STRHOSTSVR; HOST is 127.0.0.1.  Without the right to port 449 on the
 * host the port mapper does not start; then the ports are set below. */
parse arg host user .; password = value("AS400_PASSWORD", , "ENVIRONMENT")
if user == "" | password == "" then do; say "rexx jt400.rex HOST USER, and the password in AS400_PASSWORD"; exit 2; end
signal on syntax name failed
if value("AS400_OWN_PORTS", , "ENVIRONMENT") \== "" then do; a = bsf.loadClass("com.ibm.as400.access.AS400"); a~setServicePort(host, a~SIGNON, 8476); a~setServicePort(host, a~DATABASE, 8471); end
call bsf.loadClass "com.ibm.as400.access.AS400JDBCDriver"
conn = bsf.loadClass("java.sql.DriverManager")~getConnection("jdbc:as400://"host";naming=sql;prompt=false;errors=full", user, password)
say "Connected as" conn~getMetaData~getUserName "to" conn~getMetaData~getDatabaseProductName
call ask "Active jobs", "SELECT JOB_NAME, AUTHORIZATION_NAME, SUBSYSTEM, JOB_STATUS, CPU_TIME FROM TABLE(QSYS2.ACTIVE_JOB_INFO()) ORDER BY CPU_TIME DESC FETCH FIRST 20 ROWS ONLY"
call ask "Messages of the operator", "SELECT MESSAGE_TIMESTAMP, SEVERITY, MESSAGE_ID, MESSAGE_TEXT FROM QSYS2.MESSAGE_QUEUE_INFO WHERE MESSAGE_QUEUE_NAME = 'QSYSOPR' ORDER BY MESSAGE_TIMESTAMP DESC FETCH FIRST 5 ROWS ONLY"
call ask "Disabled profiles", "SELECT AUTHORIZATION_NAME, STATUS, SPECIAL_AUTHORITIES FROM QSYS2.USER_INFO WHERE STATUS = '*DISABLED'"
call ask "Lines", "SELECT INTERNET_ADDRESS, LINE_DESCRIPTION, INTERFACE_STATUS FROM QSYS2.NETSTAT_INTERFACE_INFO"
s = conn~prepareCall("CALL QSYS2.QCMDEXC(?)"); s~setString(1, "SNDMSG MSG('ooRexx was here') TOUSR(QSYSOPR)"); s~execute; s~close; say; say "SNDMSG went through."
conn~close; exit 0
failed:
  say "Failed:" condition("O")~message; exit 1
ask: procedure expose conn
  parse arg title, sql; say; say title; st = conn~createStatement; r = st~executeQuery(sql); m = r~getMetaData; n = m~getColumnCount
  do while r~next; t = ""; do i = 1 to n; v = r~getString(i); if v == .nil then v = "-"; t = t || v~strip "  "; end; say "  " t~strip("T"); end
  st~close; return
::requires "BSF.CLS"
