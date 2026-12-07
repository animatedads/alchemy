"""Local preview smoke only. No external sites, no live estate or real data."""
import pathlib, sys, threading
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from playwright.sync_api import sync_playwright
root = pathlib.Path(sys.argv[1]).resolve()
server = ThreadingHTTPServer(("127.0.0.1", 0), partial(SimpleHTTPRequestHandler, directory=root))
threading.Thread(target=server.serve_forever, daemon=True).start()
try:
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path="/usr/bin/chromium", args=["--no-sandbox", "--enable-unsafe-swiftshader"])
        page = browser.new_page(viewport={"width":1280,"height":850})
        errors=[]
        page.on("pageerror", lambda e: errors.append(str(e)))
        page.goto(f"http://127.0.0.1:{server.server_port}/")
        page.wait_for_function("document.body.dataset.ready === 'true'", timeout=15000)
        assert "GL OK" in page.locator("#renderInfo").inner_text()
        assert page.locator("#markers button").count()==3
        page.get_by_role("button",name="2028-12-03 Ramnicu Valcea, Romania").click()
        assert page.locator("#selectedTitle").inner_text()=="Ramnicu Valcea, Romania"
        facts=page.locator("#facts").inner_text()
        assert "DATE_ONLY" in facts and "UNLINKED" in facts and "NO_IDENTITY_ASSERTED" in facts
        page.get_by_role("button",name="Hide media library").click()
        assert page.locator("#library").is_hidden()
        assert page.locator("#facts").inner_text()==facts
        page.get_by_role("button",name="Show media library").click()
        assert page.locator("#library").is_visible()
        assert not errors, errors
        if len(sys.argv)>2: page.screenshot(path=sys.argv[2],full_page=True)
        browser.close()
    print("PASS Chromium/WebGL fixture, marker selection, independent evidence fields, library hide/show")
finally:
    server.shutdown()
