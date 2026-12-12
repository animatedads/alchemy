/* Test-only X.509 provisioning via Foreign Runtime. Architecture Tom Dyer.
 * Crypto 0.8.6 has no accepted EVP PEM/X509 issuance operation (REQ-00009341).
 * CMS signer reused from Cornerman; not another implementation. */
.SmtpCryptoProfile~install
work=value("SMTP_FIXTURE_ROOT",,"ENVIRONMENT")
demo=value("DEMO_ROOT",,"ENVIRONMENT")
cm=value("CORNERMAN_ROOT",,"ENVIRONMENT")
if work="" | demo="" | cm="" then exit 2
pki=.FixturePki~new(demo||"/tests/native_fixture_pki.bridge.json")
caKey=pki~key
ca=pki~certificate(caKey,1,"SMTP Grid Test CA",.nil,.nil,"CA")
pki~writeCert(ca,work||"/ca.pem")
aliceKey=pki~key
alice=pki~certificate(aliceKey,2,"Alice",ca,caKey,"MAIL")
pki~writeKey(aliceKey,work||"/alice.key")
pki~writeCert(alice,work||"/alice.pem")
peerKey=pki~key
peer=pki~certificate(peerKey,3,"localhost",ca,caKey,"TLS")
pki~writeKey(peerKey,work||"/peer.key")
pki~writeCert(peer,work||"/peer.pem")
dkimKey=pki~key
pki~writeKey(dkimKey,work||"/dkim.key")
do handle over .array~of(dkimKey,peer,peerKey,alice,aliceKey,ca,caKey)
 handle~close
end
pki~close
say "PASS Foreign Runtime native EVP RSA and X509 fixtures"
signer=.CmSmimeSigner~new(work||"/alice.key",work||"/alice.pem",cm||"/bridge/cornerman_smime_sign.bridge.json","alice@rasenfalcon.test")
if \signer~ok then do; say "FAIL CMS signer" signer~problem; exit 1; end
crlf="0d0a"x
entity="Content-Type: text/plain"||crlf||"Content-Transfer-Encoding: 7bit"||crlf||crlf||"signed draft data"||crlf
signed=signer~sign(entity)
if signed==.nil then do; say "FAIL native CMS signing"; exit 1; end
raw="From: alice@rasenfalcon.test"||crlf||"To: someone@example.test"||crlf||"Subject: Grid submission"||crlf||"Date: "||date("W")~left(3)||", "||date("E")~left(2)||" "||date("M")~left(3)||" "||date("S")~left(4)||" "||time("N")||" +0000"||crlf||"Message-ID: <grid-demo-001@rasenfalcon.test>"||crlf||signed
if raw~changeStr(crlf,"")~pos("0a"x)>0 then do; say "FAIL bare LF"; exit 1; end
out=.stream~new(work||"/signed.eml"); out~open("write replace"); out~charOut(raw); out~close
signer~close
env=.SmtpEnvelope~new("<alice@rasenfalcon.test>"); env~addRecipient("<someone@example.test>")
verify=.OpenSslSmimeMessageSignatureVerifier~new(work||"/ca.pem")
r=verify~inspect(.SmtpMessage~new(env,raw),"alice@rasenfalcon.test")
if \r~ok | \r~value~verified then do; say "FAIL native signature verification" r~code; exit 1; end
verify~close
say "PASS Cornerman CMS signer via Foreign Runtime, verified with SMTP native CMS provider"
/* Same private high-port fixture convention as Cornerman unit_mail.rex. */
call lineout work||"/port", random(31000,33999)
call lineout work||"/port"
exit 0
::class FixturePki
::method init
 expose lib
 use strict arg bridge
 lib=.foreign~load(bridge)
::method key
 expose lib
 ctx=lib~keyctx(6,.nil)
 if ctx==.nil then raise syntax 88.900 array("EVP_PKEY_CTX_new_id")
 self~require(lib~keyinit(ctx),"EVP_PKEY_keygen_init")
 self~require(lib~keybits(ctx,2048),"EVP_PKEY_CTX_set_rsa_keygen_bits")
 r=lib~keygen(ctx,.foreign~out)
 self~require(r~returnValue,"EVP_PKEY_keygen")
 key=r~out("key")
 ctx~close
 if key==.nil then raise syntax 88.900 array("EVP_PKEY missing")
 return key
::method certificate
 expose lib
 use strict arg key,serial,cn,ca,caKey,kind
 c=lib~certnew
 if c==.nil then raise syntax 88.900 array("X509_new")
 self~require(lib~version(c,2),"X509_set_version")
 self~require(lib~setserial(lib~serial(c),serial),"ASN1_INTEGER_set")
 t=lib~adjust(lib~notbefore(c),-60)
 if t==.nil then raise syntax 88.900 array("X509 notBefore")
 t=lib~adjust(lib~notafter(c),172800)
 if t==.nil then raise syntax 88.900 array("X509 notAfter")
 self~require(lib~pubkey(c,key),"X509_set_pubkey")
 n=lib~subject(c)
 self~require(lib~nameadd(n,"CN",4097,cn,cn~length,-1,0),"X509 name CN")
 if kind=="MAIL" then do
   email="alice@rasenfalcon.test"
   self~require(lib~nameadd(n,"emailAddress",4097,email,email~length,-1,0),"X509 name email")
 end
 if ca==.nil then do
   caKey=key
   self~require(lib~issuer(c,n),"X509 self issuer")
 end
 else self~require(lib~issuer(c,lib~subject(ca)),"X509 CA issuer")
 select
   when kind=="CA" then do
     self~extension(c,87,"critical,CA:TRUE")
     self~extension(c,83,"critical,keyCertSign,cRLSign")
   end
   when kind=="MAIL" then do
     self~extension(c,87,"critical,CA:FALSE")
     self~extension(c,83,"critical,digitalSignature")
     self~extension(c,85,"email:alice@rasenfalcon.test")
     self~extension(c,126,"emailProtection")
   end
   when kind=="TLS" then do
     self~extension(c,87,"critical,CA:FALSE")
     self~extension(c,83,"critical,digitalSignature,keyEncipherment")
     self~extension(c,85,"DNS:localhost")
     self~extension(c,126,"serverAuth")
   end
   otherwise raise syntax 88.900 array("Unknown fixture certificate kind")
 end
 if lib~certsign(c,caKey,lib~sha256)<=0 then raise syntax 88.900 array("X509_sign")
 return c
::method extension private
 expose lib
 use strict arg cert,nid,value
 ext=lib~extnew(.nil,.nil,nid,value)
 if ext==.nil then raise syntax 88.900 array("X509 extension" nid)
 self~require(lib~extadd(cert,ext,-1),"X509_add_ext")
 ext~close
::method writeKey
 expose lib
 use strict arg key,path
 bio=lib~filebio(path,"wb")
 if bio==.nil then raise syntax 88.900 array("BIO key file")
 self~require(lib~writekey(bio,key,.nil,.nil,0,.nil,.nil),"PEM_write_bio_PrivateKey")
 bio~close
::method writeCert
 expose lib
 use strict arg cert,path
 bio=lib~filebio(path,"wb")
 if bio==.nil then raise syntax 88.900 array("BIO cert file")
 self~require(lib~writecert(bio,cert),"PEM_write_bio_X509")
 bio~close
::method require private
 use strict arg rc,label
 if rc<>1 then raise syntax 88.900 array(label rc)
::method close
 expose lib
 lib~close
::requires "foreign.cls"
::requires "SmtpCryptoProfile.cls"
::requires "CornermanMail.cls"
::requires "SmtpOpenSslSmimeVerifier.cls"
