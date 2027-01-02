THE JOB LANGUAGE UNDERSTOOD

These are all the sentences the program reads about one kind of job: a folder of packages put in order. Words in CAPITALS are yours to choose: letters, digits, blanks, "-", "_" and "." only. Everything else is written as it stands. A line with > is an example.

1. Make me a job NAME in the package PACKAGE.
   > Make me a job tidy releases in the package estate care.
2. The job works in the folder FOLDER.   (leave it out to give the folder each time)
   > The job works in the folder releases.
3. Leave alone the folders that start with WORD.   (several with commas and "and". They are not opened)
   > Leave alone the folders that start with customer and private.
4. A package is ours when it has a FILE with a name and a version.   (everything else stays where it is)
   > A package is ours when it has an integration.json with a name and a version.
5. A version is development when it has WORD, WORD or WORD in it.
   > A version is development when it has dev, alpha, beta, rc or candidate in it.
6. A version is released when git has a tag for it, or when I said so.   (or one of the two)
   > A version is released when git has a tag for it, or when I said so.
7. A version works when the autobuilder passed it, or when its test report says PASS.   (or one of the two)
   > A version works when the autobuilder passed it, or when its test report says PASS.
8. For each project, put the newest version that works in PLACE.
   > For each project, put the newest version that works in current development.
9. For each project, put the newest version that is released in PLACE.
   > For each project, put the newest version that is released in last release.
10. For each project, put older versions in PLACE.   (also those that failed)
   > For each project, put older versions in older.
11. When two packages have the same version and differ, ask me.
   > When two packages have the same version and differ, ask me.
12. When a newer version has no evidence, leave it alone.   (or: ask me. It stays where it is in both cases)
   > When a newer version has no evidence, leave it alone.
13. Write an index with the project, the version, the state, the day it was built, the size, the checksum and the place.   (those that are wanted, in the order that is wanted)
   > Write an index with the project, the version, the day it was built, the size, the checksum and the place.
14. I cannot say: ANYTHING, IN YOUR OWN WORDS.
   > I cannot say: send me a mail when it is done.

Not to be said, because it is always so: the job shows what it would do before it does anything; nothing is deleted and nothing is written over; the contents of a file are believed and not its name; dev9 is older than dev10; a project is done whole or put back, and the others go on; to run it again moves nothing twice; every decision can be explained; what you decide is kept by checksum and asked again when the contents change.
