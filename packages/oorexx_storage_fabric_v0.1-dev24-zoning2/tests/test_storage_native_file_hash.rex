/* Integration regression for REQ-00008837. Test bytes only, no remote route.
 * Native provider affinity must hold; no external hashing or whole-file read. */
numeric digits 30
parse arg file
installed=.CryptoForeignRuntimeInstaller~install
source=.StorageLocalFileByteSource~new(file)
identity=source~resumeIdentity
source~openAt(0)
h=.SHA256~new
pos=0
do forever
  chunk=source~readChunk(65536)
  if chunk~offset<>pos | chunk~size>65536 then raise syntax 88.900 array("bounded read contract failed")
  if chunk~size=0 & \chunk~eof then raise syntax 88.900 array("zero progress")
  h~update(chunk~data)
  pos+=chunk~size
  if chunk~eof then leave
end
source~close
if pos<>source~sizeBytes then raise syntax 88.900 array("size fence failed")
if .StorageLocalFileByteSource~new(file)~resumeIdentity\==identity then raise syntax 88.900 array("identity fence failed")
if h~streamProviderId\=="foreign.openssl.crypto" then raise syntax 88.900 array("native streaming provider not used")
say pos h~digest
h~close
installed["target"]~close
::requires "StorageStreaming.cls"
::requires "CryptoForeignRuntimeProvider.cls"
