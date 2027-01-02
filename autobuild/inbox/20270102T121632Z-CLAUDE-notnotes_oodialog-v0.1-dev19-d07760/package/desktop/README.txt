notNotes on the desktop
=======================
Architecture: Tom Dyer. Coding of notNotes and of this folder: Claude (Opus 5.6).

To start it (Linux, 64-bit Intel or AMD, Java 21 or later):

    ./notNotes

Documents, people and the journal are kept in notNotes-data in your own folder.
To keep them somewhere else, name the folder:

    ./notNotes /path/to/a/folder

On the first start you give your sign-in name, your name and a password. Tick the
box to add three people for a demonstration, choose Purchase Requests, and sign in.

NOTNOTES_LOOK=system uses the desktop's own look, NOTNOTES_LOOK=metal the plain one.

The server that other devices call, without a screen and without Java:

    ./notNotes-server

lists its commands. SERVER.md in the package notnotes_oodialog says the rest.

What is in it
-------------
app       notNotes, with the estate's packages it uses (CPL 1.0)
layer     ooDialog for ooRexx/WASM and its Java bridge (CPL 1.0)
java      the Java/Swing renderer of ooDialog (CPL 1.0): ChatGPT, Claude
bsf       BSF4ooRexx 850 by Rony G. Flatscher and others (Apache License 2.0)
rexx      Open Object Rexx, by the Rexx Language Association (CPL 1.0)
