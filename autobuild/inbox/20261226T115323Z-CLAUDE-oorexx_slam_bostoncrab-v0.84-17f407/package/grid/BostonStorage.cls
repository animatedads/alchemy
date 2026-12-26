/* BostonStorage.cls - Boston Crab's job reads its inputs through the       */
/* Storage Fabric (v0.52). Architecture: Tom Dyer. Code: Claude (Opus 5.5). */
/*                                                                          */
/* Estate parts used, all from oorexx_storage_fabric_v0.1-dev23-precision2: */
/*   StorageRef, StoragePinnedRef, StorageRefSet    what a job is handed    */
/*   StorageJobBinding, StorageMaterialisationAuthority,                    */
/*   StorageMaterialisationLease                    binding on the MI node  */
/*   StoragePeerService, StoragePeerExportRegistry, StoragePeerExport,      */
/*   StoragePeerLocalFileSourceFactory              the store that serves   */
/*   StoragePeerClient, StoragePeerMaterialiser     bounded READ, staging,  */
/*                                                  SHA-256 before publish  */
/*   StorageTransferVerifier                        the verifier seam       */
/* Written here, because the estate has none: a materialisation authority  */
/* over the peer protocol (Storage Fabric has only the abstract class, its  */
/* example and its tests' fakes), a store that publishes Boston's files,    */
/* and a verifier on oorexx_crypto, so that verification runs on Foreign    */
/* Runtime (Tom Dyer's rule) rather than on the sha256sum command that     */
/* Storage Fabric's StoragePosixSha256Verifier runs for its qualification.  */
/*                                                                          */
/* Identity is objectId plus SHA-256. A store finds its own files and       */
/* hashes them itself; a job carries refs, never paths. A ref the store    */
/* does not hold (the file changed since the job was made) is refused, and  */
/* bytes that do not hash to the pin (the file changed after the store      */
/* published it) are never published into the job's folder.                */

/* SHA-256 of a file, streamed, on crypto's provider (Foreign Runtime's     */
/* OpenSSL when installed, crypto's ooRexx otherwise: same digests).        */
::class BostonSha256Verifier subclass StorageTransferVerifier public
::method module_version class
  return "0.52"
::method module_lastChanged class
  return "2026-12-10"
::method module_version
  return "0.52"
::method module_lastChanged
  return "2026-12-10"
::method init
  call bostonFastCrypto
/* who did the last digest: foreign.openssl.crypto, or native ooRexx */
::method provider
  return bostonCryptoProvider()
/* lower-case hex, or '' if the file cannot be read */
::method digestFile
  use strict arg path
  s = .Stream~new(path~string)
  if s~open('read') \= 'READY:' then return ''
  h = .SHA256~new
  do while s~chars > 0
    h~update(s~charIn(, 65536))
  end
  s~close
  return h~digest~lower
/* the StorageTransferVerifier contract: "sha256:hex" when source and sink agree */
::method verify
  use strict arg source, sink, transfer
  a = self~digestFile(source~verificationPath)
  if a == '' then return ''
  if self~digestFile(sink~verificationPath) \== a then return ''
  return 'sha256:'a

/* The store: a Storage peer node that serves Boston's inputs. It publishes */
/* the compiled vocabulary and the stories under its root, each under an    */
/* object id and the digest it works out itself.                           */
::class BostonStore public
::method module_version class
  return "0.52"
::method module_lastChanged class
  return "2026-12-10"
::method module_version
  return "0.52"
::method module_lastChanged
  return "2026-12-10"
::attribute nodeId get
::attribute root get
::attribute service get
::attribute verifier get
::method init
  expose nodeId root service verifier refs
  use strict arg nodeId, root, verifier = (.BostonSha256Verifier~new)
  if root~right(1) == '/' then root = root~left(root~length - 1)
  service = .StoragePeerService~new(nodeId, .StoragePeerExportRegistry~new, 1048576)
  refs = .Directory~new
/* the vocabulary files and the name each has in a reader's folder */
::method vocabulary class
  d = .Directory~new
  d['concepts'] = 'concepts.words'
  d['lexicon'] = 'lexicon.words'
  d['rules'] = 'rules.words'
  d['synsetMap'] = 'wordnet/wn_map.words'
  d['iliMap'] = 'wordnet/wn_ili.words'
  return d
/* the order roles are written and bound in */
::method vocabularyRoles class
  return .Array~of('concepts', 'lexicon', 'rules', 'synsetMap', 'iliMap')
/* a role's file name in a reader's folder: what reader.cls opens */
::method localName class
  use strict arg role
  select
    when role == 'story' then return 'story.txt'
    when role == 'cast' then return 'cast.words'
    otherwise nop
  end
  f = self~vocabulary[role]
  if f == .nil then raise syntax 88.900 array('BostonStore: no role' role)
  return f~substr(f~lastPos('/') + 1)
::method objectId class
  use strict arg kind, story = '', role = ''
  if kind == 'vocabulary' then return 'boston-crab/vocabulary/'role
  return 'boston-crab/story/'story'/'role
/* publish the vocabulary; it must have been compiled (compile.rex) */
::method publishVocabulary
  expose root
  v = self~class~vocabulary
  do role over self~class~vocabularyRoles
    self~publishFile(self~class~objectId('vocabulary', , role), root'/'v[role], .true)
  end
  return self
/* publish a story: dir is its folder under the root, '.' for the root's   */
/* own story; name is the story's name in the job ('root' for '.')         */
::method publishStory
  expose root
  use strict arg dir, name
  base = root
  if dir \== '.' then base = root'/'dir
  self~publishFile(self~class~objectId('story', name, 'story'), base'/story.txt', .true)
  self~publishFile(self~class~objectId('story', name, 'cast'), base'/cast.words', .false)
  return self
::method publishFile private
  expose service verifier refs
  use strict arg objectId, path, needed
  if \SysFileExists(path) then do
    if needed then raise syntax 88.900 array('BostonStore: no file' path)
    return
  end
  digest = verifier~digestFile(path)
  if digest == '' then raise syntax 88.900 array('BostonStore: cannot read' path)
  ref = .StorageRef~new(objectId, 'sha256:'digest)
  size = .Stream~new(path)~query('size')
  service~registry~publish(.StoragePeerExport~new(ref, size, .StoragePeerLocalFileSourceFactory~new(path)))
  refs[objectId] = ref
/* the ref published under an object id, or .nil */
::method ref
  expose refs
  use strict arg objectId
  return refs[objectId]

/* How a job reaches a store: a StoragePeer transport (request(node, req)). */
/* Until the grid's Storage service exists (the emulator: "reached by       */
/* service"), the default is Storage Fabric's in-process transport bound to */
/* a store over the package root on REXX_PATH: this process is then its own */
/* data host. A host with a real carrier (StoragePeerQueueRexx...) or a     */
/* test sets .BostonFabric~transport before the job runs.                  */
::class BostonFabric public
::method module_version class
  return "0.52"
::method module_lastChanged class
  return "2026-12-10"
::method module_version
  return "0.52"
::method module_lastChanged
  return "2026-12-10"
::attribute transport class
::attribute nodeId class
::method activate class
  self~transport = .nil
  self~nodeId = 'boston-mi'
/* the transport, making the in-process store on first use when none is set */
::method reach class
  use strict arg storeNode
  if self~transport \== .nil then return self~transport
  root = .Reader~home
  if root == '' then raise syntax 88.900 array('BostonFabric: no transport and no compiled vocabulary on REXX_PATH')
  store = .BostonStore~new(storeNode, root)~publishVocabulary
  do d over .BostonFabric~storyFolders(root)
    nm = d
    if d == '.' then nm = 'root'
    store~publishStory(d, nm)
  end
  self~transport = .StoragePeerInProcessTransport~new~bind(storeNode, store~service)
  return self~transport
/* the folders under root that hold a story.txt, '.' for root's own */
::method storyFolders class
  use strict arg root
  out = .Array~new
  if SysFileExists(root'/story.txt') then out~append('.')
  call SysFileTree root'/*', 'd.', 'DO'
  names = .Array~new
  do i = 1 to d.0
    if SysFileExists(d.i'/story.txt') then names~append(d.i~substr(d.i~lastPos('/') + 1))
  end
  do n over names~sort
    out~append(n)
  end
  return out

/* A materialisation authority over Storage Fabric's peer protocol. Each   */
/* binding gets one folder in the workspace; each role's lease is the      */
/* role's file in it, under the name the reader opens. Bytes come by       */
/* bounded peer READs into a staging file and are published only when     */
/* their SHA-256 equals the pin (StoragePeerMaterialiser).                 */
::class BostonFabricAuthority subclass StorageMaterialisationAuthority public
::method module_version class
  return "0.52"
::method module_lastChanged class
  return "2026-12-10"
::method module_version
  return "0.52"
::method module_lastChanged
  return "2026-12-10"
::attribute workspace get
::attribute evidence get
::method init
  expose client storeNode workspace verifier evidence
  use strict arg client, storeNode, workspace = '', verifier = (.BostonSha256Verifier~new)
  if workspace == '' then do
    workspace = SysTempFileName('/tmp/boston-fabric-?????')
    if SysMkDir(workspace) \= 0 then raise syntax 88.900 array('BostonFabricAuthority: cannot make' workspace)
  end
  evidence = .Array~new
/* the folder a binding's leases live in */
::method folder
  expose workspace
  use strict arg jobId
  return workspace'/'jobId~changeStr('/', '_')~changeStr(':', '_')
::method materialisePinned
  expose client storeNode verifier evidence
  use strict arg pin, node, access, leaseId
  if access~upper \== 'READ_ONLY' then raise syntax 88.900 array('BostonFabricAuthority: inputs are read only')
  parse var leaseId jobId ':' role
  dir = self~folder(jobId)
  if \SysIsFileDirectory(dir) then call SysMkDir dir
  target = dir'/'.BostonStore~localName(role)
  code = ''
  signal on syntax name refused
  mr = .StoragePeerMaterialiser~new(262144, verifier)~materialise(client, storeNode, pin~ref, target)
  signal off syntax
  if \mr~ok then code = mr~code
  else if 'sha256:'mr~digest \== pin~digest then code = 'PIN_MISMATCH'
  if code \== '' then signal refusedCode
  evidence~append(leaseId mr~code mr~bytes 'bytes from' storeNode', verified by' verifier~provider)
  return .StorageMaterialisationLease~new(leaseId, pin, node, target, 'sha256:'mr~digest, 'READ_ONLY', 'storage-peer:'storeNode)
refused:
  signal off syntax
  code = 'NOT_SERVED'
  m = condition('O')~message
  if m \== .nil then code = code '('m')'
refusedCode:
  raise syntax 88.900 array('Storage Fabric refused' pin~ref~objectId':' code)
/* release a binding and remove its folder */
::method discard
  use strict arg binding
  binding~release
  dir = self~folder(binding~jobId)
  do role over binding~inputSet~roles
    call SysFileDelete dir'/'.BostonStore~localName(role)
  end
  call SysRmDir dir
/* remove the workspace (empty once every binding is discarded) */
::method close
  expose workspace
  call SysRmDir workspace

::requires 'reader.cls'
::requires 'boston_crypto.cls'
::requires 'StoragePeer.cls'
::requires 'StorageBinding.cls'
