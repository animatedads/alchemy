# Queue Fabric XTP/UDP producer-proof qualification dev1

Architecture: Tom Dyer. Qualification: ChatGPT. Existing emulator carrier and task fixture: Claude (Opus 5.5).

Pins accepted Grid Emulator dev22, Queue Fabric dev11, Producer Proof dev2, XTP dev38, Crypto 0.8.6 and Access Permissions 0.2. Reuses the emulator's unmodified QueueXTPClientTransport and QueueXtpListener, and its native library build helper. No TCP fallback, no new transport, no production changes.

Two independent OS tasks exchange five persistent work packages each over native XTP sessions on private loopback UDP, using the existing channel fabric and separate journals. Each task must observe matching receipts before either listener stops. Receiver claims one message, then reopens the persistent manager and verifies every recovered claim, exact order, identity, body, stable idempotency key, and header independence. The last message in each direction is valid at the carrier layer but has modified producer body bytes: the producer gate must deny attribution. No mail is sent.

Uses the actual AuthenticationAssertion/AuthenticationVerifier, with synthetic fixture principals and a distinct test-only attribution key. This is not a production LDAP authority or route-residency qualification. Dev22's XTP carrier protection is none for local loopback; Queue Fabric's authenticated sealed frames are not protected native XTP cross-MU forwarding. Reopening a manager is not an OS crash test.

Local r13938 translation PASS (producer_task.rex Git blob 130308fabef0a9aad7a39512070dcc81037a14ef). Full two-process runtime not run locally; mandatory Autobuild test builds/uses the accepted native dependencies. A passing result does not authorize mail release.
