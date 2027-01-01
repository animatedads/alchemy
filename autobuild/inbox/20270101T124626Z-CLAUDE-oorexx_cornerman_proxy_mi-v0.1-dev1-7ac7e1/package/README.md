# oorexx_cornerman_proxy_mi v0.1-dev1

The Cornerman proxy as the service of a service MI, and its way between the nodes.

1. Architecture: Tom Dyer.
2. Code: Claude (Opus 5.6), 1 January 2027. The MI, its layers and xtpd: the grid chat and its authors, used and not changed.
3. This text: Claude (Opus 5.6).

**This package deploys nothing and approves nothing.**

| File | What |
|---|---|
| `services/proxy.service` | For `service_layer.sh` of rexxos_node_deploy. Layer `proxy-dev2`, 14 MB, 512 MB of memory |
| `bin/web-hook.rex` | xtpd runs it on a management unit. It joins a session from another node to one on the MI's own wire, and the other way round |

## The way

    PC --XTP--> xtpd of newyork1 --hook--> level 2, the MI's own wire --> proxy in the MI --> the web, 80 and 443
    proxy in the MI of newyork1 --level 2--> xtpd --hook--> XTP --> xtpd of frankfurt1 --hook--> its MI

No TCP or UDP port is opened, on the node or to the world. Each hop is encrypted with a service key. The bytes are in clear inside xtpd and the hook of a management unit on the way, as with every session that xtpd joins; HTTPS pages stay closed there.

## For one node (N is the number of the MI's service net, PC the owner's computer)

Node file, beside what is there:

    grid_service3=proxy
    grid_service3_mi=<an MI that has no service>
    grid_service3_net=N
    grid_service3_layers=cornerman-native libffi proxy-dev2
    grid_service3_memory=512
    grid_service3_shares=state=/var/lib/rexxos-service/proxy:rw secrets=/etc/proxy/secrets:ro

The MI goes out on TCP 80 and 443 to public addresses: that is the forward step, a firewall change. `ports=` is not there.

xtpd, `services.txt`:

    web.proxy service encrypt exec KIT/bin/kit-rexx HOOK /run/xtpd/xtpd.sock web.proxy mi-proxy

xtpd, `peers.txt`: `mi-proxy 2 l2 02:52:53:00:00:NN@svc00NN`, and the PC.

Only for a way from this node's proxy to that of another node, say frankfurt1: in `services.txt` `web.exit service encrypt exec KIT/bin/kit-rexx HOOK /run/xtpd/xtpd.sock web.proxy frankfurt1`; in `xtpd.conf` `listen 2 l2 svc00NN web.exit`; frankfurt1 in `peers.txt`.

## The owner's own files, in /etc/proxy/secrets on the node

No agent makes, copies or reads them.

- `xtp.keys`, mode 0600 (XTP refuses it otherwise): the service key `web.proxy`, the same as in xtpd's `service.keys` of the nodes and on the PC; `web.exit` where it is used.
- `owner.rules`: `user NAME HASH` for each user, as `bin/newuser.rex` of the proxy prints it; then, when wanted, `route frankfurt1 xtp mu web.exit USER TOKEN`, own periods (`cache ...`), `no-capture HOST`.

Without them the check in the MI fails, the service does not start, and the MI goes on as a plain grid MI.

## Tests

| Test | Result, 1 January 2027 |
|---|---|
| `tests/two_nodes.sh` (root) | A PC, two nodes with XTP over raw IP 36 between them, both proxies behind level 2 wires, the bundle's xtpd. New York's and Frankfurt's page, Frankfurt by way of New York, A-B, 3 MB, eight at once, wrong key. No TCP port open. PASS |
| `tests/boot.sh` (root, QEMU, the grid workbench) | The real MI booted twice with the RexxOS kernel: check, pages, HTTPS with keys passed back, search, 10 MB, heartbeat, power cut. PASS |
| `tests/autobuild.sh` | The layer is built with the published deployer, carries no secret, and its check runs with the bundle's ooRexx |

**Not tested:** a node, KVM, a real systemd, SELinux, the forward table, and a public web site.

## Worth knowing

The ooRexx of an MI looks for a `::requires` with `../` from the working folder only. The browser's API Client has one, so the service's working folder is that package's `src`.
