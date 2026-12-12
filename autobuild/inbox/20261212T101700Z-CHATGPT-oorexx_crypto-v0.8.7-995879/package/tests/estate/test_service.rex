broker = .RuntimeImplementationBroker~new
installed = .CryptoForeignRuntimeInstaller~install(,broker)
s = .CryptoVectorService~new
if s~handle('vector',.nil)\=='VECTOR_OK 1' then exit 1
saved = s~state
r = .CryptoVectorService~new
r~state = saved
if r~handle('vector',.nil)\=='VECTOR_OK 2' then exit 1
say 'PASS estate service contract and restored state'
exit 0
::requires 'CryptoForeignRuntimeProvider.cls'
::requires 'CryptoVectorService.cls'
