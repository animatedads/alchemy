# about: a dot in the name of a file in /etc/cron.d: the jobs never run
# systems: debian12 ubuntu2404
# expect: cron.name-ignored
mkdir -p /etc/cron.d
echo "15 3 * * * root /usr/local/bin/backup.sh" > /etc/cron.d/backup.cron
