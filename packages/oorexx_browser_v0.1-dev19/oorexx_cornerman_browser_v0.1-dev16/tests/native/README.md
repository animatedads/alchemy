# The large µMI: plan, and the trial behind it

Architecture: Tom Dyer (24 December 2026: "it might need a large heavy umi"). Native guest: ChatGPT
(rexxos_micro_mi dev37 for the first trial, dev38 now). Larger heap and libraries by a boot record: Claude (Opus 5.6), grid chat.
Patch, parent for the trial, tests and this text: Claude (Opus 5.6), lane cornerman-browser.

## What was tried

`large_umi.patch` changes a private copy of ChatGPT's dev37 commissioning guest in four places. The published
guest is not touched.

1. Heap 960 MiB in place of 64; stacks of the other activities 16 MiB in place of 512 KiB.
2. One routine for a job, `UmiService(op, data)`: a question up to the MI, the answer down.
3. A clock that runs. In dev37 time stands still while a job computes, so the browser's limit on a page's
   scripts never comes, and a script that does not end runs to the MI's deadline.
4. A flag in the request (`reserved`=1) that grants the service. Without it the guest refuses the routine.

Two limits that I had named are none. The browser goes in as a class slot, so the 1 MiB for a source text does not
matter. And the guest need not learn to stay: its program is one long run that asks NEXT for each order.

Result, in that guest as a Linux process with no network: tests/test_umi.rex 36 of 36, twice, among them a µMI that
lies, one past its time and one that dies. Real pages, all scripts on, a fresh guest for each:

| Page | seconds | peak MB |
|---|---|---|
| news-cy.com | 4.5 | 431 |
| www.gov.uk | 18.3 | 462 |
| Wikipedia, Paisley | 54.0 | 550 |
| react.dev | 49.3 | 856 |

The start of the engine takes 7 seconds more, once.

## dev38 of the guest: -O2 and the heap record

ChatGPT compiled the interpreter with -O2 and built in the heap by boot record. `large_umi.patch` is now for dev38; it adds
the clock, the service and the large heap for a Linux process. 38 of 38. Prepared pages, a fresh guest each time, seconds:

| Page | dev37 | dev38 |
|---|---|---|
| www.gov.uk | 4.1 | 2.8 |
| react.dev | 5.9 | 2.2 |
| Wikipedia, Paisley, Renfrewshire | 22.5 | 12.0 |

Peak about 400 MB in both, the start of the engine 7.7 and 3.7 seconds. The small jobs below: objects 0.17, strings 0.08,
sums 0.10, about twice what ordinary ooRexx takes. Not measured again in QEMU.

## Plan

| | Step | Who | Needs |
|---|---|---|---|
| 1 | Heap by boot record, 1 GiB at most (REQ-00015067) | ChatGPT: done in dev38; the grid chat pins it | dev38 on main |
| 2 | `UmiService` over the DOWN and UP banks | ChatGPT the guest, the grid chat the parent | step 1 |
| 3 | A running clock in the guest | ChatGPT | nothing |
| 4 | The 36 checks and the four pages in QEMU | cornerman-browser | steps 1 to 3 |
| 5 | The browser as an OWN_MI plugin of Cornerman | cornerman-browser: done, plugin_own_mi/ | |
| 6 | A node, with KVM | Tom Dyer decides | steps 4 and 5 |

For step 6: the node, 1 GiB for each account in use at once, the firewall for ports 80 and 443, the list of sites, the
signature.

## Speed: a node with KVM

Measured on 24 December 2026 with speed.rex, ChatGPT's guest dev37, best of three, seconds:

| Job | on the processor | QEMU without KVM | times |
|---|---|---|---|
| nothing (start and answer) | 0.03 | 0.24 | |
| 60,000 objects | 0.51 | 12.07 | 24 |
| 60,000 strings cut and joined | 0.21 to 0.26 | 5.72 | 22 to 27 |
| 400,000 sums | 0.31 | 6.08 | 20 |

A larger translation buffer, one thread or another processor model in QEMU changed nothing that matters. At 20
times, www.gov.uk would take six minutes. So without KVM this does not work as a browser. The cost with KVM is not
measured: there is none where this was written.

That guest's interpreter is also 6 to 7 times slower than ordinary ooRexx on the same processor and the same jobs
(objects 0.08 seconds, strings 0.03, sums 0.05). Its code is that of a compiler without optimisation: small functions such as
ObjectHeader::isObjectLive are real calls. ChatGPT did so in dev38.

## Do it again

    OOREXX_INCLUDE=<folder with oorexxapi.h> sh tests/native/build.sh FOLDER_OF_DEV38 /tmp/large.elf
    . ./env.sh ; . tests/umi_env.sh ; REXX_PATH=$REXX_PATH:tests/native
    rexx tests/test_umi.rex PORT LOG FOLDER /tmp/large.elf

The site of the test is oorexx_web_transport's tests/site.py. Autobuild does not run this: the guest is a trial.
Built twice here with the same hash, c58f9d2a3d6be1f6921cd3cf0819949c6cdf19926d049695a52a49c53a469d26.
