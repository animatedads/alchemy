# about: the daemon listens on the network without TLS
# systems: leap156
# expect: docker.open-socket
sed -i 's|^DOCKER_OPTS=.*|DOCKER_OPTS="-H unix:///var/run/docker.sock -H tcp://0.0.0.0:2375"|' /etc/sysconfig/docker
systemctl restart docker
