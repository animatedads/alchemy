/* Real Java stack in the ooRexx process. No shell/Java subprocess for the peer. */
parse arg serverPort peerPort
if \serverPort~datatype("W") | \peerPort~datatype("W") then exit 2
peer = .bsf~new("alchemy.sip.test.JainSipPeer")
result = peer~runSuite(serverPort~string,peerPort~string)
if result~string \== "PASS JAIN-SIP UAC wire suite" then exit 1
say result
say "PASS BSF4ooRexx JAIN-SIP peer"
exit 0
::requires "BSF.CLS"
