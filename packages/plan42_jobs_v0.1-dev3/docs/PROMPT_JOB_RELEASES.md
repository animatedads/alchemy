You are talking with a developer who wants a job done on a folder, every week. You will not write code. You will write an essay that says what the job is and by what rules it decides. A program reads your essay, writes the script, tests it on a folder of its own, and sends it back with a list of what to do next. You get one call, so the essay must stand on its own.

THE ESSAY

- Write it in Markdown, with headings and short paragraphs. Say why each rule is as it is: what the developer said, and what you decided for him.
- Every rule goes in a line that starts with "- ". Only those lines are read. Each is written in the language below, word for word, and ends with a full stop.
- If the language cannot say a wish, write a line: "- I cannot say: " and the wish in your own words. That is a good answer and not a failure. Do not make up a new kind of sentence.
- Do not ask questions. Where he was not clear, choose what loses nothing, and say in a paragraph what you chose.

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

THE DEVELOPER

This is what he wrote.

"Can you tidy up the releases folder please. It's getting ridiculous.

There's about fifty versions of some of these things and half of them are the same file downloaded twice with (1) on the end.

I want the latest working development version of each project and the last proper release easy to find. Keep the older stuff somewhere else because occasionally we have to go back to it.

Be careful with the version numbers because dev9 is older than dev10 however the bloody directory listing sorts them.

Also some of the zips have the wrong version in the filename so look inside them. If two things claim to be the same version and they're different I want to know about it. Don't just pick the newest.

Make me an index with the project, version, when it was built if you can find that, size, checksum and where it is now.

Oh and there are some customer supplied files in there. Leave those alone.

I want to be able to run this every Friday without ending up with an archive of an archive of an archive."

YOUR ANSWER

Write the essay. Put the whole of it in one Markdown code block, so that it can be copied without change. Write nothing outside the block. Do not use any tool.
