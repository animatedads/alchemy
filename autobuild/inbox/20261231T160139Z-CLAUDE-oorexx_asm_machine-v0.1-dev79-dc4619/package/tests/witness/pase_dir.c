/* pase_dir.c - what a file is, and directories, through the C library: stat, fstat, opendir, readdir, rewinddir, getcwd, chdir,
 * access, mkdir, rename, rmdir.  For tests/test_dir.rex of oorexx_asm_machine and tests/test_pase.rex of the AS/400 platform.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * Build: sh tests/witness/pase_libc.sh pase_dir
 * The argument is a directory that holds the file "a.txt" (5 bytes) and the directory "sub". */
#include <stdio.h>
#include <string.h>
#include <errno.h>
#include <dirent.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>
static const char *kind(mode_t m) { return S_ISDIR(m) ? "directory" : S_ISREG(m) ? "file" : S_ISLNK(m) ? "link" : S_ISFIFO(m) ? "pipe" : "other"; }
int main(int argc, char **argv) {
  struct stat s; char here[256]; DIR *d; struct dirent *e; int n = 0, fd;
  if (argc < 2 || chdir(argv[1])) { printf("chdir: %s\n", strerror(errno)); return 2; }
  printf("in %s\n", getcwd(here, sizeof here) ? here : strerror(errno));
  if (stat("a.txt", &s) == 0) printf("a.txt: %s, %ld bytes, rights %o\n", kind(s.st_mode), (long)s.st_size, (unsigned)(s.st_mode & 0777));
  if (stat("sub", &s) == 0) printf("sub: %s\n", kind(s.st_mode));
  if (stat("nothing", &s) != 0) printf("nothing: %s\n", strerror(errno));
  fd = open("a.txt", O_RDONLY); if (fd >= 0 && fstat(fd, &s) == 0) printf("fstat: %s, %ld bytes\n", kind(s.st_mode), (long)s.st_size); close(fd);
  if (fstat(1, &s) == 0) printf("standard output: %s\n", kind(s.st_mode));
  printf("access: a.txt %d, nothing %d\n", access("a.txt", R_OK), access("nothing", F_OK));
  if (mkdir("made", 0750)) printf("mkdir: %s\n", strerror(errno));
  if (mkdir("made", 0750)) printf("mkdir again: %s\n", strerror(errno));
  if (rename("a.txt", "made/b.txt")) printf("rename: %s\n", strerror(errno));
  d = opendir("."); if (!d) { printf("opendir: %s\n", strerror(errno)); return 3; }
  while ((e = readdir(d))) { printf(" %s%s", e->d_name, e->d_type == DT_DIR ? "/" : ""); n++; }
  rewinddir(d); while (readdir(d)) n++;
  closedir(d); printf("\n%d entries, read twice\n", n);
  if (rmdir("made")) printf("rmdir made: %s\n", strerror(errno));
  if (rename("made/b.txt", "a.txt")) printf("rename back: %s\n", strerror(errno));
  if (rmdir("made")) printf("rmdir: %s\n", strerror(errno));
  if (stat("made", &s) != 0 && stat("a.txt", &s) == 0) printf("as it was: a.txt %ld bytes\n", (long)s.st_size);
  d = opendir("a.txt"); printf("opendir of a file: %s\n", d ? "opened" : strerror(errno));
  return 0;
}
