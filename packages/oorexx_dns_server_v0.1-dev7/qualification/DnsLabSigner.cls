/* Ephemeral key capability, only one in this test process. */
::class DnsLabSigner public
::method init
  expose key
  key=DnsLabSignerNew()
  if key==.nil then raise syntax 88.900 array("Lab key generation failed")
::method publicKey
  expose key
  return key
::method signP256
  use strict arg material
  return DnsLabSignerSign(material)
::method close
  return DnsLabSignerClose()
::requires "dns_lab_signer" LIBRARY
