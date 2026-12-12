# Alchemy API review 0.1-dev1 | 12 December 2026

Architecture: Tom Dyer. Implementation: ChatGPT. Read-only release comparison,
not deployment authority. The MI runs src/ApiReview.cls with no host calls.
Use ooRexx 5.3 r13938 and the estate checkout with grid emulator dev18 and its dependencies:

    REPO_ROOT=/absolute/path/to/alchemy bash run.sh

The process scenario submits the twelve website deltas, an invalid pair and SUMMARY.
It kills the London site after r4 commits. The emulator compares replies and state
against a reference, checks journal replay and UK placement. This is an emulator
test of the review service, not evidence of live website, mail or LDAP availability.

## Comparing another drop

From this directory with Bash (Python 3 only for optional host-side collection):

    set -o pipefail
    python3 pairs.py /path/to/package /path/to/candidate.zip | REXX_PATH="$PWD/src" rexx compare.rex

Use clean directories or ZIPs with one enclosing folder. Compares regular file
contents by relative path, not modes, signatures or empty directories. Supply a
complete union, one row per path: left SHA-256, space, right SHA-256, space,
relative path. A dash denotes absence. A partial input cannot establish completeness.
Exit 0 equal, 1 differences, 2 malformed/empty or duplicate path. Check the collector's
exit too. MI requests are PAIR left right or SUMMARY. The client owns path identity.
Counters: same, changed, left only, right only, invalid. FULL requires a new batch.

## Evidence and corrections

evidence/website.txt columns: path, Git, review, candidate (space-free paths here).
Git animatedads/alchemy e733e336bfbc99bf033ed7829a1c459796a72aa5,
packages/rasenfalcon_delivery_v0.4.5. ZIP SHA-256:
* rasenfalcon_delivery_v0.4.5_review_source.zip db0958a5bc8035236ffbbb8f5c7a984849af8181c8a9de60b1a657e8f6aea641
* rasenfalcon_delivery_v0.4.5_source_candidate.zip 30d8122e39b481d16bc3b313718dd6ab530c9132a3a778dd2fefddc65fdfb5bd

Git matches review (82). Candidate: 73 same, 6 changed, 3 each exclusive.
The files are historical snapshots. Do not replace the Git tree with the candidate.

1. Website / HTTPS: retain Git public_role_slice.py, its test and guide. Reconcile
   the candidate integrity probe, test and qualification guide with the platform
   HTTPS owner. Combine both runners and site contract checks, regenerate the source
   lock from the merged tree, rerun both suites and publish a distinct version.
2. LDAP / mail: require application role results for allowed and denied directory
   identities, then correlate platform SMTP acceptance with IMAP retrieval of the
   same test message. Record version, receipt and outcome, never credentials.
3. MU / MI: repeat the replay test on each service with its own state model and
   effects declaration. For mail, check durable delivery IDs after failover.
4. Language bindings: produce identical path unions in each adapter; reject malformed
   digests before comparison. Keep strict string equality for all-digit digests.
   A matching digest proves byte equality only, not API compatibility.
