/* Regression for REQ-00008315. Both ooRexx preflights and the OS loader must
 * agree, even when the caller is not in the Crypto package directory. */
direct = .CryptoForeignRuntimeInstaller~defaultDirectBridge
compat = .CryptoForeignRuntimeInstaller~defaultCompatBridge
call check .CryptoForeignRuntimeInstaller~defaultBridge == direct, "default alias"
do bridge over .array~of(direct,compat)
  file = .File~new(bridge)
  call check file~exists, "File~exists:" bridge
  call check stream(bridge,"c","query exists") \== "", "stream QUERY EXISTS:" bridge
  call check file~absolutePath == bridge, "normalized absolute path"
  call check file~parentFile~name == "native", "native directory"
  call check pos(.File~separator||".."||.File~separator,bridge) == 0, "no parent traversal"
  call check pos(.File~separator||.File~separator,bridge) == 0 | left(bridge,2) == "\\", "no doubled separators (allow UNC prefix)"
end
/* Change working directory away from crypto; returned source-derived
 * location and installation result must remain identical. */
original = directory()
other = .File~new(direct)~parentFile~parentFile~parentFile~absolutePath
call directory other
call check .CryptoForeignRuntimeInstaller~defaultDirectBridge == direct, "location independent of cwd"
call check .CryptoForeignRuntimeInstaller~defaultCompatBridge == compat, "compat independent of cwd"
compatLibrary = .foreign~load(compat)
call check compatLibrary \== .nil, "compat bridge opens through Foreign Runtime"
compatLibrary~close
installed = .CryptoForeignRuntimeInstaller~install
broker = installed["broker"]
call check .SHA256~new("abc")~digest == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "default direct SHA"
call check broker~lastEvidence~outcomeCode == "COMPLETED" & broker~lastEvidence~providerId == "foreign.openssl.crypto", "direct provider evidence"
call check .SipHash128~new("fixture","000102030405060708090a0b0c0d0e0f")~mac("00"x) == "da87c1d86b99af44347659119b22fc45", "default SipHash"
call check broker~lastEvidence~outcomeCode == "COMPLETED" & broker~lastEvidence~providerId == "foreign.openssl.crypto", "SipHash provider evidence"
installed["target"]~close
.RuntimeImplementationSwitch~reset
.CryptoLibraryBuild~referenceSwitch = .nil
call directory original
say "PASS default Direct and Compat bridge path regression"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL" label)
  say "PASS" label
  return
::requires "CryptoForeignRuntimeProvider.cls"
