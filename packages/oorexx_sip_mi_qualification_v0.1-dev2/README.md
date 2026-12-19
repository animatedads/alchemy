# ooRexx SIP MI qualification v0.1-dev2

Architecture: Tom Dyer. Development and qualification: ChatGPT.

This package narrowly qualifies accepted SIP dev22 components against the
estate's resident-service fixture. It is not a production telephony service.

- The local gate builds the pinned SIP native source and runs 28 lifecycle,
  intent-fixture, and native REGISTER transaction assertions.
- The Grid gate runs the synthetic intent scenario in virtual and process
  modes on Grid Emulator dev62 with Queue Fabric dev13.
- The separate Grid substrate gate passed on AlchemyTest request REQ-00013303:
  process MIs, resident-service failover, and mixed XTP/TCP carriers passed
  on ooRexx 5.3.0 r13762.
- Origination in the fixture is simulated; no live SIP INVITE, provider,
  RTP media, or chargeable call is exercised. The quarantine step is a
  fixture action, not production reconciliation.

This does not prove that the SIP registrar or call/media workers can be
activated as long-running MI services. Grid's resident-service contract
journals request/reply work but does not provide a SIP listener supervisor.
Native SIP listener activation and ownership of SIP/RTP endpoints during MI
failover remain open.
