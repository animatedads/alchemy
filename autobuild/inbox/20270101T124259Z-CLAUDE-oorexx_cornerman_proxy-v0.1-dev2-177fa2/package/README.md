# oorexx_cornerman_proxy v0.1-dev2

A web proxy that is part of our own network, in ooRexx. It listens over XTP and TCP, and every request and answer passes a row of interrogators.

1. Architecture: Tom Dyer.
2. Code: Claude (Opus 5.6), 31 December 2026 and 1 January 2027. Review: Claude (Opus 5.6), lane cornerman-browser.
3. This text: Claude (Opus 5.6).

Lane: `cornerman-proxy`.

## What it does

| Asked for | Here |
|---|---|
| XTP and TCP listeners | `tcp` and `xtp` in the rules. The rest of the code does not know which one it is on |
| Strip and block trackers, interrogate | `TrackerInterrogator`; one of your own with `interrogator FILE CLASS` |
| Prefetch from the page | The pages it links to on the same site, five at most. Never pictures or files, never with a cookie |
| Keep within the cache period | HTTP's own rules, on two shelves: shared, and one for each session |
| Our own period | `cache HOST TYPE SECONDS`, `cache-default`, `cache-most` |
| Geo routes, A-B comparison | `route NAME ...` to another proxy of ours; `/compare` shows both side by side |
| Search what was browsed | One place for each session, `http://proxy.cornerman/`, over the estate's text extender |
| HTTPS keys passed back | The browser's comms hands over the keys of its own connections. See `docs/KEYS.md` |

## Try it

    export ALCHEMY_REPO_ROOT=/path/to/alchemy XTP_HOME=/path/to/a/built/oorexx_xtp
    . ./env.sh
    rexx bin/newuser.rex tom
    cp rules/example.rules my.rules

Put the `user` line that `newuser` printed into `my.rules`, then

    rexx bin/proxy.rex my.rules

Without XTP leave `XTP_HOME` out and take the `xtp` lines out of the rules. The proxy runs until a signal (TERM or INT) and then closes its connections.

**Chromium:** `--proxy-server=http://127.0.0.1:3128`, then sign in with the user and token. **The Cornerman browser:**

```rexx
place = .ProxyPlace~xtp("NEWYORK1", "web.proxy", "tom", token)     -- or ~tcp(ip, port, user, token)
comms = .ProxyTransport~new(place, rules~policy)
comms~passKeys = .true                                              -- only when HTTPS pages are to be searchable; off unless said
session = .BrowserSession~new(rules, .nil, comms)
```

The user name also says the session and the route: `tom`, `tom+research`, `tom@frankfurt1`, `tom+research@frankfurt1`.

## Tests

    sh tests/run.sh

| Test | What |
|---|---|
| `test_same_page` | Tom Dyer's: a real Chromium over TCP and the Cornerman browser over encrypted XTP pull the same page, with one retrieval; in both orders, and at the same moment |
| `test_wire` | 88 checks, spoken byte by byte by Python: who may use it, ways into the estate, malformed messages, what is kept for whom, trackers, prefetch, search, routes |
| `test_browser` | 23 checks: the Cornerman browser over XTP, HTTPS end to end, keys passed back, routes |
| `test_tls` | 23 checks: recordings made by OpenSSL, TLS 1.3 and 1.2, opened byte for byte; changed, cut, wrong key |
| `test_rules` | 57 checks: the rules file, periods, the page reader, a name with two faces, the clock |

Six faults were put into copies of the code (a signed-in page on the shared shelf, one library for all labels, private addresses reachable, two lengths accepted, a TLS tag not checked, recording without being asked). The tests found each one.

Measured in a virtual machine with two processors: 2 ms for a kept page, about 380 a second with 20 at once, 10 MB through in 0.3 s, 104 MB of memory with the dictionary.

## Limits

- **Tested on one machine.** No node of the estate runs it yet, and no public web site was fetched through it: this workspace has no way out. As the service of a booted MI, and between two nodes in network namespaces, it is tested in oorexx_cornerman_proxy_mi.
- **A private site is listed in two places**: in the rules of the browser's session and in those of the proxy. Each looks the name up for itself, and each refuses on its own.
- Chromium's HTTPS passes through unread and is not kept: it gives us no keys, and the proxy does not pretend to be the site. Trackers are refused there by host name, but not taken out of pages.
- HTTP/1.1. A browser that speaks HTTP/2 inside its tunnel is not disturbed; such a recording is not read.
- Libraries, shelves and keys are in memory only and end with the session or the proxy.
- One connection to a server for each request. IPv4 only, as in the browser's policy.
- The browser asks its own policy first, and that looks the name up where the browser is, also with a route elsewhere.
- The tracker list is a short one written by hand. Point `trackers` at your own.
