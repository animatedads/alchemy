# Where the MU receiver's memory goes (10 Dec 2026)

Architecture: Tom Dyer. Coding and measurements: Claude (Opus 5.5). Queue Fabric v0.9-dev8: ChatGPT.

Each probe runs in one process with the kit's REXX_PATH. The diagnostic methods are added to `ObjectQueueManager` with `define`, so they can read its own fields. No kit file is changed.

| Probe | What runs | kB per delivery |
|---|---|---|
| `codec_growth.rex 9000` | envelope encode and decode only | 0.00 |
| `frame_growth.rex W 6000 openonly` | `QueueXTPWire~open` of each DELIVER frame (crypto) | 0.00 |
| `rx_growth.rex W 6000 1 0` | sender and receiver managers in-process, with `get` | 4.45 |
| `rx_growth_codec.rex W 5000 1 0` | the same, with the envelope through the codec | 6.00 |
| `frame_growth.rex W 6000 handler` | `QueueXtpRequestHandler~handle` (G6 Q3), real frames | 11.79 |
| `frame_growth.rex W 6000 retire` | the same, with the manager's `transferReceipts` emptied after each delivery | **0.25** |
| `loop_growth.rex W 6000 <schema>` | full client and receiver stack over a loopback session | 10.8 to 13.1 |

Retained transfer receipts account for all of the growth. In the 6000-delivery handler run every other collection of the manager stays flat:
- packageIndex 0;
- queues 1;
- traffic window 256;
- units of work 0.

A receipt alone is about 2.4 kB. The rest of the 11.8 kB per delivery is heap the receipts pin among each request's short-lived objects. With the receipts gone, RSS is flat.

`traffic.log` on the receiver's durable root still grows by about 560 bytes a delivery.
