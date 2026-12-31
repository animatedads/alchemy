# oorexx_web_transport_v0.1-dev12

Architecture: Tom Dyer. This version: Claude (Opus 5.6), 23 December 2026.
Lane: cornerman-browser.

Requests to web servers under a policy. The contract for other transports is at the top of src/WebTransport.cls. Settings: WebPolicy~setting.

Every host gets our own user-agent. A host with a compatible-name line gets it in the form of the common browsers, with our name still in it.
