# about: a job in /etc/cron.d without the name of the user: the first word of the command is taken for it
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: cron.bad-line
mkdir -p /etc/cron.d
echo "15 3 * * * /usr/local/bin/backup.sh" > /etc/cron.d/backup
