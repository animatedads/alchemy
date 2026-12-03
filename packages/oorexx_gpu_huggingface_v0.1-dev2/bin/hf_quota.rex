/* Read-only account meter. Token must be supplied by operator/secret broker,
   not literal source or command argument contents. No GPU invocation. */
use strict arg configPath
signal on syntax name failed
s=.stream~new(configPath)
if s~open("READ")\=="READY:" then raise syntax 88.900 array("Configuration unavailable")
if s~chars>16384 then raise syntax 88.900 array("Configuration too large")
conf=.json~fromJSON(s~charIn(1,s~chars)); s~close
if \conf~isA(.directory) then raise syntax 88.900 array("Configuration object required")
tokenFile=conf["token_file"]; bridgeDirectory=conf["bridge_directory"]; caFile=conf["ca_file"]
cfg=.ApiHttpTransportConfig~new
cfg~bridgeDirectory=bridgeDirectory; cfg~caFile=caFile
cfg~followRedirects=.false; cfg~verifyPeer=.true
cfg~maxBodyBytes=16384; cfg~readTimeout=20; cfg~writeTimeout=20
transport=.ApiHttpsTransport~new(cfg)
client=.ApiClient~new(transport)
cred=.HFTokenCredential~new(tokenFile)
meter=.HFZeroGpuQuotaReader~new(client,cred)
q=meter~observe
transport~close
say .json~toJSON(q)
if q["STATUS"]\=="OK" then exit 1
exit 0
failed:
say "QUOTA_UNAVAILABLE"
exit 1
::requires "HuggingFaceSpaceJob.cls"
::requires "HFZeroGpuQuota.cls"
