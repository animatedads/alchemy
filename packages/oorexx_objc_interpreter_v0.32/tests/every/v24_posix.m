#import <Foundation/Foundation.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>
#include <errno.h>
#include <stdio.h>
#include <signal.h>
#include <string.h>
#include <pthread.h>
struct rec { int id; double w; char name[8]; };
static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER; static pthread_cond_t cv = PTHREAD_COND_INITIALIZER; static int ready, total; static pthread_key_t key; static pthread_once_t once = PTHREAD_ONCE_INIT;
static void setup(void) { puts("setup"); } static void gone(void *p) { printf("gone %s\n", (char *)p); free(p); }
static void *worker(void *arg) { long n = (long)arg; pthread_once(&once, setup); pthread_mutex_lock(&mu); while (!ready) pthread_cond_wait(&cv, &mu); total += n; pthread_mutex_unlock(&mu); return (void *)(n * n); }
static void *tls(void *arg) { pthread_setspecific(key, strdup("mine")); printf("%s %d\n", (char *)pthread_getspecific(key), pthread_equal(pthread_self(), *(pthread_t *)arg) != 0); return NULL; }
static volatile sig_atomic_t hits; static void on(int s) { hits += s == SIGUSR1; }
int main(void) { @autoreleasepool {
  char dir[] = "/tmp/clibt"; rmdir(dir); printf("%d\n", mkdir(dir, 0755)); printf("%d %d\n", mkdir(dir, 0755), errno == EEXIST);
  int fd = open("/tmp/clibt/a.bin", O_RDWR | O_CREAT | O_TRUNC, 0644); if (fd < 0) { perror("open"); return 1; }
  struct rec rs[3] = { { 1, 1.5, "one" }, { 2, 2.5, "two" }, { 3, 3.5, "three" } };
  printf("%zd\n", write(fd, rs, sizeof rs)); printf("%lld\n", (long long)lseek(fd, sizeof(struct rec), SEEK_SET)); struct rec g; printf("%zd %d %.1f %s\n", read(fd, &g, sizeof g), g.id, g.w, g.name);
  struct stat st; printf("%d %lld %d %d %o\n", fstat(fd, &st), (long long)st.st_size, S_ISREG(st.st_mode), S_ISDIR(st.st_mode), st.st_mode & 0777); printf("%d\n", close(fd)); printf("%d %d\n", close(fd), errno == EBADF);
  printf("%d %d %d\n", stat("/tmp/clibt/no", &st), errno, access("/tmp/clibt/a.bin", R_OK)); printf("%d %d\n", rmdir(dir), errno == ENOTEMPTY); printf("%d %d\n", stat("/tmp/clibt/a.bin/x", &st), errno == ENOTDIR);
  FILE *f = fopen("/tmp/clibt/t.txt", "w+"); fputs("first\nsecond line\nlast", f); rewind(f); char *line = NULL; size_t cap = 0; ssize_t n; while ((n = getline(&line, &cap, f)) > 0) printf("%zd:%s", n, line); puts(""); free(line); fclose(f);
  printf("%d %d\n", remove("/tmp/clibt/t.txt"), unlink("/tmp/clibt/a.bin")); printf("%d %d\n", unlink("/tmp/clibt/a.bin"), errno == ENOENT); printf("%d\n", remove(dir)); printf("%d %d\n", open("/nope/x", O_RDONLY), errno); puts(strerror(EACCES)); puts(strerror(0) != NULL ? "ok" : "");
  pthread_t th[4]; for (long i = 0; i < 4; i++) pthread_create(&th[i], NULL, worker, (void *)(i + 1)); usleep(1000); pthread_mutex_lock(&mu); ready = 1; pthread_cond_broadcast(&cv); pthread_mutex_unlock(&mu);
  long sum = 0; for (int i = 0; i < 4; i++) { void *r; pthread_join(th[i], &r); sum += (long)r; } printf("%d %ld\n", total, sum);
  pthread_key_create(&key, gone); pthread_t me = pthread_self(), t1; pthread_create(&t1, NULL, tls, &me); pthread_join(t1, NULL); printf("%d\n", pthread_getspecific(key) == NULL);
  pthread_mutexattr_t at; pthread_mutexattr_init(&at); pthread_mutexattr_settype(&at, PTHREAD_MUTEX_RECURSIVE); pthread_mutex_t rm; pthread_mutex_init(&rm, &at); printf("%d %d", pthread_mutex_lock(&rm), pthread_mutex_lock(&rm)); printf(" %d %d\n", pthread_mutex_unlock(&rm), pthread_mutex_unlock(&rm)); pthread_mutex_destroy(&rm);
  pthread_mutex_lock(&mu); printf("%d\n", pthread_mutex_trylock(&mu) == EBUSY); struct timespec ts; clock_gettime(CLOCK_REALTIME, &ts); ts.tv_nsec += 1000000; if (ts.tv_nsec > 999999999) { ts.tv_sec++; ts.tv_nsec -= 1000000000; } printf("%d\n", pthread_cond_timedwait(&cv, &mu, &ts) == ETIMEDOUT); pthread_mutex_unlock(&mu);
  pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER; pthread_rwlock_rdlock(&rw); printf("%d %d\n", pthread_rwlock_tryrdlock(&rw), pthread_rwlock_trywrlock(&rw) == EBUSY); pthread_rwlock_unlock(&rw); pthread_rwlock_unlock(&rw); printf("%d\n", pthread_rwlock_trywrlock(&rw)); pthread_rwlock_unlock(&rw);
  void (*old)(int) = signal(SIGUSR1, on); printf("%d\n", old == SIG_DFL); raise(SIGUSR1); raise(SIGUSR1); printf("%d\n", (int)hits); printf("%d\n", signal(SIGUSR1, SIG_IGN) == on); raise(SIGUSR1); printf("%d\n", (int)hits);
  printf("%zu %zu\n", sizeof(struct timespec), sizeof(struct rec)); printf("%d\n", getpid() > 0);
} return 0; }
