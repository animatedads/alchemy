# oorexx_virtual_ad 0.1-dev1

A virtual Active Directory for the virtual network (Steel Cage). It answers one question: what will happen to my AD if I do this?

Architecture: Tom Dyer. Code and text: Claude (Opus 5.6), 28 December 2026. Lane: `virtual-ad`.

## What is real and what is ours

| Part | Comes from |
|---|---|
| People, groups, membership, addresses | `IdentityDirectory`, oorexx_ldap_identity, unmodified |
| LDAP on port 389: server, client, BER, filters | oorexx_ldap_identity, unmodified |
| DNS answers, SRV records | oorexx_dns_server, unmodified |
| Switch, router, TCP, cable faults | oorexx_cisco_switch (Muse), unmodified |
| PowerShell language | oorexx_slam_decision (now lane `steel-cage-machines`), unmodified |
| AD's rules, logon, replication, cmdlets, rehearsal | this package |

## Files

- `src/AdSchema.cls`: names, flags, clock, matching rules (bit filter 803, chain filter 1941).
- `src/AdDomain.cls`: one controller's copy of the domain; rules, passwords, tickets, replication stamps, freeze and thaw.
- `src/AdPersonality.cls`: the adapter that makes the real LDAP server answer as AD.
- `src/AdNet.cls`: ARP, DNS lookup and TCP streams for any `TcpEndpoint`.
- `src/AdController.cls`: a domain controller on the switch.
- `src/AdClient.cls`: a domain member: join, logon, trust, LDAP with a ticket.
- `src/AdCmdlets.cls`: the ActiveDirectory module for a virtual PowerShell.
- `src/AdLab.cls`: the whole lab: replicate, freeze, thaw, `rehearse`.
- `demo_ad.rex`: three stories. Run it first.

## Use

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
- Replication happens when `lab~replicate` or a pull is called, not by a timer.
- Dates come from the cmdlets as text.
- `-Filter` with `-and` and `-or` together needs brackets.

A real AD cmdlet that is not here answers "not modelled" and does nothing. A real parameter that is not here answers "parameter cannot be found", which is not true of Windows; the shell's module door should tell the two apart.

Nothing here was compared with a Windows server. The behaviour and the messages are from general knowledge.

## Tests

`sh run_tests.sh` with the environment of `integration.json`.
