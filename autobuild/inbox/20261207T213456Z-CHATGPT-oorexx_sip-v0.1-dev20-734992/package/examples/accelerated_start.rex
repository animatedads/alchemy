/* Trusted startup only; target paths must be operator supplied, never wire data.
 * Usage: SIP_CRYPTO_BACKEND=crypto rexx accelerated_start.rex target.rex args...
 */
parse arg targetFile arguments
mode=value("SIP_CRYPTO_BACKEND",,"ENVIRONMENT")
if mode == "" | mode == "native" then nop
else provider=.SipCryptoAccelerator~install(mode)
if targetFile == "" then raise syntax 88.900 array("Trusted SIP entry point required")
entry=.Routine~newFile(targetFile)
if arguments == "" then rc=entry~call
else rc=entry~call(arguments)
exit rc
::requires "sip_crypto.cls"
