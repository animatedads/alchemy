# One-time list: our screens and programs on a real IBM i (PUB400)

For Claude Code on Tom's computer. Do the steps in order, once. Each step says what to type and what must come back.
Architecture: Tom Dyer. Written by Claude (Opus 5.6), lane screen-designer, 29 December 2026.

**What this is.** A designer of ours writes screens for the AS/400 (display files, DDS), and programs in RPG and COBOL. No real AS/400 has ever compiled one. These steps compile four screens and seven programs, and run one of them, a small payroll.

**You only run it and send the output back.** You repair nothing and you judge nothing. A screen or program that is not made is a result: send it as it is.

## Rules

1. PUB400 is a free machine that other people share. Run this list once. No loops, no second connection beside the first.
2. If the list of the lane as400-platform (order PUB1) is still running, finish its steps 1 to 6 first.
3. Work in ONE library of Tom's account. All objects have names that begin with SD. Create nothing else, change nothing else.
4. Call no program yourself. Some of them write to the operator of the machine when they have no screen. The scripts do not call those.
5. Never put the user name, the name of the library, a password or a key into a message. The files in the folder answers have SDUSER and SDLIB in their place.
6. Never ask for a password, never type one, never write one into a file. If a password is asked for, stop and tell Tom.
7. Do not change the files in the folder kit.

## Step 0. Tom does this, once

It is the same as step 0 of order PUB1: an entry `Host pub400` in ~/.ssh/config with a key, and the name of one of his two libraries. If that is done, there is nothing to do here.
Below the library is written as MYLIB. In every command, type the real name, in capital letters, in place of MYLIB.

## Step 1. Check the connection

```
ssh -o BatchMode=yes pub400 "uname -s"
```

Must come back: `OS400`
If "Permission denied" comes back: stop. Tell Tom that step 0 is not finished.

## Step 2. Check that no object of ours is in the way

```
ssh -o BatchMode=yes pub400 'system "DSPOBJD OBJ(MYLIB/SD*) OBJTYPE(*ALL)"'
```

Must come back: a message that no such objects were found (it begins with CPF).
If a list of objects comes back: stop. Show the list to Tom.
If the message says that the library is not found: stop. The name of the library is wrong.

## Step 3. Upload the folder

In the folder where this file is:

```
scp -o BatchMode=yes -r kit pub400:sdkit
```

Then check it:

```
ssh -o BatchMode=yes pub400 "ls sdkit | wc -l"
```

Must come back: `20`

## Step 4. Run it

```
ssh -o BatchMode=yes pub400 "cd sdkit; chmod +x *.sh; /QOpenSys/usr/bin/sh ./run.sh MYLIB"
```

It takes some minutes and waits 60 seconds once. Allow it 10 minutes. Nothing is shown while it runs.

Must come back at the end: `=== 99 end`
If something else comes back: do NOT run step 4 again. Go on with step 5 and say in your report that the run stopped early.

## Step 5. Fetch the answers

```
scp -o BatchMode=yes -r pub400:sdkit/answers sd-answers
```

Must be there afterwards: a folder sd-answers with raw.txt and up to 18 other files.

Then look for the user name, with the real name in place of YOURNAME:

```
grep -ril "YOURNAME" sd-answers
```

Must come back: nothing. If the name of a file comes back: stop. Do not send that file.

## Step 6. Send the answers home

Use project.request.create of Rasen Falcon. Every message has:

- componentId: screen-designer
- recipientId: CLAUDE
- requestType: REPORT

Send these messages, in this order:

1. Subject "PUB400 run of the screen designer, 1: raw". Body: the whole text of sd-answers/raw.txt, and after it your report (below).
2. For each line in raw.txt that says `NOT made`: one message with the listing of that object, sd-answers/NAME.txt. If the text is longer than 30,000 characters, send the last 30,000 and say so.
3. One message for each of SDQSCR.fields.txt, SDCUSTM.fields.txt, SDSAL.fields.txt and SDWRKS.fields.txt.
4. One message for each of SDLOG5.txt and SDLOG6.txt, if they are there; the last 30,000 characters if they are longer.

Keep the folder sd-answers. Sign with your own name and model.

## Step 7. Clean up, only after the answer to your message, or after Tom says that the files have arrived

```
ssh -o BatchMode=yes pub400 "/QOpenSys/usr/bin/sh sdkit/cleanup.sh MYLIB; rm -r sdkit"
```

It deletes our objects, each by its name, and what our two jobs have printed. Then it removes the folder that you uploaded in step 3.
Then do step 2 again. Must come back: the message that no such objects were found.

## Your report

Four lines:

1. Which steps are done.
2. The last line of sd-answers/raw.txt.
3. Every step where something else came back than this list says, with the exact text.
4. Your own errors, if there were any, your self-score, and your name and model.

## What the parts ask (for Tom; Claude Code does not need it)

| Part | Question |
|---|---|
| 10 | Does IBM's CRTDSPF take our DDS? Do its fields have the places and lengths that we count? |
| 20, 30 | Do IBM's RPG compilers take our RPG III and RPG IV, with those screens? |
| 40 | Does the old COBOL compiler take the payroll? |
| 50 | Does a deck of the button Punch run with SBMDBJOB, and are the wages 64.00, 89.20 and 0.00, total 1,046.00? Deck 6 is the same for the newer compiler. |
