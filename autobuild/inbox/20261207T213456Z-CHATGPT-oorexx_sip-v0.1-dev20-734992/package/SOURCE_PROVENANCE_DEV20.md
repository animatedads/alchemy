# dev20 source provenance

Architecture: Tom Dyer. Coding/update: ChatGPT.

- Base accepted dev19 source tree: f3ea50abdf8e3a06955e5f2ca62e21af392e276a
  (Git main acceptance commit 5387b23b77f13c17e16441998bd603ac90cdf85b).
- Estate inspected on Git main 79209dc5, 7 December 2026; refreshed to
  98226c1200f6756a0663e91267ed7e7877eb67b4 with matching dependency trees.
- Crypto v0.8.5 tree fa6762f0dc984766a8c20b8811b1b30afdabb4fa.
- Foreign Runtime v0.22.6 tree 8fd821ee55e4c67f9bca07defccab8e7465feeb8.
- Crypto/Foreign Runtime source read from Git; Library search returned older
  Crypto v0.8.3 archives, not a newer accepted Crypto version.
- New SIP bridge is standard OpenSSL 3 metadata, not duplicated crypto code.
  The shared Crypto target is loaded directly and no estate dependency was
  modified. Integration gate uses exact versioned dependency source paths.
- No production secrets or call recordings are included. Qualification uses
  fixture credentials and loopback endpoints. Java dependencies are external
  pinned artifacts as in dev19; not redistributed.
