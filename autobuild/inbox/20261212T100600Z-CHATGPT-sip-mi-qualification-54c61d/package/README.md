# ooRexx SIP MI qualification v0.1-dev1

Architecture: Tom Dyer. Development and qualification: ChatGPT.

This is a separate qualification package for accepted SIP dev22 and the resident-service contract of Grid Emulator dev17. It does not replace SIP dev22, publish a telephone service, or introduce a new service host.

- The lifecycle wrapper and estate registrar example are carried from the existing SIP MI review branch; the wrapper owns local start/stop, not placement or route authority.
- The local gate compiles the pinned accepted SIP native source using the installed ooRexx SDK and tests 13 lifecycle, 12 synthetic intent-contract and 3 native REGISTER transaction assertions.
- The grid gate runs the synthetic intent scenario in virtual and separate-process modes. It requires the estate emulator's native Foreign Runtime crypto provider. The scenario demands UNCERTAIN after an effect but before commit, duplicate journal reply after commit, UK residency, and no repeated external effect.
- Origination in this fixture is a simulated external effect only, never a SIP INVITE or chargeable call. The quarantine step is an explicit fixture operator action, not a production reconciliation implementation. The fixture cannot authorize live call origination.
- Native SIP transaction testing invokes the real SIP native engine directly without sockets, using native OpenSSL. The native Foreign Runtime assertion in the grid gate concerns the emulator, not SIP's own crypto backend.

Local qualification on ooRexx 5.3.0 r13938, supplied Ubuntu 24.04 package: all 28 assertions passed; the grid gate could not run locally because the estate checkout and emulator dependencies are unavailable in this sandbox. Autobuild must execute both gates before publishing. No production failover, RTP or external provider connection is claimed.

The long-running native listener adapter remains outstanding: emulator dev17 provides a resident request/reply service with journalled state and explicit external effects, not a generic native listener supervisor. Next work is the real service MI activation seam and SIP/RTP ownership integration, rather than embedding a network listener inside the synthetic service fixture.
