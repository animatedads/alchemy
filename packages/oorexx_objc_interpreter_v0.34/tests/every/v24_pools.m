// -fno-objc-arc
#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
@interface N : NSObject { int _i; } - (id)init:(int)i; @end
@implementation N - (id)init:(int)i { if ((self = [super init])) _i = i; return self; } - (void)dealloc { printf("-%d ", _i); [super dealloc]; } - (int)i { return _i; } @end
static int depth(int n) { return n == 0 ? 0 : 1 + depth(n - 1); }
int main(void) { NSAutoreleasePool *p = [[NSAutoreleasePool alloc] init];
  dispatch_queue_t q = dispatch_queue_create("x", 0); dispatch_semaphore_t a = dispatch_semaphore_create(0), b = dispatch_semaphore_create(0); __block int got = 0;
  dispatch_async(q, ^{ NSAutoreleasePool *in = [[NSAutoreleasePool alloc] init]; N *n = [[[N alloc] init:1] autorelease]; dispatch_semaphore_signal(a); dispatch_semaphore_wait(b, DISPATCH_TIME_FOREVER); got = [n i] + depth(60); [in drain]; dispatch_semaphore_signal(a); });
  { NSAutoreleasePool *in = [[NSAutoreleasePool alloc] init]; N *n = [[[N alloc] init:2] autorelease]; dispatch_semaphore_wait(a, DISPATCH_TIME_FOREVER); printf("%d ", [n i]); [in release]; printf("| "); } dispatch_semaphore_signal(b); dispatch_semaphore_wait(a, DISPATCH_TIME_FOREVER); printf("%d\n", got);
  dispatch_async(q, ^{ @try { dispatch_semaphore_signal(a); dispatch_semaphore_wait(b, DISPATCH_TIME_FOREVER); [NSException raise:@"In" format:@"thread"]; } @catch (NSException *e) { printf("%s\n", [[e reason] UTF8String]); } @finally { dispatch_semaphore_signal(a); } });
  @try { dispatch_semaphore_wait(a, DISPATCH_TIME_FOREVER); [NSException raise:@"Out" format:@"main"]; } @catch (NSException *e) { printf("%s\n", [[e reason] UTF8String]); } dispatch_semaphore_signal(b); dispatch_semaphore_wait(a, DISPATCH_TIME_FOREVER);
  __block int c = 0; dispatch_queue_t many = dispatch_get_global_queue(0, 0); dispatch_group_t g = dispatch_group_create(); int i; for (i = 0; i < 200; i++) dispatch_group_async(g, many, ^{ dispatch_sync(q, ^{ c += i; }); }); dispatch_group_wait(g, DISPATCH_TIME_FOREVER); printf("%d\n", c);
  dispatch_release(g); dispatch_release(a); dispatch_release(b); dispatch_release(q); [p drain]; return 0; }
