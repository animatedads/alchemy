# about: a rule for pam_google_authenticator.so is put first, and the module was never installed
# systems: debian12 ubuntu2404 leap156
# expect: pam.module-missing
# also: sudo.pam
f=/etc/pam.d/common-auth
cp $f /root/common-auth.orig
( echo "auth required pam_google_authenticator.so"; cat /root/common-auth.orig ) > $f
