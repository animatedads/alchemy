/* EstateMaterial.cls - the material a unit reads and writes, kept as Storage
 * Fabric objects.
 *
 * Every object is content-addressed: its StorageRef objectId is
 * "sha256:<digest>". Its one location is a file in this machine's object
 * folder (provider "estate.local"), recorded as verified only after
 * the streamed SHA-256 has agreed with the name.
 *
 * Digests are taken by EstateCrypto~sha256File: Storage Fabric's
 * StorageLocalFileByteSource in 64 KiB windows into Crypto's streaming
 * SHA-256 (OpenSSL through Foreign Runtime), in bounded memory.
 * lock, because the decider, the MIs and their unit processes all share it
 * on one machine.
 *
 * Applications never see a path: they get EstateMaterialRef values and read
 * through EstateUnitContext~open (EstateApp.cls). Paths stay inside the
 * framework.
 *
 * Between machines, material moves by Storage Fabric peer transfer
 * (stage 3b); this stage serves one machine's nodes.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
::class EstateMaterialStore public
::attribute root get

::constant PROVIDER "estate.local"

::method init
  expose root objects catalogueFile lockDir
  use strict arg config
  root = .EstateFiles~join(config~stateDir, "material")
  objects = root || "/objects"
  catalogueFile = root || "/catalogue.tsv"
  lockDir = root || "/catalogue.lock"
  r = .EstateCommand~run("mkdir -p" .EstateCommand~quote(objects) .EstateCommand~quote(root || "/staging"))
  if \r["ok"] then raise syntax 88.900 array("cannot prepare the material store" root)

::method stagingDir
  expose root
  return root || "/staging"

/* the digest of a file, streamed (bounded memory), or "" if it is absent */
::method digestOf class
  use strict arg path
  if \.EstateFiles~exists(path) then return ""
  return .EstateCrypto~sha256File(path)

::method objectPath private
  expose objects
  use strict arg digest
  return objects || "/" || digest~left(2) || "/" || digest

/* Copy a file into the store. Answers an EstateMaterialRef. The same bytes
   put twice are one object. */
::method put
  expose objects
  use strict arg path, displayName = "", mediaType = "application/octet-stream", zonePolicyRef = ""
  digest = .EstateMaterialStore~digestOf(path)
  if digest == "" then raise syntax 88.900 array("cannot read" path "to hash it")
  return self~adopt(path, digest, displayName, mediaType, zonePolicyRef, .false)

/* Move a staged file the framework itself wrote (a unit's output) into the
   store; the staged copy is gone afterwards */
::method adoptStaged
  use strict arg path, displayName = "", mediaType = "application/octet-stream", zonePolicyRef = ""
  digest = .EstateMaterialStore~digestOf(path)
  if digest == "" then raise syntax 88.900 array("cannot read staged output" path)
  return self~adopt(path, digest, displayName, mediaType, zonePolicyRef, .true)

::method adopt private
  use strict arg path, digest, displayName, mediaType, zonePolicyRef, move
  dest = self~objectPath(digest)
  if \.EstateFiles~exists(dest) then do
    tmp = dest || ".part-" || SysQueryProcess("PID")
    verb = "cp -f"
    if move then verb = "mv -f"
    r = .EstateCommand~run("mkdir -p" .EstateCommand~quote(filespec("location", dest)) "&&" verb .EstateCommand~quote(path) .EstateCommand~quote(tmp))
    if \r["ok"] then raise syntax 88.900 array("cannot copy" path "into the store")
    if .EstateMaterialStore~digestOf(tmp) \== digest then do
      ignore = .EstateCommand~run("rm -f" .EstateCommand~quote(tmp))
      raise syntax 88.900 array("the copy of" path "does not match its digest")
    end
    r = .EstateCommand~run("chmod 444" .EstateCommand~quote(tmp) "&& mv -f" .EstateCommand~quote(tmp) .EstateCommand~quote(dest))
    if \r["ok"] then raise syntax 88.900 array("cannot place" dest)
  end
  else if move then ignore = .EstateCommand~run("rm -f" .EstateCommand~quote(path))
  size = stream(dest, "c", "query size")
  ref = .StorageRef~new("sha256:" || digest, digest)
  object = .StorageObject~new(ref, displayName, size, mediaType)
  location = .StorageLocation~new(self~PROVIDER, dest, "estate", "AVAILABLE", date("S") time("L"), .true, "sha256:" || digest, "SAFE", "STABLE", "")
  ignore = object~addLocation(location)
  if zonePolicyRef \== "" then ignore = object~setEA(.StorageEA~new("estate", "zonePolicy", zonePolicyRef))
  self~record(object)
  return .EstateMaterialRef~new(ref~objectId, digest, size, zonePolicyRef)

/* load, add, save, under the catalogue lock */
::method record private
  expose catalogueFile lockDir
  use strict arg object
  self~lock
  signal on syntax name failed
  catalogue = .StorageCatalogue~new
  ignore = catalogue~load(catalogueFile)
  if catalogue~get(object~ref~objectId) == .nil then do
    ignore = catalogue~put(object)
    ignore = catalogue~save(catalogueFile || ".new")
    ignore = .EstateCommand~run("mv -f" .EstateCommand~quote(catalogueFile || ".new") .EstateCommand~quote(catalogueFile))
  end
  self~unlock
  return
failed:
  self~unlock
  raise propagate

::method lock private
  expose lockDir
  numeric digits 20
  limit = time("T") + 60
  do forever
    if .EstateCommand~run("mkdir" .EstateCommand~quote(lockDir))["ok"] then return
    if time("T") > limit then raise syntax 88.900 array("the material catalogue lock" lockDir "has been held for a minute")
    call SysSleep 0.05
  end

::method unlock private
  expose lockDir
  ignore = .EstateCommand~run("rmdir" .EstateCommand~quote(lockDir))

/* the catalogue's record of an object, or .nil */
::method object
  expose catalogueFile
  use strict arg objectId
  catalogue = .StorageCatalogue~new
  ignore = catalogue~load(catalogueFile)
  return catalogue~get(objectId)

/* an EstateMaterialRef for an object already in the store, or .nil */
::method describe
  use strict arg objectId
  o = self~object(objectId)
  if o == .nil then return .nil
  zone = o~eaValue("estate.zonePolicy", "")
  return .EstateMaterialRef~new(o~ref~objectId, o~ref~digest, o~sizeBytes, zone)

/* framework only: the verified local file of an object */
::method localPath
  use strict arg ref
  o = self~object(ref~objectId)
  if o == .nil then raise syntax 88.900 array("material" ref~objectId "is not in this machine's store")
  do l over o~availableLocations
    if l~providerId == self~PROVIDER then do
      if \l~verified then iterate
      if \.EstateFiles~exists(l~locator) then iterate
      if stream(l~locator, "c", "query size") \= o~sizeBytes then raise syntax 88.900 array("material" ref~objectId "has the wrong size on disk")
      return l~locator
    end
  end
  raise syntax 88.900 array("material" ref~objectId "has no verified local copy")

/* ------------------------------------------------------------------ */
/* What an application holds instead of a path                          */
/* ------------------------------------------------------------------ */
::class EstateMaterialRef public
::attribute objectId get
::attribute sha256 get
::attribute sizeBytes get
::attribute zonePolicyRef get

::method init
  expose objectId sha256 sizeBytes zonePolicyRef
  use strict arg objectId, sha256, sizeBytes, zonePolicyRef = ""
  objectId = "" || objectId
  sha256 = "" || sha256
  sizeBytes = "" || sizeBytes
  zonePolicyRef = "" || zonePolicyRef
  if objectId == "" then raise syntax 88.900 array("a material reference needs an objectId")
  if sha256~length \= 64 then raise syntax 88.900 array("a material reference needs a 64-digit sha256:" objectId)
  if \datatype(sizeBytes, "W") then raise syntax 88.900 array("a material reference needs a whole size:" objectId)

::method toTable
  expose objectId sha256 sizeBytes zonePolicyRef
  t = .table~new
  t["objectId"] = objectId
  t["sha256"] = sha256
  t["sizeBytes"] = sizeBytes
  t["zonePolicyRef"] = zonePolicyRef
  return t

::method fromTable class
  use strict arg t
  return self~new(t["objectId"], t["sha256"], t["sizeBytes"], zoneOf(t))

::method string
  expose objectId
  return objectId

::routine zoneOf
  use arg t
  if t~hasIndex("zonePolicyRef") then return t["zonePolicyRef"]
  return ""

::requires "EstateKit.cls"
::requires "StorageFabric.cls"
::requires "StorageStreaming.cls"
::requires "EstateCrypto.cls"
