#!/usr/bin/env rexx
/* cornerman.rex -- the Cornerman command (C3, C4, C6, C11, C12)
 *
 *  Architecture: Tom Dyer
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-05
 *
 *  rexx cornerman.rex version  [--config FILE]   (dev17: and the crypto provider
 *                                    in use, with the broker's evidence)
 *  rexx cornerman.rex health   [--config FILE]
 *  rexx cornerman.rex snapshot DEST [--config FILE]
 *  rexx cornerman.rex restore  SNAPSHOT [--into DIR] [--config FILE]
 *  rexx cornerman.rex drill    SNAPSHOT [--config FILE]
 *  rexx cornerman.rex doors    [--config FILE]           (dev6: front doors assembled?
 *                                                        dev7: Fronted files per tenant)
 *  rexx cornerman.rex suspend  ACCOUNT [--config FILE]   (dev6: both doors refuse it)
 *  rexx cornerman.rex resume   ACCOUNT [--config FILE]
 *  rexx cornerman.rex bind     ACCOUNT CORNERMAN.COMPANY.ADMIN COMPANY [--config FILE]
 *                                    (dev8: the operator makes a company admin)
 *  rexx cornerman.rex unbind   ACCOUNT [--config FILE]   (dev8: and unmakes one)
 *  rexx cornerman.rex book check zone|services [--config FILE]
 *  rexx cornerman.rex book sign  zone|services|plugins DRAFT [--accept-refusals] [--config FILE]
 *  rexx cornerman.rex book draft plugins [--config FILE]
 *                                    (dev11: the operator checks and signs zone.book
 *                                    and services.book with zone.key; the service is
 *                                    not started)
 *  rexx cornerman.rex keys scan [DIR...] [--name HOST]... [--config FILE]
 *  rexx cornerman.rex keys check [--config FILE]
 *                                    (dev15: what certificates and keys a node
 *                                    already has, and whether the configured
 *                                    mail kit is right; reads, writes nothing)
 *
 *  The config file (default /etc/cornerman/cornerman.conf) holds key=value
 *  lines: root, secrets, logs, rolefile, node, holdpkg, servicepkg, bridge.
 *  It holds no secrets. Exit 0 on success, 1 on a refusal or FAIL.
 */
parse arg cmd rest
cmd = cmd~lower
config = "/etc/cornerman/cornerman.conf"
into = ""
args = .array~new
do w over rest~makeArray(" ")
  if w = "" then iterate
  args~append(w)
end
i = 1
pos1 = ""
positional = .array~new
acceptRefusals = .false
hostNames = .array~new
do while i <= args~items
  select
    when args[i] = "--accept-refusals" then do
      acceptRefusals = .true
      i = i + 1
    end
    when args[i] = "--name" then do
      hostNames~append(args[i + 1])
      i = i + 2
    end
    when args[i] = "--config" then do
      config = args[i + 1]
      i = i + 2
    end
    when args[i] = "--into" then do
      into = args[i + 1]
      i = i + 2
    end
    otherwise do
      if pos1 = "" then pos1 = args[i]
      positional~append(args[i])
      i = i + 1
    end
  end
end
/* dev17 (ES01-ES03): crypto through Foreign Runtime before any work; pure
   ooRexx is the fallover, and version and health say which is in use */
if cmd = "version" then do
  bridge = ""
  if .File~new(config)~exists then bridge = .ShCornerman~readConfig(config)~CRYPTOBRIDGE
  if bridge == .nil then bridge = ""
  x = .CmCrypto~install(bridge)
  say .ShCornerman~versionLine
  do line over .CmCrypto~versionLines
    say line
  end
  exit 0
end
if \.File~new(config)~exists then do
  say "no config file:" config
  exit 2
end
cfg = .ShCornerman~readConfig(config)
bridge = cfg~CRYPTOBRIDGE
if bridge == .nil then bridge = ""
x = .CmCrypto~install(bridge)
if cmd = "selftest" then do
  /* dev27 (ST01-ST10): no service is started and no socket is opened */
  t = .CmSelfTest~new(cfg, .ShCornerman~VERSION)
  exit t~run
end
if cmd = "book" then do
  /* dev11 (BK01-BK14): no service is started */
  action = positional[1]; kind = positional[2]; draft = positional[3]
  if action == .nil then action = ""
  if kind == .nil then kind = ""
  /* dev24 (BP06): a draft is printed bare, so it can be kept as a file */
  tool = .CmBookTool~new(cfg, action~lower \== "draft")
  select
    when action~lower = "draft" & kind <> "" then do
      x = tool~draft(kind)
      do l over tool~draftLines
        say l
      end
      do l over tool~out
        say l
      end
    end
    when action~lower = "check" & kind <> "" then x = tool~check(kind)
    when action~lower = "sign" & kind <> "" & draft \== .nil then x = tool~sign(kind, draft, acceptRefusals)
    otherwise do
      say "usage: rexx cornerman.rex book check zone|services|plugins|wlu | book sign zone|services|plugins|wlu DRAFT [--accept-refusals] | book draft plugins  [--config FILE]"
      exit 2
    end
  end
  /* every step was printed as it happened, through oorexx_logging */
  exit tool~exitCode
end
if cmd = "keys" then do
  /* dev15 (KY14): no service is started */
  tool = .CmKeyTool~new(cfg~SECRETS, cfg~LOGS)
  action = positional[1]
  if action == .nil then action = ""
  select
    when action~lower = "scan" then do
      dirs = positional~section(2)
      if dirs~items = 0 then dirs = .CmKeyTool~defaultDirs
      x = tool~scan(dirs, hostNames)
    end
    when action~lower = "check" & positional~items = 1 then do
      caFile = cfg~MAILCA
      if caFile == .nil then caFile = ""
      selector = cfg~DKIMSELECTOR
      if selector == .nil then selector = ""
      x = tool~check(caFile, selector)
    end
    otherwise do
      say "usage: rexx cornerman.rex keys scan [DIR...] [--name HOST]... | keys check  [--config FILE]"
      exit 2
    end
  end
  exit tool~exitCode
end
/* dev14 (ML09): MAIL=SMTP sends through the SMTP Secure Stack in this MI;
   until the MI's estate wiring exists the mailer reports MAIL_UNAVAILABLE */
if cmd = "outsidecheck" then do
  /* dev30 (OU16): one TLS connection to each provider; no request and no key is sent */
  bad = 0
  do line over .context~package~loadPackage("CornermanEgress.cls")~findClass("CmOutsideCheck")~run(cfg)
    say "outsidecheck" line
    if line~word(1) \== "PASS" then bad = 1
  end
  exit bad
end
if cmd = "mailcheck" then do
  /* dev28 (SB13): the dialogue with the mail server up to the second EHLO; no mail is sent */
  answer = .context~package~loadPackage("CornermanMailSmtp.cls")~findClass("CmMailCheck")~run(cfg)
  say "mailcheck" answer
  exit answer~word(1) \== "PASS"
end
if cmd = "unlisten" then do
  /* dev25: asks the running listener to stop; starts no service */
  call charout .CmListener~stopFile(cfg), "stop"
  call charout .CmListener~stopFile(cfg)
  say "unlisten ASKED"
  exit 0
end
mailer = .ShRecordedMailer~new
if cfg~MAIL \== .nil then do
  /* dev18 (RS01): the SMTP stack is loaded only when it runs in this MI */
  if cfg~MAIL~upper = "SMTP" then mailer = .context~package~loadPackage("CornermanMail.cls")~findClass("CmMail")~start(cfg)
  /* dev18 (RS11): remote submission to the SMTP MI. The Queue Fabric carrier is not wired yet, so the mailer
     reports MAIL_CARRIER_UNWIRED and sign-in mail is refused MAIL_UNAVAILABLE */
  if cfg~MAIL~upper = "REMOTE" then mailer = .CmMailRemote~start(cfg, .nil)
  /* dev28 (SB01): remote submission by SMTP over STARTTLS; the SMTP client is loaded only here */
  if cfg~MAIL~upper = "SUBMIT" then mailer = .context~package~loadPackage("CornermanMailSmtp.cls")~findClass("CmSubmitCarrier")~mailer(cfg)
  /* dev28 (OB01): a test mailer that writes each mail to a file and sends nothing */
  if cfg~MAIL~upper = "OUTBOX" then mailer = .CmTestMailer~start(cfg)
end
/* dev30 (OU01, OU02): the HTTPS client is loaded only for outside=LIVE.  Without it this node asks no other provider */
outsideWay = "OFF"
if cmd = "listen" & cfg~OUTSIDE \== .nil then do      /* only a listening node makes calls */
  if cfg~OUTSIDE~upper = "LIVE" then do
    outsideWay = .context~package~loadPackage("CornermanEgress.cls")~findClass("CmEgress")~new(cfg)
    if outsideWay~problem \== "" then do
      say cmd "REFUSED" outsideWay~problem
      exit 1
    end
  end
  else if cfg~OUTSIDE~upper \= "OFF" then do
    say cmd "REFUSED OUTSIDE_CONFIG outside is LIVE or OFF"
    exit 1
  end
end
svc = .ShCornerman~new(cfg, mailer, .ShRecordedTransport~new)
svc~outside(outsideWay)
/* dev39 (CL01, CL02): sign in with Claude.  Its calls to Anthropic are loaded only for claudesignin=ON */
if cmd = "listen" then do
  claude = .CmClaudeSettings~new(cfg)
  if claude~problem \== "" then do
    say "listen REFUSED" claude~problem
    exit 1
  end
  if claude~on then do
    net = .context~package~loadPackage("CornermanClaudeNet.cls")~findClass("CmClaudeCalls")~new(cfg, claude)
    if net~problem \== "" then do
      say "listen REFUSED" net~problem
      exit 1
    end
    x = svc~claudeSignin(claude, net)
  end
  /* dev41 (LB01, LB02): a customer's own Claude organization pays.  Loaded only for claudebilling=ON */
  billing = .CmLinkedSettings~new(cfg)
  if billing~problem \== "" then do
    say "listen REFUSED" billing~problem
    exit 1
  end
  if billing~on then do
    net = .context~package~loadPackage("CornermanLinkedNet.cls")~findClass("CmLinkedCalls")~new(cfg, billing)
    if net~problem \== "" then do
      say "listen REFUSED" net~problem
      exit 1
    end
    x = svc~claudeBilling(billing, net)
  end
end
select
  when cmd = "health" then do
    say svc~health
    exit 0
  end
  /* dev25 (LV01, LV05): serve HTTPS until cornerman.rex unlisten */
  when cmd = "listen" then do
    listener = .CmListener~new(cfg)
    if listener~problem \== "" then do
      say "listen REFUSED" listener~problem
      exit 1
    end
    stopFile = .CmListener~stopFile(cfg)
    call SysFileDelete stopFile
    if \listener~start(svc) then do
      say "listen REFUSED" listener~problem
      exit 1
    end
    say "listen ACCEPTING port" listener~port
    do until .File~new(stopFile)~exists
      n = listener~pump(.25)
    end
    done = listener~stop
    call SysFileDelete stopFile
    say "listen STOPPED"
    exit \done
  end
  when cmd = "snapshot" then do
    code = svc~snapshot(pos1)
    say "snapshot" code
    exit code <> "OK"
  end
  when cmd = "restore" then do
    code = svc~restore(pos1, into)
    say "restore" code
    exit code <> "OK"
  end
  when cmd = "drill" then do
    r = svc~drill(pos1)
    say r~RESULT r~DETAIL
    exit r~RESULT <> "PASS"
  end
  when cmd = "doors" then do
    if svc~doorsReady then say "doors READY scopes CORNERMAN.MCP CORNERMAN.WEB; gateway lock verified"
    else if svc~authority == .nil then say "doors AUTHORITY_UNAVAILABLE: stores not open"
    else say "doors AUTHORITY_UNAVAILABLE:" svc~authority~problem
    /* dev7 (FS13): Fronted files per tenant id, counts only */
    do row over svc~filesReport
      say "files tenant" row[1] "count" row[2] "bytes" row[3]
    end
    exit \svc~doorsReady
  end
  when cmd = "bind" then do
    parse var rest . role companyId .
    if role~upper \== "CORNERMAN.COMPANY.ADMIN" | companyId = "" then do
      say "usage: rexx cornerman.rex bind ACCOUNT CORNERMAN.COMPANY.ADMIN COMPANY"
      exit 2
    end
    r = svc~bindAdmin(pos1, companyId)
    say "bind" r
    exit r \== "BOUND"
  end
  when cmd = "unbind" then do
    say "unbind" svc~revokeAdmin(pos1)
    exit 0
  end
  when cmd = "suspend" | cmd = "resume" then do
    if cmd = "suspend" then ok = svc~suspendAccount(pos1)
    else ok = svc~resumeAccount(pos1)
    if ok then say cmd "OK"
    else say cmd "NO_ACCOUNT"
    exit \ok
  end
  otherwise do
    say "usage: rexx cornerman.rex version | health | doors | selftest | mailcheck | outsidecheck | listen | unlisten | snapshot DEST | restore SNAPSHOT [--into DIR] | drill SNAPSHOT | suspend ACCOUNT | resume ACCOUNT | book check|sign zone|services|plugins [DRAFT] | book draft plugins  [--config FILE]"
    exit 2
  end
end

::requires "CornermanService.cls"
::requires "CornermanBooks.cls"
::requires "CornermanMailSubmit.cls"
::requires "CornermanKeys.cls"
::requires "CornermanCrypto.cls"
::requires "CornermanListener.cls"
::requires "CornermanSelfTest.cls"
