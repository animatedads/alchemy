# about: APACHE_MODULES asks for php7; that package does not exist for this version
# systems: leap156
# expect: apache.module-not-installed
a2enmod php7
systemctl restart apache2
