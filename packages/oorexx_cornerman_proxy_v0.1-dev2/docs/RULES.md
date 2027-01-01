# The rules file

One setting on a line, `#` begins a comment. `name=value` is the same as `name value`. An unknown word or a bad value refuses the whole file.

| Setting | Meaning | When not said |
|---|---|---|
| `name NAME` | This proxy's name in `Via`; each proxy needs its own | cornerman-proxy |
| `tcp IP:PORT` | A TCP listener. Off 127.0.0.1 it needs `tcp-clear on`: tokens and pages would go in clear | |
| `xtp PEER SERVICE` | An XTP listener on a named service. The service must have keys, unless `xtp-clear on` | |
| `xtp-keys FILE` | The XTP service keys (oorexx_xtp, docs/SECURITY.md) | |
| `xtp-wire IP NIC` | In a service MI: a peer `mu`, the MI's management unit, over XTP level 2 on its own wire. IP is the MI's, 10.209.N.2 | |
| `xtp-peer NAME 3 raw36 IP`, `xtp-peer NAME 4 udp IP:PORT` | A peer for `xtp` and `route`, beside those in XTP_ROUTE_FILE | |
| `include FILE` | More settings from another file: for users and tokens, which only the owner may see | |
| `user NAME HASH` | From `bin/newuser.rex`. Without a user the proxy does not start | |
| `private IP:PORT` | One address off the public internet that may be reached. All others are refused | none |
| `connect-port N` | A port for HTTPS tunnels | 443 |
| `exit-address IP` | The address of ours that connections leave by | the system's |
| `route NAME direct` | A name for going straight out | `direct` |
| `route NAME tcp IP:PORT USER TOKEN` | By another proxy | |
| `route NAME xtp PEER SERVICE USER TOKEN` | By another proxy, over XTP | |
| `route-for HOST NAME` | The route for a host and those below it. `=HOST` is that host only | direct |
| `strip on\|off` | Tracker blocking and stripping | on |
| `trackers FILE`, `tracker HOST`, `tracker-off HOST` | The list, one more, an exception | none |
| `strip-parameter NAME ...` | More address parameters to take off, beside `utm_*`, `gclid`, `fbclid` and their like | |
| `cache HOST TYPE SECONDS` | Our own period. The first line that fits counts; HOST or TYPE may be `*`; 0 keeps nothing | |
| `cache-default N` | When the server says nothing about time | 300 |
| `cache-most N` | Nothing the server says is held longer | 604800 |
| `cache-bytes N`, `cache-item N` | Room in all, and for one answer | 64000000, 4000000 |
| `prefetch N`, `prefetch-off HOST` | Pages fetched ahead for each page read; 0 is none | 5 |
| `prefetch-hold N` | At least this long for a page fetched ahead whose server says nothing | 120 |
| `search on\|off` | Libraries, and recording for them | on |
| `search-bytes N` | Text in one session's library; the oldest page goes first | 8000000 |
| `capture-bytes N`, `no-capture HOST` | The most of one HTTPS connection that is recorded; hosts that never are | 8000000 |
| `key-wait N` | Seconds a recording waits for its key before it is thrown away | 60 |
| `session-idle N` | Minutes until an unused session ends | 60 |
| `interrogator FILE CLASS` | One of your own (src/ProxyInterrogators.cls says how) | |
| `timeout N`, `tunnel-idle N`, `body-bytes N`, `connections N` | Seconds, seconds, the most that is held to be read, clients at once | 20, 300, 8000000, 200 |

`cache` goes before what the server says about time, `no-store` included. It never moves anything from a session's own shelf to the shared one.
