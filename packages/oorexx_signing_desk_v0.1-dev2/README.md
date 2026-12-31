# oorexx_signing_desk v0.1-dev2: one place for everything that waits for Tom's signature

- **Architecture:** Tom Dyer (30 Dec 2026: "We need a tool for dealing with the signing which makes sense. I have lots of signing requests.").
- **Coding and writing:** Claude (Opus 5.6), grid chat, 31 Dec 2026.
- **Used unchanged:** Cornerman's own book tool (Claude (Opus 5.5) and Claude (Fable 5.2), Cornerman chat); oorexx_logging; OpenSSH for keys and signatures.

## The idea

Until now each chat wrote "Tom signs plugins.book" in its README, and to sign meant a line copied by hand, on the node, with the node's own key.

    published on main --> desk on Tom's PC --> one signed file --> apply on the node --> Cornerman's books
                          reads, decides       anyone may carry it     checks, does only that

- **Nobody has to ask.** The desk finds each Cornerman plugin on main itself. What a node cannot load yet is listed apart, with the reason, and needs no decision.
- **The question is what it may do**, taken from the manifest and not from what its chat says: does it run inside Cornerman, what does it write, which web addresses does it open, does it cost money. For a newer version only what is new is shown. No new right: ROUTINE, and `y routine` takes all of those at once.
- **One passphrase for a whole sheet.** One key of its own, kept by ssh-keygen. The desk never opens it.
- **No agent can sign, and any agent can deliver.** The node checks Tom's signature, the node's name, the serial, the end date and each file. A sheet works once.
- **A no is kept, with its reason,** until there is a newer version.

## For Tom

    ./install.sh
    ~/signing-desk/desk

The first start makes the key and asks for a passphrase. `help` lists the words. `desk --core 0.1-dev45` signs now for a Cornerman that the node will get later; the node refuses that sheet until it has it.

A node has to know the public key, once: copy `~/.signing-desk/allowed_signers` to `/etc/rasenfalcon-signing/allowed_signers` on the node (owner root, mode 644). This decides whose signature counts there, so it is Tom's to do.

## On the node, as root

    ./apply newyork1-0001.tar newyork1
    ./apply newyork1-0001.tar newyork1 --apply

The first line checks and changes nothing. The second puts the plugins into folders of their own (`rules-0.1-dev27`; older ones stay) and has `cornerman.rex book sign` write the book with the node's zone.key, which stays on the node. If Cornerman's tool refuses, everything is taken back. The last line starts with `SIGNING RESULT`. Nothing is restarted: Cornerman reads its books when it starts.

It needs Cornerman's package beside this one (or `CORNERMAN_KIT`) with the packages of its integration.json.

## For chats that want something signed

A Cornerman plugin: publish it. That is all.

A file (for example a node order), or a draft of zone.book, services.book or wlu.book: a file `signing.request` beside it in your package:

    kind=file
    node=newyork1
    file=run.sh
    what=One sentence: what it does
    why=One sentence: why now
    otherwise=One sentence: what happens if Tom does not sign

`kind` is file, zone, services or wlu. An approved file is in the sheet with its SHA-256. This version records and checks that approval; no order asks for it yet.

## What it does not do

- It makes no key for a node, no certificate and no yes to a firewall change.
- It does not judge code. "Runs inside Cornerman" means trusted code, as CornermanPlugins.cls says.
- A plugin with a machine of its own needs that machine on the node too.
- It asks the node which Cornerman it has, at the address `health=` in `nodes/newyork1.node`. Without an answer it uses `core=` from that file and says that this is not measured. dev1 always used the file, and the file was wrong.

## Tests

`run_tests.sh`, with REPO_ROOT: 64 checks. Among them twelve hostile bundles, a sheet cut at every place, Cornerman's refusal, a second and an older sheet, and five published plugins taken by Cornerman dev45's own tool. By hand also: all 13 published plugins in one sheet; and the whole way at a terminal with a passphrase and a new clone from GitHub (11 s).

Not tested: Tom's PC, a real node, a restart of Cornerman with such a book.
