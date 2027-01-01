# plan42_jobs 0.1-dev2

Architecture: Tom Dyer. Brief, answers and the "why" idea: 6.3 Astra. Code: Claude (Opus 5.6), 1 Jan 2027.

Two ways to use it.

## A job said in sentences (dev2)

    export REXX_PATH=$PWD/src
    rexx bin/job.rex ESSAY.md NEWFOLDER

ESSAY.md is an explanation; its lines that start with "- " are read, by the 14 shapes of docs/THE_JOB_LANGUAGE.md. NEWFOLDER gets NEXT.md (what was built, what was decided for you, what was not read), the script with its rules, and a test that makes a folder of its own and looks at each rule. The reference essay is examples/tidy_releases_essay.md.

A sentence that is not known is given back and never guessed at. A name may hold letters, digits, blanks, "-", "_" and "." only, so no text of an essay runs.

One kind of job is known: a folder of packages put in order. Changing a shared library (Astra's job 2) and a submission (job 1) are not.

## The releases job with the usual rules

Puts a folder of packages in order, asks where it should not choose, and explains every decision. ooRexx on Linux; it needs unzip and sha256sum, and git for the release tags.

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

Not tried on Windows or on a folder of somebody else. Packages older than integration.json are left alone as not known.

Tests: rexx tests/test_releases.rex (20 checks), rexx tests/test_job.rex (9 checks)
