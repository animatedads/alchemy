/* Fixture-only trusted commissioning. Actual StorageZoneBook; no claim of
 * physical geography or LDAP/production authorization. */
::routine witnessBook public
  use strict arg ref
  book=.StorageZoneBook~new
  book~putPolicy(.StorageZonePolicy~new(ref~objectId,ref~digest,'GB','fixture-authority'))
  expiry=.DateTime~new~ticks+3600
  do pair over .array~of('ED209F GB','ED209A GB','ED209B GB','ED209M US','STOCKHOLM SE','MIJOB GB','USPROBE US')
    parse var pair node country
    do prefix over .array~of('NODE:','PROVIDER:','ROUTE:')
      book~putEndpoint(.StorageZoneEndpoint~new(prefix||node,country,'fixture-attestation',expiry))
    end
  end
  book~putEndpoint(.StorageZoneEndpoint~new('ROUTE:MIXED','GB US','fixture-transit',expiry))
  return book
::routine witnessRef public
  use strict arg digest
  return .StorageRef~new('fixture:sovereign-object','sha256:'||digest)
::routine witnessNative public
  broker=.RuntimeImplementationBroker~new
  installation=.CryptoForeignRuntimeInstaller~install(,broker)
  ignore=.CryptoHash~hashString('native provider probe','SHA512')
  if broker~lastEvidence==.nil then raise syntax 88.900 array('NATIVE_PROVIDER_MISSING')
  if broker~lastEvidence~providerId\=='foreign.openssl.crypto' then raise syntax 88.900 array('NATIVE_PROVIDER_REQUIRED')
  return installation
::routine witnessService public
  use strict arg node,path,ref,book,size
  source=.StorageLocalFileByteSource~new(path); source~openAt(0)
  h=.SHA256~new
  do forever
    chunk=source~readChunk(4096); h~update(chunk~data)
    if chunk~eof then leave
  end
  source~close
  if h~streamProviderId\=='foreign.openssl.crypto' then raise syntax 88.900 array('NATIVE_VERIFY_REQUIRED')
  if 'sha256:'||h~digest\==ref~digest then raise syntax 88.900 array('REPLICA_DIGEST_MISMATCH')
  h~close
  if source~sizeBytes<>size then raise syntax 88.900 array('REPLICA_SIZE_MISMATCH')
  reg=.StoragePeerExportRegistry~new
  reg~publish(.StoragePeerExport~new(ref,size,.StoragePeerLocalFileSourceFactory~new(path),,'AVAILABLE',.array~of('PROVIDER:'||node,'NODE:'||node)))
  routes=.table~new; routes['MIJOB']=.array~of('ROUTE:'||node); routes['USPROBE']=.array~of('ROUTE:'||node)
  return .StoragePeerService~new(node,reg,4096,book,routes)
::requires 'StoragePeer.cls'
::requires 'CryptoForeignRuntimeProvider.cls'
::requires 'RuntimeImplementationReference.cls'
