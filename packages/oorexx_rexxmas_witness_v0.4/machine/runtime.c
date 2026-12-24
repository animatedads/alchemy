/* runtime.c -- the little a compiled C program needs with no C library: printf,
 * puts, putchar over the Linux write call, and what compilers call unasked.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24. */
#include <stdarg.h>
typedef unsigned long ul;
int main(void);
static char buf[4096]; static ul used;
static void flush(void) {
  ul n = used, r = 1; if (!n) return; used = 0;
  __asm__ volatile("syscall" : "+a"(r) : "D"(1ul), "S"(buf), "d"(n) : "rcx", "r11", "memory");
}
int putchar(int c) { if (used == sizeof buf) flush(); buf[used++] = (char)c; return (unsigned char)c; }
static int text(const char *s) { int n = 0; while (*s) { putchar(*s++); n++; } return n; }
int puts(const char *s) { int n = text(s); putchar('\n'); return n + 1; }
static int number(ul v, unsigned base) { char t[24]; int i = 0, n = 0; do { t[i++] = "0123456789abcdef"[v % base]; v /= base; } while (v); while (i) { putchar(t[--i]); n++; } return n; }
static int sign(long v) { if (v < 0) { putchar('-'); return 1 + number(0ul - (ul)v, 10); } return number((ul)v, 10); }
int printf(const char *f, ...) {
  int n = 0; va_list a; va_start(a, f);
  for (; *f; f++) {
    int l = 0; if (*f != '%') { putchar(*f); n++; continue; }
    while (*++f == 'l') l = 1;
    switch (*f) {
      case 'd': case 'i': n += sign(l ? va_arg(a, long) : (long)va_arg(a, int)); break;
      case 'u': n += number(l ? va_arg(a, ul) : (ul)va_arg(a, unsigned), 10); break;
      case 'x': n += number(l ? va_arg(a, ul) : (ul)va_arg(a, unsigned), 16); break;
      case 'c': putchar(va_arg(a, int)); n++; break;
      case 's': n += text(va_arg(a, const char *)); break;
      case '%': putchar('%'); n++; break;
      default: __builtin_trap();                     /* not here: stop, do not guess */
    }
  }
  va_end(a); return n;
}
void *memcpy(void *d, const void *s, ul n) { char *p = d; const char *q = s; while (n--) { *(volatile char *)p++ = *q++; } return d; }
void *memset(void *d, int c, ul n) { char *p = d; while (n--) { *(volatile char *)p++ = (char)c; } return d; }
int entry(void) { int r = main(); flush(); return r; }
