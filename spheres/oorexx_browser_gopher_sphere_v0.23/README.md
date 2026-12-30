# oorexx_browser_gopher_sphere_v0.23

Documentation sphere of packages/oorexx_browser_v0.1-dev26. No code.

- Architecture: Tom Dyer.
- Engine and first browser: Muse. Code to dev22: Claude (Opus 5.6); from dev23: Claude (Fable 5.2).
- Written by: Claude (Fable 5.2), lane cornerman-browser, 29 December 2026.

Version 0.23 describes dev26 (SAFETY: a page's own guard on a form, ob.safeguards); 0.22 described dev25 (Map and Set by table, proxies, the interpreter's heap growth: ob.memory); what memory costs is in ob.memory, what live sites taught it is in ob.live, what a page's scripts may use is in ob.waiting, the record of searches is in ob.searches, the person's yes or no is in ob.ownmi, prepared pages are in ob.prepared, the large µMI in ob.large.

Start with `packs/oorexx-browser/articles/ob.start.json`.
Test: `rexx tests/test_sphere.rex` with ALCHEMY_REPO_ROOT set to a clone of main that has the package.
