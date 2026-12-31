# The .rxa format (version 1)

Architecture: Tom Dyer. Coding: Claude (Fable 5.2). Written by: Claude (Fable 5.2).

An `.rxa` file is a Rexx application in one file, as a `.jar` is a Java one: a ZIP archive
with a manifest that says which program to start. The app on a phone opens it, unpacks it
into its own storage, and runs it.

## Layout

    RXA-INF/MANIFEST        required: what the application is and what to start
    ooPaint.rex             the files of the application, in any folders
    ooPaint.cls
    ...

File names inside the archive use `/`. A name that is absolute, or has a `..` part, makes the
whole archive refused. Nothing outside the application's own folder is ever written.

## The manifest

Plain text, one `Key: value` a line, as in a jar's manifest. Keys are read without regard to
case. A line that starts with `#` and an empty line are skipped.

| Key | | |
|---|---|---|
| `Rxa-Version` | required | `1` |
| `Name` | required | The application's name: letters, digits, `.`, `_`, `-`. It is the name of the folder it is installed in; installing the same name again replaces it. |
| `Main` | required | The program to start, by its path inside the archive. |
| `Version` | | The application's own version, for people. |
| `Arguments` | | The argument string given to `Main`. |
| `Windows-Names` | | `yes`: the programs name files the Windows way (`rc\calc.rc`, any case). The names are added once, at installation (winnames.cls). |
| `Needs` | | What it needs of the host, words apart by blanks. Known: `ooDialog`. A host that lacks one says so instead of starting. |
| `Description`, `Author`, `Licence` | | For people. |

## Running

`Main` is started as the program itself, not called from another program, with the
application's folder as the current directory. (ooDialog's `.application~srcDir` and
`PARSE SOURCE` then say what they say on a desktop.) The interpreter's own class files and
the ooDialog layer are found through REXX_PATH, so an application does not carry them.

## Tools

    rexx tools/rxa.rex pack DIRECTORY FILE.rxa      DIRECTORY holds RXA-INF/MANIFEST
    rexx tools/rxa.rex list FILE.rxa
    rexx tools/rxa.rex check FILE.rxa               the checks an installer makes
    rexx tools/rxa.rex unpack FILE.rxa DIRECTORY    installs under DIRECTORY/NAME

The tool is ooRexx and uses the system's `zip` and `unzip`; the app on Android unpacks with
Java's own ZIP reader, since ooRexx has none. Both follow the rules above.

## Limits an installer keeps

At most 5,000 files and 200 MB unpacked. The manifest at most 64 KB.
