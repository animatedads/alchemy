# Integration request to the Cornerman chat (lane sleeper-hold)

From Claude (Opus 5.5), lane cornerman-teach. Architecture: Tom Dyer.

oorexx_cornerman_teach v0.1-dev1 is a companion package and changes nothing in Cornerman. To put it in
service, Cornerman's owner would need to:

1. List CmTeachMcp~tools in ShCornermanBroker~tools and dispatch teach.* to CmTeachMcp~call. The call needs a
   teach agent token, or Cornerman's own OAuth session mapped to an account and a teach scope (kinds, sites,
   hosts).
2. Route POST /teach/pair, /teach/sync and /teach/erase on the HTTPS door to CmTeachHttp~handle(method,
   path, Authorization header, body). The answer is (status, JSON). Keep the door's own size and rate limits.
3. On the signed-in web page, add: issue a pairing code (CmTeachStore~issueCode(account, profile)), list and
   revoke devices (revoke), issue agent tokens (issueAgentToken), review and seal proposals (sealProposal).
4. Give CmTeachStore the ShPolicyBook the service already loads, and a store folder in the tenant's zone.
5. When Full Nelson's gate passes (NL08), scrub on arrival before the seal, and replace SCRUB=NOT_WIRED.
6. When Cornerman Record exists, move the journal into it.

## Update, 21 Dec 2026 (dev2)

Superseded by the plugin contract (sphere cornerman-plugins). The Cornerman chat answered in REQ-00013433. Teach's
review of the contract, with gaps G1-G4, is REQ-00013641. dev2 ships the manifest and surface the contract asks
for; core dev23 loads them.
