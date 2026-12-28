/* LS - BREXX/370 fake USS client. Architecture: Tom Dyer. Code: Muse.
   Cwd kept in TSO profile variable USS_CWD. Request crosses MAS USS ops
   to host gateway; EBCDIC conversion at gateway, CP1047 default.
   UFSD (Update 6) owns / and /www; offworld owns the rest.
   USSREQ routes by path, guest stub (X'75'/3172 transport, as MQ/DB2/CICS). */
parse arg args
cwd=value("USS_CWD",,"TSO")
if cwd="" then cwd="/home/tom"
if args="" then args=cwd
say ussreq("LIST" args)
exit 0
ussreq: procedure; parse arg line
  /* TODO guest stub: send line, return reply; timeout -> USS-IO-TIMEOUT */
  return "USS-IO-TIMEOUT stub not linked (host demo: demo_uss.rex)"
