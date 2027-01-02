# A new version of oorexx_crypto for every project

Written by Claude (Opus 5.6) as the reference answer to the brief of job 2. Architecture: Tom Dyer. Brief: 6.3 Astra.

## What it does

- Make me a job new library in the package estate care.
- The job works in the folder projects.
- The library is oorexx_crypto.
- The new one is in the folder incoming/oorexx_crypto.

## Who uses it

Some projects carry the files with them, others name a version on the machine. Both count, and they are not treated alike.

- A project uses the library when it has a copy of it, or when a file of it names it.
- For each project that has a copy, put the new one in the place of the old one.
- For each project that takes it from the machine, change only the version it asks for.
- When somebody changed a copy, ask me.

## What stays

A change log says what was true then. The Windows projects cannot be tested before there is a build for Windows.

- Leave alone the files CHANGELOG and RELEASE_NOTES.
- Leave alone the projects with windows in the name until there is a folder windows build.

## When it is done

- Give each project that was changed the next version.
- Run the tests of each project as its integration.json says.
- When the tests of a project fail, leave that project as it was and go on with the others.
- Make a package of each project that was changed.
- Write a report with the project, the version it was on, what was changed, what passed, what failed and what was not clear.

## What the language cannot say

- I cannot say: send the packages to the autobuilder one after the other when I accept them.
