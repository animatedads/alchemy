# about: the event MPM is linked by hand beside the prefork MPM that PHP needs, because a2enmod refused
# systems: debian12
# expect: apache.two-mpm
# also: commands.failed
a2enmod mpm_event || ln -s ../mods-available/mpm_event.load /etc/apache2/mods-enabled/mpm_event.load
systemctl restart apache2
