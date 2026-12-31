#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
#include <pthread.h>
@interface Big : NSObject + (instancetype)shared; + (int)table; @end
static int built, table;
@implementation Big
+ (void)initialize { if (self == [Big class]) { printf("init "); [NSThread sleepForTimeInterval:0.01]; table = 42; } }
+ (instancetype)shared { static Big *s; static dispatch_once_t o; dispatch_once(&o, ^{ usleep(1000); s = [[Big alloc] init]; built++; }); return s; }
+ (int)table { return table; }
@end
static void *ex(void *a) { @autoreleasepool { @try { pthread_exit((void *)5L); } @finally { puts("never"); } } return NULL; }
int main(void) { @autoreleasepool {
  dispatch_queue_t q = dispatch_get_global_queue(0, 0); dispatch_group_t g = dispatch_group_create(); NSLock *l = [NSLock new]; __block int ok = 0;
  for (int i = 0; i < 3; i++) dispatch_group_async(g, q, ^{ int t = [Big table]; Big *b = [Big shared]; [l lock]; ok += b != nil && t == 42; [l unlock]; }); dispatch_group_wait(g, DISPATCH_TIME_FOREVER); printf("%d %d\n", ok, built);
  __block int gone = 0; id tok = [[NSNotificationCenter defaultCenter] addObserverForName:NSThreadWillExitNotification object:nil queue:nil usingBlock:^(NSNotification *n) { [l lock]; gone++; [l unlock]; }];
  NSThread *t = [[NSThread alloc] initWithBlock:^{ [NSThread exit]; puts("never"); }]; [t start]; while (!t.isFinished) usleep(100); NSThread *u = [[NSThread alloc] initWithBlock:^{ usleep(1); }]; [u start]; while (!u.isFinished) usleep(100); [l lock]; printf("%d\n", gone); [l unlock]; [[NSNotificationCenter defaultCenter] removeObserver:tok];
  pthread_t p; void *r; pthread_create(&p, NULL, ex, NULL); pthread_join(p, &r); printf("%ld\n", (long)r);
} return 0; }
