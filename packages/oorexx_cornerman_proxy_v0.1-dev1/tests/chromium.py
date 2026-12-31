"""chromium.py ADDRESS... - real Chromium through the proxy's TCP listener. Code: Claude (Opus 5.6).
The proxy sign-in is answered here over DevTools: when Playwright is given the user and token itself, it switches
Chromium's cache off, every request then says no-cache, and a proxy must ask the server again."""
import os, sys
from playwright.sync_api import sync_playwright
if "--can-start" in sys.argv:
    with sync_playwright() as p: p.chromium.launch().close()
    sys.exit(0)
b = int(os.environ["B"]); user = os.environ.get("PROXY_USER", "tom+chromium"); reload = "--reload" in sys.argv
with sync_playwright() as p:
    br = p.chromium.launch(args=["--disable-background-networking", "--disable-component-update", f"--proxy-server=http://127.0.0.1:{b+2}", "--proxy-bypass-list=<-loopback>"])
    ctx = br.new_context(ignore_https_errors=True); pg = ctx.new_page(); d = ctx.new_cdp_session(pg)
    d.on("Fetch.requestPaused", lambda e: d.send("Fetch.continueRequest", {"requestId": e["requestId"]}))
    d.on("Fetch.authRequired", lambda e: d.send("Fetch.continueWithAuth", {"requestId": e["requestId"], "authChallengeResponse": {"response": "ProvideCredentials", "username": user, "password": os.environ["TOKEN"]}}))
    d.send("Fetch.enable", {"handleAuthRequests": True})
    for a in sys.argv[1:]:
        if a.startswith("--"): continue
        r = pg.goto(a, wait_until="load", timeout=30000)
        if reload: r = pg.reload()
        print("== chromium", br.version, r.status, "proxy:", r.headers.get("x-cornerman-proxy", "-"))
        print(pg.inner_text("body"))
        print("trackers left:", pg.evaluate("[...document.querySelectorAll('script[src],img,link')].filter(e=>/google-analytics|doubleclick|pixel/.test(e.outerHTML)).length"))
    br.close()
