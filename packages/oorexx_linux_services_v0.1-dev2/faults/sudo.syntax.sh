# about: a rule written by echo, without visudo
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: sudo.syntax
echo "backup ALL NOPASSWD" > /etc/sudoers.d/backup
chmod 440 /etc/sudoers.d/backup
