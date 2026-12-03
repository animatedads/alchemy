# Qualification — not deployment

The Autobuild gate runs only the native ooRexx suites listed in
integration.json. They do not use an account, perform remote work or spend
GPU time. The receipt hash suite checks the native fallback and, on a host
with Foreign Runtime/OpenSSL, independently verifies the accelerated path.
The managed provider suite starts native detached Rexx fixture workers.

The optional integration harness uses Python only to host the actual SDK
boundary and inject a fake CUDA library. It is not a workload script and
must not be installed in a Space. The production dispatch and GPU operations
are executed by ooRexx through Josep Maria Blasco's upstream bridge.

For the two optional tests use installed ooRexx 5.3.0 r13704 or later,
unmodified upstream ooRexxPython and the package paths from integration.json.
With the upstream bridge importable for both languages:

    python tests/test_embedded_bridge.py

For the local HTTPS integration, install Gradio and Spaces (tested with
6.33.0 / 0.53.0), generate a test-only certificate for localhost with a DNS
subject alternative name, start the isolated fixture:

    python tests/gradio_fixture.py 18445 KEY.pem CERT.pem

In a separate shell with the same ooRexx and API Client/Foreign Runtime
environment:

    rexx tests/test_gradio_https.rex API_CLIENT_BRIDGE_DIRECTORY CERT.pem

Stop the fixture afterward. Keep the fixture offline, disabled analytics,
no credentials, and no real remote allocation. Its expected SSE error
produces a local Gradio traceback; the test requires an UNCERTAIN dispatch
with the exact event and bounded POLL REMOTE_ERROR classification.
