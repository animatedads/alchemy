# about: rules in a file with a dot in its name: sudo does not read it
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: sudo.file-ignored
echo "deploy ALL=(ALL) NOPASSWD: /usr/bin/systemctl" > /etc/sudoers.d/deploy.conf
chmod 440 /etc/sudoers.d/deploy.conf
