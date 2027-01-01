# plan42_jobs 0.1-dev1

Architecture: Tom Dyer. Brief, answers and the "why" idea: 6.3 Astra. Code: Claude (Opus 5.6), 1 Jan 2027.

Puts a folder of packages in order, asks where it should not choose, and explains every decision. ooRexx on Linux; it needs unzip and sha256sum, and git for the release tags.

    export REXX_PATH=$PWD/src
    rexx bin/releases.rex plan FOLDER receipts=FOLDER repo=FOLDER
    rexx bin/releases.rex do FOLDER receipts=FOLDER repo=FOLDER
    rexx bin/releases.rex why FOLDER PROJECT receipts=FOLDER
    rexx bin/releases.rex true FOLDER CHECKSUM
    rexx bin/releases.rex released FOLDER CHECKSUM

- plan moves nothing. do moves files into "current development", "last release" and "older", and writes RELEASES.index.csv. Nothing is deleted or written over.
- Ours means: an integration.json with a name and a version. Everything else stays, and a folder whose name begins with "customer" is not opened.
- Released means: no dev, alpha, beta, rc or candidate in the version, and a git tag; or you said "released".
- Working means: a PASS from an autobuilder receipt or from a test report in the package that names the version. No evidence is called unverified, and stays when it is newer than the newest that is known to work.
- Decisions are kept in RELEASES.decisions by checksum. Other contents under the same name are asked about again.
- A project is done whole or put back; the others go on.

Not yet: the rules are in the code and are not read from an essay. Not tried on Windows or on a folder of somebody else. Packages older than integration.json are left alone as not known.

Test: rexx tests/test_releases.rex (20 checks)
