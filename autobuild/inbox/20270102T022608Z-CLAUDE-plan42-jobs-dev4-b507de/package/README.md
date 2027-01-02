# plan42_jobs 0.1-dev4

Architecture: Tom Dyer. Brief, answers and the "why" idea: 6.3 Astra. Code: Claude (Opus 5.6), 1 and 2 Jan 2027.

Two ways to use it. All three jobs of the brief are known now.

## A job said in sentences

    export REXX_PATH=$PWD/src
    rexx bin/job.rex ESSAY.md NEWFOLDER

ESSAY.md is an explanation; its lines that start with "- " are read. NEWFOLDER gets NEXT.md (what was built, what was decided for you, what was not read), the script with its rules, and a test that makes a folder of its own and looks at each rule. Three kinds of job are known:

- a folder of packages put in order: 14 shapes, docs/THE_JOB_LANGUAGE.md, example examples/tidy_releases_essay.md;
- a new version of a shared library, brought to every project that uses it (dev3): 16 shapes, docs/THE_JOB_LANGUAGE_LIBRARY.md, example examples/new_library_essay.md. An essay that says "the library" is of this kind;
- changes of mine to a package, taken across to the newest version and made ready to be submitted (dev4): 18 shapes, docs/THE_JOB_LANGUAGE_SUBMIT.md, example examples/submit_essay.md. It has the sentence "Take my changes across to the newest version that is there."

A sentence that is not known is given back and never guessed at. A name may hold letters, digits, blanks, "-", "_" and "." only, so no text of an essay runs.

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

## The library job with the usual rules (dev3)

    rexx bin/library.rex plan FOLDER library=NAME new=FOLDER known=FOLDER repo=FOLDER
    rexx bin/library.rex do ...      why FOLDER PROJECT ...      replace FOLDER CHECKSUM ...

- FOLDER holds one folder for each project. new= is the new library with its integration.json, known= a folder with its older versions, repo= what ${REPO_ROOT} means.
- A copy is known by its contents. One that is no known version was changed by somebody: it is asked about and not replaced, until you say "replace" with its checksum.
- A project that takes the library from the machine gets the new version where the old one is named. What its integration.json asks for is what it is on; another version in a page is told and left. When nobody can tell, you are asked.
- CHANGELOG, CHANGES, RELEASE_NOTES and HISTORY stay (other names can be said). Reports of tests (VALIDATION, PROVENANCE, logs, reports) and pages about one old version are never changed: a new version written into them would claim a test that never was. So a changed project still needs a validation of its own; the output of its tests is in FOLDER.report.
- The work is done in a copy. The tests of its integration.json run before and after the change; only a copy that passes becomes the project, with the next version, beside the one before. A list of checksums is made right.
- **do runs the projects' own tests.** The job does not know what those programs do. A project without tests is left alone.
- Beside FOLDER come FOLDER.report (REPORT.csv and the output of each test), FOLDER.packages and FOLDER.decisions. Nothing is sent.

Tried on copies of 23 packages of the alchemy repository, with oorexx_crypto 0.8.6: 12 use it, 7 are on it or on a newer one, 1 is asked about, 4 would be changed. Two of the four were done with their tests: oorexx_ldap_identity 0.1-dev9 went from 0.8.3 to 0.8.6 and passes its 2 tests; oorexx_screen_designer 0.1-dev10 failed already before the change, because packages it needs were not there. That trial is where the rule about test reports and the checksums come from. No package of the repository was changed.

Not known: a library that is not in a folder with an integration.json (oorexx_crypto before 0.8.4 has none, so an unchanged copy of it counts as changed); one script for many submissions; a project in another language than ooRexx or Python that holds a copy.

## The submission with the usual rules (dev4)

    rexx bin/submit.rex plan mine=FOLDER there=FOLDER [base=VERSION]
    rexx bin/submit.rex do   mine=FOLDER there=FOLDER "note=WHAT CHANGED" [repo=FOLDER]
    rexx bin/submit.rex why FILE ...      mine CHECKSUM ...      theirs CHECKSUM ...

- there= holds one folder for each version, the one I started from among them. Three versions are compared: where I started, mine, and the newest. git merge-file brings changes in different places together; the same lines are asked about.
- A file of mine that is exactly an older version of itself is asked about: it would bring back a fault that was put right. A change of mine that is in a later version already is not taken twice. A version number that differs is no change.
- While something waits for a decision, nothing is made.
- What is ready stands in MINE.ready with its zip. Its tests ran on what came out of the zip, without the class path of this machine. A ::requires that leads nowhere stops the job.
- **Nothing is sent.** The command for tools/alchemy_submit.py is shown; a person runs it.
- **do runs the package's own tests.**

Tried on copies from the alchemy repository. oorexx_terminal_machine 0.22-candidate23-gddm1, started from candidate23, against candidate27: the first version asked about 10 files; now it asks about 7, where the same lines did change. Three others were only version numbers, release notes, and a change that candidate24 had taken over. It was not decided and not made. A note of mine on plan42_jobs 0.1-dev2, taken to 0.1-dev3, was made and passes the 3 tests of that package.

Not known: a renamed file (it is one taken out and a new one); a check that every data file is packed; whether two changes in different places fit in meaning. The tests must say that.

Tests: rexx tests/test_submit.rex (16 checks), rexx tests/test_releases.rex (20 checks), rexx tests/test_job.rex (9 checks), rexx tests/test_library.rex (26 checks)
