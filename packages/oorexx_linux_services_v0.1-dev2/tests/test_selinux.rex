/* test_selinux.rex -- SELinux on the virtual Rocky Linux 9: what semanage says (as the real one said, 1 January 2027), and that the
 * cure that the report names takes the fault away. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. */
t = .Tally~new; nl = "0a"x
s = fresh("ssh apache bind")
do l over .resources~said
  parse var l cmd " => " st want; r = s~run(cmd); got = (r~out || r~err)~strip("T", nl)~translate("|", nl); t~ok(cmd, got == want & r~status = st, r~status got "  real:" st want)
end
t~is("the rule stands in the file of libsemanage", s~linesOf("/etc/selinux/targeted/contexts/files/file_contexts.local")[4], "/data/web(/.*)?    system_u:object_r:httpd_sys_content_t:s0")
t~ok("semanage port -l shows what was added first", s~run("semanage port -l | grep ^ssh_port_t")~out~space(1)~pos("ssh_port_t tcp 2222, 22") = 1, s~run("semanage port -l | grep ^ssh_port_t")~out)

/* fault, cure, what must be gone */
do l over .resources~cures
  parse var l name " | " cure " | " id
  lab = .LinuxLab~new("system rocky9" || nl || "nice pam ssh apache bind" || nl || "naughty" name~translate(" ", ".") "as /root/job.sh"); s = lab~server
  t~ok(name": there", has(s, id)); r = s~run(cure); t~ok(name": gone after" cure, \has(s, id) & r~status = 0, r~status r~err ids(s))
  do u over .array~of("httpd", "sshd"); t~is(name":" u "runs", s~run("systemctl is-active" u)~out, "active" || nl); end
end

/* labels: a new file has the type of its folder, mv takes the label along, cp does not */
s = fresh("apache"); r = s~run("echo x > /root/a; cp /root/a /var/www/html/b; mv /root/a /var/www/html/c; ls -Z /var/www/html")
t~is("cp and mv", r~out, "unconfined_u:object_r:httpd_sys_content_t:s0 b" || nl || "unconfined_u:object_r:admin_home_t:s0 c" || nl)
r = s~run("restorecon -Rv /var/www/html"); t~is("restorecon -v says what it did", r~out, "Relabeled /var/www/html/c from unconfined_u:object_r:admin_home_t:s0 to unconfined_u:object_r:httpd_sys_content_t:s0" || nl)
/* permissive: nothing is refused until the next boot */
s = fresh("apache"); r = s~run("setenforce 0; echo 'Listen 8081' > /etc/httpd/conf.d/x.conf; systemctl restart httpd"); t~is("permissive: httpd starts", r~status, 0)
b = s~reboot; t~is("after the boot it does not", b~items, 1); t~is("for SELinux enforces again", s~run("getenforce")~out, "Enforcing" || nl)
s = fresh("apache"); r = s~run("setenforce 0", "tom"); t~ok("who is not root changes nothing", r~status = 1 & s~run("getenforce")~out == "Enforcing" || nl)
exit t~done

fresh: procedure; parse arg list; s = .LinuxServer~new("rocky9"); ignore = s~add("selinux"); do x over list~makeArray(" "); ignore = s~add(x); end; s~begin; return s
has: procedure; use arg s, id; do f over s~check; if f~id == id, \s~isShipped(f) then return 1; end; return 0
ids: procedure; use arg s; o = ""; do f over s~check; if \s~isShipped(f) then o = o f~id; end; return o
::requires "LinuxLab.cls"
::requires "Tally.cls"
::resource said
semanage port -a -t http_port_t -p tcp 8081 => 0 Port tcp/8081 already defined, modifying instead
semanage port -a -t http_port_t -p tcp 80 => 0 Port tcp/80 already defined, modifying instead
semanage port -a -t nosuch_t -p tcp 9100 => 1 ValueError: Type nosuch_t is invalid, must be a port type
semanage port -a -t ssh_port_t -p tcp 2222 => 0 
semanage port -m -t http_port_t -p tcp 3306 => 0 
semanage port -d -p tcp 9999 => 1 ValueError: Port tcp/9999 is defined in policy, cannot be deleted
semanage port -a 8081 => 2 type option is needed for add
semanage fcontext -a -t httpd_sys_content_t "/data/web(/.*)?" => 0 
semanage fcontext -a -t httpd_sys_content_t "/data/web(/.*)?" => 0 File context for /data/web(/.*)? already defined, modifying instead
semanage fcontext -a -t nosuch_t "/x(/.*)?" => 1 ValueError: Type nosuch_t is invalid, must be a file or device type
semanage fcontext -d "/nope(/.*)?" => 1 ValueError: File context for /nope(/.*)? is not defined
matchpathcon /data/web/x => 0 /data/web/x	system_u:object_r:httpd_sys_content_t:s0
semanage boolean -m --on nosuch => 1 ValueError: Boolean nosuch is not defined
setenforce => 1 usage:  setenforce [ Enforcing | Permissive | 1 | 0 ]
getenforce => 0 Enforcing
::END
::resource cures
selinux.permissive | setenforce 1 | selinux.permissive
selinux.port | semanage port -a -t http_port_t -p tcp 8081; systemctl restart httpd | selinux.port
selinux.ssh-port | semanage port -a -t ssh_port_t -p tcp 2222; systemctl restart sshd | selinux.port
selinux.moved | restorecon -v /etc/httpd/conf.d/hardening.conf; systemctl restart httpd | selinux.label
selinux.content | semanage fcontext -a -t httpd_sys_content_t "/data/web(/.*)?"; restorecon -Rv /data/web | selinux.content
selinux.rule-only | restorecon -Rv /data/web | selinux.content
selinux.proxy | setsebool -P httpd_can_network_connect on | selinux.proxy
::END
