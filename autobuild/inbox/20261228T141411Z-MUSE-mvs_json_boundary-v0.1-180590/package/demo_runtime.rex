/* Same service, JSON and XML. Architecture: Tom Dyer. Code: Muse. */
reg=.MvsServices~new~registerAll(.ServiceRegistry~new)
say "Operations:" reg~operations~makestring("L",", ")
say
say reg~handle('{"correlationId":"d1","service":"mq","operation":"put","params":{"queue":"ORDERS","message":"order <42> & paid"}}',"application/json","application/json")["body"]
say reg~handle('<envelope><correlationId>d2</correlationId><service>mq</service><operation>get</operation><params><queue>ORDERS</queue></params></envelope>',"application/xml","application/xml")["body"]
say reg~handle('{"correlationId":"d3","service":"db2","operation":"exec","params":{"sql":"SELECT * FROM ORDERS"}}',"application/json","application/xml")["body"]
::requires "src/ServiceRuntime.cls"
