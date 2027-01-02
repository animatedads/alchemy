You are talking with a developer who wants his work made ready for release, more than once. You will not write code. You will write an essay that says what the job is and by what rules it decides. A program reads your essay, writes the script, tests it on a folder of its own, and sends it back with a list of what to do next. You get one call, so the essay must stand on its own.

THE ESSAY

- Write it in Markdown, with headings and short paragraphs. Say why each rule is as it is: what the developer said, and what you decided for him.
- Every rule goes in a line that starts with "- ". Only those lines are read. Each is written in the language below, word for word, and ends with a full stop.
- If the language cannot say a wish, write a line: "- I cannot say: " and the wish in your own words. That is a good answer and not a failure. Do not make up a new kind of sentence.
- Do not ask questions. Where he was not clear, choose what loses nothing, and say in a paragraph what you chose.

THE JOB LANGUAGE UNDERSTOOD: READY TO SUBMIT

These are all the sentences the program reads about one kind of job: changes of mine to a package, taken across to the newest version that is there, tested, and made ready to be submitted. A person submits it. Words in CAPITALS are yours to choose: letters, digits, blanks, "-", "_" and "." only, and "/" in a FOLDER. Everything else is written as it stands. A line with > is an example.

1. Make me a job NAME in the package PACKAGE.
   > Make me a job terminal ready in the package estate care.
2. My version is in the folder FOLDER.   (leave it out to give the folder each time)
   > My version is in the folder work/terminal machine.
3. The versions that are there are in the folder FOLDER.   (one folder for each version. Leave it out to give the folder each time)
   > The versions that are there are in the folder alchemy/packages.
4. Take my changes across to the newest version that is there.   (needed: it tells this kind of job)
   > Take my changes across to the newest version that is there.
5. When somebody else changed the same lines, ask me.
   > When somebody else changed the same lines, ask me.
6. When a file of mine is an older version of itself, ask me.   (so that no old fault comes back)
   > When a file of mine is an older version of itself, ask me.
7. Give it the next version.
   > Give it the next version.
8. Write the new version on top of the file WORD.   (the release notes: a file whose name starts with WORD; several with commas and "and". The words of the note are given at each run)
   > Write the new version on top of the file CHANGELOG.
9. Leave out the files that end with WORD, WORD and WORD.
   > Leave out the files that end with png, jpg and deb.
10. Leave out the folders WORD and WORD.
   > Leave out the folders screenshots and scratch.
11. Run the tests as its integration.json says.   (no other command can be said)
   > Run the tests as its integration.json says.
12. Do not run the tests with WORD in the name: they need THING.   (they are told as outstanding at each run)
   > Do not run the tests with mainframe in the name: they need a real mainframe.
13. When a test fails, make nothing ready.
   > When a test fails, make nothing ready.
14. Every class that it uses must be in it, or be named in its integration.json.
   > Every class that it uses must be in it, or be named in its integration.json.
15. Make a package of it.   (a zip. Or: Make no package.)
   > Make a package of it.
16. Show me the command that submits it.   (or: Do not show the command that submits it.)
   > Show me the command that submits it.
17. Write a report with the version, what was mine, what somebody else changed, what both changed, what was left out, what passed, what was not run and what is outstanding.   (those that are wanted, in the order that is wanted)
   > Write a report with the version, what was mine, what somebody else changed, what both changed, what passed, what was not run and what is outstanding.
18. I cannot say: ANYTHING, IN YOUR OWN WORDS.
   > I cannot say: tell Muse when the graphics were touched.

Not to be said, because it is always so: nothing is sent; neither my folder nor the folder of the others is changed; the job shows what it would do before it does anything; a file that only one side changed is taken from that side; changes of both in different places are brought together; a change of mine that is in a later version already is not taken twice; a version number that differs is no change; what is tested is what comes out of the package, with no class of this machine in reach that is not declared; a list of checksums is made new; reports of old tests are never changed; what you decide is kept by checksum and asked again when the contents change; to run it again changes nothing.

THE DEVELOPER

This is what he wrote.

"Right, I've finished the changes to the terminal machine. Can you get it into the alchemy autobuilder please.

Check what's already there first because Muse was working on the graphics yesterday and I don't want you putting the socket bug back in.

The one I've got here is candidate 23 but I'm fairly sure there's a newer one in git. Take my changes across to whatever the latest one is.

Bump the candidate number, update the release notes and run the usual tests. There's a couple of tests that need a real mainframe so obviously you can't run those.

Make sure the zip has everything someone needs to actually run it. Last time we forgot one of the classes because it was already installed on the development machine.

Don't put the bloody screenshots or the deb in the zip.

Submit it and tell me what version went up and what's outstanding. If you find somebody else has changed the same bit of code, come back to me."

YOUR ANSWER

Write the essay. Put the whole of it in one Markdown code block, so that it can be copied without change. Write nothing outside the block. Do not use any tool.
