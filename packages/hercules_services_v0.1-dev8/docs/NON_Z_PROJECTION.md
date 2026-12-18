# Non-Z-aware task projection

Ordinary tasks consume `.VirtualMachineProjection`, not Hercules device syntax.

| Generic concept | Hercules-native source |
|---|---|
| machine `state` | systemd Hercules process observation |
| `powerOn()` | start Hercules systemd unit |
| `powerOff()` | stop Hercules systemd unit |
| `rebootRuntime()` | restart Hercules systemd unit |
| `boot()` | IPL configured guest boot device |
| `storage` | DEVLIST devices classified as DASD |
| `removableMedia` | DEVLIST devices classified as tape |

Each generic storage resource retains a `native` directory containing provider,
device address, device type and Hercules evidence.  Generic tasks never need to
interpret CUUs, CKD/FBA, 3420/3390 model names, IPL syntax or DEVLIST output.
