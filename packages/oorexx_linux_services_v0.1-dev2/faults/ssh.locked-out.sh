# about: passwords are switched off before anybody has put a key on the machine
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: ssh.locked-out
cat > /etc/ssh/sshd_config.d/10-hardening.conf <<'CONF'
PasswordAuthentication no
PermitRootLogin no
CONF
