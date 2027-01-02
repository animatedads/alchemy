# The ooRexx browser, in separate packages

Architecture: Tom Dyer. JavaScript engine and first browser: Muse (Meta Muse),
22 December 2026; idea of the engine: Gemini. Separation, safeguards, control,
MCP and the Cornerman plugin: Claude (Opus 5.6), 23 December 2026.
Rasen Falcon lane: cornerman-browser. "Rexxmas" is a working name; for the
browser it is one constant, `PRODUCT` in Browser.cls.

| Package | What it is | May use |
|---|---|---|
| oorexx_web_url_v0.1-dev2 | web addresses | nothing |
| oorexx_js_engine_v0.9-dev24 | the JavaScript engine | nothing |
| oorexx_web_transport_v0.1-dev17 | requests, policy, cookies | web_url |
| oorexx_web_browser_v0.1-dev35 | pages: HTML, CSS, scripts, clicks | web_url, js_engine |
| oorexx_browser_panel_v0.1-dev5 | test applications: the ncurses panel, one page as text | the public side of browser and transport |
| oorexx_cornerman_browser_v0.1-dev41 | a browser that a program drives: MCP, host, Cornerman plugin | the public side of the others |

The browser is given its transport; with none it works on local files. The
contract is at the top of WebTransport.cls. `tests/check_boundaries.rex` fails
when a package reaches into one that is not listed for it.

`deps/` holds estate packages as they were in Muse's v3.0.21 (API Client v0.4.1
with a clean-up fix that is not in git, Foreign Runtime v0.22.6) and from git
(Compress v0.1-dev5, Logging v0.7, Crypto v0.8.6, Runtime Reference v0.4).

## Try it

    sh oorexx_browser_panel_v0.1-dev5/panel.sh https://www.gov.uk/
    sh oorexx_browser_panel_v0.1-dev5/browser.sh https://www.gov.uk/ --width 100

## As a local MCP server

    . ./env.sh
    rexx oorexx_cornerman_browser_v0.1-dev41/bin/mcp.rex RULESFILE SPOOL

## On the grid: the network in an MI, the page in a µMI

Tom Dyer, 24 December 2026. The transport with its policy and cookies runs in the MI. The
page, its styles and the JavaScript engine run in a µMI, which has no network. See
"In an MI" in the README of oorexx_cornerman_browser.

## Tests

    sh test_all.sh

With ALCHEMY_REPO_ROOT set it also runs the plugin in the real Cornerman core.
Needs ooRexx 5.3, openssl, python3 (the hostile test site) and its pyte (`pip install
pyte`; it reads the panel's screen as a person would). Run here on ooRexx
5.3.0 r14252. In the engine this needs no CATCH, but r13196 was not tried.

See CHANGES.md for what was wrong in v3.0.21 and what is still open.
