/* The Rasen Falcon IMAP service (implicit TLS, port 993): reads the mail that the SMTP gateway stored.
 * Configured by environment variables only.  No shell.  Exit 78: the configuration is wrong and starting again changes
 * nothing; 75: the users file changed, start again; 70: a fault.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 23 Dec 2026, dev20.  Parts: ChatGPT (IMAP to dev19, RF auth, dispatch).
 *   RF_IMAP_HOST RF_IMAP_PORT            where to listen
 *   RF_IMAP_STORE_ROOT RF_IMAP_CATALOGUE_PATH   the SMTP gateway's store (only read)
 *   RF_IMAP_STATE_DIR                    flags, removed mails and message numbers; private to this service
 *   RF_IMAP_UIDVALIDITY                  1 to 4294967295; a new number tells every client to forget what it knows
 *   RF_IMAP_USERS_FILE                   see src/ImapMailService.cls; lines are made by bin/imap_user.rex
 *   RF_IMAP_CERT_FILE RF_IMAP_KEY_FILE   the server's certificate chain and key
 *   RF_IMAP_TLS_BRIDGE_DIR               bridge folder of the SMTP stack
 *   RF_IMAP_NODE RF_IMAP_COUNTRY         this node and the country it is in (GB); RF_IMAP_COUNTRIES where mail may be read
 *                                        from a node (default the same); RF_IMAP_PROVIDER
 *   RF_IMAP_READY_FILE                   optional
 *   RF_IMAP_CONF                         optional: a file of NAME=VALUE lines for names not in the environment */
signal on syntax name configuration
c=.directory~new; .local~imapConf=.directory~new
conf=value("RF_IMAP_CONF",,"ENVIRONMENT")
if conf\=="" then do
  if stream(conf,"c","query exists")=="" then call fail "no file" conf
  do line over .stream~new(conf)~~open("read shared")~makeArray
    if line~strip=="" | line~strip~left(1)=="#" then iterate
    parse var line name "=" text; .imapConf[name~strip~upper]=text~strip
  end
end
do pair over .array~of("HOST HOST","PORT PORT","STORE STORE_ROOT","CATALOGUE CATALOGUE_PATH","STATE STATE_DIR","UIDVALIDITY UIDVALIDITY","USERS USERS_FILE","CERT CERT_FILE","KEY KEY_FILE","TLSBRIDGES TLS_BRIDGE_DIR","NODE NODE","COUNTRY COUNTRY")
  parse var pair key name
  c[key]=setting("RF_IMAP_"name); if c[key]=="" then call fail "missing RF_IMAP_"name
end
if c["COUNTRY"]=="UK" then c["COUNTRY"]="GB"            /* zones use the ISO code */
c["COUNTRIES"]=setting("RF_IMAP_COUNTRIES"); if c["COUNTRIES"]=="" then c["COUNTRIES"]=c["COUNTRY"]
c["PROVIDER"]=setting("RF_IMAP_PROVIDER"); if c["PROVIDER"]=="" then c["PROVIDER"]="LOCAL"
c["READY"]=setting("RF_IMAP_READY_FILE"); c["WATCH"]=setting("RF_IMAP_WATCH_SECONDS"); if \c["WATCH"]~datatype("W") then c["WATCH"]=60
do key over .array~of("PORT","UIDVALIDITY"); if \c[key]~datatype("W") then call fail "RF_IMAP_"key "must be a whole number"; end
do key over .array~of("CERT","KEY"); if stream(c[key],"c","query exists")=="" then call fail "no file" c[key]; end
c["OWNBRIDGES"]=.File~new(.context~package~name)~absoluteFile~parentFile~parentFile~absolutePath"/bridge"
ignore=.ImapNativeCryptoSwitch~install
service=.ImapMailService~new(c)
signal on syntax name fault
service~serve
exit 75

setting: procedure
  use strict arg name
  v=value(name,,"ENVIRONMENT")
  if v=="" then if .imapConf~hasIndex(name) then v=.imapConf[name]
  return v
fail: procedure
  use strict arg message
  say "IMAP SERVICE CONFIGURATION ERROR:" message
  exit 78
configuration:
  o=condition("O"); m=o~message; if m==.nil then m=o~errorText
  call fail m
fault:
  o=condition("O"); m=o~message; if m==.nil then m=o~errorText
  say "IMAP SERVICE FAULT:" m "line" sigl
  exit 70
::requires "ImapMailService.cls"
