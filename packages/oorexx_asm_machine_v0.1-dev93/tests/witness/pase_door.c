/* cat.c - a program for PASE as this estate has it: Power, 64-bit, big-endian, ELF V2, Linux system calls.
 * Copies the file named in the first line of standard input to standard output, in capitals, then writes a line to a second file.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Built with clang and ld.lld; see tests/witness/pase_door.sh. */
static long sc(long n, long a, long b, long c) {
  register long r0 __asm__("r0") = n; register long r3 __asm__("r3") = a; register long r4 __asm__("r4") = b; register long r5 __asm__("r5") = c;
  __asm__ volatile("sc\n\tbns+ 1f\n\tneg 3,3\n1:" : "+r"(r3), "+r"(r0) : "r"(r4), "r"(r5) : "memory", "cr0", "r6", "r7", "r8", "r9", "r10", "r11", "r12");
  return r3;
}
static long len(const char *s) { long n = 0; while (s[n]) n++; return n; }
static void say(const char *s) { sc(4, 1, (long)s, len(s)); }
__attribute__((section(".text.entry"))) void entry(void) {
  char name[128]; char buf[64]; long n, i, fd, total = 0;
  n = sc(3, 0, (long)name, 127); if (n < 0) n = 0;
  for (i = 0; i < n; i++) if (name[i] == '\n') break;
  name[i] = 0;
  fd = sc(5, (long)name, 0, 0);
  if (fd < 0) { say("cat: cannot open "); say(name); say("\n"); sc(1, 2, 0, 0); }
  while ((n = sc(3, fd, (long)buf, 64)) > 0) {
    for (i = 0; i < n; i++) if (buf[i] >= 'a' && buf[i] <= 'z') buf[i] -= 32;
    sc(4, 1, (long)buf, n); total += n;
  }
  sc(19, fd, 0, 0); n = sc(3, fd, (long)buf, 5); sc(4, 1, (long)buf, n); say("\n");
  sc(6, fd, 0, 0);
  fd = sc(5, (long)"/tmp/count.txt", 01 | 0100 | 01000, 0644);
  buf[0] = '0' + (total / 10) % 10; buf[1] = '0' + total % 10; buf[2] = '\n';
  sc(4, fd, (long)buf, 3); sc(6, fd, 0, 0);
  if (sc(6, 99, 0, 0) == -9) say("close of 99: EBADF\n");
  sc(1, 0, 0, 0);
}
