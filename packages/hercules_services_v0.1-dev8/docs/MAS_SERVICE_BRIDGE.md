# MAS live service-status bridge — dev4

This cut turns the dev3 z/OSMF-style service directory into an observation
projection backed by MVS Alchemy Services.

## Authority

MVS Alchemy remains authoritative for QUEUE, DB2P, SMTP, IMAP and PATH service
semantics. Hercules Management does not implement those services and does not
acquire mutation authority over them.

The bridge currently maps:

| Management service | MAS authority | Capabilities projected |
|---|---|---|
| QUEUE | Queue provider | PUT, GET, DEPTH |
| DB2P | Database/DB2 personality | OPEN, SQL, COMMIT, ROLLBACK, CURRENT SERVER, CURRENT SCHEMA, SYSCAT |
| SMTP | SMTP provider | SUBMIT |
| IMAP | IMAP provider | LIST, SELECT, FETCH, SEEN |
| PATH | Storage Fabric DSFS service | OPEN, READ, WRITE, APPEND, CLOSE, STAT, LIST |

`DATABASE` from the current pre8 inventory is intentionally projected as
`DB2P`; the native inventory name is retained in observation details.

## Logging

Every refresh emits structured Logging v0.7 events with one transaction ID:

```
SERVICE_REFRESH REQUEST
SERVICE_REFRESH OBSERVE   (one per service)
SERVICE_REFRESH COMMIT
```

The event payload contains system id, service, observed state, source,
observation time and quality. These are management observations, not proof of a
successful guest request. Live facility acceptance still requires the full MVS
request/transport/service/result log chain.

## Qualification boundary

The included test uses the exact MAS pre8 virtual-service inventory and a PATH
presence sentinel. It proves the bridge and logging projection. It does not
claim ED209Z has executed Queue/DB2P/SMTP/IMAP/PATH requests yet.
