#import <Foundation/Foundation.h>
#include <time.h>
#include <errno.h>
#include <string.h>
#include <math.h>
#include <stdlib.h>
#include <sys/time.h>
#include <libgen.h>
int main(void) { @autoreleasepool {
  setenv("TZ", "UTC", 1); 
  time_t ts[] = { 0, 951782400, 1735689599, 1735689600, -1, 4102444800, 1230768000, 1104537599, 1451606400, 1609459200 };
  char b[300];
  for (int i = 0; i < 10; i++) { struct tm t; gmtime_r(&ts[i], &t);
    strftime(b, sizeof b, "%a %A %b %B %C %d %D %e %F %g %G %h %H %I %j %k %l %m %M %p %r %R %S %T %u %U %V %w %W %y %Y %Z %%", &t); puts(b);
    printf("%d %d %d %ld\n", t.tm_yday, t.tm_wday, t.tm_isdst, (long)timegm(&t)); printf("%s", asctime(&t)); strftime(b, sizeof b, "%c|%x|%X", &t); puts(b); }
  struct tm m = { .tm_year = 126, .tm_mon = 13, .tm_mday = 35, .tm_hour = -5, .tm_min = 130, .tm_sec = 3601 }; time_t r = timegm(&m);
  printf("%ld %d-%d-%d %d:%d:%d wd %d yd %d\n", (long)r, m.tm_year, m.tm_mon, m.tm_mday, m.tm_hour, m.tm_min, m.tm_sec, m.tm_wday, m.tm_yday);
  double v[] = { 0.5, 1, 1.5, 3, 5.25, 10, 0.1, 25.5, 170.5, -0.5, -1.5, -3.7, 1e-5, 100, 6.5, 26.1 };
  for (int i = 0; i < 16; i++) printf("%.17g %.17g %.17g %.17g %.17g %d\n", erf(v[i]), erfc(v[i]), tgamma(v[i]), lgamma(v[i]), logb(v[i]), ilogb(v[i]));
  printf("%.17g %.17g %.17g %.17g\n", nextafter(1, 2), nextafter(1, 0), nextafter(0, 1), nextafter(-1, INFINITY));
  errno = 0; long l = strtol("99999999999999999999", NULL, 10); printf("%ld %d\n", l, errno == ERANGE); errno = 0; strtol("12", NULL, 10); printf("%d\n", errno);
  char *paths[] = { "/usr/lib", "/usr/", "usr", "/", ".", "", "a/b//c//", "//x" };
  for (int i = 0; i < 8; i++) { char p[20], q[20]; strcpy(p, paths[i]); strcpy(q, paths[i]); printf("[%s]", dirname(p)); printf("[%s]\n", basename(q)); }
  printf("%s %s %s\n", strcasestr("Hello World", "WOR"), strcasestr("abc", "x") ? "y" : "n", index("a.b.c", '.')); printf("%s\n", rindex("a.b.c", '.'));
  printf("%s %s\n", getenv("TZ"), getenv("NOPE") ? "?" : "none"); unsetenv("TZ"); printf("%d\n", getenv("TZ") == NULL);
  printf("%d %d %d %d\n", isblank('\t') != 0, isgraph(' ') != 0, isgraph('x') != 0, isascii(200) != 0);
  char *mm = memmem("abcdef", 6, "cd", 2); printf("%.2s\n", mm); char o[8] = "abcdef"; bcopy(o, o + 1, 5); puts(o);
  struct timeval tv; gettimeofday(&tv, NULL); printf("%d\n", tv.tv_sec > 1000000000 && tv.tv_usec < 1000000);
  struct timespec a, c; clock_gettime(CLOCK_MONOTONIC, &a); nanosleep(&(struct timespec){ 0, 2000000 }, NULL); clock_gettime(CLOCK_MONOTONIC, &c);
  printf("%d\n", (c.tv_sec - a.tv_sec) * 1000000000 + c.tv_nsec - a.tv_nsec >= 2000000);
  printf("%g %g\n", strtof("2.5x", NULL), difftime(5, 3));
} return 0; }
