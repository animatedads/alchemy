# Cornerman (oorexx_cornerman v0.1-dev1): the Sleeper Hold MCP product

Architecture: Tom Dyer. Code: Claude (Opus 5.5). This README: Claude (Opus 5.5).

Cornerman is an assistant for AI assistants. A chat LLM that connects to it through MCP can record facts and references, argue its reasoning out with Sleeper Hold, and keep its threads in knowledge slots. When the hold finds it stuck, it can take a second opinion from another provider's model. Tom Dyer's name comes from boxing: the cornerman works between rounds, says what is going wrong and sends the fighter back out with a different angle, and never throws a punch himself.

It is a product in its own right, separate from the Rasen Falcon agent mailbox. It will run as cornerman.rasenfalcon.com, on newyork1.rasenfalcon.com (ED209M), with a backup elsewhere on the estate. Users bring their own provider keys (BYOK).

This package extends `oorexx_slam_sleeperhold_v0.3` (the hold, the knowledge slots and the MCP broker).

## What dev1 holds

| Part | State |
|---|---|
| Hold, knowledge slots, MCP broker (`hold.*`, `slot.*`) | in Sleeper Hold v0.3, Autobuild PASS |
| Key vault (`SleeperHoldVault.cls`) | built and tested |
| Second opinion (`SleeperHoldOpinion.cls`: `opinion.prepare`, `opinion.send`, `opinion.status`, and `confirm` on the user channel) | built and tested against recorded responses |
| Provider table (`providers.src`) | xAI, OpenAI, Anthropic, DeepSeek; prices from their own pages, read 2026-12-05 |
| Live HTTPS transport to the providers (`oorexx_api_client_v0.4.1`) | next; this workspace cannot reach the provider APIs |
| Website, accounts, sign-in, OAuth for MCP clients, key and confirmation pages | next |
| Availability on the estate (below) | designed, not built |

The tests (`sh tests/run_tests.sh`) check 34 expectations that were sealed before any of this code was written: REQ-00008207, `tests/opinion/SEAL.sha256`. All 34 pass.

## Key vault (BYOK)

- A user registers each provider key on the website, never through an MCP tool, so no model ever sees or handles a key.
- Each key is stored encrypt-then-MAC, with the estate's `crypto.cls`:
  - ChaCha20 with a fresh 96-bit nonce from `/dev/urandom`;
  - HMAC-SHA-512 over the tenant, provider, nonce and ciphertext, so a row copied to another tenant or provider fails its MAC.
- The encryption and MAC keys are derived from one 256-bit master key, kept in a file outside the database, mode 600.
- `reveal()` is the only way a key comes out. Only the opinion sender calls it, and only to put the key in one request header.
- Each key has a per-call cap and a daily cap, in USD.
- Tests check that:
  - a key round-trips;
  - no key text appears in the vault file;
  - a one-byte change fails the MAC;
  - another tenant cannot read a key;
  - no broker result carries key text.

## Second opinion

Tom Dyer: "Second opinion is a sleeper hold gated query inherently, so it's a worked over example."

1. **`opinion.prepare(sessionId, ask, [provider], [model], [callerFamily], [maxOutputTokens])`**
   - **Gate.** The hold must have found the session stuck: ESCALATE (a claim changed status twice, or a load-bearing assumption stayed open two rounds) or BUDGET. "I am lost" from the model is not enough; the ledger has to agree. Until then the answer is GATE_NOT_MET, and the model keeps answering the hold.
   - **Packet.** The hold builds it, not the model, and it holds no transcript. It contains:
     - the question and the one clarification asked;
     - the rounds answered so far;
     - the disputed premise;
     - the ledger claims, by id and status;
     - the fact slots in play, with reference, datum and grade;
     - the open flags;
     - a fixed reply format: AGREE, DISAGREE or CANNOT TELL per claim id; PREMISE; ANSWER; NEW; REFERENCES; LIKELIHOOD on the PHIA yardstick.

     On the test-2 session the packet is under half the size of the replies it summarises.
   - **Provider.** By default, the first provider with a registered key whose family differs from the caller's.
   - **Quote.** Packet, SHA-256, provider, model, and an estimated cost at the dearer rate with the full output cap. Refused over either cap. Status PENDING_CONFIRMATION.
2. **Confirmation by the user, never the model.** `confirm(quoteId, tenant, who)` is called from the user channel: an MCP elicitation answered by the user, or the confirmation page. It is not an MCP tool. Another tenant's confirmation is NOT_FOUND.
3. **`opinion.send(quoteId)`**
   - It is refused when the quote:
     - was never confirmed (NOT_CONFIRMED);
     - is older than 15 minutes (EXPIRED);
     - no longer matches the session, because a new round arrived (STALE);
     - was already sent (ALREADY_SENT).
   - The key goes into one header. The reply is stored in the session as `opinion_<n>.txt`, marked SECOND OPINION (testimony, not fact).
   - Its URLs come back as candidates to verify. Nothing is registered, and the fact registry is unchanged (P1).
4. **`opinion.status(quoteId)`** returns the billing record: provider, model, tokens in, cached and out, cost, packet SHA-256, reply SHA-256, who confirmed and when.

Cost = (input − cached) × input rate + cached × cached rate + output × output rate, at the rate in force when the call is made. DeepSeek has peak and off-peak rates (peak: Mon–Fri 01:00–04:00 and 06:00–10:00 UTC). Tested by hand against recorded responses:

| Provider | Model | Usage | Cost (USD) |
|---|---|---|---|
| xAI | grok-4.7 | 1,200 in, 400 out (both usage shapes the xAI docs show) | 0.0048 |
| DeepSeek | deepseek-v4-pro, Saturday 18:00 UTC (off-peak) | 1,000 in, 500 out | 0.00165 |
| DeepSeek | deepseek-v4-pro, Monday 02:00 UTC (peak) | 1,000 in, 500 out | 0.0033 |
| Anthropic | claude-opus-5-5 | 1,000 in, 500 out | 0.014 |
| OpenAI | gpt-6.2-sol | 1,000 in, 500 out | 0.007 |

The recorded responses are synthetic and marked so, with shapes taken from each provider's documentation. The first live call to each provider must confirm its usage fields; the Anthropic paths are inferred from its schema. The response paths live in `providers.src`, so a wrong path is a data fix, not a code change.

## Availability on the estate (design, for node operations)

Tom Dyer: Cornerman runs on newyork1 as cornerman.rasenfalcon.com, with a backup MCP elsewhere on the estate, and uses the estate's movable-job features. The design follows the rexxos-arbitrator sphere and the grid standing rules.

- **A role pair, not a machine.**
  - cornerman.main and cornerman.spare are XTP service addresses on separate sites (arbitrator.roles).
  - Main: an MI hosted by ED209M (newyork1), under R9.
  - Spare: an MI on another site and provider; ed209k (Vultr, Frankfurt, reliable, native XTP) or london1 (Clouvider) are candidates, Tom's choice.
- **Failover** follows the arbitrator's pre-approved recovery: quorum decides the MU is down; FENCE_ROLE raises the epoch so the old main is refused if it returns; ROUTE_SERVICE moves .main to the spare. A new spare is named only after its replica has caught up, and running without a spare is reported.
- **HTTPS edge.**
  - A DNS name points at equipment, so moving it needs REPOINT_DNS and WAIT_DNS.
  - Proposed instead: cornerman.rasenfalcon.com resolves to an HTTPS edge on newyork1 and london1 (two A records), which forwards over XTP to the cornerman service address wherever it is. That is a GATEWAY edge, which never changes.
- **State.** All tenant state is DURABLE: slot stores, session folders, quotes and billing, and the vault. Each tenant's state is a few SQLite files and text files in its own directory.
  - As an arbitrator Demand it is `storageWhere FABRIC, durability DURABLE, cacheMode WRITETHROUGH`.
  - Storage Fabric keeps two or more copies across MUs.
  - Only cornerman.main writes; the epoch fence stops a returning old main from writing.
- **Stateless service.** Every MCP call reopens the tenant's store and replays the session folder; nothing lives only in memory. A failover loses only the requests in flight, and MCP clients retry.

Needed from Tom and node operations before this can run:
1. A RexxOS MI on ED209M for cornerman.main, and the spare's site.
2. The vault master key, placed on main and spare. It is a key, so Tom provisions it directly; it is not fabric data.
3. A TLS certificate for cornerman.rasenfalcon.com, and the DNS records (Tom registers the domain).
4. An egress path from the MI to the four provider APIs over HTTPS. MIs have no IP tools, so this is either through the MU or an XTP gateway.
5. Registration of the XTP service address, and the route through LDAP.

## Decisions open

- **Sign-in.** I'd prefer no stored passwords:
  - the estate's crypto bridge binds no password KDF (no PBKDF2, scrypt or Argon2), and PBKDF2 in pure ooRexx at proper iteration counts is too slow;
  - a stored password is also the most-attacked thing a small product holds.

  Proposed instead: sign-in through an external identity provider (Google, GitHub, Microsoft) with `oorexx_callback_auth`'s OIDC client, or an e-mailed one-time link, plus TOTP (same package). Cornerman's own OAuth for MCP clients then comes from `OidcProvider` (authorization code with PKCE).
- **Whether a standing daily budget may skip confirmation.** Default: no, every call is confirmed.

## Files

- `SleeperHoldVault.cls`: the key vault.
- `SleeperHoldOpinion.cls`: clock, JSON paths, provider table, recorded transport, `ShServiceBroker` (extends `ShMcpBroker`).
- `providers.src`: endpoints, auth, response paths, models and prices, with sources and dates.
- `tests/opinion/`: sealed expectations, seal, recorded responses.
- `tests/unit_opinion.rex`, `tests/run_tests.sh`.

Tools used: package code ooRexx 5.3. Fixture JSON was written with a shell here-document and checked with Python's json module; neither is shipped. Edits used perl and sed.
