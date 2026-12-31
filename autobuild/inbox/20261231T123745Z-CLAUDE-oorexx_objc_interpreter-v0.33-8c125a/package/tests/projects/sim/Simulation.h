#import <Foundation/Foundation.h>
#import "Event.h"
@interface Simulation : NSObject { EventHeap *heap; double now; unsigned short xs[3]; NSMutableDictionary *stats; }
- (double)now; - (double)uniform; - (double)exponential:(double)mean; - (int)between:(int)a and:(int)b;
- (void)after:(double)dt tell:(id)o do:(SEL)a with:(id)p; - (void)runUntil:(double)t;
- (void)record:(NSString *)k value:(double)v; - (NSDictionary *)stats;
@end
@interface Stat : NSObject <NSCoding> { unsigned n; double sum, max; } - (void)add:(double)v; - (double)mean; @end
