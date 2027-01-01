# HTTPS: the key goes back, the connection stays whole

Tom Dyer's rule, 31 December 2026: when Cornerman's comms has used an HTTPS key, the comms channel can pass it back to the proxy, to be stored so that the user can interrogate HTTPS sources.

1. The browser opens a tunnel and says `X-Cornerman-Keys: will-follow`. The proxy records the tunnel only then, and only over a protected channel: XTP with encryption, or the machine itself. It answers `keys=welcome`.
2. TLS runs between the browser and the site. The browser verifies the certificate and the name. The proxy has no certificate of its own and cannot change a byte.
3. OpenSSL gives the browser the secrets of that one connection (the NSS key log form). `native/tls_keytap.c` keeps them in memory, never in a file, and wipes them when taken.
4. The browser sends them with `POST http://proxy.cornerman/keys`. The proxy refuses them on a channel that is not protected.
5. The proxy opens the recording (src/TlsOpen.cls). The answers go into the session's own library and onto its own shelf, so the next request for that page is answered from there.
6. Key and recording are then dropped together. **What is stored is what the key opened, not the key.** A recording without its key goes after `key-wait` seconds, unread.

These are the secrets of one connection. They open no other connection, before or after, and are not the site's private key.

`transport~passKeys` is `.false` until the program or the operator sets it (since dev2; asked for by the browser lane, REQ-00018255). Besides, `no-capture HOST` for a host, `search off` for a proxy. Request bodies, cookies and passwords in a recording are read past and not kept.

Why a small C file: OpenSSL hands these lines to a callback that stays registered. The Foreign Runtime v0.22.6 has callbacks for the length of one call.
