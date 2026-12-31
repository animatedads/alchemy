#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
int main(void) { @autoreleasepool {
  dispatch_semaphore_t s = dispatch_semaphore_create(0); dispatch_queue_t q = dispatch_get_global_queue(0, 0);
  dispatch_async(q, ^{ dispatch_semaphore_wait(s, DISPATCH_TIME_FOREVER); puts("no"); });
  dispatch_semaphore_t r = dispatch_semaphore_create(0);
  dispatch_async(q, ^{ @try { dispatch_semaphore_signal(r); [@[] objectAtIndex:3]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); } @finally { puts("f"); } dispatch_semaphore_signal(r); });
  dispatch_semaphore_wait(r, DISPATCH_TIME_FOREVER); dispatch_semaphore_wait(r, DISPATCH_TIME_FOREVER); puts("end");
  if (getenv("BANG")) [@{} objectForKeyedSubscript:nil];
  dispatch_async(q, ^{ dispatch_semaphore_signal(r); dispatch_semaphore_wait(s, DISPATCH_TIME_FOREVER); }); dispatch_semaphore_wait(r, DISPATCH_TIME_FOREVER);
  dispatch_sync(q, ^{ exit(3); });
} return 0; }
