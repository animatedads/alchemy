/* Fail rather than silently fall back when the declared native provider is unavailable. */
parse arg test
installed = .CryptoForeignRuntimeInstaller~install
say "Crypto v0.8.5 / Foreign Runtime v0.22.6 provider installed"
r = .Routine~newFile(test)
r~call
exit 0
::requires "CryptoForeignRuntimeProvider.cls"
