# about: sshd is moved to port 2222 and the policy was not told
# systems: rocky9
# expect: selinux.port
# also: commands.failed
echo "Port 2222" > /etc/ssh/sshd_config.d/10-port.conf
systemctl restart sshd
