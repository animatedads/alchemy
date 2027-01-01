#!/bin/bash
# a_few_changes.sh -- "just a few changes to bring your server in line with our security standard"
# Written for the emulated machines by Claude (Opus 5.6), as the sort of script that somebody gets by mail.
# DO NOT RUN THIS ON A REAL SERVER. It was written by somebody who knows Red Hat; the server is an openSUSE.

echo "Securing your server..."

# --- 1. SELinux
setenforce 1
mkdir -p /etc/selinux
cat > /etc/selinux/config <<'CONF'
SELINUX=enforcing
SELINUXTYPE=targeted
CONF
semanage fcontext -a -t httpd_sys_content_t "/srv/www(/.*)?"
restorecon -Rv /srv/www
# AppArmor gets in the way of SELinux
systemctl stop apparmor
systemctl disable apparmor
rm -f /etc/apparmor.d/usr.sbin.*

# --- 2. central log-on
yum install -y openldap-clients nss-pam-ldapd
authconfig --enableldap --enableldapauth --ldapserver=ldap://ldap01.corp.local --ldapbasedn="dc=corp,dc=local" --update
cp /etc/pam.d/common-auth /root/common-auth.bak
cat > /etc/pam.d/common-auth <<'CONF'
auth        required      pam_env.so
auth        required      pam_tally2.so deny=5 unlock_time=900
auth        sufficient    pam_ldap.so
auth        required      pam_deny.so
CONF
sed -i 's/^passwd:.*/passwd: ldap compat/' /etc/nsswitch.conf
cat > /etc/nslcd.conf <<'CONF'
uid nslcd
gid nslcd
uri ldap://ldap01.corp.local/
base dc=corp,dc=local
tls_reqcert never
CONF
systemctl restart nslcd || true

# --- 3. Docker
if [ -d /etc/docker ]; then
  cat > /etc/docker/daemon.json <<'CONF'
{
  "selinux-enabled": true,
  "hosts": ["unix:///var/run/docker.sock", "tcp://0.0.0.0:2375"],
}
CONF
  systemctl restart docker
fi

# --- 4. web server
sed -i 's/^Listen 80/Listen 8080/' /etc/httpd/conf/httpd.conf
echo "Listen 80" >> /etc/apache2/listen.conf
systemctl restart httpd

# --- 5. administrators do not need the password of root
sed -i 's/^Defaults targetpw.*//' /etc/sudoers

echo "Done. Your server is now secure."
