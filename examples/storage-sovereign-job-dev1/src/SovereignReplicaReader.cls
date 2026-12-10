/* Trusted host consumer of actual Storage peer/zone APIs. Retry only
 * immutable READ at same offset. No new placement policy or wire protocol.
 * Read-only example: no durable write ownership or quorum claim. */
::class SovereignReplicaReader public
::method init
  expose book ref client execution locations paths object failed observer
  use strict arg book, object, client, execution, paths, observer
  ref=object~ref; locations=object~locations~copy; failed=.table~new
::method next
  expose book ref client execution locations paths object failed observer
  use strict arg offset,want
  numeric digits 30
  if \book~check(ref,.array~of('NODE:'||execution))~allowed then return .nil
  do loc over locations
    node=loc~nodeId
    if failed~hasIndex(node) then iterate
    if \loc~countsAsDurable then iterate
    path=paths[node]
    if path==.nil then iterate
    if \book~checkLocation(ref,loc)~allowed then do; observer~denied(node); iterate; end
    route=.array~of('NODE:'||execution,'NODE:'||node,'PROVIDER:'||loc~providerId)
    do hop over path; route~append(hop); end
    if \book~check(ref,route)~allowed then do; observer~denied(node); iterate; end
    response=client~read(node,ref,offset,want)
    if response==.nil then do; failed[node]=.true; observer~unavailable(node,offset); iterate; end
    if response['status']\=='OK' then do; observer~refused(node,response['code']); return .nil; end
    if \book~check(ref,route)~allowed then return .nil
    p=response['payload']; if p==.nil then raise syntax 88.900 array('STORAGE_REPLY_MISSING')
    returned=.StoragePeerCodec~refFromDirectory(p['ref'])
    if returned==.nil then raise syntax 88.900 array('STORAGE_REF_MISSING')
    if returned~objectId\==ref~objectId | returned~digest\==ref~digest then raise syntax 88.900 array('STORAGE_REF_MISMATCH')
    if p['offset']<>offset | p['size_bytes']<>object~sizeBytes then raise syntax 88.900 array('STORAGE_RANGE_MISMATCH')
    if length(p['data_hex'])<>want*2 then raise syntax 88.900 array('STORAGE_RANGE_LENGTH')
    data=x2c(p['data_hex']); observer~accepted(node,offset,length(data))
    return .StorageByteChunk~new(offset,data,offset+length(data)=object~sizeBytes)
  end
  return .nil
::requires 'StoragePeer.cls'
