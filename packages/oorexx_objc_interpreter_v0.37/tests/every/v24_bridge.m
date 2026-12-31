#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
#include <pthread.h>
@interface L : NSObject @property int n; @end
@implementation L - (void)dealloc { printf("gone %d\n", _n); } @end
static void take(void *a) { L *l = (__bridge_transfer L *)a; l.n++; }
static void look(void *a) { ((__bridge L *)a).n++; }
static void many(void *a, size_t i) { ((__bridge L *)a).n += (int)i; }
static void *th(void *a) { L *l = (__bridge_transfer L *)a; l.n += 100; return (__bridge_retained void *)[L new]; }
int main(void) { @autoreleasepool {
  dispatch_queue_t q = dispatch_queue_create("q", NULL); L *l = [L new];
  dispatch_async_f(q, (__bridge_retained void *)l, take); dispatch_sync_f(q, (__bridge void *)l, look); dispatch_apply_f(4, q, (__bridge void *)l, many); printf("%d\n", l.n);
  dispatch_group_t g = dispatch_group_create(); dispatch_group_async_f(g, q, (__bridge_retained void *)l, take); dispatch_group_notify_f(g, q, (__bridge_retained void *)l, take); l = nil; dispatch_group_wait(g, DISPATCH_TIME_FOREVER); dispatch_sync(q, ^{}); puts("then");
  static dispatch_once_t o; L *m = [L new]; dispatch_once_f(&o, (__bridge void *)m, look); pthread_t t; void *r; pthread_create(&t, NULL, th, (__bridge_retained void *)m); m = nil; pthread_join(t, &r); L *back = (__bridge_transfer L *)r; printf("%d\n", back.n); back = nil; puts("end");
} return 0; }
