/* cics-gateway.rex PORT STORE REGION MAXCLIENTS
   The CICS region MVS never had, staying up on loopback.
   Defaults: port 37075, store /tmp/mas-cics, region CICS, serve forever.
   REXX_PATH must include this directory and the MAS HOST/src directory
   (MasWire.cls), e.g.
     REXX_PATH=~/workspace/mvs-cics/host:~/workspace/mvs-mq/mas/HOST/src \
       rexx cics-gateway.rex
   Architecture: Tom Dyer. Code: Muse. */
parse arg port store region maxClients
if port = '' then port = 37075
if store = '' then store = '/tmp/mas-cics'
if region = '' then region = 'CICS'
if maxClients = '' then maxClients = 0
call SysMkDir store
gw = .CicsGateway~new(port, store, region)
rc = gw~serve(maxClients)
say 'CICS GATEWAY EXIT served='rc
exit 0
::requires 'CicsGateway.cls'
