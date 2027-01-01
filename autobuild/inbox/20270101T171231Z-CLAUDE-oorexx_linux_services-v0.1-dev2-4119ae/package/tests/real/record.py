# record.py [rocky9 ROOT | leap156 ROOT] -- asks the real programs what they say to a faulty file, and writes answers*.txt.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. Run as root in a throw-away container only: it writes in /etc of the
# Ubuntu 24.04 on which it runs or, with two words, in the root folder ROOT that dnf filled with the genuine packages.
# Python because this part runs on the real machine, where nothing but the distribution's own programs is there.
import sys
SYS,R=(sys.argv[1],sys.argv[2].rstrip('/')) if len(sys.argv)>2 else ('ubuntu2404','')
import subprocess, os, shutil, re
P='/etc/apache2/conf-enabled/p.conf'; B='/etc/bind/named.conf.options'; S='/etc/ssh/sshd_config'; M='/etc/mysql/conf.d/t.cnf'
H='$TTL 3600\n@ IN SOA ns1.a.com. x.a.com. ( 1 2 3 4 5 )\n'
A='apache2ctl configtest'
if SYS=='rocky9': P='/etc/httpd/conf.d/p.conf'; B='/etc/named.conf'; M='/etc/my.cnf.d/t.cnf'; A='apachectl configtest'
if SYS=='leap156': P='/etc/apache2/conf.d/p.conf'; B='/etc/named.conf'; M='/etc/my.cnf.d/t.cnf'; A='start_apache2 -t'
c=[
('apache rewrite',P,'<VirtualHost *:80>\nServerName s\nRewriteEngine On\n</VirtualHost>\n',A),
('apache unclosed',P,'<Directory /srv/private>\n  Require ip 10.0.0.0/8\n',A),
('apache wrong end',P,'<Directory /srv/private>\n</VirtualHost>\n',A),
('apache end alone',P,'</VirtualHost>\n',A),
('apache options',P,'<Directory /srv>\nOptions Indexes +FollowSymLinks\n</Directory>\n',A),
('apache illegal option',P,'<Directory /srv>\nOptions Foo\n</Directory>\n',A),
('apache load',P,'LoadModule x_module /usr/lib64/httpd/modules/mod_x.so\n',A),
('apache include',P,'Include /etc/httpd/x.conf\n',A),
('apache include glob',P,'Include /etc/httpd/*.conf\n',A),
('apache docroot',P,'DocumentRoot /nope\n',A),
('apache docroot of a site',P,'<VirtualHost *:80>\nDocumentRoot /nope\n</VirtualHost>\n',A),
('apache user',P,'User apache\n',A),
('apache group',P,'Group apache\n',A),
('apache certificate',P,'LoadModule ssl_module /usr/lib/apache2/modules/mod_ssl.so\nLoadModule socache_shmcb_module /usr/lib/apache2/modules/mod_socache_shmcb.so\n<VirtualHost *:443>\nSSLEngine on\nSSLCertificateFile /nope.pem\n</VirtualHost>\n',A),
('apache well',P,'ServerTokens Prod\n',A),
('apache second mpm','','','a2enmod mpm_prefork'),
('apache no such module','','','a2enmod nosuch'),
('apache no such site','','','a2ensite nosuch'),
('bind semicolon',B,'options {\n\tlisten-on-v6 { any; };\n\trecursion yes\n\tallow-query { any; };\n};\n','named-checkconf'),
('bind after a block',B,'options {\n\tlisten-on-v6 { any; }\n\trecursion yes;\n};\n','named-checkconf'),
('bind unknown',B,'options {\n\tfoo yes;\n};\n','named-checkconf'),
('bind option outside',B,'recursion yes;\n','named-checkconf'),
('bind end of file',B,'options {\n\trecursion yes;\n','named-checkconf'),
('bind brace too many',B,'options {\n\trecursion yes;\n};\n};\n','named-checkconf'),
('bind dnssec-enable',B,'options {\n\tdnssec-enable yes;\n};\n','named-checkconf'),
('bind include',B,'include "/nope.conf";\n','named-checkconf'),
('bind zone twice',B,'zone "a.com" { type master; file "x"; };\nzone "a.com" { type master; file "x"; };\n','named-checkconf'),
('zone cname','/root/z',H+' IN NS ns1.a.com.\nns1 IN A 1.2.3.4\nwww IN CNAME a.com.\nwww IN TXT x\n','named-checkzone a.com /root/z'),
('zone no soa','/root/z','$TTL 3600\n@ IN NS ns1.a.com.\nns1 IN A 1.2.3.4\n','named-checkzone a.com /root/z'),
('zone no ns','/root/z',H+' IN A 1.2.3.4\n','named-checkzone a.com /root/z'),
('zone bad address','/root/z',H+' IN NS ns1.a.com.\nns1 IN A 1.2.3.444\n','named-checkzone a.com /root/z'),
('zone bad type','/root/z',H+' IN NS ns1.a.com.\nns1 IN A 1.2.3.4\nx IN FOO y\n','named-checkzone a.com /root/z'),
('zone no file','','','named-checkzone a.com /root/nofile'),
('sshd bad option',S,'PermitRootLogon no\nUsePAM yes\n','sshd -t'),
('sshd Protocol',S,'Protocol 2\n','sshd -t'),
('sshd UsePrivilegeSeparation',S,'UsePrivilegeSeparation yes\n','sshd -t'),
('sshd RSAAuthentication',S,'RSAAuthentication yes\n','sshd -t'),
('sshd KeyRegenerationInterval',S,'KeyRegenerationInterval 3600\n','sshd -t'),
('sshd bad value',S,'PermitRootLogin maybe\n','sshd -t'),
('sshd no value',S,'PasswordAuthentication\n','sshd -t'),
('cron bad minute','/root/t','61 * * * * true\n','crontab /root/t'),
('cron bad hour','/root/t','1 25 * * * true\n','crontab /root/t'),
('cron bad day','/root/t','1 * 32 * * true\n','crontab /root/t'),
('cron bad month','/root/t','1 * * foo * true\n','crontab /root/t'),
('cron bad weekday','/root/t','1 * * * 8 true\n','crontab /root/t'),
('cron no command','/root/t','1 * * * *\n','crontab /root/t'),
('cron no newline','/root/t','1 * * * * true','crontab /root/t'),
('cron bad word','/root/t','@never true\n','crontab /root/t'),
('sudo syntax','/etc/sudoers.d/t','backup ALL NOPASSWD\n','visudo -c'),
]

U=SYS=='ubuntu2404'
if not U:
    drop=('apache second mpm','apache no such module','apache no such site','apache certificate','apache group','sudo syntax')
    c=[x for x in c if x[0] not in drop]
    mods='/usr/lib64/httpd/modules/' if SYS=='rocky9' else '/usr/lib64/apache2-prefork/'
    c+=[('apache group other',P,'Group www-data\n',A),('apache certificate',P,'<VirtualHost *:8443>\nSSLEngine on\nSSLCertificateFile /nope.pem\n</VirtualHost>\n',A),
    ('apache user www-data',P,'User www-data\n',A),('apache include debian',P,'Include /etc/apache2/mods-enabled/*.load\n',A),
    ('sudo syntax','/etc/sudoers.d/t','backup ALL NOPASSWD\n','visudo -c'),('sudo three words','/etc/sudoers.d/t','backup ALL NOPASSWD ALL\n','visudo -c'),
    ('dockerd comma','/etc/docker/daemon.json','{\n  "log-driver": "json-file",\n}\n','dockerd --validate'),('dockerd key','/etc/docker/daemon.json','{\n  "log-drivers": "json-file"\n}\n','dockerd --validate'),
    ('dockerd brace','/etc/docker/daemon.json','{\n  "debug": true\n','dockerd --validate'),('dockerd word','/etc/docker/daemon.json','{\n  "debug": yes\n}\n','dockerd --validate'),('dockerd well','/etc/docker/daemon.json','{\n  "debug": true\n}\n','dockerd --validate')]
if SYS=='rocky9':
    c+=[('apache relative load',P,'LoadModule x_module modules/mod_x.so\n',A),('apache relative include',P,'Include conf.d/nope.conf\n',A),('apache two mpm',P,'LoadModule mpm_prefork_module modules/mod_mpm_prefork.so\n',A),
    ('apache no mpm','/etc/httpd/conf.modules.d/00-mpm.conf','# none\n',A),('apache prefork with threads','/etc/httpd/conf.modules.d/00-mpm.conf','LoadModule mpm_prefork_module modules/mod_mpm_prefork.so\nThreadsPerChild 25\n',A),('apache prefork','/etc/httpd/conf.modules.d/00-mpm.conf','LoadModule mpm_prefork_module modules/mod_mpm_prefork.so\nMinSpareServers 5\n',A),
    ('apache loaded twice',P,'LoadModule dir_module modules/mod_dir.so\n',A),('apache php','/etc/httpd/conf.d/p.conf','php_admin_flag engine on\n',A),('httpd -t',P,'Foo bar\n','httpd -t'),
    ('matchpathcon','','','matchpathcon /var/www/html/x.html /srv/web/index.html /srv/www/htdocs /data/web /root/x /etc/httpd/conf.d/x.conf /home/tom/public_html/a.html /tmp/x /etc/ssh/sshd_config /var/named/db.a /etc/named.conf /opt/x /etc/my.cnf.d/x.cnf /usr/local/bin/x /etc/cron.d/x /var/lib/mysql/x /etc/passwd /etc/shadow /var/www/cgi-bin/a.cgi /etc/sssd/sssd.conf /home/tom/.ssh/authorized_keys /root/.ssh/authorized_keys /etc/docker/daemon.json /var/log/httpd/a'),
    ('authselect check well','','','authselect select sssd --force >/dev/null 2>&1; authselect check'),('authselect bad feature','','','authselect enable-feature nosuch'),
    ('getenforce','','','/bin/true')]
    c=[x for x in c if x[0]!='getenforce']
keep={f:open(R+f).read() for f in (B,S)+(('/etc/httpd/conf.modules.d/00-mpm.conf',) if SYS=='rocky9' else ())}
out=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'answers.txt' if U else 'answers.'+SYS+'.txt'),'w')
def sh(cmd):
    if U: return subprocess.run(cmd,shell=True,capture_output=True,text=True)
    return subprocess.run(['chroot',R,'/usr/bin/env','-i','PATH=/usr/sbin:/usr/bin:/sbin:/bin','LANG=C.UTF-8','sh','-c',cmd],capture_output=True,text=True)
if U: ver=sh("dpkg-query -W -f '${Package} ${Version}, ' apache2 bind9 openssh-server cron sudo").stdout
else: ver=subprocess.run("rpm --dbpath "+R+"/root/.rpmdb -q --qf '%{NAME} %{VERSION}-%{RELEASE}, ' httpd apache2 bind openssh-server cronie sudo docker docker-ce 2>/dev/null",shell=True,capture_output=True,text=True).stdout
ver=re.sub(r'package \S+ is not installed','',ver).strip().replace('\n',' ')
out.write('# What the programs of %s said; written by record.py on 1 January 2027. Do not edit.\n# %s\n'%({'ubuntu2404':'Ubuntu 24.04','rocky9':'Rocky Linux 9','leap156':'openSUSE Leap 15.6'}[SYS],ver.rstrip(', ')))
for n,f,t,cmd in c:
    if f:
        os.makedirs(os.path.dirname(R+f),exist_ok=True); open(R+f,'w').write(t); os.chmod(R+f,0o440 if 'sudoers' in f else 0o644)
    r=sh(cmd)
    a=''.join(re.sub(r'^(time="[^"]*" |\[\w+ \w+ \d+ [\d:.]+ \d+\] \[so:warn\] \[pid [^]]*\] )','',l)+'\n' for l in (r.stdout+r.stderr).split('\n') if l and 'AH00558' not in l and 'AH00557' not in l and 'more information' not in l and 'SUSE:secrets' not in l)
    out.write('=== %s\n--- file %s\n%s%s--- command %s\n--- status %d\n%s'%(n,f or '-',t,'' if t.endswith('\n') or not t else '<no newline>\n',cmd,r.returncode,a))
    if f in keep: open(R+f,'w').write(keep[f])
    elif f: os.remove(R+f)
    if U: sh('crontab -r 2>/dev/null; a2dismod -q mpm_prefork >/dev/null 2>&1')
    else: sh('rm -f /var/spool/cron/root /var/spool/cron/tabs/root')
out.close()
