# about: a line is put into system-auth by hand, and authselect refuses to work from then on
# systems: rocky9
# expect: pam.changed-by-hand
# also: commands.failed
echo "session optional pam_umask.so umask=0077" >> /etc/pam.d/system-auth
authselect enable-feature with-mkhomedir
