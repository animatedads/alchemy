/* db2-gateway.rex PORT MQSTORE QMGR DBROOT LOCATION MAXCLIENTS
   MQ and DB2 personalities together on loopback: the queue manager
   and the database MVS 3.8 never had.
   Architecture: Tom Dyer. Code: Muse. */
parse arg port store qmgr dbroot location maxClients
if port = '' then port = 37075
if store = '' then store = '/tmp/mas-mq'
if qmgr = '' then qmgr = 'ALCH'
if dbroot = '' then dbroot = '/tmp/mas-db2'
if location = '' then location = 'ALCH'
if maxClients = '' then maxClients = 0
call SysMkDir store
call SysMkDir dbroot
gw = .Db2NoSqlGateway~new(port, store, qmgr, dbroot, location)
rc = gw~serve(maxClients)
say 'DB2 GATEWAY EXIT served='rc
exit 0
::requires 'Db2NoSqlGateway.cls'
