# The Auth: signed scripts that run on another node (grid plan G4)

- **Architecture:** Tom Dyer (rulings of 24 Nov 2026, below).
- **Coding:** Claude (Fable 5.2), 7 Dec 2026. Ed25519 and SHA-256 are oorexx_crypto v0.8.3; logging is oorexx_logging v0.7; file writes are oorexx_atomic_file; sessions are xtpd v0.1-dev3.
- **Written by:** Claude (Fable 5.2).

## Tom's rulings, and where each one is in the code

| Ruling | How it is built |
|---|---|
| The shell never holds the key. | The key is `/var/lib/rexxos-auth/auth.key`, mode 600, owned by the locked account `rexxos-auth`. `nsh_remote.rex` (the shell's side) holds no key and cannot read that folder. |
| A locked account signs, by a single means. | The only way to a signature is the unix socket `/run/rexxos-auth/sign.sock`. systemd starts one `auth_sign.rex` per connection as `rexxos-auth`. The account has no password and no shell. |
| Requests are signed for n. | A grant is a count **and** a time window: `GRANT N SECONDS`. One holder at a time (`HELD`). Each signature uses one of the count. |
| The script runs under the Auth's delegate on the target. | Each receiving node names one local account per Auth in `/etc/rexxos/auth/delegates`. `nsh_run.rex` runs the script as that account with `setpriv`. Root is never accepted as a delegate. |
| No delegate, reject. | `REFUSED NO_DELEGATE`. |
| Signing is sufficient. | The receiver checks the signature with the Auth's public key, which it already holds. It does not call the Auth. |
| One lockout point. | `auth_admin.rex lock` on the signer. A locked Auth gives no grant and no signature. |

## The parts

| File (in the field kit's `bin/`) | Runs on | What it does |
|---|---|---|
| `auth_sign.rex` | the signer node, as `rexxos-auth` | Answers one request line per connection: `STATUS`, `PUB`, `GRANT N SECONDS HOLDER`, `SIGN GRANT TO SHA256`, `RELEASE GRANT`. It sees the script's hash, never the script. |
| `auth_admin.rex` | any node, as root | Sets up a signer (`setup-signer`, `init`, `start`, `lock`, `unlock`, `revoke-grant`) or a receiver (`setup-host`, `trust`, `delegate`, `undelegate`); `show`. |
| `nsh_run.rex` | a receiver, as xtpd's hook for `newshell.run` | Checks a request and runs its script as the delegate. |
| `nsh_remote.rex` | the signer node, as root (the signer socket also admits group `rexxos-authuse`; xtpd's socket is root's) | `status`, `grant`, `release`, `run PEER FILE`, `resend`, `unsigned`. |
| `AuthCore.cls` | all of them | The envelope class, helpers, the log. |
| `role_reseal.rex` | LDAP.main | Order G4R. Not part of the Auth. |

## The signed envelope

One line of text:

`NSRUN/1|AUTH|KEYID|GRANT|SEQ|FROM|TO|NOTAFTER|SHA256`

- `AUTH` and `KEYID`: which Auth and which of its keys signed it.
- `GRANT` and `SEQ`: the grant, and this request's number within it, counting from 1.
- `FROM`, `TO`: the signer's node and the one node allowed to run it.
- `NOTAFTER`: epoch seconds, 60 s after signing.
- `SHA256`: of the script's bytes.

The signature is Ed25519 over that line. The request on the wire is `RUN ENVELOPE SIGNATURE SCRIPTHEX`, at most 70000 bytes, so a script is at most 32768 bytes. It travels in an xtpd session at protection `encrypt`.

## What the receiver checks, in this order

1. The request is well formed. An unsigned one stops here: `UNSIGNED`.
2. The Auth and key id are trusted on this node: `UNKNOWN_AUTH`, `UNKNOWN_KEY`.
3. The script matches the hash: `HASH_MISMATCH`.
4. The signature verifies: `BAD_SIGNATURE`.
5. `TO` is this node: `WRONG_TARGET`.
6. It has not expired, measured at the time it arrived: `EXPIRED`. It is not dated more than 300 s ahead: `TOO_FAR`.
7. This node has a delegate for the Auth, the account exists and is not root: `NO_DELEGATE`, `DELEGATE_INVALID`.
8. `SEQ` is higher than any this node has seen for that grant: `REPLAY`.

Then it runs the script: a root-owned scratch folder, `timeout 60`, the delegate's uid and gid with no extra groups, an empty environment, output through a pipe capped at 256 KB. It answers `ACCEPTED`, the output, `rc N`, and `END ok` or `END error`. It logs `ACCEPTED`, `RAN` and `REFUSED` to `/var/log/rexxos-run.log`, and never the script's text.

A node with the node deployer's ooRexx (`/opt/rexxos/oorexx`) runs scripts with it, and adds NewShell's classes if `/opt/newshell/src` is there. A thin node runs them with the field kit's own ooRexx (`--oorexx`).

## Limits, stated plainly

- **A signed request lives 60 s.** Locking the Auth stops new signatures at once. A request that was already signed and not yet sent can still run once within its 60 s. This follows from "signing is sufficient": the receiver does not ask the Auth.
- **`FROM` is not checked against the xtpd session's peer.** xtpd does not tell a hook which peer opened the session. The signature, `TO`, the expiry and the sequence number are what protect the request.
- **Only the signer's node can ask for signatures.** The signer socket is local. How other nodes obtain signatures is a design question for G5.
- **Clocks matter.** A receiver more than 60 s ahead of the signer refuses everything as `EXPIRED`. Order G4 checks the clocks first.
- **About 4 s to sign and 4 s to check.** oorexx_crypto's Ed25519 is written in ooRexx. That is acceptable for G4 and too slow for G5's job traffic.
- **The role record still uses the test HMAC key.** The Auth's key is new and separate from it.
- **Replay state is per node.** A request for cats2 cannot be replayed on cats2. It cannot run on ed209k at all, because `TO` is signed.

## Tests

- `tests/rehearse_g4.sh KIT`: three network namespaces on one host, from the shipped tarball. It replays G1 to G3, then the Auth and the re-seal. 65 checks. Needs root, `socat`, and it makes the accounts.
- `tests/test_socket_activation.sh KIT`: the signer behind `systemd-socket-activate --accept --inetd`, as `rexxos-auth` with a bare environment. 5 checks. Needs root.
- `tests/test_signer.rex`: the signer alone. 16 checks. No root, no network. Autobuild runs this one.
