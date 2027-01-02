THE JOB LANGUAGE UNDERSTOOD: A NEW LIBRARY

These are all the sentences the program reads about one kind of job: a new version of a shared library, brought to every project that uses it. Words in CAPITALS are yours to choose: letters, digits, blanks, "-", "_" and "." only, and "/" in a FOLDER. Everything else is written as it stands. A line with > is an example.

1. Make me a job NAME in the package PACKAGE.
   > Make me a job new library in the package estate care.
2. The job works in the folder FOLDER.   (it holds one folder for each project. Leave it out to give the folder each time)
   > The job works in the folder projects.
3. The library is NAME.   (needed: the name in its integration.json)
   > The library is oorexx_crypto.
4. The new one is in the folder FOLDER.   (leave it out to give the folder each time)
   > The new one is in the folder incoming/oorexx_crypto.
5. A project uses the library when it has a copy of it, or when a file of it names it.   (or one of the two)
   > A project uses the library when it has a copy of it, or when a file of it names it.
6. For each project that has a copy, put the new one in the place of the old one.
   > For each project that has a copy, put the new one in the place of the old one.
7. For each project that takes it from the machine, change only the version it asks for.   (or: leave it alone)
   > For each project that takes it from the machine, change only the version it asks for.
8. Leave alone the files WORD and WORD.   (files whose names start with one of them: an old version that is named there is history)
   > Leave alone the files CHANGELOG and RELEASE_NOTES.
9. Give each project that was changed the next version.   (or: Leave the version of each project as it is.)
   > Give each project that was changed the next version.
10. Leave alone the projects with WORD in the name until there is a folder FOLDER.   (FOLDER is beside the folder of the projects)
   > Leave alone the projects with windows in the name until there is a folder windows build.
11. Run the tests of each project as its integration.json says.   (no other command can be said)
   > Run the tests of each project as its integration.json says.
12. When the tests of a project fail, leave that project as it was and go on with the others.
   > When the tests of a project fail, leave that project as it was and go on with the others.
13. When somebody changed a copy, ask me.
   > When somebody changed a copy, ask me.
14. Make a package of each project that was changed.   (one zip each. Or: Make no packages.)
   > Make a package of each project that was changed.
15. Write a report with the project, the version it was on, the version it is on, what was changed, what passed, what failed and what was not clear.   (those that are wanted, in the order that is wanted)
   > Write a report with the project, the version it was on, what was changed, what passed, what failed and what was not clear.
16. I cannot say: ANYTHING, IN YOUR OWN WORDS.
   > I cannot say: send the packages when they are accepted.

Not to be said, because it is always so: the job shows what it would do before it does anything; the work is done in a copy, and only a copy whose tests pass becomes the project; the one before is kept; the tests run before the change too, so that a project that failed already is said to have failed already; a copy of the library is known by its contents, and one that somebody changed is never replaced without being asked; a file that the new version needs is put beside it; a report of a test, a proof of where something came from and a page about one old version are never changed; a list of checksums is made right; dev9 is older than dev10; to run it again changes nothing twice and takes up what waited; every decision can be explained; nothing is sent.
