# Run sheet: the node tools (dev15)

Architecture: Tom Dyer. Tools and run sheet: Claude (Opus 5.5), 9 Dec 2026. Everything here is in git, in `packages/oorexx_cornerman_v0.1-dev15/tools/`. Nothing needs copying from your PC.

Every command below runs as root on the node, in the `/root/alchemy` checkout the zone.book signing used.

```
sudo -i
```

## 1. Bring the checkout up to dev15

```
git -C /root/alchemy pull
```

```
git -C /root/alchemy sparse-checkout add packages/oorexx_cornerman_v0.1-dev15
```

The key check needs only that package, `oorexx_logging_v0.7` and `oorexx_slam_sleeperhold_v0.3`, which the checkout already has.

## 2. What keys does london1 have? (reads only)

```
rexx /root/alchemy/packages/oorexx_cornerman_v0.1-dev15/tools/cornerman_keys_node.rex scan --name cornerman-sovereign.rasenfalcon.com --name london1.rasenfalcon.com
```

It looks in the usual places (`/etc/letsencrypt/live`, `/etc/ssl/private`, `/etc/pki/tls`, `/etc/cornerman`, `/etc/nginx`, `/etc/httpd`, `/etc/postfix`, `/root` two levels deep). If the keys are somewhere else, put the directory at the end of the command.

For each certificate it prints the names, purposes, expiry, and a hash of the public key. For each private key it prints its type, whether it is encrypted or readable by other users, and which certificate it pairs with. It never prints a private key, so the whole output is safe to paste back to the lane. The same lines go to `/var/log/cornerman/cornerman-keys.log`.

At the end are the `ROLE` lines:
- `ROLE mail.crt`: an S/MIME certificate for cornerman@rasenfalcon.com with its key, which signs the sign-in mail.
- `ROLE mail CA`: the CA that issued it, which the stack's verifier checks the signature against.
- `ROLE https <name>`: a TLS certificate and key for the HTTPS listener (not built yet).
- `ROLE dkim.key`: always a key of its own, made fresh.

A TLS certificate (Let's Encrypt or similar, the usual "ssl keys") is a `TLS server` certificate. It cannot sign mail: it has no e-mail purpose, and the stack refuses it. If the scan says `ROLE mail.crt NONE`, the S/MIME certificate has to come from the estate's mail CA.

## 3. If ROLE mail.crt is FOUND

The scan prints the `install` lines that copy the key and certificates into `/etc/cornerman/secrets` with the right modes. Run them yourself if those are the files to use. The tool does not run them.

Then make the DKIM key. It is yours, and the tool never makes it:

```
sh -c 'umask 077; openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out /etc/cornerman/secrets/dkim.key'
```

Check the whole kit:

```
rexx /root/alchemy/packages/oorexx_cornerman_v0.1-dev15/tools/cornerman_keys_node.rex check
```

It finishes with `keys check OK` and the DNS record to publish (`cornerman._domainkey.rasenfalcon.com TXT "v=DKIM1; k=rsa; p=..."`). If it refuses, it gives the code and what to fix.

## Signing zone.book with dev15 or later

From dev14, the package's kit includes the SMTP Secure Stack and its dependencies. When dev15 is the newest package in the checkout, `cornerman_books_node.rex` stops with `STOP missing kit directory` until the checkout has all of them. Sparse-checkout `set` replaces the list, so this is the full list:

```
git -C /root/alchemy sparse-checkout set packages/oorexx_cornerman_v0.1-dev15 packages/alchemy_objects_v0.8 packages/alchemy_secured_dispatch_v0.1-dev6 packages/institutional_policy_v0.8 packages/oorexx_access_permissions_v0.2 packages/oorexx_access_roles_v0.1-dev3 packages/oorexx_callback_auth packages/oorexx_cornerman_provider_gateway_v0.1-dev3 packages/oorexx_crypto_auth packages/oorexx_crypto_v0.8.5 packages/oorexx_foreign_runtime_v0.22.6 packages/oorexx_https_server_v0.4.4 packages/oorexx_ldap_identity_v0.1-dev9 packages/oorexx_logging_v0.7 packages/oorexx_memory_fabric_xtp_candidate8 packages/oorexx_native_database_backends packages/oorexx_queue_fabric_v0.9-dev6 packages/oorexx_rasenfalcon_auth_roles_v0.1-dev2 packages/oorexx_rexxsql_backend_v0.1.1 packages/oorexx_secret_broker_v0.2 packages/oorexx_slam_sleeperhold_v0.3 packages/oorexx_smtp_secure_stack_v0.1-dev7.8 packages/oorexx_socket_provider packages/oorexx_spreadsheet_intentions packages/oorexx_storage_fabric_v0.1-dev23 packages/runtime_reference_v0.4 packages/security_effect_v0.14 packages/wire_ui_server_v0.17
```

The signing itself is the same as before (see `cornerman_books_node.rex`'s header), with dev15 in the paths.
