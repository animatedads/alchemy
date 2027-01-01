# record.py -- asks the real programs of an Ubuntu 24.04 what they say to a faulty file, and writes answers.txt.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. Run as root in a throw-away container only: it writes in /etc.
# Python because this part runs on the real machine, where nothing but the distribution's own programs is there.
import subprocess, os, shutil, re
P='/etc/apache2/conf-enabled/p.conf'; B='/etc/bind/named.conf.options'; S='/etc/ssh/sshd_config'; M='/etc/mysql/conf.d/t.cnf'
H='$TTL 3600\n@ IN SOA ns1.a.com. x.a.com. ( 1 2 3 4 5 )\n'
A='apache2ctl configtest'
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
keep={f:open(f).read() for f in (B,S)}
out=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'answers.txt'),'w')
out.write('# What the programs of Ubuntu 24.04 said; written by record.py on 1 January 2027. Do not edit.\n')
ver=subprocess.run("dpkg-query -W -f '${Package} ${Version}, ' apache2 bind9 openssh-server cron sudo",shell=True,capture_output=True,text=True).stdout
out.write('# '+ver.rstrip(', ')+'\n')
for n,f,t,cmd in c:
    if f: open(f,'w').write(t); os.chmod(f,0o440 if 'sudoers' in f else 0o644)
    r=subprocess.run(cmd,shell=True,capture_output=True,text=True)
    a=''.join(l+'\n' for l in (r.stdout+r.stderr).split('\n') if l and 'AH00558' not in l and 'more information' not in l)
    out.write('=== %s\n--- file %s\n%s%s--- command %s\n--- status %d\n%s'%(n,f or '-',t,'' if t.endswith('\n') or not t else '<no newline>\n',cmd,r.returncode,a))
    if f in keep: open(f,'w').write(keep[f])
    elif f: os.remove(f)
    subprocess.run('crontab -r 2>/dev/null; a2dismod -q mpm_prefork >/dev/null 2>&1',shell=True)
out.close()
