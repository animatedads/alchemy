#import <Foundation/Foundation.h>
#include <objc/runtime.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <errno.h>
#include <string.h>
#include <unistd.h>
// a log service: levels, several sinks, rotating files, a worker thread with a ring buffer
typedef NS_ENUM(int, LogLevel) { LogDebug, LogInfo, LogWarn, LogError }; static const char *const kLevel[] = { "DEBUG", "INFO", "WARN", "ERROR" };
@class LogRecord; @protocol LogSink <NSObject> @required - (void)write:(LogRecord *)r; @optional - (void)flush; @property (nonatomic, readonly) NSUInteger written; @end
@interface LogRecord : NSObject { @public LogLevel level; time_t when; NSString *text; const char *file; int line; } @end @implementation LogRecord
- (NSString *)formatted { struct tm t; char b[24]; if (!gmtime_r(&when, &t) || strftime(b, sizeof b, "%H:%M:%S", &t) == 0) strcpy(b, "??"); const char *slash = strrchr(file, '/'); return [NSString stringWithFormat:@"%s %-5s %s:%d %@", b, kLevel[level], slash ? slash + 1 : file, line, text]; } @end
@interface MemorySink : NSObject <LogSink> @property (readonly) NSArray<NSString *> *lines; @end @implementation MemorySink { NSMutableArray *_l; } - (void)write:(LogRecord *)r { if (!_l) _l = [NSMutableArray new]; [_l addObject:[r formatted]]; } - (NSArray *)lines { return _l; } - (NSUInteger)written { return _l.count; } @end
@interface FileSink : NSObject <LogSink> - (instancetype)initWithBase:(NSString *)b limit:(long)n; @end
@implementation FileSink { FILE *_f; NSString *_base; long _limit; int _rotations; NSUInteger _written; }
@synthesize written = _written;
- (instancetype)initWithBase:(NSString *)b limit:(long)n { if ((self = [super init])) { _base = [b copy]; _limit = n; _f = fopen(b.UTF8String, "w"); if (!_f) { fprintf(stderr, "%s\n", strerror(errno)); return nil; } } return self; }
- (void)write:(LogRecord *)r { _written++; fprintf(_f, "%s\n", [r formatted].UTF8String); if (ftell(_f) > _limit) { fclose(_f); NSString *old = [_base stringByAppendingFormat:@".%d", ++_rotations]; rename(_base.fileSystemRepresentation, old.fileSystemRepresentation); _f = fopen(_base.UTF8String, "w"); } }
- (void)flush { fflush(_f); } - (void)dealloc { if (_f) fclose(_f); } @end
enum { RING = 4 };
@interface Log : NSObject @property (atomic) LogLevel threshold; - (void)add:(id<LogSink>)s; - (void)log:(LogLevel)l file:(const char *)f line:(int)n format:(NSString *)fmt, ... NS_FORMAT_FUNCTION(4, 5); - (void)close; @end
@implementation Log { pthread_t _t; pthread_mutex_t _m; pthread_cond_t _full, _empty; LogRecord *_ring[RING]; int _head, _count, _most; BOOL _closing; NSMutableArray *_sinks; }
static void *worker(void *arg) { Log *self = (__bridge_transfer Log *)arg; [self drain]; return NULL; }
- (instancetype)init { self = [super init]; if (self) { _sinks = [NSMutableArray new]; pthread_mutex_init(&_m, NULL); pthread_cond_init(&_full, NULL); pthread_cond_init(&_empty, NULL); int rc = pthread_create(&_t, NULL, worker, (__bridge_retained void *)self); if (rc != 0) return nil; } return self; }
- (void)add:(id<LogSink>)s { pthread_mutex_lock(&_m); [_sinks addObject:s]; pthread_mutex_unlock(&_m); }
- (void)drain { for (;;) @autoreleasepool { pthread_mutex_lock(&_m); while (_count == 0 && !_closing) pthread_cond_wait(&_empty, &_m); if (_count == 0) { pthread_mutex_unlock(&_m); return; } LogRecord *r = _ring[_head]; _ring[_head] = nil; _head = (_head + 1) % RING; _count--; NSArray *s = [_sinks copy]; pthread_cond_signal(&_full); pthread_mutex_unlock(&_m); for (id<LogSink> x in s) [x write:r]; } }
- (void)log:(LogLevel)l file:(const char *)f line:(int)n format:(NSString *)fmt, ... { if (l < self.threshold) return; va_list ap; va_start(ap, fmt); LogRecord *r = [LogRecord new]; r->text = [[NSString alloc] initWithFormat:fmt arguments:ap]; va_end(ap); r->level = l; r->file = f; r->line = n; r->when = 3600 + n; pthread_mutex_lock(&_m); while (_count == RING) pthread_cond_wait(&_full, &_m); _ring[(_head + _count++) % RING] = r; _most = MAX(_most, _count); pthread_cond_signal(&_empty); pthread_mutex_unlock(&_m); }
- (void)close { pthread_mutex_lock(&_m); _closing = YES; pthread_cond_broadcast(&_empty); pthread_mutex_unlock(&_m); int rc = pthread_join(_t, NULL); if (rc) printf("join %s\n", strerror(rc)); for (id<LogSink> s in _sinks) { if ([s respondsToSelector:@selector(flush)]) [s flush]; printf("%s %lu\n", object_getClassName(s), (unsigned long)s.written); } }
- (void)dealloc { pthread_mutex_destroy(&_m); pthread_cond_destroy(&_full); pthread_cond_destroy(&_empty); printf("log gone\n"); } @end
static Log *gLog;
#line 100 "/src/app/main.m"
#define LOG(l, ...) [gLog log:Log##l file:__FILE__ line:__LINE__ format:__VA_ARGS__]
int main(void) { @autoreleasepool {
  gLog = [Log new]; gLog.threshold = LogInfo; MemorySink *m = [MemorySink new]; [gLog add:m]; FileSink *f = [[FileSink alloc] initWithBase:@"/tmp/app.log" limit:200]; [gLog add:f];
  LOG(Debug, @"hidden"); LOG(Info, @"start %d", 1); for (int i = 0; i < 9; i++) LOG(Warn, @"item %02d of %@", i, @"list"); LOG(Error, @"%s", "last");
  [gLog close]; gLog = nil; for (NSString *l in m.lines) printf("%s\n", l.UTF8String);
  for (int i = 0; i < 4; i++) { char p[32], line[80]; if (i) snprintf(p, sizeof p, "/tmp/app.log.%d", i); else strcpy(p, "/tmp/app.log"); FILE *in = fopen(p, "r"); if (!in) { printf("%s: %s\n", p, errno == ENOENT ? "none" : "?"); continue; } int n = 0; while (fgets(line, sizeof line, in)) n++; printf("%s %d\n", p, n); fclose(in); unlink(p); }
} return 0; }
