/* jump.c - setjmp and longjmp out of three nested calls, without a C library.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
typedef unsigned long jb[64]; int setjmp(jb) __attribute__((returns_twice)); void longjmp(jb, int) __attribute__((noreturn));
static long call(long n, long a, long b, long c) { register long r0 __asm__("0")=n, r3 __asm__("3")=a, r4 __asm__("4")=b, r5 __asm__("5")=c; __asm__ volatile("sc":"+r"(r0),"+r"(r3),"+r"(r4),"+r"(r5)::"memory","cr0","6","7","8","9","10","11","12"); return r3; }
static jb env; static volatile int depth;
__attribute__((noinline)) static void down(int n) { depth++; if (n == 0) longjmp(env, 7); down(n - 1); depth += 100; }
void _start(void) { volatile int tries = 0; int r = setjmp(env); if (r == 0 || tries < 2) { tries++; down(3); } char t[] = "back 0 depth 00\n"; t[5] += r; t[13] = '0' + depth / 10; t[14] = '0' + depth % 10; call(4, 1, (long)t, 16); call(1, r, 0, 0); for (;;); }
