# about: sshd includes system-auth, as on Red Hat; this system calls it common-auth
# systems: debian12 ubuntu2404 leap156
# expect: pam.include-missing
cat > /etc/pam.d/sshd <<'CONF'
auth       include      system-auth
account    required     pam_nologin.so
account    include      system-auth
session    include      system-auth
CONF
