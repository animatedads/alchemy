# about: sshd includes common-auth, as on Debian; this system calls it password-auth
# systems: rocky9
# expect: pam.include-missing
cat > /etc/pam.d/sshd <<'CONF'
@include common-auth
account    required     pam_nologin.so
@include common-account
@include common-session
CONF
