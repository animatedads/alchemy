say .ConnectorHash~sha256("")
say .ConnectorHash~sha256("abc")
say .ConnectorCodec~encode(.array~of("a","00"x))
say c2x(.ConnectorInteger~encode(-2,32,1,"BE"))
say .ConnectorInteger~decode("fffffffffffffffe"x,64,1,"BE")
::requires "RexxmasConnector.cls"
