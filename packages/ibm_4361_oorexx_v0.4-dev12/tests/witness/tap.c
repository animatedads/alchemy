/* tap.c - joins a Linux TAP device to a private network of the machine (vnet:NAME@PORT), for tests: the network code of the Linux
   kernel is then the witness of what a guest sends.  tap PORT DEVICE    needs root; it opens the way between that network and this
   computer, which the machine itself does not have. C, because ooRexx cannot do the ioctl that a TAP needs.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
#include <arpa/inet.h>
#include <fcntl.h>
#include <linux/if.h>
#include <linux/if_tun.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <unistd.h>
static int all(int s, unsigned char *b, int n) { while (n > 0) { int k = read(s, b, n); if (k <= 0) return 0; b += k; n -= k; } return 1; }
int main(int c, char **v) {
  if (c < 3) { fprintf(stderr, "tap PORT DEVICE\n"); return 2; }
  int t = open("/dev/net/tun", O_RDWR); struct ifreq r; memset(&r, 0, sizeof r);
  r.ifr_flags = IFF_TAP | IFF_NO_PI; strncpy(r.ifr_name, v[2], IFNAMSIZ - 1);
  if (t < 0 || ioctl(t, TUNSETIFF, &r) < 0) { perror("tap"); return 1; }
  struct sockaddr_in a; memset(&a, 0, sizeof a); a.sin_family = AF_INET; a.sin_port = htons(atoi(v[1])); a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
  for (;;) {                                   /* the machine listens; when it goes, wait for the next one */
    int s = socket(AF_INET, SOCK_STREAM, 0); unsigned char b[70000];
    if (connect(s, (struct sockaddr *)&a, sizeof a) < 0) { close(s); usleep(300000); continue; }
    struct pollfd p[2] = {{t, POLLIN, 0}, {s, POLLIN, 0}};
    while (poll(p, 2, -1) > 0) {
      if (p[0].revents) { int n = read(t, b + 2, sizeof b - 2); if (n > 0) { b[0] = n >> 8; b[1] = n; if (write(s, b, n + 2) != n + 2) break; } }
      if (p[1].revents) { if (!all(s, b, 2)) break; int n = b[0] << 8 | b[1]; if (!all(s, b, n)) break; if (write(t, b, n) != n) perror("tap write"); }
    }
    close(s);
  }
}
