# Brand UI ooRexx local preview v0.1-dev1

Status: LOCAL_PREVIEW_ONLY. NOT DEPLOYED. NOT ESTATE QUALIFIED. NOT PRODUCTION.

A bounded interactive Brand UI proof using native ooRexx 5.3.0 r13938 and oosockets.cls/liboosockets. It binds 127.0.0.1 only and must not be exposed to untrusted clients.

Run: rexx brandui.rex 18765
GET / renders a brand form and session list. POST /brand adds a brand to in-process state. Names are HTML-escaped; unrecognised routes give 404. State is intentionally erased on process restart.

This is not an authorised Brand Builder CMS: there is no durable storage, authentication, LDAP/Security Manager integration, approved claims or policy authority, Wire intention/event dispatch, own HTTPS, or Grid Emulator failover qualification.

Local qualification with the supplied oorexx-5.3.0-13938.ubuntu2404.x86_64.deb passed GET, POST, second GET, HTML escaping and 404 on 12 December 2026. Run qualify.sh to reproduce. No Autobuilder receipt has been claimed.

Production gate: build the governed persistent Brand CMS with approved claim contracts; attach real Wire events/intentions, LDAP + Security Manager, own HTTPS; test Grid Emulator placement, failover and sovereignty; publish a reachable endpoint only after deployment verification.
