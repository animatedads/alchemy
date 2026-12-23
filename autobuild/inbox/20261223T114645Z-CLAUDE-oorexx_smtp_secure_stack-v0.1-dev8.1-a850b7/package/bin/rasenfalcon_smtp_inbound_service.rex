/* Rasen Falcon owned inbound SMTP service.
 * Scope: Internet/MX receive for configured local domains -> durable Storage
 * Fabric object + INBOX / INBOX-UNSIGNED membership.  It deliberately does
 * not provide authenticated submission; that remains a separate LDAP +
 * Access Permissions service boundary.
 */
signal on syntax name fatalSyntax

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
catalogue~load(cataloguePath)
store = .StorageFabricSmtpStore~new(storeRoot,catalogue,'rasenfalcon-smtp','smtp-mail',cataloguePath)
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

say 'Rasen Falcon inbound SMTP starting host='host 'port='port 'domains='listText(localDomains)
server = .SmtpWireServer~new(service,host,port,banner,tls)
ignore = server~serve(0,readyFile)
tls~close
verifier~close
exit 0

requiredEnv: procedure
  use strict arg name
  v = value(name,, 'ENVIRONMENT')
  if v = '' then do
    say 'SMTP SERVICE CONFIGURATION ERROR: missing' name
    exit 78
  end
  return v

env: procedure
  use strict arg name
  return value(name,, 'ENVIRONMENT')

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
::requires "StorageFabric.cls"
