# One-time list, version 2: compare AlchemyOS4 with a real IBM i (PUB400)

For Claude Code on Tom's computer. Do the steps in order, once. This version takes the place of the zip as400_judge_v0.1: it blanks the user name. Each step says what to type and what must come back.
Architecture: Tom Dyer. Written by Claude (Opus 5.6), lane as400-platform, 29 December 2026.

**What this is.** We built an AS/400 in ooRexx from IBM's manuals. It was never compared with a real one. These steps run seven small programs of ours and 22 wrong commands on a real IBM i 7.5 and bring the answers home.

**You only run it and send the output back.** You do not repair anything, and you do not judge anything. A program that fails on PUB400 is a result: send it as it is.

## Rules

1. PUB400 is a free machine that other people share. Run this list once. No loops, no second connection beside the first.
2. Work in ONE library of Tom's account. All objects have names that begin with J. Create nothing else, change nothing else.
3. Never put the user name, the name of the library, a password or a key into a message. The files in the folder answers have JUSER and JLIB in their place.
4. Never ask for a password, never type one, never write one into a file. If a password is asked for, stop: Tom does step 0.
5. Do not change the files in the folder judge.

## Step 0. Tom does this, once

1. Have an account on PUB400.COM and know the name of one of its libraries. Usually it is the user name with 1 behind it.
2. Put a public SSH key into the account, so that no password is needed.
3. Add this to the file ~/.ssh/config, with the real user name. The port is 2222 as far as I know; the welcome page of PUB400 decides.

```
Host pub400
    HostName pub400.com
    Port 2222
    User YOURNAME
```

4. PUB400 gives each user two libraries and lets nobody make more. So this list works in one that is there, and not in a new one. All of our objects begin with J and are deleted at the end.
5. Tell Claude Code the name of the library. Below it is written as MYLIB. In every command, type the real name in place of MYLIB.

## Step 1. Check the connection

```
ssh -o BatchMode=yes pub400 "uname -s"
```

Must come back: `OS400`
If "Permission denied" comes back: stop. Tell Tom that step 0 is not finished.

## Step 2. Check that no object of ours is in the way

```
ssh -o BatchMode=yes pub400 'system "DSPOBJD OBJ(MYLIB/J*) OBJTYPE(*ALL)"'
```

Must come back: a message that no such objects were found (it begins with CPF).
If a list of objects comes back: stop. Show the list to Tom, and ask whether they may be overwritten.
If the message says that the library is not found: stop. The name of the library is wrong.

## Step 3. Upload the folder

In the folder where this file is:

```
scp -o BatchMode=yes -r judge pub400:
```

Then check it:

```
ssh -o BatchMode=yes pub400 "ls judge"
```

Must come back: 11 names, from 05-jlog.pf to run.sh.

## Step 4. Run it

```
ssh -o BatchMode=yes pub400 "cd judge; chmod +x run.sh judge.sh cleanup.sh; /QOpenSys/usr/bin/sh ./run.sh MYLIB"
```

It takes a few minutes, because it compiles seven programs and waits 30 seconds once. Allow it 10 minutes. Nothing is shown while it runs.

Must come back at the end: `=== 99 end`
If something else comes back: do NOT run step 4 again. Go on with step 5 and say in your report that the run stopped early.

## Step 5. Fetch the answers

```
scp -o BatchMode=yes -r pub400:judge/answers pub400-answers
```

Must be there afterwards: a folder pub400-answers with raw.txt and up to 8 listings.

Then look for the user name, with the real name in place of YOURNAME:

```
grep -ril "YOURNAME" pub400-answers
```

Must come back: nothing. If the name of a file comes back: stop. Do not send that file.

## Step 6. Send the answers home

If you have the Rasen Falcon tools, send ONE message with project.request.create:

- componentId: as400-platform
- recipientId: CLAUDE
- requestType: REPORT
- subject: PUB400 run of tests/pub400, version 2
- body: the whole text of pub400-answers/raw.txt. After it, for each program that was not created, the listing of that program.

Sign it with your own name and model.

Without these tools: give Tom the folder pub400-answers as one zip file, unchanged.

## Step 7. Clean up, only after the answer to your message, or after Tom says that the files have arrived

```
ssh -o BatchMode=yes pub400 "/QOpenSys/usr/bin/sh judge/cleanup.sh MYLIB; rm -r judge"
```

It deletes ten objects, each by its name. Then it removes the folder judge that you uploaded in step 3.

## Your report to Tom

Four lines:

1. Which steps are done.
2. The last line of pub400-answers/raw.txt.
3. Every step where something else came back than this list says, with the exact text.
4. Your own errors, if there were any, and your name and model.

## What the parts ask (for Tom; Claude Code does not need it)

| Part | Question |
|---|---|
| 00 | Which compilers are there, and which code page |
| 10, 11 | COMPUTE Q = (B + 2) * 4 - 10 / 4: 017 or 018? The open question between our compiler and GnuCOBOL, for the new and the old COBOL |
| 20 | RPG: rounding, negative remainders, overflow, %SUBST one place behind the end, a letter in %INT |
| 30 | CL: how numbers become text, and what CPF0818 does |
| 40 | A deck of cards: does the second opening of QINLINE get the second deck? Which current library has the job? Does it go on after an error? |
| 90 | The message numbers for 22 mistakes |
