/* test_switch.rex -- a virtual server on the virtual switch: a PC on the other side sees what a script did.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. */
net = .Network~new("ROOM"); sw = .CiscoSwitch~new
h1 = .VirtualLinux~new("desk", "0200.4C49.0001", "", 1); h2 = .VirtualLinux~new("web", "0200.4C49.0002", "", 1)
h1~setStatic("10.0.1.10", "255.255.255.0", "10.0.1.1", ""); h2~setStatic("10.0.1.20", "255.255.255.0", "10.0.1.1", "")
net~add(sw); net~add(h1); net~add(h2); net~link(h1~port, sw~port(1), .NetworkConnector~fibre); net~link(h2~port, sw~port(2), .NetworkConnector~fibre)
room = .MachineRoom~new; t = .Tally~new
pc = room~linux(h1, "Debian 12 with bash."); web = room~server(h2, "openSUSE Leap 15.6. Nice pam ssh sudo apache mysql docker.")
who = h2~defaultUser
t~is("the web server answers", pc~run("nc -z 10.0.1.20 80")~status, 0)
t~is("the database does not: it listens on the machine itself only", pc~tcpProbe(h2~ipAddress, 3306), "REFUSED")
t~is("ssh lets the administrator in", pc~run("ssh" who || "@10.0.1.20 whoami")~out, who || "0a"x)
r = web~run("echo 'Listen 80' | sudo tee -a /etc/apache2/listen.conf > /dev/null; sudo systemctl restart apache2")
t~ok("the restart fails on the server", r~status \= 0, r~out r~err)
t~is("the PC sees the port closed", pc~tcpProbe(h2~ipAddress, 80), "REFUSED")
r = web~run("sudo sed -i '$d' /etc/apache2/listen.conf; sudo systemctl restart apache2"); t~is("the last line taken out again: it starts", r~status, 0)
t~is("and the PC gets through", pc~tcpProbe(h2~ipAddress, 80), "OPEN")
r = web~run("sudo sed -i 's/^bind-address.*/bind-address = 0.0.0.0/' /etc/my.cnf; grep -n bind-address /etc/my.cnf; sudo systemctl restart mariadb")
t~is("the database on the whole network is seen from the PC", pc~tcpProbe(h2~ipAddress, 3306), "OPEN")
r = web~server~runScript("/root/x.sh", "#!/bin/bash" || "0a"x || "echo 'auth required pam_nothing.so' > /etc/pam.d/common-auth" || "0a"x)
r = pc~run("ssh" who || "@10.0.1.20 whoami"); t~ok("after PAM is broken ssh refuses him", r~status = 255, r~status r~out r~err)
b = web~server~reboot; t~is("a boot brings the services back", pc~tcpProbe(h2~ipAddress, 80), "OPEN")
t~is("and not the log-on", pc~run("ssh" who || "@10.0.1.20 whoami")~status, 255)

/* a Rocky Linux in its place: SELinux keeps the web server from a port, and the PC sees it */
h3 = .VirtualLinux~new("rocky", "0200.4C49.0003", "", 1); h3~setStatic("10.0.1.30", "255.255.255.0", "10.0.1.1", ""); net~add(h3); net~link(h3~port, sw~port(3), .NetworkConnector~fibre)
red = room~server(h3, "Rocky Linux 9. Nice pam ssh sudo apache selinux."); who = h3~defaultUser
t~is("the PC reaches the Rocky Linux", pc~tcpProbe(h3~ipAddress, 80), "OPEN"); t~is("and logs on there", pc~run("ssh" who || "@10.0.1.30 whoami")~out, who || "0a"x)
r = red~run("echo 'Listen 8081' | sudo tee /etc/httpd/conf.d/x.conf > /dev/null; sudo systemctl restart httpd"); t~is("port 8081 is not Apache's: the site is away", pc~tcpProbe(h3~ipAddress, 80), "REFUSED")
r = red~run("sudo semanage port -a -t http_port_t -p tcp 8081; sudo systemctl restart httpd"); t~is("after semanage it answers again", pc~tcpProbe(h3~ipAddress, 80), "OPEN")
exit t~done
::requires "ServerMachine.cls"
::requires "NetworkDevices.cls"
::requires "Tally.cls"
