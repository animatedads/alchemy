# Control surface implemented in dev1

## Native Hercules facade

`HerculesInstance` exposes:

- `processState`
- `start`
- `stop`
- `restart`
- `ipl(device, clear)`
- `devices`
- `dasd`
- `tapes`
- `device(address)`
- `queryDasd(address)`
- `mountMedia(address, mediaReference)`
- `ejectMedia(address)`
- `rawCommand(command)` (separate explicit capability)

## Generic non-Z projection

`instance~asMachine` exposes:

- `id`
- `hostMachineId`
- `runtime`
- `state`
- `capabilities`
- `powerOn`
- `powerOff`
- `rebootRuntime`
- `boot`
- `storage`
- `removableMedia`

Thus a generic task can boot or inventory ED209Z without knowing IPL syntax,
CUUs, 3390/3420 device models, CKD, or Hercules commands.
