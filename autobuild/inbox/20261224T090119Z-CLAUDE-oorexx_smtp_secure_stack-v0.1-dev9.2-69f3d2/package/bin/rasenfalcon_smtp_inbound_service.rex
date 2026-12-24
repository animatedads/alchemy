/* Rasen Falcon owned inbound SMTP service.
 * Port 25: Internet/MX receive for configured local domains -> durable Storage Fabric object + INBOX / INBOX-UNSIGNED.
 * dev9, only when RF_SMTP_SUBMIT_PORT is set: submission (587) by our own people and the outbound workers, in this one
 * process because the store has one writer.  See src/SmtpSubmission.cls.  Port 25 stays receive-only.
 *   RF_SMTP_SUBMIT_PORT            587
 *   RF_SMTP_SENDERS_FILE           who may send: lines ADDRESS GLOBAL
 *   RF_SMTP_USERS_FILE             optional: the users file of the IMAP service, for logging in with a password
 *   RF_SMTP_HELO                   this server's public name; its PTR record must say the same (default: the banner)
 *   RF_SMTP_PUBLIC_CA_FILE         the public CA bundle, for the certificates of other mail servers
 *   RF_SMTP_DKIM_SELECTOR RF_SMTP_DKIM_KEY_FILE   for the first local domain
 *   RF_SMTP_NODE RF_SMTP_COUNTRY   this node and its country (GB); optional RF_SMTP_PROVIDER
 *   RF_SMTP_SUBMIT_HOURLY          receivers a person may write to in one hour (200); RF_SMTP_OUTBOUND_WORKERS (4)
 *   RF_SMTP_CONF                   optional: a file of NAME=VALUE lines for names not in the environment
 * Exit 78: configuration; 75: the senders file changed, start again; 70: a fault.
 */
signal on syntax name fatalSyntax
.local~smtpConf=.directory~new
conf=value('RF_SMTP_CONF',,'ENVIRONMENT')
if conf\=='' then do
  if stream(conf,'c','query exists')=='' then call fail 'no file' conf
  do line over .stream~new(conf)~~open('read shared')~makeArray
    if line~strip=='' | line~strip~left(1)=='#' then iterate
    parse var line name '=' text; .smtpConf[name~strip~upper]=text~strip
  end
end

host = requiredEnv('RF_SMTP_HOST')
portText = requiredEnv('RF_SMTP_PORT')
if \portText~datatype('W') then call fail 'RF_SMTP_PORT must be a whole number'
port = portText + 0
if port < 1 | port > 65535 then call fail 'RF_SMTP_PORT out of range'
localDomains = splitList(requiredEnv('RF_SMTP_LOCAL_DOMAINS'))
if localDomains~items = 0 then call fail 'RF_SMTP_LOCAL_DOMAINS contains no domains'
storeRoot = requiredEnv('RF_SMTP_STORE_ROOT')
cataloguePath = requiredEnv('RF_SMTP_CATALOGUE_PATH')
certFile = requiredEnv('RF_SMTP_CERT_FILE')
keyFile = requiredEnv('RF_SMTP_KEY_FILE')
bridgeDir = requiredEnv('RF_SMTP_BRIDGE_DIR')
readyFile = requiredEnv('RF_SMTP_READY_FILE')
banner = env('RF_SMTP_BANNER'); if banner = '' then banner = 'mail.rasenfalcon.com'
trustFile = requiredEnv('RF_SMTP_SMIME_CA_FILE')
/* dev8: the mailboxes there are.  ADDRESS, or ALIAS=ADDRESS.  Mail for any other address is refused at RCPT. */
mailboxes = .table~new
do item over splitList(requiredEnv('RF_SMTP_MAILBOXES'))
  parse value item~lower with alias '=' address
  if address = '' then address = alias
  if .SmtpMailAddress~mailbox(alias) == .nil | .SmtpMailAddress~mailbox(address) == .nil then call fail 'RF_SMTP_MAILBOXES: bad address' item
  mailboxes[alias] = address
end
do address over mailboxes~allItems
  if mailboxes[address] \== address then call fail 'RF_SMTP_MAILBOXES: an alias names no mailbox:' address
end
do domain over localDomains
  if \mailboxes~hasIndex('postmaster@'domain~lower) then call fail 'RF_SMTP_MAILBOXES has no postmaster@'domain~lower '(an alias will do)'
end

catalogue = .StorageCatalogue~new
if \.StorageFabricSmtpStore~new(storeRoot,catalogue,'rasenfalcon-smtp','smtp-mail',cataloguePath)~repair then call fail 'the journals of' storeRoot 'cannot be repaired'
catalogue~load(cataloguePath)
zoneGate=.nil; submit=.nil
if env('RF_SMTP_SUBMIT_PORT')\=='' then do
  signal on syntax name badSubmission
  submit=submissionSettings()
  zoneGate=.SmtpSubmissionService~zoneGateFor(submit)
  signal on syntax name fatalSyntax
end
store = .StorageFabricSmtpStore~new(storeRoot,catalogue,'rasenfalcon-smtp','smtp-mail',cataloguePath,zoneGate)
delivery = .StorageFabricSmtpDeliveryProvider~new(store,localDomains,.nil,mailboxes)
signal on syntax name noVerifier
verifier = .OpenSslSmimeMessageSignatureVerifier~new(trustFile,,,bridgeDir||"/openssl_smime.bridge.json")
signal on syntax name fatalSyntax
policy = .SmtpPolicyConfig~new
service = .SmtpService~new(policy,.nil,.nil,.nil,.nil,verifier,delivery,.SmtpConsoleEvents~new)

tlsConfig = .SecureSocketServerConfig~new
tlsConfig~certificateFile = certFile
tlsConfig~privateKeyFile = keyFile
tlsConfig~bridgeDirectory = bridgeDir
tls = .OpenSslSecureSocketServerProvider~new(tlsConfig)
if \tls~available then call fail 'SMTP TLS provider unavailable'

if submit<>.nil then do
  signal on syntax name badSubmission
  ignore=.SmtpCryptoProfile~install
  submit['STORE']=store; submit['VERIFIER']=verifier; submit['INBOUND']=service; submit['EVENTS']=.SmtpConsoleEvents~new; submit['MAILBOXES']=mailboxes
  sending=.SmtpSubmissionService~new(submit)
  submitReady=''; if readyFile\=='' then submitReady=readyFile'.submit'
  sending~begin(submitReady)
  signal on syntax name fatalSyntax
end

say 'Rasen Falcon inbound SMTP starting host='host 'port='port 'domains='listText(localDomains)
server = .SmtpWireServer~new(service,host,port,banner,tls)
ignore = server~serve(0,readyFile)
tls~close
verifier~close
exit 0

requiredEnv: procedure
  use strict arg name
  v = env(name)
  if v = '' then do
    say 'SMTP SERVICE CONFIGURATION ERROR: missing' name
    exit 78
  end
  return v

env: procedure
  use strict arg name
  v = value(name,, 'ENVIRONMENT')
  if v == '' then if .smtpConf~hasIndex(name) then v = .smtpConf[name]
  return v

submissionSettings: procedure expose host localDomains certFile keyFile trustFile bridgeDir storeRoot banner
  c=.directory~new
  c['HOST']=host; c['PORT']=env('RF_SMTP_SUBMIT_PORT'); c['CERT']=certFile; c['KEY']=keyFile; c['CLIENTCA']=trustFile; c['BRIDGES']=bridgeDir; c['BANNER']=banner
  c['DOMAINS']=.array~new; do d over localDomains; c['DOMAINS']~append(d~lower); end
  c['SENDERS']=requiredEnv('RF_SMTP_SENDERS_FILE'); c['USERS']=env('RF_SMTP_USERS_FILE')
  c['PUBLICCA']=requiredEnv('RF_SMTP_PUBLIC_CA_FILE'); c['SELECTOR']=requiredEnv('RF_SMTP_DKIM_SELECTOR'); c['DKIMKEY']=requiredEnv('RF_SMTP_DKIM_KEY_FILE')
  c['NODE']=requiredEnv('RF_SMTP_NODE'); c['COUNTRY']=requiredEnv('RF_SMTP_COUNTRY'); if c['COUNTRY']=='UK' then c['COUNTRY']='GB'
  c['PROVIDER']=env('RF_SMTP_PROVIDER'); if c['PROVIDER']=='' then c['PROVIDER']='LOCAL'
  c['HELO']=env('RF_SMTP_HELO'); if c['HELO']=='' then c['HELO']=banner
  c['HOURLY']=env('RF_SMTP_SUBMIT_HOURLY'); if c['HOURLY']=='' then c['HOURLY']=200
  c['WORKERS']=env('RF_SMTP_OUTBOUND_WORKERS'); if c['WORKERS']=='' then c['WORKERS']=4
  c['WATCH']=env('RF_SMTP_WATCH_SECONDS'); if c['WATCH']=='' then c['WATCH']=60
  do key over .array~of('PORT','HOURLY','WORKERS','WATCH')
    if \c[key]~datatype('W') then call fail 'submission:' key 'must be a whole number'
    if c[key]<1 | (key=='WORKERS' & c[key]>16) | (key=='PORT' & c[key]>65535) then call fail 'submission:' key 'out of range'
  end
  do key over .array~of('PUBLICCA','DKIMKEY','USERS'); if c[key]\=='' then if stream(c[key],'c','query exists')=='' then call fail 'no file' c[key]; end
  c['LEDGER']=storeRoot'/submissions.tsv'; c['NOTICES']=storeRoot'/notices.tsv'
  /* a test program may add its own DNS and port through .local; nothing in the environment can */
  if .local~hasIndex('SMTP.SUBMISSION.TEST') then do key over .local['SMTP.SUBMISSION.TEST']~allIndexes; c[key]=.local['SMTP.SUBMISSION.TEST'][key]; end
  return c

splitList: procedure
  use strict arg text
  out=.array~new
  text=changestr(',',text,' ')
  do i=1 to words(text)
    item=word(text,i)~strip
    if item<>'' then out~append(item)
  end
  return out

listText: procedure
  use strict arg values
  out=''
  do i=1 to values~items
    if i>1 then out||=','
    out||=values[i]
  end
  return out

fail: procedure
  use strict arg message
  say 'SMTP SERVICE CONFIGURATION ERROR:' message
  exit 78

noVerifier:
  call fail 'this machine cannot check S/MIME signatures (CA file, or no libffi):' condition('O')~message

badSubmission:
  o=condition('O'); m=o~message; if m==.nil then m=o~errorText
  call fail 'submission:' m

fatalSyntax:
  say 'SMTP SERVICE FATAL RC='rc 'SIGL='sigl 'CONDITION='condition('C') 'DESCRIPTION='condition('D')
  exit 70

/* One line for each mail: what was decided and why.  No address, no subject, no text of the mail. */
::class SmtpConsoleEvents subclass SmtpEventSink
::method emit unguarded
  use strict arg event
  say 'SMTP' event['kind'] 'code='event['code'] 'trust='self~text(event['delivery.trust']) 'reason='self~text(event['delivery.reason']) 'bytes='event['bytes']
  return .true
::method text private unguarded
  use strict arg value
  if value == .nil then return '-'
  return value

::requires "src/SmtpWireServer.cls"
::requires "src/SmtpDurableDelivery.cls"
::requires "src/SmtpOpenSslSmimeVerifier.cls"
::requires "src/SecureSocketOpenSslServer.cls"
::requires "src/SmtpSubmission.cls"
::requires "src/SmtpCryptoProfile.cls"
::requires "StorageFabric.cls"
