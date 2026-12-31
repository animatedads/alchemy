#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
@interface Beat : NSObject @property (strong) dispatch_source_t timer; @property (copy) void (^onBeat)(int); @property int n; - (void)start; - (void)stop; @end
@implementation Beat
- (void)start { self.timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue()); dispatch_source_set_timer(self.timer, dispatch_time(DISPATCH_TIME_NOW, 0), NSEC_PER_MSEC * 5, 0); __weak Beat *w = self; dispatch_source_set_event_handler(self.timer, ^{ Beat *s = w; s.n++; if (s.onBeat) s.onBeat(s.n); }); dispatch_resume(self.timer); }
- (void)stop { if (self.timer) { dispatch_source_cancel(self.timer); self.timer = nil; } }
- (void)dealloc { [self stop]; printf("dealloc\n"); }
@end
int main(void) { @autoreleasepool {
  Beat *b = [Beat new]; __block BOOL over = NO; __weak Beat *w = b; b.onBeat = ^(int n) { printf("beat %d %d\n", n, [NSThread isMainThread]); if (n == 3) { [w stop]; over = YES; } }; [b start];
  while (!over) [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]]; b = nil;
} return 0; }
