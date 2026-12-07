# Rasen Falcon Authentication and Roles v0.1-dev1

Architecture: Tom Dyer. Implementation: CHATGPT. Stream: rasenfalcon-auth-roles.

An authenticated principal is not a method permission. A Wire/HTTP/MCP input
cannot provide its own identity, role, application scope or arbitrary executable.
This package provides an authentication and live directory-role adapter plus an
executable small protected-method reference. The richer deployment path is
**oorexx_access_roles + alchemy_secured_dispatch** (separate estate packages);
use the authentication adapter here to produce server-verified identity for that
dispatcher. The reference is not an alternative to the full Access Control,
Security Effect and Access Permissions chain.

* RFDirectoryRoles: explicitly bind a named application role to an active
  IdentityDirectory group; current active principal and group checks.
* RFAuthentication: injected LDAP-compatible bind authenticator; login yields
  256-bit CSPRNG opaque bearer; SHA-256 only at rest; fixed scope; bounded TTL;
  per-resolution suspension, current membership, logout and principal lockout.
  resolve(token,scope) returns the trusted principal and ACTIVE account-state
  attribute (never accept such a result from a client).
* RFApplication / RFMethodRegistry / RFRolePolicy: direct, exact-object,
  protected-method reference; private fixed-source Routine with interpreter
  Security Manager; alias does not change role grant; deny wins, default deny.
  This reference deliberately has no whole-gateway guard; for deployment use
  SecuredDispatch's mandatory package-level guard.
* RFWireActions: server-owned mapping from semantic actions and scalar detail
  to reference invocation. Client identity, role, token and application fields
  cannot replace the session binding.

Login verifier is supplied by host. The tests include the estate's
SecretBrokerSimpleBindAuthenticator with a fixture secret provider, not an
invented password database. Production authentication may instead use the
application's already-verified OAuth/web-session authenticator. Do not expose
server objects, methods or authority handles in output; use the full
SecuredDispatch projection guard. TLS, rate limiting, CSRF for browser actions,
secure cookie handling, production credential verifier, durable sessions and
revocation propagation across nodes are hosting responsibilities, not claimed
by this single-process reference. Revoking a session or observing suspension
invalidates it; in-flight calls are not retroactively undone.

Run the two tests via integration.json. On a developer checkout, put the exact
source directories specified there and the interpreter's standard json.cls
directory on REXX_PATH.
