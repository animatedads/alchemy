# about: "hosts" in daemon.json, and the unit of the package has -H already
# systems: debian12 ubuntu2404 rocky9
# expect: docker.flag-and-file
# also: commands.failed
cat > /etc/docker/daemon.json <<'CONF'
{
  "hosts": ["unix:///var/run/docker.sock", "tcp://127.0.0.1:2375"]
}
CONF
systemctl restart docker
