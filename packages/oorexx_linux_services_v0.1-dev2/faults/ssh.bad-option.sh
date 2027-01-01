# about: a typing error in sshd_config; nobody restarted sshd, so nobody knows yet
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: ssh.bad-option
echo "PermitRootLogon no" >> /etc/ssh/sshd_config
