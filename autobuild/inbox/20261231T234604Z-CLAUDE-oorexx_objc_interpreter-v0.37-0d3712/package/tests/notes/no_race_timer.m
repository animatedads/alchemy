// expect NOTHING
#import <Foundation/Foundation.h>
@interface T : NSObject { unsigned count; } - (void)fired:(NSTimer *)t; - (unsigned)count; @end
@implementation T - (void)fired:(NSTimer *)t { count++; } - (unsigned)count { return count; } @end
int main(void) { @autoreleasepool { T *t = [T new]; NSTimer *m = [NSTimer scheduledTimerWithTimeInterval:0.01 target:t selector:@selector(fired:) userInfo:nil repeats:YES];
  NSDate *l = [NSDate dateWithTimeIntervalSinceNow:0.05];
  while ([l timeIntervalSinceNow] > 0 && [t count] < 3) [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:l];
  printf("%u\n", [t count]); [m invalidate]; } return 0; }
