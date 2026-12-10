/* Scratch XTP key provisioning by trusted host. No application keys shared
 * with other clients; approved kernel CSPRNG, not Rexx random(). */
work=value("SMTP_FIXTURE_ROOT",,"ENVIRONMENT")
if work=="" then exit 2
s=.stream~new("/dev/urandom")
s~open("read binary")
a=s~charin(,32); b=s~charin(,32); s~close
if a~length<>32 | b~length<>32 | a==b then exit 2
alice="smtp.submit 0000000000a11ce1 encrypt aes256gcm" a~c2x~lower "smtp-demo-alice 0 0 active"
bob="smtp.submit 000000000000b0b1 encrypt aes256gcm" b~c2x~lower "smtp-demo-bob 0 0 active"
call lineout work||"/alice.keys",alice; call lineout work||"/alice.keys"
call lineout work||"/bob.keys",bob; call lineout work||"/bob.keys"
call lineout work||"/smtp.keys",alice; call lineout work||"/smtp.keys",bob; call lineout work||"/smtp.keys"
say "PASS isolated per-client XTP fixture key files"
exit 0
