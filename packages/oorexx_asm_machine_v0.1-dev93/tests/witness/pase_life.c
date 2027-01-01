/* pase_life.c - the everyday calls of a C program beside open and read: who and where it is, the clock, a sleep, limits,
 * and what is done to a file that is open or has a name: rights, length, a second descriptor, reading at a place, a link.
 * For tests/test_life.rex of oorexx_asm_machine and tests/test_pase.rex of the AS/400 platform.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * Build: sh tests/witness/pase_libc.sh pase_life
 * The argument is a directory in which the program may write. */
#include <stdio.h>
#include <string.h>
#include <errno.h>
#include <time.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>
#include <sys/utsname.h>
#include <sys/resource.h>
int main(int argc, char **argv) {
  struct utsname u; struct stat s; struct rlimit r; char b[64]; time_t t0, t1; int fd, fd2; ssize_t n; mode_t old; FILE *f;
  if (argc < 2 || chdir(argv[1])) { printf("chdir: %s\n", strerror(errno)); return 2; }
  if (uname(&u) == 0) printf("system %s, machine %s\n", u.sysname, u.machine);
  printf("parent %s\n", getppid() > 0 ? "there" : "none");
  old = umask(027); printf("umask was %03o, is %03o\n", (unsigned)old, (unsigned)umask(old));
  t0 = time(0); sleep(2); t1 = time(0); printf("slept %ld seconds\n", (long)(t1 - t0));
  if (getrlimit(RLIMIT_NOFILE, &r) == 0) printf("open files: %s\n", r.rlim_cur >= 16 ? "16 or more" : "few");
  f = fopen("life.txt", "w"); if (!f) { printf("fopen: %s\n", strerror(errno)); return 3; }
  fputs("0123456789abcdefghij\n", f); fclose(f);
  if (chmod("life.txt", 0640) == 0 && stat("life.txt", &s) == 0) printf("chmod: rights %o, %ld bytes\n", (unsigned)(s.st_mode & 0777), (long)s.st_size);
  fd = open("life.txt", O_RDWR); if (fd < 0) { printf("open: %s\n", strerror(errno)); return 4; }
  n = pread(fd, b, 5, 10); b[n > 0 ? n : 0] = 0; printf("pread at 10: %s, place still %ld\n", b, (long)lseek(fd, 0, SEEK_CUR));
  if (pwrite(fd, "XY", 2, 3) == 2) { n = read(fd, b, 8); b[n > 0 ? n : 0] = 0; printf("pwrite at 3, then read: %s\n", b); }
  fd2 = dup(fd); n = read(fd2, b, 2); b[n > 0 ? n : 0] = 0; printf("dup shares the place: %s, then %ld\n", b, (long)lseek(fd, 0, SEEK_CUR));
  close(fd2); if (read(fd2, b, 1) < 0) printf("closed copy: %s\n", strerror(errno));
  if (ftruncate(fd, 4) == 0 && fstat(fd, &s) == 0) printf("ftruncate: %ld bytes\n", (long)s.st_size);
  if (fchmod(fd, 0600) == 0 && fstat(fd, &s) == 0) printf("fchmod: rights %o\n", (unsigned)(s.st_mode & 0777));
  printf("fsync: %d\n", fsync(fd)); close(fd);
  if (truncate("life.txt", 2) == 0 && stat("life.txt", &s) == 0) printf("truncate: %ld bytes\n", (long)s.st_size);
  if (symlink("life.txt", "life.lnk") == 0) {
    n = readlink("life.lnk", b, sizeof b - 1); b[n > 0 ? n : 0] = 0; lstat("life.lnk", &s);
    printf("symlink to %s, a %s\n", b, S_ISLNK(s.st_mode) ? "link" : "file");
    f = fopen("life.lnk", "r"); if (f) { b[0] = 0; fgets(b, sizeof b, f); fclose(f); printf("through the link: %s\n", b); }
    remove("life.lnk");
  } else printf("symlink: %s\n", strerror(errno));
  if (remove("life.txt") == 0 && stat("life.txt", &s) != 0) printf("removed: %s\n", strerror(errno));
  return 0;
}
