# Multi-host deployment

```text
ED209C                           ED209I
  Hercules Services               Hercules Services
       |                               |
       v                               v
    ED209Z                           ED209ZZ
       \                               /
        \ normalized Machine views   /
         +-----------+---------------+
                     |
                Alchemy tasks
```

The production backend is host-local. It uses local systemd and the local
Hercules resident Rexx agent. It does not SSH to another host and cannot create
a production instance whose configured host differs from the local host.

Higher Alchemy components consume normalized Machine views and therefore do not
need CUUs, CKD, tape commands, IPL syntax, systemd unit names, or Hercules agent
transport knowledge.
