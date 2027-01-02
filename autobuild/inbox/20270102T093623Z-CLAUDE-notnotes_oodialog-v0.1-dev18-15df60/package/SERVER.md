# The notNotes server

Architecture: Tom Dyer. Coding and text: Claude (Opus 5.6). New in 0.1-dev16.

The office that people's devices call. It has no screen and nobody signs in to it. It waits, takes what a device has
written, and gives the device what is new. In Tom Dyer's plan of 1 Jan 2027 the app is free and complete on one device,
and this is what a business pays for.

## Start it

It is in the desktop folder. It needs no Java and no display.

    ./notNotes-server data company ACME SiteTesting examples
    ./notNotes-server data key ACME OFFICE ALL APPROVER DESIGNER
    ./notNotes-server data key ACME FIELD OWN
    ./notNotes-server data serve

- `company` makes a company. Leave `examples` out for one without made-up documents. A company that already works with
  notNotes brings its documents: `from-copy ACME FILE CODE`, with a copy that a device gave and its sharing code.
- `key` prints a code for **one person on one device**. Everybody gets a code of their own.
- On the device: "(join another device)", the server's address, and the code. From then on it sends by itself.
- The port is 47114, or NOTNOTES_PORT.

Commands can be given while it serves; they hold from the next call on.

## What a key may do

| Key | Gets | Its approvals | A changed design |
|---|---|---|---|
| `OWN` | its person's own work | refused | refused |
| `ALL` | everything of its company | refused | refused |
| with `APPROVER` | as above | taken, in its own person's name only | |
| with `DESIGNER` | as above | | taken |

**Own work**, in an application that assigns work (Site Testing does, by the field Engineer of a Job): the jobs of that
person with all that belongs to them, what these refer to, and not the other jobs. The sign-in name on the device and the
name of the key should be the same. Documents already on a device stay there when a job is given to somebody else.

An approval that a key cannot give is not taken, whoever it names. The other documents of the same call are. The device says why.
On a device that joined with such a key the screens do not offer to approve or to change the design.

## To stop serving

    ./notNotes-server data cancel ACME 35e7c5ed19e24eb1
    ./notNotes-server data lapse ACME
    ./notNotes-server data renew ACME 2027-12-31

A lost phone: `keys ACME` lists the keys, `cancel` ends one. A subscription: `lapse`, or a date after which it is not served.
**The device keeps all it has and goes on working.** It only says that it does not send any more. A cancelled key cannot wipe a phone.

## How it is kept apart and safe

- A folder for each company, with its documents and its keys. A key opens one company.
- A device proves that it has its code and never sends it. Lists and documents are encrypted and sealed with that code. Somebody
  on the line sees which key calls (16 characters that say nothing else), when, and how much.
- A caller has 30 seconds and 1000 bytes to prove itself. At most 40 calls are served at one time.
- **The codes stand readable in the file `keys`**, as both sides need them. The folder is readable by its owner only. Who can read
  that folder can read everything: guard it and its backup as you would the documents.
- There is no TLS and no outside review of this protocol. Put it behind a VPN or have it looked at before customers' data
  goes over the open internet.

## Backup

    ./notNotes-server data backup /somewhere/else

copies every company, with its keys, into a new folder with the date in its name, while the server serves. To go back, serve that
folder or a copy of it. It holds the codes: guard it. Old backups are not removed.

## Measured, on the machine it was written on

800 calls one after another with nothing new: 0.08 seconds each, and 45 MB of memory at the first hundred and at the last. 1100 calls
that brought 110 documents: 0.3 seconds each at the end. Joining with 313 documents took 1.8 seconds and with 2013 18 (0.1-dev16).
Both ends ran on that machine, a phone is slower. The documents of a company are in one file, written whole at each call that brings
something. It is made for thousands of documents, not for hundreds of thousands.

## Tested

`tests/t26_server.rex`, 38 checks, in one program with real sockets: own work only, a new job going out, readings coming in,
approvals refused and taken, two companies, a wrong code, rubbish on the line, cancelled and lapsed and renewed, six devices at
one time, a restart, a save broken off.

**Not done:** it has not run on a server on the internet, nor for days, nor with a phone in somebody's hand. There is no web page for the office, and no payment. The address, the price and where it runs are Tom Dyer's to decide.
