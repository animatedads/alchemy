/* mq-gateway.rex PORT STORE QMGR MAXCLIENTS
   The queue manager MVS never had, staying up on loopback.
   Architecture: Tom Dyer. Code: Muse. */
parse arg port store qmgr maxClients
if port = '' then port = 37075
if store = '' then store = '/tmp/mas-mq'
if qmgr = '' then qmgr = 'ALCH'
if maxClients = '' then maxClients = 0
call SysMkDir store
gw = .MqGateway~new(port, store, qmgr)
rc = gw~serve(maxClients)
say 'MQ GATEWAY EXIT served='rc
exit 0
::requires 'MqGateway.cls'
