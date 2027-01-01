# about: a comma after the last entry of daemon.json
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: docker.json
# also: commands.failed
cat > /etc/docker/daemon.json <<'CONF'
{
  "log-driver": "json-file",
  "log-opts": { "max-size": "10m" },
}
CONF
systemctl restart docker
