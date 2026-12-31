#import <Foundation/Foundation.h>
@interface D : NSObject <NSStreamDelegate> @property int bytes, fired; @end
@implementation D
- (void)stream:(NSStream *)s handleEvent:(NSStreamEvent)e { if (e == NSStreamEventHasBytesAvailable) { uint8_t b[8]; self.bytes += (int)[(NSInputStream *)s read:b maxLength:8]; } }
- (void)tick:(NSTimer *)t { self.fired++; }
- (void)once { self.fired += 10; }
@end
static int until(NSString *mode, double s, D *d, int want) { NSDate *l = [NSDate dateWithTimeIntervalSinceNow:s]; int turns = 0; while ([l timeIntervalSinceNow] > 0 && d.bytes + d.fired < want) { [[NSRunLoop currentRunLoop] runMode:mode beforeDate:l]; turns++; } return turns > 0; }
int main(void) {
  @autoreleasepool {
    NSRunLoop *r = [NSRunLoop currentRunLoop]; NSString *own = @"MyMode", *modes[] = {NSDefaultRunLoopMode, NSRunLoopCommonModes, own};
    for (int i = 0; i < 3; i++) { D *d = [D new]; NSTimer *t = [NSTimer timerWithTimeInterval:0.004 target:d selector:@selector(tick:) userInfo:nil repeats:NO]; [r addTimer:t forMode:modes[i]]; until(NSDefaultRunLoopMode, 0.012, d, 1); int a = d.fired; until(own, 0.012, d, 1); printf("timer %d: %d %d\n", i, a, d.fired); [t invalidate]; }
    for (int i = 0; i < 3; i++) { D *d = [D new]; NSInputStream *s = [NSInputStream inputStreamWithData:[@"four" dataUsingEncoding:NSUTF8StringEncoding]]; s.delegate = d; [s scheduleInRunLoop:r forMode:modes[i]]; [s open]; until(NSDefaultRunLoopMode, 0.02, d, 4); int a = d.bytes; until(own, 0.02, d, 4); printf("stream %d: %d %d\n", i, a, d.bytes); [s close]; [s removeFromRunLoop:r forMode:modes[i]]; }
    for (int i = 0; i < 3; i++) { D *d = [D new]; [d performSelector:@selector(once) withObject:nil afterDelay:0.004 inModes:@[modes[i]]]; until(NSDefaultRunLoopMode, 0.012, d, 1); int a = d.fired; until(own, 0.012, d, 1); printf("perform %d: %d %d\n", i, a, d.fired); }
  }
  return 0;
}
