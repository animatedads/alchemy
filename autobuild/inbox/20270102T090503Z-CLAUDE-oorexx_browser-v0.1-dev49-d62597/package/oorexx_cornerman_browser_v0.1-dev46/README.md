# oorexx_cornerman_browser v0.1-dev46

Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 December 2026.
Lane: cornerman-browser. Core used, not changed: oorexx_cornerman v0.1-dev46 and dev32 to dev42 (the plugin for an own MI needs dev40).

A browser that a language model drives over MCP: `browser.fetch`, `show`, `read`,
`click`, `type`, `choose`, `submit`, `back`, `close`, and in Cornerman
`browser.result`.

## Fetch once, look often

    browser.fetch  url: https://comp.lang.rexx.narkive.com/zoVqX1EO/oorexx-multithreading
                   show: "sample" | "documentation"   around: 3
    browser.show   fetch: f1   show: "REPLY" | "unguarded"   max_tokens: 100
    browser.show   fetch: f1   from: 49   to: 62

A page is answered as numbered lines, `20: Where could I find a sample or
documentation?`, with `...` where lines are left out, and each link or control with
the line it stands on. `show` answers only the lines with those words and `around`
lines on each side (3 when it is not said). `|` is or; capitals do not matter.

- Every answer has a fetch id. `browser.show` looks in that page again and asks
  nothing of the web site, also after the browser has gone on to another page
  (then `current` is false and there are no refs). The last 20 are kept, at most
  8 million characters; `close` forgets them.
- `max_tokens` covers the lines and their elements, not the frame around them (url,
  title, notices: about 100 more). With too little room, `around` shrinks first,
  then later finds are left out: `matches` says found and shown, `next` is the line
  to go on from. A token is counted as three characters. That is an estimate: the
  server does not know the model's own count.
- With `show`, the page's scripts are not run (they take most of the time), and the
  answer says so. `scripts: true` runs them. With profiles, they decide instead.

## Profiles: JavaScript out of action

Most of a page's time goes into its scripts, and most scripts are not for a reader.
The rules line `script-profiles scripts.profiles` names a file beside the rules file
that says which scripts are not fetched and not run. The words are explained at the
top of ScriptProfile.cls; rules/scripts.profiles holds two profiles:

- `relentless`, for every site without a line of its own: no script at all. A page that
  then has fewer than 40 words is read again with all scripts but the trackers.
- `trackers`: counters, advertising, cookie questions, chat, movement.

What is out of action answers everything with nothing: a call, a property, a loop, a
promise. So a script that is kept does not stumble over one that is not there.

A page with none of its scripts running is prepared: no engine is made for it (README of oorexx_web_browser). Most
such pages then take about a second.

A site that needs some of its scripts gets a profile of its own. This proposes one:

    rexx bin/profile.rex RULESFILE govuk https://www.gov.uk/

It asks the site once and loads the page about ten times, with fewer and fewer scripts,
until it knows which ones must run for the same text, links, fields and the same buttons
that react. It prints profile text for a person to read and put into the file. Scripts
that may clean HTML or look at a form before it is sent are marked DECIDE and kept.

The file is the operator's. A page or a model cannot choose or change a profile. The
answer's notices say which profile was used and how many scripts were not run. With no
script, a form is sent without the page's own checks; it is held for approval as always.

## Why there is a host

All of Cornerman's work runs on one activity and a page takes seconds; and the
JavaScript engine keeps its state for the whole process. So the plugin only
writes an order into its own store and answers at once. `bin/host.rex`, another
process, gives each account a worker process of its own, carries the order out and
writes the answer back. Cornerman's core is not changed.

    model -> Cornerman -> plugin store -> host -> worker (one for each account) -> web

## In an MI: the network here, the page in a µMI

Architecture: Tom Dyer, 24 December 2026.

    rexx bin/host.rex <Cornerman state>/plugins_data SPOOL RULESFILE umi workers=3

    model -> Cornerman -> plugin store -> host in the MI -> web
                                            |  one door
                                          µMI (one for each account): page, CSS, JavaScript

- The MI has the transport, the rules, the cookies and what waits for a yes. It loads
  neither the browser nor the engine (tested).
- The µMI has the session, the browser and the engine as one text (UmiBundle.cls), and
  no network, file or key. `.umiservice` is its one way out. UmiGate.cls answers it: fetch,
  fetch several, cookies that a script may see, hold. The µMI is not told which sites are open.
- UmiGate believes nothing. If a page takes its µMI over, it can ask for what any page may
  ask for on the listed sites. It cannot send: the MI keeps the request that waits,
  shows the person that request and not the µMI's words for it, and lets exactly it
  through, once. HttpOnly cookies do not go in.
- A µMI that hangs, ends or breaks the protocol is replaced. Its page is lost, the log-in is not.
- The µMI's parent is the grid's UmiHost.cls, found on REXX_PATH. Tested with
  rexxos_grid_emulator dev65: its µMI is a process in a network namespace with no interface.
  The file system is not closed off there; in a real µMI there is none.
- It also runs in ChatGPT's native guest, in a private copy with a larger heap, a clock and one routine more:
  tests/native/README.md, with the plan for the real one.
- Memory: the MI's side 40 to 60 MB; a µMI 225 to 886 MB at its peak for one page. Tom Dyer allows it a large µMI; 1 GiB is the size measured to be enough.

A script's request is let through only with the same body and the same headers as shown, with a µMI and without. A script that puts the time
into its data asks again.

## By the estate's proxy

Tom Dyer's design: the browser keeps nothing, the proxy (oorexx_cornerman_proxy, sphere cornerman-proxy) keeps, strips
trackers and lets a person search what was read. The rules line `proxy my.proxy` sends all traffic of every account
there. my.proxy stands beside the rules:

    xtp NEWYORK1 web.proxy          or   tcp 127.0.0.1:3128
    xtp-keys my.xtp.keys
    user tom
    token TOKEN                     from the proxy's bin/newuser.rex
    # route frankfurt1              leave by that route of the proxy
    # keys on                       pass the keys of HTTPS connections back to the proxy, so that what
                                    was read by HTTPS can be searched there; off unless this is said

- Put the proxy's `src` on REXX_PATH, for XTP also the XTP package's `rexx` and its library, and XTP_ROUTE_FILE. The
  host says in its log "all traffic goes by the proxy ...".
- my.proxy and the XTP key file must be open to their owner only (`chmod 600`), or they are refused. A worker reads
  them before it becomes a user of its own and cannot read them after. A µMI never has the token.
- Nothing goes direct when a proxy is named. Wrong settings, a missing class or a proxy that does not answer: no page,
  and the reason is in the answer.
- Each account has a session of its own at the proxy, `tom+b...`. The host's log names it, so that a person can sign in
  there and search what that account has read. One account does not find another's pages.
- The browser's rules are asked first, as always: sites, effects, limits, a person's yes. A private address must stand in
  both rules files, this one's and the proxy's. The proxy looks the name up again and examines the address itself.
- TCP to another machine is refused unless `tcp-clear on` is said: token and pages would go in clear.
- Without µMIs, a page that broke out of the JavaScript engine into its worker could use the token that the worker
  holds. Where that matters, use µMIs: there the token stays with the host.

## Safeguards

- Only the sites in the rules file. With no rules file, none.
- Nothing off the public internet, whatever the name says, redirects included.
- Forms and scripts that send data are held. The model gets NEEDS_APPROVAL and an
  id; a person sees where the data goes and what it is, and says yes or no on
  Cornerman's approvals page or with `bin/approve.rex`. No tool can approve. An approval is for that page and exactly
  that data, once, for ten minutes.
- Password, card and code fields: nothing is typed, nothing is shown.
- A ref is for one element of one page. If the page or the element's words have
  changed since they were read, the click is refused (STALE).
- Page text is marked `untrusted`, and characters that a person cannot see are out.
- On a server without µMIs the host gets `users=N`. Each account's worker is then a user of its own: it cannot read
  root's files or another account's folder, and what the host does in a worker's folder it does as that
  user. WorkerSide.cls says how. A worker that uses more than 1.5 GB is ended.
- Limits on script time and depth, requests, bytes, memory and time.
- The log has verbs, hosts and outcomes, never page text or typed text.

## The searches, and the model's own guesses

Wanted by Tom Dyer, 26 December 2026. A model may guess a figure, put the guess into its search, and then cite a real page that
only repeats it. browser.searches lists the words searched with, in order: ADDRESS (the query of an address that the model wrote
itself), FIELD (typed into a field that is not in a form that sends) and LOOK (the words of show). `own` holds the figures that no
page had shown before; `again` says that the model had brought the figure in already. A page that says the search back does
not make its figure a found one.

- It is a flag and never a block. The browser does not know the person's question, and the question's figures are listed too.
  Whoever knows it takes them away: .SearchFigures~of(question) gives the same keys.
- Figures only: percentages, amounts, dates, numbers of two digits or more. Not names, not conclusions, not "forty".
  A year alone is not listed. 1.2 million counts as shown when a page said 1,234,567.
- Kept in the memory of the account's worker: at most 200 searches, and the figures of pages, not their text. Nothing goes into a log.
  browser.close ends the record and it can be read until new work begins. When the worker ends, it is gone.

## When the interpreter itself fails

A notice with "Rexxmas internal error 98.941" (or another number) is a fault below the page, never the page's answer: that
script's task has ended, and the script could not catch it. ooRexx 5.3.0 before r13920 can do this by chance, when its
garbage collector runs while an error is raised. Fetch the page again. The cure is ooRexx r13920 or later.

## Rules

See rules/example.rules. A word that is not known refuses the whole file, and so does a
mistake in the profiles file.

The host's REXXMAS_HEAP_ROOM_MB reaches its workers: 0 on a small machine.

## Our name

Every site gets our own user-agent, and that is the default. Some sites have a list of
browser names and turn away the ones that are not on it. For such a site the rules line
`compatible-name HOST` sends the common form, `Mozilla/5.0 ... (KHTML, like Gecko;
compatible; RexxmasBrowser/...) Chrome/140.0.0.0 Safari/537.36`. Page scripts on that
host read the same name; every other host, also one that a page of that site draws on,
gets the plain one. `*` is refused. `compatible-chrome N` sets the version.

Our name is always in it and `navigator.webdriver` stays true. This is for lists of
names. A site that wants no programs can still see that this is one, and its answer
stands.

## In an MI of its own, on Cornerman dev40 or later

Tom Dyer, 24 December 2026: the browser gets its own MI, and page and JavaScript a µMI. plugin_own_mi/ is the plugin
for that. A tool answers with the page itself; there is no ticket and no browser.result. The core marks page text as
written by strangers. Two programs run in the browser's MI:

    model -> Cornerman's MI -> signed link -> plugin host (Cornerman's) -> store -> browser host -> web
                                                                               |-> a µMI for each account

The plugin host has the key of the link and no web. The browser host has the web and no key. The file of plugin links
in Cornerman's MI (addresses are examples):

    LINK id=browser to=10.209.4.2:7461 listen=10.209.3.2:7462 seconds=110
    LIMIT id=browser wait=100

`wait` is how long a tool waits for a page, 55 seconds when not said; keep it under the link's `seconds`. Test:
`sh tests/run_core.sh WORKDIR own`, 18 checks with the core, both hosts and the µMIs as separate processes.

The person's yes or no is given on Cornerman's own page (/approvals, from dev40). The manifest names two methods for it,
browser.approvals and browser.approval_answer; no tool and no other door has them. The page shows the address and every
field whole, with hidden characters made visible, and the answer says what became of it: SENT, DECLINED, GONE (the page has
changed, so nothing was sent) or FAILED. A second press gives the first outcome and sends nothing. What is longer than
the page may show can be read there and not approved. bin/approve.rex stays for the operator and for older cores.

## Run it beside Cornerman

    rexx bin/host.rex <Cornerman state>/plugins_data SPOOL RULESFILE users=620000 workers=3
    rexx bin/approve.rex SPOOL
    rexx bin/approve.rex SPOOL yes ID

No shell and no /proc are needed: Cornerman runs in an MI that has neither. tools/mi/MANIFEST.txt lists what an MI image
for the browser host needs. The paths may hold letters, digits, `_ - . /` only.

`rexx bin/manifest.rex write` prints the line for plugins.book.

## Tests

`sh tests/run.sh`: 65 checks of the session, 15 of the host and its workers (as root 22 more, with a user for
each worker, that try to get out), and
with ALCHEMY_REPO_ROOT set 13 in the newest real Cornerman core of that clone, 38 of a browser in a µMI
(among them a µMI that lies to its MI), the host's 15 with µMIs, and tests/grid/browser.scn: the browser as a
service on three emulated MIs, the live one killed in the middle, every reply compared with a run outside the grid.

`sh tests/run_core.sh WORKDIR try` goes the way of an install on a node made for the test: it drafts,
signs and checks plugins.book with Cornerman's own tool and a key that it makes and throws away, sees
that a changed book, another key and a changed plugin file are refused, and reads three real web sites
through the plugin. It needs the network, so Autobuild does not run it. It never touches a real node.

## Install on a node

1. Copy plugin/cornerman.plugin.json and plugin/CmBrowserSurface.cls to PLUGINS/browser/, where
   PLUGINS is the node's plugins folder.
2. Draft the book, put the browser's line into the node's own draft, and sign it. zone.key is Tom
   Dyer's: a signature for a real node is his.

       rexx cornerman.rex book draft plugins --config FILE
       rexx cornerman.rex book sign plugins DRAFT --config FILE
       rexx cornerman.rex book check plugins --config FILE

3. Put a rules file and scripts.profiles beside each other, and start bin/host.rex.
4. Restart Cornerman: it reads the book at the start.
