/* A real browser UI served by the native Alchemy HTTPS server.
   This launcher is explicitly read-only fixture mode, not live Rasen Falcon. */
parse arg cert key port
if cert='' | key='' then do
  say 'Usage: rexx bin/serve_fixture.rex LOCAL_CERT.pem LOCAL_KEY.pem [PORT]'
  say 'Requires RF_HTTPS_BRIDGE_DIR and REXX_PATH to native Alchemy HTTPS/Foreign Runtime.'
  exit 2
end
if port='' then port=8447
if \datatype(port,'W') | port<1024 | port>65535 then do
  say 'Invalid port'
  exit 2
end
bridge=value('RF_HTTPS_BRIDGE_DIR',,'ENVIRONMENT')
if bridge='' then do
  say 'RF_HTTPS_BRIDGE_DIR must point to the installed native HTTPS bridge definitions'
  exit 2
end
parse source . . sourceFile
base=filespec('D',sourceFile)||filespec('P',sourceFile)||'../'
config=.HttpsServerConfig~new
config~certificateFile=cert
config~privateKeyFile=key
config~bindAddress='127.0.0.1'
config~port=port
config~bridgeDirectory=bridge
config~connectionWorkers=1
config~maxPendingConnections=8
config~maxBodyBytes=65536
transport=.RFOperatorFixtureTransport~new
ssc=.RFOperatorFixtureSSC~new
knowledge=.RFOperatorKnowledge~new(transport,ssc)
app=.RFOperatorWebController~new(transport,port,base||'web/operator.css',.true,knowledge)
server=.HttpsServer~new(config)
ignore=.RFOperatorHttpsBinding~install(server,app)
say 'Native ooRexx Rasen Falcon operator UI fixture - NO LIVE WRITES'
say 'Open: https://127.0.0.1:'||port||'/'
server~serve
exit 0
::requires 'RFOperatorFixtureTransport.cls'
::requires 'RFOperatorFixtureSSC.cls'
::requires 'RFOperatorKnowledge.cls'
::requires 'RFOperatorHttpsBinding.cls'
::requires 'RFOperatorWebController.cls'
::requires 'https_server.cls'
