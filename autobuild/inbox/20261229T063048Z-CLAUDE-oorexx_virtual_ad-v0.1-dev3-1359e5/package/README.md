# oorexx_virtual_ad 0.1-dev3

A virtual Active Directory for the virtual network (Steel Cage). It answers one question: what will happen to my AD if I do this?

Architecture: Tom Dyer. Code and text: Claude (Opus 5.6), 29 December 2026. Lane: `virtual-ad`.

## What is real and what is ours

| Part | Comes from |
|---|---|
| People, groups, membership, addresses | `IdentityDirectory`, oorexx_ldap_identity, unmodified |
| LDAP on port 389: server, client, BER, filters | oorexx_ldap_identity, unmodified |
| DNS answers, SRV records | oorexx_dns_server, unmodified |
| Switch, router, TCP, cable faults | oorexx_cisco_switch (Muse), unmodified |
| Windows machine and PowerShell | oorexx_steel_cage_machines (Claude, Fable 5.2), unmodified |
| The cloud, its VPN and its firewall | oorexx_cloud_emulator (Muse), unmodified |
| The cage: model file, rematch, judge, seal | oorexx_steel_cage (Claude, Opus 5.6), unmodified |
| AD's rules, logon, replication, cmdlets, rehearsal | this package |

## Files

- `src/AdSchema.cls`: names, flags, clock, matching rules (bit filter 803, chain filter 1941).
- `src/AdDomain.cls`: one controller's copy of the domain; rules, passwords, tickets, replication stamps, freeze and thaw.
- `src/AdPersonality.cls`: the adapter that makes the real LDAP server answer as AD.
- `src/AdNet.cls`: ARP, DNS lookup and TCP streams for any `TcpEndpoint`.
- `src/AdController.cls`: a domain controller on the switch.
- `src/AdClient.cls`: a domain member: join, logon, trust, LDAP with a ticket.
- `src/AdCmdlets.cls`: the ActiveDirectory module for a virtual PowerShell.
- `src/VirtualAd.cls`: the machines `dc` and `adpc` for a Steel Cage.
- `src/AdLab.cls`: the whole lab: replicate, freeze, thaw, `rehearse`.
- `demo_ad.rex`: three stories. Run it first.

## In a Steel Cage

    sh bin/cage.sh models/ad.cage
    sh bin/cage.sh models/adcloud.cage
    sh bin/cage.sh matches/payday.match
    sh bin/cage.sh matches/nineports.match

In a model:

    uses  VirtualAd.cls
    dc    DC1   10.0.10.5 vlan 10 port 1   shop.example admin PASSWORD site HQ load ./people.ps1
    dc    DC2   10.0.20.5 vlan 20 port 2   shop.example site BRANCH
    adpc  HQPC  10.0.10.50 vlan 10 port 3  shop.example site HQ dns 10.0.10.5,10.0.20.5

- `dc` words: the domain first; then `admin` (first controller only; without it Lab-Admin-1), `site`, `skew SECONDS`, `load FILE` (PowerShell, run once by the Administrator of the first controller).
- `adpc` words: the domain first; then `site`, `dns A,B`, `skew SECONDS`, `workgroup yes` (not a member yet), then the words of the Windows machine.
- Controllers stand above the machines that use them.
- At a controller: `status`, `replicate`, `wait 3h`, `skew SECONDS`, `logon USER PASSWORD`; every other line is PowerShell, as Administrator. `Stop-Service NTDS` stops the directory.
- At a machine: `logon USER PASSWORD`, `logoff`, `trust`, `join DOMAIN USER PASSWORD`, `skew SECONDS`; every other line is its PowerShell.
- `wait` moves the clock of the domain. Controllers of one site replicate within 15 seconds, those of different sites every three hours.
- A second controller fetches its copy when the whole network stands. If it cannot, it tries again at each piece of work.
- What the cage holds has no password in it and no key made from one.

### A controller in a cloud

`models/adcloud.cage` has DC2 in a cloud (oorexx_cloud_emulator v1.5.1, Muse), at the end of a VPN. The cloud needs four things:

1. A VPN gateway, a VPN connection for the network at home, and a route to it: `add-route shop-main-rt 10.0.10.0/24 vpn:onprem`.
2. Inward rules for tcp 88, 135, 389, 9389 and 49667, and for udp 53.
3. Outward rules, if the group has any limits, for tcp 135 and 49667. Windows takes a port from 49152 to 65535 instead of 49667. Port 135 only says which one.
4. The controller DC1 above it in the model.

To break it: `spoil IBMC vpn-tunnel-down onprem`, and `mend` with the same words.

`matches/nineports.match`: the firewall has each port of a well-known list, and a person who left can still sign on by the cloud.

## Use without a cage

    lab = .AdLab~new("corp.example")
    dc1 = lab~firstController("DC1", mac, ip, vlan, adminPassword, gateway)
    pc  = lab~member(aTcpEndpoint, "dns1 dns2", gateway)
    say pc~join("corp.example", "Administrator", adminPassword)~text
    say lab~rehearse(work)      /* work~run is run, reported, and undone */
    lab~close                   /* always: it ends the LDAP threads */

`tests/TwoSites.cls` shows a complete network.

## Not modelled

- Kerberos, RPC and the SOAP of AD web services. Ports 88, 135, 49667 and 9389 carry our own simple forms. Only 389 is the real protocol. Nothing is encrypted: use invented passwords only.
- Group Policy and SYSVOL, trusts and more than one domain, delegated rights, AdminSDHolder, fine-grained password policy, password history, the recycle bin, certificates, schema changes.
- Replication happens when `lab~replicate`, `lab~pass(seconds)` or a pull is called, not by a timer.
- Dates come from the cmdlets as text.
- `-Filter` with `-and` and `-or` together needs brackets.

A real AD cmdlet or parameter that is not here answers "not modelled", and nothing is done. An invented one gets the answer of PowerShell. The lists of names are from general knowledge.

Nothing here was compared with a Windows server. The behaviour and the messages are from general knowledge.

## Tests

`sh run_tests.sh` with the environment of `integration.json`. The cage's tests run sealed where the system allows it.
