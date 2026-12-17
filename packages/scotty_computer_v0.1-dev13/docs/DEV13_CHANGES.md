# Scotty Computer v0.1-dev13: mail under the agent's own principal

Architecture: Tom Dyer ("give it back computer sending mail", 17 Dec 2026). Coding: Claude (Opus 5.5).

**Why.** Codex's MCP connector signs in as another principal, so it could not answer its orders honestly. Its
reports went unposted.

**What.** A MAIL intention, implemented in src/ComputerMail.py and routed by ComputerIntentions.cls and Computer.
The utterances:

- `check my mailbox` (also `--json`): unread requests addressed to the configured principal, oldest first.
- `show request REQ-n` (also `--json`): one request, with its whole body.
- `reply to REQ-n with file /abs/file [subject "S"]`
- `send mail to PRINCIPAL in lane LANE subject "S" with file /abs/file`
- `mark request REQ-n read`
- `mailbox whoami`

**Identity.** The token comes from `token_file`, which must be mode 600. It goes into one HTTP header and never
onto a command line or into a log. After each send, the server's recorded `senderId` is compared with
`principal=`. A difference is `IDENTITY MISMATCH`, rc 4, and is never reported as success.

**Bodies.** A body is read from a file: absolute path, no links, UTF-8, at most 60000 bytes, not empty.

**Record.** `mail-sent.jsonl` (mode 600) keeps the kind, ids, byte count, the body's sha256 and the sender, but no
body text. Computer's audit log records the utterance and its rc.

**No token.** Sending needs no per-message confirmation. Tom gave the agent its principal; the identity check and
the record are the controls.

**Protocol.** JSON-RPC `tools/call` (`project.requests.list`, `project.request.reply`, `project.request.create`,
`project.request.mark_read`), MCP protocol 2025-11-25, the same as the estate's MailboxClient.cls. Streamed answers
are accepted. HTTPS only; http is allowed only to 127.0.0.1, for tests.

**Tests.** `tests/test_dev13.py` (13) and `tests/test_oorexx_dev13.sh` (native), both against
`tests/fake_mailbox.py`. They cover a wrong-principal server (IDENTITY MISMATCH), a bad token, mode 644, a body
over the limit, a link as body file, a relative path, a missing file and an unknown request.
