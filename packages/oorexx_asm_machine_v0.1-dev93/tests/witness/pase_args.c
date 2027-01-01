/* pase_args.c - a started process on Power with arguments, an environment and memory of its own.
 * Prints each argument, the value of HOME, then uses brk and mmap and says what it read back.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Built by tests/witness/pase_door.sh. */
static long sc(long n, long a, long b, long c, long d, long e, long f) {
  register long r0 __asm__("r0") = n; register long r3 __asm__("r3") = a; register long r4 __asm__("r4") = b; register long r5 __asm__("r5") = c;
  register long r6 __asm__("r6") = d; register long r7 __asm__("r7") = e; register long r8 __asm__("r8") = f;
  __asm__ volatile("sc\n\tbns+ 1f\n\tneg 3,3\n1:" : "+r"(r3), "+r"(r0), "+r"(r4), "+r"(r5), "+r"(r6), "+r"(r7), "+r"(r8) : : "memory", "cr0", "r9", "r10", "r11", "r12");
  return r3;
}
static long len(const char *s) { long n = 0; while (s[n]) n++; return n; }
static void say(const char *s) { sc(4, 1, (long)s, len(s), 0, 0, 0); }
static void num(long v) { char b[24]; int i = 23; b[i] = 0; do { b[--i] = '0' + v % 10; v /= 10; } while (v); say(b + i); }
/* the first instructions of the process: the stack pointer is the argument, and R12 the address of the function, as ELF V2 wants it */
__asm__(".section .text.entry,\"ax\"\n.globl entry\nentry:\n\tmr 3,1\n\tlis 12,cmain@ha\n\taddi 12,12,cmain@l\n\tmtctr 12\n\tbctr\n.text\n");
void cmain(long *sp) {
  long argc = sp[0], i; char **argv = (char **)(sp + 1); char **envp = argv + argc + 1; char *heap, *area; long was, now;
  say("arguments: "); num(argc); say("\n");
  for (i = 0; i < argc; i++) { say("  "); say(argv[i]); say("\n"); }
  for (i = 0; envp[i]; i++) if (envp[i][0] == 'H' && envp[i][1] == 'O' && envp[i][2] == 'M' && envp[i][3] == 'E' && envp[i][4] == '=') { say("home: "); say(envp[i] + 5); say("\n"); }
  was = sc(45, 0, 0, 0, 0, 0, 0); now = sc(45, was + 100000, 0, 0, 0, 0, 0);
  heap = (char *)was; heap[0] = 'h'; heap[99999] = 'p';
  say("brk: "); num(now - was); say(heap[0] == 'h' && heap[99999] == 'p' && heap[50000] == 0 ? " bytes, written and read\n" : " bytes, WRONG\n");
  if (sc(45, 1, 0, 0, 0, 0, 0) != now) say("brk below the start moved the break: WRONG\n");
  area = (char *)sc(90, 0, 70000, 3, 0x22, -1, 0);
  if ((long)area < 0) say("mmap failed\n"); else { area[69999] = 'm'; say(area[69999] == 'm' && area[0] == 0 ? "mmap: 70000 bytes, written and read\n" : "mmap: WRONG\n"); }
  if (sc(90, 0, 4096, 3, 0x02, 3, 0) == -19) say("mmap of a file: ENODEV\n");
  sc(91, (long)area, 70000, 0, 0, 0, 0);
  sc(1, argc, 0, 0, 0, 0, 0);
}
