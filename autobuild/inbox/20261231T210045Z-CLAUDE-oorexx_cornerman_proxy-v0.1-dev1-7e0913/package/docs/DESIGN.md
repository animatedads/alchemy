# How it works

    listener (tcp | xtp) -> ProxyChannel -> ProxyServer~oneRequest -> interrogators: request
      -> shelf (session's own, then shared) -> else fetch: direct | proxy over tcp | proxy over xtp
      -> interrogators: answer, page -> shelf -> the user -> interrogators: seen (library, prefetch)

| File in `src` | Part |
|---|---|
| ProxyWire.cls | Carriers for TCP and XTP, the buffered channel, HTTP/1.1 heads and bodies |
| ProxyServer.cls | Connections, exchanges, tunnels, routes, prefetch, recordings |
| ProxyCache.cls | `CacheJudge`: which shelf, how long. `ProxyCache`: the shelves, and one retrieval for many askers |
| ProxyInterrogators.cls | Trackers, prefetch, library |
| ProxySessions.cls | Users, sessions, the searchable library, the vault for keys and recordings |
| TlsOpen.cls | Opens a recording |
| ProxyDesk.cls | `http://proxy.cornerman/`: search, page, compare, keys, purge, end |
| ProxyTransport.cls | The Cornerman browser's comms by way of the proxy. Keeps the contract of WebTransport.cls |
| ProxyRules.cls | The rules file |

## Decisions

- **One retrieval.** Who asks first claims the address; the others wait for the answer. When it may not be kept they fetch for themselves, all at once and not one after another. Servers are asked for plain text (`Accept-Encoding: identity`), so that a page does not differ by browser. `Vary` is kept to.
- **Two shelves.** Shared only when request and answer have nothing personal: no cookie or password sent, no cookie set, not private. A page that a signed-in user got is that session's, even when the server forgot to say so.
- **A reload is a reload.** `no-cache` from a browser goes to the server. Playwright switches Chromium's cache off when it is given the proxy's password itself; tests must answer the sign-in another way (tests/chromium.py).
- **Our own browser keeps no pages.** Its transport holds style sheets and scripts for the time their server allows (`KeptFiles`); pages are kept here.
- **Not a way into the estate.** The name is looked up here, the address is examined, and that address is connected to. Off the public internet only what `private` lists.
- **Messages with two readings are refused**: two lengths, a length and chunks, folded lines, bare line feeds.
- **HTTPS that the proxy asks for itself** (prefetch, compare) is GET without cookie or password, with the certificate verified, and given out only over a protected channel.
- **Its own pages cannot be used by a web site**: `Sec-Fetch-Site` is looked at, and a POST needs `X-Cornerman-Control: 1`.
- **The log** (oorexx_logging) has hosts and outcomes. The user's own page has the addresses.

## On the estate

An MI of its own on each node, one rules file each, `xtp` listeners only. The `route` lines name the others: that gives the A-B comparison between, say, newyork1 and frankfurt1. `exit-address` is for a node with several addresses.
