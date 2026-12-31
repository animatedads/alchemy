#import <Foundation/Foundation.h>
@class Simulation;
@interface Event : NSObject { @private double time; id target; SEL action; id payload; unsigned long serial; }
+ (id)eventAt:(double)t target:(id)o action:(SEL)a payload:(id)p;
- (double)time;
- (NSComparisonResult)compare:(Event *)other;
- (void)fireIn:(Simulation *)s;
@end
@interface EventHeap : NSObject { Event **slots; unsigned count, room; }
- (void)push:(Event *)e; - (Event *)pop; - (unsigned)count;
@end
