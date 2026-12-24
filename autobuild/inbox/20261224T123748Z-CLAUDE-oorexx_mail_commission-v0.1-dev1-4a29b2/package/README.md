# oorexx_mail_commission v0.1-dev1: the mail server's keys, certificates and lists, one command for each step

Architecture: Tom Dyer. Coding and text: Claude (Opus 5.6), grid chat, 24 December 2026.

**For Tom to run, on his own machine.** No agent runs it for a real folder. `openssl` itself asks for each passphrase, so no program of ours sees one. No key is printed; a new mailbox password is shown once.

Run these in the folder of this package, in a checkout of the repository. `rexx` and `openssl` must be on the PATH.

    sh mail_commission.sh init /home/hc3/rf-mail rasenfalcon.com
    sh mail_commission.sh person /home/hc3/rf-mail tom@rasenfalcon.com Tom Dyer
    sh mail_commission.sh service /home/hc3/rf-mail cornerman@rasenfalcon.com Cornerman
    sh mail_commission.sh dns /home/hc3/rf-mail
    sh mail_commission.sh check /home/hc3/rf-mail

| Folder | What is in it | Where it goes |
|---|---|---|
| `ca/` | the mail CA, its key locked with your passphrase | nowhere: it stays with you |
| `people/` | `tom.p12` for your mail program; `cornerman.key` and `.crt` for Cornerman (`mail.key`, `mail.crt` in its secrets) | to the person or program |
| `server/` | `mail-ca.pem`, `dkim.key`, `senders`, `users`, and later `tls.crt`, `tls.key` | london1, as `/etc/mail/secrets` |

`check` ends with `RESULT ready` or names each point that is missing. It opens no connection.

## Rules it keeps

- A certificate names one address and is for signing mail and for login. The gateway puts a mail in `INBOX` only when such a certificate names its From address.
- A person's key exists only in the locked `.p12`. A certificate that was not signed leaves nothing behind.
- A second `init` is refused, because a new CA would make every certificate of the old one worthless.
- A certificate of a person lasts 2 years. `check` says so 60 days before it ends.
- `openssl` is run through ADDRESS PATH: no shell. The package is ooRexx because the lists and the mailbox password come from the mail server's own ooRexx classes; the wrapper in sh sets the path.

## Not here

- `tls.crt` and `tls.key` for `gateway.rasenfalcon.com`, from a public CA.
- Taking a certificate back before it ends: the gateway has no revocation check yet. Until then: remove the person from `senders` and `users`. Mail that is signed with a lost key would still be taken as signed.

Test: `ALCHEMY_REPO_ROOT=... sh tests/check.sh`, 29 checks with scratch passphrases; the last three use the mail server's own classes. Not tried: a real mail program with the `.p12`, and the questions of `openssl` at a real terminal.
