# oorexx_browser_gopher_sphere_v0.34

Documentation sphere of packages/oorexx_browser_v0.1-dev40. No code.

- Architecture: Tom Dyer.
- Engine and first browser: Muse. Code to dev22: Claude (Opus 5.6); from dev23: Claude (Fable 5.2); from dev27: Claude (Sonnet 5.6).
- Written by: Claude (Fable 5.2) and, for 0.24, Claude (Sonnet 5.6), lane cornerman-browser, 31 December 2026.

Version 0.34 describes dev40, which is dev39 with one test apart; dev39 failed on Autobuild and is not on main (text that is not all ASCII, failed timers, Enter and keys, ob.live, ob.safeguards); 0.33 described dev38 (what a page hears of a person's click, formdata, link.sheet, ob.live); 0.32 described dev37 (scripts that a script adds, forms, tables, ranges, addresses, observers, ob.live); 0.31 described dev36 (forms sent although the page said no, mended, and the proxy keys default, ob.safeguards; events, observers, selectors, ob.live); 0.30 described dev35 (wrong form data sent, mended, ob.safeguards; :host and ::slotted, ob.live); 0.29 described dev34 (all traffic by the estate's proxy when the rules say so, ob.safeguards); 0.28 described dev33 (style sheets made by a script count, ob.live); 0.27 described dev32 (SAFETY: a page's own check of a form by setCustomValidity or checkValidity is obeyed, ob.safeguards; for..of takes one value at a time, ob.live); 0.26 described dev31 (element.slot, ob.live); 0.25 described dev30 (a meta refresh of 5 seconds or less is followed once; window.open and window.location say what was asked; ob.safeguards); 0.24 described dev29 (dev27 to dev29: forms as the HTML standard has them, more of the page model, an empty page says so; dev27 itself failed Autobuild on a fault not found and is not on main, dev28 holds its content); 0.23 described dev26 (SAFETY: a page's own guard on a form, ob.safeguards); 0.22 described dev25 (Map and Set by table, proxies, the interpreter's heap growth: ob.memory); what memory costs is in ob.memory, what live sites taught it is in ob.live, what a page's scripts may use is in ob.waiting, the record of searches is in ob.searches, the person's yes or no is in ob.ownmi, prepared pages are in ob.prepared, the large µMI in ob.large.

Start with `packs/oorexx-browser/articles/ob.start.json`.
Test: `rexx tests/test_sphere.rex` with ALCHEMY_REPO_ROOT set to a clone of main that has the package.
