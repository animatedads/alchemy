# about: a rule for pam_google_authenticator.so is put first, and the module was never installed
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: pam.module-missing
# also: sudo.pam pam.changed-by-hand
for f in /etc/pam.d/common-auth /etc/pam.d/system-auth /etc/pam.d/password-auth; do
  [ -e $f ] || continue
  cp $f /root/auth.orig
  ( echo "auth required pam_google_authenticator.so"; cat /root/auth.orig ) > $f
done
