parse arg blocks
if \datatype(blocks,"W") | blocks<2 then raise syntax 88.900 array("block count required")
installed=.CryptoForeignRuntimeInstaller~install
block=copies('00610062ff00010203'x,7281)||'fe0102ff000102'x
h=.SHA256~new
do i=1 to blocks
  h~update(block)
end
if h~streamProviderId \== "foreign.openssl.crypto" then raise syntax 88.900 array("stream did not use native Foreign Runtime provider")
say h~digest
h~close
installed["target"]~close
::requires "CryptoForeignRuntimeProvider.cls"
