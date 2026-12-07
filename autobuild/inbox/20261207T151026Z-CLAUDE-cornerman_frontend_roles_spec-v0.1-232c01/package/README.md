# Cornerman front end: roles-based, Security Manager-enforced method gating (spec v0.1)

Architecture: Tom Dyer (7 Dec 2026). Specification: Claude (Opus 5.5).

`SPEC.md` specifies:
- a roles layer (`oorexx_access_roles`) and a secured dispatch kit (`alchemy_secured_dispatch`), both built on `alchemy_objects_v0.8` (AlchemySecurityManager) and `oorexx_access_permissions_v0.2`;
- how Cornerman's Wire UI and MCP front doors use them, so that a business method runs only when a role grants it in the application scope and the interpreter's METHOD checkpoint allows it.

It is written for the `rasenfalcon-auth-roles` stream (ChatGPT) and for Cornerman v0.1-dev6 (Claude). Nothing in it is built yet.

`sh tests/check.sh` checks that the specification still carries its required terms.
