# S/370 Emulator ↔ ooRexx Storage Fabric compatibility seam — design v0.1

Status: design only; no change to the sealed S/370 execution head.

Pinned Storage Fabric inputs inspected for this design:

- `oorexx_storage_fabric_v0.1-dev10(3).zip`
  - SHA-256: `a42a1c4a83f3dce9098f19e4daaf28155bbb7cc7d2552783e12ea62b16a3f1a2`
  - API family: `storage.fabric/0.1`
- `storage_fabric_gopher_sphere_v0.5(3).zip`
  - SHA-256: `74f6d0e8d6f6f136fe8e89ca6b0ad396903d8f7b73c22429e03ad60a731138f3`

## 1. Governing rule

IBM device/media semantics remain owned by the emulator.

Storage Fabric is an optional host-side compatibility adapter. It must not become a hard dependency of the CPU, channel subsystem, CKD device model, tape model, card model, console model, or checkpoint format.

In particular:

- IBM CCWs, channel status, unit status, sense bytes, seek/search semantics, record orientation, tape marks, rewind semantics, intervention-required state, etc. remain emulator semantics.
- Storage Fabric owns host object identity, location, materialisation, transfer, verification, lifecycle and namespace projection.
- Storage Fabric route policy is not IBM device write policy.
- A Storage Fabric path/provider locator is never permanent guest-media identity.

## 2. The existing emulator already has the right identity seam

The current S/370 media/device code already preserves an important boundary:

- `IBM370CCKDMedia` exposes `mediaId` and `mediaDigest`.
- `IBM3330Device` checkpoints the media identity, not the image bytes.
- `IBM370MediaRegistry` resolves `mediaId:digest` back to a media object.

That should be retained and generalized rather than replaced.

The weak point is lower down: `IBM370CCKDMedia` currently accepts a host pathname and reads the complete CCKD file into `fileData`. That is neither bounded-memory nor naturally compatible with Storage Fabric's ranged/materialised storage model.

## 3. New core seam: random-access image source

Introduce a provider-neutral emulator-side byte source, with no Storage Fabric references in its contract.

Suggested contract:

```text
IBM370RandomAccessImage
    sizeBytes
    identity
    digest
    readAt(offset, length) -> binary bytes
    available
    close
```

Optional later extension for writable media:

```text
IBM370WritableImage
    readAt(offset, length)
    writeAt(offset, bytes)
    flush
    snapshotIdentity
```

Core implementations:

1. `IBM370LocalFileImage`
   - ordinary local file;
   - persistent file handle or bounded reads;
   - no whole-image collection.

2. `IBM370MemoryImage`
   - useful only for tests/small synthetic media.

`IBM370CCKDMedia` then parses CCKD structures from `readAt()` rather than from one in-memory `fileData` string.

This is valuable even without Storage Fabric.

## 4. Optional Storage Fabric adapter package

Put Storage Fabric knowledge in a separate file/package, for example:

```text
IBM370StorageFabricAdapter.cls
```

Only that adapter may `::requires` Storage Fabric classes.

Suggested responsibilities:

```text
IBM370StorageFabricMediaResolver
    resolve(storageRef, expectedDigest, accessMode)
      -> IBM370RandomAccessImage / IBM370MediaLease

IBM370StorageFabricRangeImage
    wraps StorageByteSource for bounded ranged reads

IBM370StorageFabricMaterialisedImage
    asks Storage Fabric to materialise an exact StorageRef
    into qualified local WORKSPACE, then wraps IBM370LocalFileImage
```

The emulator core must still run when this package is absent.

## 5. StorageRef is the permanent host-side identity

Configuration may begin with a convenient Storage Fabric namespace path, alias or provider locator, but attach must resolve it to a pinned object identity before the device becomes usable.

Persist/checkpoint:

```text
mediaId
mediaDigest
storageObjectId        optional compatibility metadata
overlayObjectId        optional writable-media metadata
```

Do not persist as authority:

```text
/srv/space/foo.350
/run/media/usb/foo.350
Google Drive file id alone
namespace alias path
current mount path
current materialisation path
```

Those are locations/views, not media identity.

On restore, the exact object/digest must be resolved again. A different object at the same namespace path is not an acceptable substitute.

## 6. Preferred first Storage Fabric mode: verified materialisation

For IPL and normal disk execution, the first implementation should prefer:

```text
StorageRef
   -> choose verified available location
   -> bounded/resumable materialisation to local WORKSPACE
   -> cryptographic verification
   -> IBM370LocalFileImage
   -> IBM370CCKDMedia
   -> IBM3330Device
```

Reasons:

- deterministic emulator semantics do not depend on remote request latency;
- CCKD random track access becomes inexpensive;
- Storage Fabric already owns COPY -> VERIFY -> COMMIT and bounded transfer;
- emulator device logic remains unaware of network/cloud/removable providers;
- restart can rematerialise the same pinned StorageRef elsewhere.

A direct ranged backend can be added later for read-mostly media where materialising the entire image is undesirable.

## 7. Direct ranged mode is viable, but secondary

Storage Fabric already has `StorageByteSource` with:

```text
sizeBytes
resumeIdentity
openAt(offset)
readChunk(maxBytes)
close
```

A thin `IBM370StorageFabricRangeImage` can implement `readAt(offset,n)` by opening at the requested offset, reading a bounded chunk, and closing/reusing the provider handle.

The CCKD parser then naturally fetches:

- device header;
- compressed header;
- L1 entry;
- L2 entry;
- compressed track body;

rather than loading the complete disk image.

Track/L1/L2 caches remain emulator caches. They must not become identity or durability authority.

## 8. Removable media mapping

Storage Fabric's removable-media model is a good match for emulated removable volumes because it separates stable volume identity from current mount path.

Host states map approximately as follows:

```text
Storage AVAILABLE   -> backing object can be resolved/materialised
Storage OFFLINE     -> media unavailable / intervention path
Storage UNKNOWN     -> fail closed until resolved
```

The exact IBM guest-visible result remains device-model-specific. The adapter must not emit invented sense bytes. For the first implementation, loss of backing media during active I/O should fail closed at the host boundary unless the device model already has a proven IBM intervention-required translation.

## 9. Writable CKD/DASD must use an emulator-owned overlay

Do not point a writable guest directly at a supposedly mutable StorageRef and do not treat Storage Fabric namespace `COPY_ON_WRITE` as CKD write semantics.

Preferred model:

```text
immutable base StorageRef
        +
emulator-owned CKD/CCKD delta or shadow overlay
        =
current writable guest volume
```

Guest CKD writes update the emulator overlay using IBM record/track semantics.

Storage Fabric may store/version the overlay object and later a consolidated image, but it does not interpret CKD records.

A checkpoint binds:

```text
base mediaId + base digest
overlay identity + overlay digest/generation
device mechanical state
active channel-program state
```

A committed volume snapshot becomes a new StorageRef rather than silently mutating the identity of the base object.

## 10. Snapshot correctness and "file in use"

Storage Fabric's filesystem generation snapshots are useful, but they do not by themselves create a guest-consistent DASD snapshot.

For writable emulated DASD, the emulator must own the quiesce barrier:

1. stop admission of new guest I/O to the target device;
2. complete or explicitly checkpoint in-flight channel/device operations;
3. flush the emulator overlay;
4. capture the exact overlay/base generation;
5. only then ask Storage Fabric to preserve/materialise/version the backing objects;
6. resume guest I/O.

This prevents the classic error of copying a host image while the emulated device is in the middle of changing it.

Storage Fabric can provide byte/file atomicity and versioning; the emulator provides guest-device consistency.

## 11. Tape, cards, punch, printer and spool devices

The same compatibility seam should be reusable beyond DASD.

### Tape

Storage Fabric maps naturally to tape-container objects because sequential streaming is already a first-class transfer model. The emulator still owns tape records, tape marks, density/model semantics, rewind, spacing and sense data.

### Card reader

A deck may be a pinned StorageRef. Attach resolves/materialises the exact deck; the reader consumes records under device semantics.

### Punch/printer

Output can be written to an emulator spool object first, then committed to Storage Fabric as a new object after the device/job boundary says the output is complete.

### Console

Console history can optionally be archived as Storage Fabric objects, but interactive console transport remains outside Storage Fabric.

## 12. Migration/placement benefit

This seam becomes particularly useful if the S/370 emulator itself is run as a migratable job.

The emulator checkpoint can say:

```text
CPU/channel/device state
+ exact StorageRefs/digests for mounted media
+ overlay refs/generations
```

A destination node can ask Storage Fabric to materialise the same media before resume. Storage Fabric publishes locality/capacity facts; Job-to-Node remains placement authority.

No checkpoint needs to embed a multi-gigabyte disk image.

## 13. Error/authority mapping

Keep three layers separate:

```text
Storage Fabric error
    -> adapter availability/materialisation result
        -> emulator host-media state
            -> IBM device status/sense only where architecturally defined
```

Examples:

- digest mismatch: never attach; fail closed before guest sees the unit;
- StorageRef unavailable before IPL: refuse IPL/start rather than invent a device condition;
- removable object goes offline between commands: mark host media unavailable, then use the device model's proven intervention/not-ready behavior;
- remote transient failure in direct-range mode: do not convert arbitrary HTTP/provider errors directly into IBM sense bytes.

## 14. Implementation sequence

### Phase A — core refactor, no Storage Fabric dependency

- add `IBM370RandomAccessImage`;
- add local-file implementation;
- convert CCKD parser to bounded `readAt()` access;
- retain path constructor as compatibility sugar if useful;
- prove byte-for-byte identical IPL and MVT frontier.

### Phase B — read-only Storage Fabric binding

- optional adapter package;
- StorageRef -> verified materialisation -> local random-access source;
- exact restore by object/digest;
- tests for namespace path moving while StorageRef remains stable.

### Phase C — direct range source

- wrap `StorageByteSource`/range providers;
- track-level cache;
- prove identical track/record results to local materialisation.

### Phase D — writable overlay

- base+overlay model;
- emulator-owned quiesce/flush boundary;
- version/commit overlay through Storage Fabric;
- crash/restart tests.

### Phase E — tape/card/spool adapters

- reuse object/source/sink seam;
- keep each IBM device model authoritative for record semantics.

## 15. Qualification gates

At minimum:

1. Existing local-file MVTRES IPL produces identical initial PSW and first frontier.
2. Same exact MVTRES bytes via Storage Fabric materialisation produce identical execution state.
3. Same StorageRef resolved from a different physical location produces identical media identity and guest execution.
4. Namespace alias retargeting after attach does not silently change mounted media.
5. Digest mismatch refuses attach/restore.
6. OFFLINE removable backing fails closed.
7. Direct ranged source and local materialised source return identical CCKD track/record content.
8. Checkpoint contains media references, not media bytes or transient provider paths.
9. Writable snapshot never captures a mid-CCW/mid-overlay mutation.
10. Storage Fabric package absent: emulator local-file mode still compiles and runs.

## 16. Bottom line

The correct integration point is below `IBM370CCKDMedia`, not inside `IBM3330Device` or the channel subsystem.

The device should see **IBM media**.
The media parser should see **bounded random-access bytes**.
The optional adapter should turn **StorageRef / provider-backed storage** into those bytes.

That preserves architectural purity while giving the emulator location-independent, verifiable, migratable media.
