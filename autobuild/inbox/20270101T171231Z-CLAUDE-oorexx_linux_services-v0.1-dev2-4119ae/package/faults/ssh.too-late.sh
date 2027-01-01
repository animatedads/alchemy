# about: a setting at the end of the file, and the file had the same setting before: the first one counts
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: ssh.ignored-setting
echo "X11Forwarding no" >> /etc/ssh/sshd_config
