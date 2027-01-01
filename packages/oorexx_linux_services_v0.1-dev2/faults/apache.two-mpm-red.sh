# about: the prefork MPM for PHP beside the event MPM
# systems: rocky9
# expect: apache.two-mpm
# also: commands.failed
echo "LoadModule mpm_prefork_module modules/mod_mpm_prefork.so" >> /etc/httpd/conf.modules.d/00-mpm.conf
systemctl restart httpd
